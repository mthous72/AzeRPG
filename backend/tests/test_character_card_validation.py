from app.domain.schemas import Character, CharacterCard, CharacterRole, DiagnosticCode
from app.validation.character_card import CharacterCardValidator


def test_validator_adds_reusable_diagnostics_without_mutating_card() -> None:
    card = CharacterCard(
        character=Character(name="Mara", role=CharacterRole.NPC),
    )

    diagnostics = CharacterCardValidator().validate(card)

    assert card.diagnostics == []
    assert any(
        diagnostic.code is DiagnosticCode.MISSING_REQUIRED_FIELD
        and diagnostic.field_path == "character.description"
        for diagnostic in diagnostics
    )
