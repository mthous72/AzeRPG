from uuid import uuid4

import pytest
from pydantic import ValidationError

from app.domain.schemas import (
    AbilityScores,
    Beat,
    BeatStatus,
    Campaign,
    CampaignBoundaryProfile,
    CardDiagnostic,
    Character,
    CharacterCard,
    CharacterRole,
    CharacterSourceDocument,
    MechanicalState,
    Provenance,
    RepairStatus,
    Snapshot,
    SourceFormat,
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
        Snapshot(campaign_id=uuid4(), sequence=-1, state={}, integrity_sha256="0" * 64)


def test_character_supports_import_provenance_and_optional_dnd_mechanics() -> None:
    character = Character(
        name="Mara",
        role=CharacterRole.NPC,
        aliases=["The Lantern"],
        provenance=Provenance(
            source_format=SourceFormat.MARKDOWN,
            source_name="mara.md",
            repair_status=RepairStatus.INFERRED,
            confidence=0.8,
        ),
        mechanical=MechanicalState(
            ability_scores=AbilityScores(
                strength=10,
                dexterity=14,
                constitution=12,
                intelligence=13,
                wisdom=11,
                charisma=16,
            ),
            level=3,
            proficiency_bonus=2,
            speed=30,
            skills={"persuasion": 5},
        ),
    )

    assert character.provenance.source_format is SourceFormat.MARKDOWN
    assert character.mechanical is not None
    assert character.mechanical.level == 3
    assert character.aliases == ["The Lantern"]


def test_source_document_and_boundaries_are_versioned() -> None:
    source = CharacterSourceDocument(
        format=SourceFormat.JSON,
        content='{"name":"Ari"}',
        content_sha256="a" * 64,
    )
    boundaries = CampaignBoundaryProfile(excluded_topics=["gore"], rating="teen")

    assert source.schema_version == 1
    assert boundaries.schema_version == 1


def test_character_card_preserves_raw_source_and_diagnostics() -> None:
    card = CharacterCard(
        character=Character(name="Ari", role=CharacterRole.USER),
        raw_content="# Ari",
        diagnostics=[CardDiagnostic(code="missing_required_field", severity="warning", message="Missing class")],
        source_format=SourceFormat.JSON,
    )

    assert card.raw_content == "# Ari"
    assert card.diagnostic_messages == ["Missing class"]


def test_mechanical_state_rejects_invalid_level_and_confidence() -> None:
    with pytest.raises(ValidationError):
        MechanicalState(level=21)

    with pytest.raises(ValidationError):
        Character(
            name="Ari",
            role=CharacterRole.USER,
            provenance=Provenance(confidence=1.1),
        )
