from app.domain.schemas import CharacterRole, DiagnosticCode, SourceFormat
from app.importers.json_character import JSONCharacterParser


def test_json_parser_normalizes_aliases_and_preserves_unknown_fields() -> None:
    card = JSONCharacterParser().parse(
        '{"character_name":"Mara","type":"npc","bio":"A guarded guide.",'
        '"traits":["careful"],"stats":{"ac":14,"ability_scores":{'
        '"strength":10,"dexterity":14,"constitution":12,"intelligence":13,'
        '"wisdom":11,"charisma":16}},"custom_lore":{"origin":"coast"}}',
        source_name="mara.json",
    )

    assert card.character.name == "Mara"
    assert card.character.role is CharacterRole.NPC
    assert card.character.mechanical is not None
    assert card.character.mechanical.armor_class == 14
    assert card.character.extensions["custom_lore"] == {"origin": "coast"}
    assert card.character.provenance.source_format is SourceFormat.JSON
    assert card.raw_content.startswith("{")
    assert card.diagnostics == []


def test_json_parser_separates_invalid_json_from_schema_diagnostics() -> None:
    invalid = JSONCharacterParser().parse("{not json")
    missing = JSONCharacterParser().parse('{"description":"No name"}')

    assert invalid.diagnostics[0].code is DiagnosticCode.INVALID_JSON
    assert invalid.diagnostics[0].severity.value == "error"
    assert missing.diagnostics[0].code is DiagnosticCode.MISSING_REQUIRED_FIELD
    assert missing.character.name == "Unnamed character"


def test_json_parser_reports_invalid_mechanics_without_silent_mutation() -> None:
    card = JSONCharacterParser().parse(
        '{"name":"Ari","role":"user","mechanical":{"ability_scores":'
        '{"strength":40}}}'
    )

    assert card.character.mechanical is not None
    assert card.character.mechanical.ability_scores is None
    assert any(
        diagnostic.code is DiagnosticCode.INCOMPLETE_ABILITY_SCORES
        for diagnostic in card.diagnostics
    )


def test_json_parser_reports_conflicting_aliases() -> None:
    card = JSONCharacterParser().parse(
        '{"name":"Ari","character_name":"Aria","role":"user"}'
    )

    assert any(
        diagnostic.code is DiagnosticCode.CONFLICTING_FIELD
        and diagnostic.field_path == "character.name"
        for diagnostic in card.diagnostics
    )
