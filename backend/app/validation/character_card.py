from app.domain.schemas import (
    CardDiagnostic,
    CharacterCard,
    CharacterRole,
    DiagnosticCode,
    DiagnosticSeverity,
)


class CharacterCardValidator:
    """Reusable non-mutating validation for imported or generated character cards."""

    def validate(self, card: CharacterCard) -> list[CardDiagnostic]:
        diagnostics = list(card.diagnostics)
        if not card.character.description.strip():
            diagnostics.append(CardDiagnostic(
                code=DiagnosticCode.MISSING_REQUIRED_FIELD,
                severity=DiagnosticSeverity.WARNING,
                message="Character description is missing",
                field_path="character.description",
                requires_review=True,
            ))
        if card.character.role is CharacterRole.NPC and not card.character.goals:
            diagnostics.append(CardDiagnostic(
                code=DiagnosticCode.MISSING_REQUIRED_FIELD,
                severity=DiagnosticSeverity.INFO,
                message="NPC has no stated goals",
                field_path="character.goals",
                requires_review=False,
            ))
        return diagnostics
