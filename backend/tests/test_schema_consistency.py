"""Timestamps, shared field rules and typed history entries (#150)."""

from datetime import UTC, datetime
from uuid import UUID

import pytest
from factories import campaign_api
from pydantic import ValidationError

from app.domain.schemas import (
    BeatStatus,
    BeatTransition,
    Character,
    CharacterRole,
    MechanicalChangeRecord,
    MechanicalChangeType,
    NPCStateUpdateProposal,
    OutlineChange,
    OutlineDraft,
    Turn,
    VersionedEntity,
)
from app.storage.turns import TurnRepository

CAMPAIGN = UUID(int=7)


def test_new_timestamps_are_utc_aware() -> None:
    turn = Turn(campaign_id=CAMPAIGN, player_input="look")
    assert turn.created_at.tzinfo is UTC
    assert turn.model_dump(mode="json")["created_at"].endswith("Z")


def test_legacy_naive_timestamps_load_as_utc() -> None:
    legacy = Turn(campaign_id=CAMPAIGN, player_input="look").model_dump(mode="json")
    legacy["created_at"] = "2026-01-02T03:04:05.000006"
    loaded = Turn.model_validate(legacy)
    assert loaded.created_at == datetime(2026, 1, 2, 3, 4, 5, 6, tzinfo=UTC)


def test_offset_timestamps_are_converted_to_utc() -> None:
    loaded = Turn.model_validate(
        {"campaign_id": str(CAMPAIGN), "player_input": "look", "created_at": "2026-01-02T05:00:00+02:00"}
    )
    assert loaded.created_at == datetime(2026, 1, 2, 3, 0, tzinfo=UTC)
    assert loaded.created_at.tzinfo is UTC


def test_a_legacy_turn_still_counts_as_the_same_turn_when_saved_again() -> None:
    # TurnRepository.save refuses to change a stored turn. A turn saved with a
    # naive timestamp must compare equal to itself after loading.
    api = campaign_api()
    payload = Turn(campaign_id=UUID(api.id), player_input="look").model_dump(mode="json")
    payload["created_at"] = "2026-01-02T03:04:05"
    legacy = Turn.model_validate(payload)
    with api.app.state.database.session_factory() as session:
        turns = TurnRepository(session)
        turns.save(legacy)
        stored = turns.get(legacy.id)
        assert stored is not None
        assert turns.save(stored) == stored


@pytest.mark.parametrize(
    ("model", "fields"),
    [
        (MechanicalChangeRecord, {"change_type": MechanicalChangeType.DAMAGE}),
        (NPCStateUpdateProposal, {}),
        (BeatTransition, {"from_status": BeatStatus.PLANNED, "to_status": BeatStatus.ACTIVE}),
        (OutlineChange, {"version": 1}),
    ],
)
def test_source_and_reason_have_the_same_limits_everywhere(model: type, fields: dict) -> None:
    model(**fields, source="s" * 100, reason="r" * 2000)
    for bad in ({"source": ""}, {"source": "s" * 101}, {"reason": ""}, {"reason": "r" * 2001}):
        with pytest.raises(ValidationError):
            model(**{**fields, "source": "user", "reason": "why", **bad})


def test_entities_share_id_and_schema_version() -> None:
    character = Character(name="Ari", role=CharacterRole.USER)
    assert isinstance(character, VersionedEntity)
    assert list(Character.model_fields)[:2] == ["id", "schema_version"]


def test_outline_history_entries_are_typed_and_timestamped() -> None:
    api = campaign_api()
    response = api.client.post(
        f"/api/v1/campaigns/{api.id}/outline",
        json={"mode": "guided", "brief": "Find the road.", "unknown_field": "ignored"},
    )
    assert response.status_code == 200
    draft = OutlineDraft.model_validate(response.json())
    [change] = draft.change_history
    assert (change.source, change.version) == ("user", 1)
    assert change.created_at.tzinfo is UTC
