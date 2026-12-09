"""Building blocks shared by the JSON, Markdown and PNG character importers."""

from datetime import UTC, datetime
from typing import Any

from app.domain.schemas import (
    CardDiagnostic,
    Character,
    CharacterCard,
    CharacterRole,
    DiagnosticCode,
    DiagnosticSeverity,
    Provenance,
    RepairStatus,
    SourceFormat,
)

# The name given to a card with no usable name. The player must replace it
# before the character can be saved.
UNNAMED_CHARACTER = "Unnamed character"

USER_ROLES = frozenset({"user", "player", "protagonist", "pc"})
NPC_ROLES = frozenset({"npc", "non-player character", "non player character"})


def is_unnamed(name: str) -> bool:
    """Whether `name` is blank or still the importer's placeholder."""
    stripped = name.strip()
    return not stripped or stripped == UNNAMED_CHARACTER


def diagnostic(
    code: DiagnosticCode,
    severity: DiagnosticSeverity,
    message: str,
    field_path: str | None = None,
    *,
    source_section: str | None = None,
    requires_review: bool = True,
) -> CardDiagnostic:
    return CardDiagnostic(
        code=code,
        severity=severity,
        message=message,
        field_path=field_path,
        source_section=source_section,
        requires_review=requires_review,
    )


def missing_name() -> CardDiagnostic:
    return diagnostic(
        DiagnosticCode.MISSING_REQUIRED_FIELD,
        DiagnosticSeverity.ERROR,
        "Missing character name",
        "character.name",
    )


def conflicting_field(field_path: str, source_section: str | None = None) -> CardDiagnostic:
    return diagnostic(
        DiagnosticCode.CONFLICTING_FIELD,
        DiagnosticSeverity.ERROR,
        f"Conflicting values provided for {field_path}",
        field_path,
        source_section=source_section,
    )


def resolve_name(value: str, diagnostics: list[CardDiagnostic]) -> str:
    """The card's name, or the placeholder with a diagnostic when it has none."""
    name = value.strip()
    if name:
        return name
    diagnostics.append(missing_name())
    return UNNAMED_CHARACTER


def resolve_role(value: str, diagnostics: list[CardDiagnostic]) -> CharacterRole:
    """Map a card's role text to a role; anything unrecognised becomes an NPC for review."""
    normalized = value.strip().lower()
    if normalized in USER_ROLES:
        return CharacterRole.USER
    if normalized not in NPC_ROLES:
        diagnostics.append(
            diagnostic(
                DiagnosticCode.AMBIGUOUS_ROLE,
                DiagnosticSeverity.WARNING,
                "Role is missing or ambiguous; defaulted to npc",
                "character.role",
            )
        )
    return CharacterRole.NPC


def build_card(
    source_format: SourceFormat,
    raw_content: str,
    *,
    source_name: str | None,
    diagnostics: list[CardDiagnostic],
    **character_fields: Any,
) -> CharacterCard:
    """A card whose provenance asks for review whenever there are diagnostics."""
    character = Character(
        **character_fields,
        provenance=Provenance(
            source_format=source_format,
            source_name=source_name,
            imported_at=datetime.now(UTC),
            repair_status=RepairStatus.NEEDS_REVIEW if diagnostics else RepairStatus.ORIGINAL,
        ),
    )
    return CharacterCard(
        character=character,
        raw_content=raw_content,
        diagnostics=diagnostics,
        source_format=source_format,
    )


def invalid_card(
    source_format: SourceFormat,
    raw_content: str,
    *,
    source_name: str | None,
    message: str,
    code: DiagnosticCode,
) -> CharacterCard:
    """A placeholder card for input that could not be read at all."""
    return build_card(
        source_format,
        raw_content,
        source_name=source_name,
        diagnostics=[diagnostic(code, DiagnosticSeverity.ERROR, message)],
        name=UNNAMED_CHARACTER,
        role=CharacterRole.NPC,
    )
