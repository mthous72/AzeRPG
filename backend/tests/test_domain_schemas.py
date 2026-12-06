from uuid import uuid4

import pytest
from pydantic import ValidationError

from app.domain.schemas import (
    AbilityScores,
    Beat,
    BeatStatus,
    Campaign,
    Character,
    CharacterRole,
    MechanicalState,
    Snapshot,
)


def test_character_has_versioned_schema_and_role() -> None:
    character = Character(name="Ari", role=CharacterRole.USER)

    assert character.schema_version == 1
    assert character.role is CharacterRole.USER


def test_mechanical_state_rejects_excess_current_hit_points() -> None:
    with pytest.raises(ValidationError):
        MechanicalState(hit_points_current=11, hit_points_maximum=10)


def test_beat_defaults_to_planned() -> None:
    beat = Beat(title="The arrival", objective="Reach the city gates")

    assert beat.status is BeatStatus.PLANNED


def test_campaign_requires_user_and_primary_npc() -> None:
    campaign = Campaign(
        title="Ash Coast",
        user_character_id=uuid4(),
        primary_npc_id=uuid4(),
    )

    assert campaign.act_ids == []


def test_extra_domain_fields_are_rejected() -> None:
    with pytest.raises(ValidationError):
        AbilityScores(
            strength=10,
            dexterity=10,
            constitution=10,
            intelligence=10,
            wisdom=10,
            charisma=10,
            unknown=1,
        )


def test_snapshot_requires_non_negative_sequence() -> None:
    with pytest.raises(ValidationError):
        Snapshot(campaign_id=uuid4(), sequence=-1, state={})
