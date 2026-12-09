from app.domain.schemas import CharacterCard, CharacterRole, RepairStatus, SourceFormat
from app.importers.markdown_character import MarkdownCharacterParser


def messages(card: CharacterCard) -> list[str]:
    return [item.message for item in card.diagnostics]


def test_parses_common_markdown_sections_and_stats() -> None:
    card = MarkdownCharacterParser().parse(
        """# Name
Ari

## Role
User

## Personality
- Curious
- Resolute

## Goals
- Find the lost harbor

## Description
A reluctant navigator.

## Stats
- Strength: 10
- Dexterity: 14
- HP: 12
- AC: 15

## Notes
Keep this private.
""",
        source_name="ari.md",
    )

    assert card.character.name == "Ari"
    assert card.character.role is CharacterRole.USER
    assert card.character.personality == ["Curious", "Resolute"]
    assert card.character.mechanical is not None
    assert card.character.mechanical.armor_class == 15
    assert card.character.mechanical.ability_scores is None
    assert "Incomplete ability scores" in messages(card)
    assert card.character.provenance.source_format is SourceFormat.MARKDOWN
    assert card.character.provenance.source_name == "ari.md"
    assert card.character.extensions["markdown_sections"]["Notes"] == "Keep this private."


def test_preserves_freeform_content_and_reports_missing_fields() -> None:
    card = MarkdownCharacterParser().parse(
        """# Description
A mysterious figure.

## Unknown Section
Unrecognized material.
"""
    )

    assert card.character.name == "Unnamed character"
    assert card.character.role is CharacterRole.NPC
    assert card.character.description == "A mysterious figure."
    assert card.character.provenance.repair_status is RepairStatus.NEEDS_REVIEW
    assert "Missing character name" in messages(card)
    assert "Role is missing or ambiguous; defaulted to npc" in messages(card)
    assert card.raw_content.startswith("# Description")


def test_reports_malformed_numeric_fields() -> None:
    card = MarkdownCharacterParser().parse(
        """# Name
Mara

## Role
NPC

## Stats
HP: many
Strength: extraordinary
"""
    )

    assert card.character.mechanical is None
    assert "Invalid numeric stat: hp" in messages(card)
    assert "Invalid ability score: strength" in messages(card)


def test_structured_diagnostics_include_severity_and_field_location() -> None:
    card = MarkdownCharacterParser().parse("# Description\nA figure.\n## Unknown\nExtra")
    missing = next(
        diagnostic
        for diagnostic in card.diagnostics
        if diagnostic.message == "Missing character name"
    )
    unsupported = next(
        diagnostic
        for diagnostic in card.diagnostics
        if diagnostic.code.value == "unsupported_field"
    )

    assert missing.severity.value == "error"
    assert missing.field_path == "character.name"
    assert missing.requires_review is True
    assert unsupported.severity.value == "warning"
    assert unsupported.source_section == "Unknown"


def test_markdown_parser_reports_conflicting_duplicate_sections() -> None:
    card = MarkdownCharacterParser().parse(
        """# Name
Ari

## Name
Aria
"""
    )

    assert card.character.name == "Ari"
    assert any(
        diagnostic.code.value == "conflicting_field"
        and diagnostic.field_path == "character.name"
        for diagnostic in card.diagnostics
    )
