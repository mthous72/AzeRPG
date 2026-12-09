"""The duplicate-turn check is the same before generation and under the lock."""

import logging
from uuid import UUID, uuid4

import pytest
from factories import campaign_api
from sqlalchemy.orm import Session

from app.domain.schemas import Turn, TurnProposal
from app.engine.turn_errors import TurnGenerationError
from app.storage.repositories import CampaignRepository
from app.storage.turn_application import (
    TurnApplicationService,
    is_same_request,
    request_fingerprint,
)
from app.storage.turns import TurnRepository

CAMPAIGN = UUID(int=7)


def test_fingerprint_ignores_turn_id() -> None:
    body = {"player_input": "look", "rule_checks": []}
    assert request_fingerprint({**body, "turn_id": str(uuid4())}) == request_fingerprint(body)
    assert request_fingerprint(body) != request_fingerprint({**body, "player_input": "run"})


def test_same_request_compares_fingerprints_when_stored() -> None:
    stored = Turn(campaign_id=CAMPAIGN, player_input="look", request_fingerprint="abc")
    assert is_same_request(stored, CAMPAIGN, "abc", "anything")
    assert not is_same_request(stored, CAMPAIGN, "def", "look")
    assert not is_same_request(stored, UUID(int=8), "abc", "look")


def test_same_request_matches_legacy_turns_on_player_input() -> None:
    legacy = Turn(campaign_id=CAMPAIGN, player_input="look")
    assert is_same_request(legacy, CAMPAIGN, "any fingerprint", "  look ")
    assert not is_same_request(legacy, CAMPAIGN, "any fingerprint", "run")


def _service_for(api_campaign_id: str, session: Session, player_input: str) -> TurnApplicationService:
    return TurnApplicationService(
        session,
        UUID(api_campaign_id),
        fingerprint=request_fingerprint({"player_input": player_input}),
        player_input=player_input,
        rule_checks=[],
    )


def test_apply_replays_a_legacy_turn_saved_meanwhile() -> None:
    # A turn saved before fingerprints existed, under the ID being retried.
    api = campaign_api()
    legacy = Turn(campaign_id=UUID(api.id), player_input="look", narration="Saved earlier.")
    with api.app.state.database.session_factory() as session:
        TurnRepository(session).save(legacy)
        retry = Turn(id=legacy.id, campaign_id=UUID(api.id), player_input="look", narration="New.")
        applied = _service_for(api.id, session, "look").apply(retry)
    assert applied.narration == "Saved earlier."


def test_apply_rejects_a_reused_turn_id_for_another_action() -> None:
    api = campaign_api()
    legacy = Turn(campaign_id=UUID(api.id), player_input="look", narration="Saved earlier.")
    with api.app.state.database.session_factory() as session:
        TurnRepository(session).save(legacy)
        retry = Turn(id=legacy.id, campaign_id=UUID(api.id), player_input="run", narration="New.")
        with pytest.raises(TurnGenerationError) as error:
            _service_for(api.id, session, "run").apply(retry)
    assert error.value.code == "turn_id_conflict"


def test_apply_saves_the_turn_with_its_fingerprint() -> None:
    api = campaign_api()
    turn = Turn(campaign_id=UUID(api.id), player_input="look", narration="The gate opens.")
    with api.app.state.database.session_factory() as session:
        _service_for(api.id, session, "look").apply(turn)
        saved = TurnRepository(session).get(turn.id)
    assert saved is not None
    assert saved.request_fingerprint == request_fingerprint({"player_input": "look"})


class _Records(logging.Handler):
    def __init__(self) -> None:
        super().__init__(logging.WARNING)
        self.messages: list[str] = []

    def emit(self, record: logging.LogRecord) -> None:
        self.messages.append(record.getMessage())


def test_applied_update_ids_are_the_ids_of_the_applied_proposals() -> None:
    api = campaign_api()
    # The app's logging setup replaces handlers, so listen on the logger itself.
    records = _Records()
    logging.getLogger("azerpg.turns").addHandler(records)
    trust = TurnProposal(type="npc_state", payload={"emotions": {"trust": 0.5}})
    goal = TurnProposal(type="npc_state", payload={"goals": ["Reach the coast"]})
    unknown = TurnProposal(type="weather", payload={"rain": True})
    turn = Turn(
        campaign_id=UUID(api.id),
        player_input="parley",
        narration="The smugglers listen.",
        proposed_updates=[trust, unknown, goal],
    )
    try:
        with api.app.state.database.session_factory() as session:
            applied = _service_for(api.id, session, "parley").apply(turn)
            saved = TurnRepository(session).get(turn.id)
            campaign = CampaignRepository(session).get(UUID(api.id))
    finally:
        logging.getLogger("azerpg.turns").removeHandler(records)

    assert applied.applied_update_ids == [trust.id, goal.id]
    assert saved is not None
    assert saved.applied_update_ids == [trust.id, goal.id]
    # Each applied ID matches a proposal saved with the turn.
    assert set(saved.applied_update_ids) <= {p.id for p in saved.proposed_updates}
    assert campaign is not None and campaign.primary_npc_state is not None
    assert campaign.primary_npc_state.emotions == {"trust": 0.5}
    assert campaign.primary_npc_state.goals == ["Reach the coast"]
    # The proposal that was not applied is logged, not dropped silently.
    [message] = [m for m in records.messages if "skipped" in m]
    assert "'weather'" in message
    assert str(unknown.id) in message
