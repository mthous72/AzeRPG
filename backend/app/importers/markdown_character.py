import re
from datetime import UTC, datetime
from typing import Any

from app.domain.schemas import (
    AbilityScores,
    CardDiagnostic,
    Character,
    CharacterCard,
    CharacterRole,
    DiagnosticCode,
    DiagnosticSeverity,
    MechanicalState,
    Provenance,
    RepairStatus,
    SourceFormat,
)

# Untrusted input: avoid regexes with overlapping quantifiers, which backtrack
# quadratically on long lines. Match only the heading marker; trim with str.strip.
_HEADING = re.compile(r"#{1,6}\s")


class MarkdownCharacterParser:
    """Parse common character-card Markdown without discarding source content."""

    def parse(self, markdown: str, *, source_name: str | None = None) -> CharacterCard:
        sections = self._sections(markdown)
        diagnostics: list[CardDiagnostic] = []
        values: dict[str, str] = {}
        lists: dict[str, list[str]] = {}
        unknown: dict[str, str] = {}

        for heading, body in sections:
            key = self._normalize(heading)
            if key in {"name", "character name", "full name"}:
                self._assign_value(values, "name", self._first_line(body), heading, diagnostics)
            elif key in {"role", "type"}:
                self._assign_value(values, "role", self._first_line(body).lower(), heading, diagnostics)
            elif key in {"description", "appearance", "backstory"}:
                self._assign_value(values, "description", body.strip(), heading, diagnostics)
            elif key in {"personality", "traits", "goals", "aliases", "inventory", "languages"}:
                lists[key] = self._items(body)
            elif key in {"stats", "abilities", "ability scores", "mechanics"}:
                for field, value in self._stat_fields(body).items():
                    self._assign_value(values, field, value, heading, diagnostics)
            else:
                unknown[heading.strip()] = body.strip()
                diagnostics.append(CardDiagnostic(
                    code=DiagnosticCode.UNSUPPORTED_FIELD,
                    severity=DiagnosticSeverity.WARNING,
                    message=f"Unsupported section: {heading.strip()}",
                    source_section=heading.strip(),
                    requires_review=False,
                ))

        name = values.get("name", "").strip()
        if not name:
            diagnostics.append(CardDiagnostic(
                code=DiagnosticCode.MISSING_REQUIRED_FIELD,
                severity=DiagnosticSeverity.ERROR,
                message="Missing character name",
                field_path="character.name",
                requires_review=True,
            ))
            name = "Unnamed character"

        role_value = values.get("role", "")
        if role_value in {"user", "player", "protagonist"}:
            role = CharacterRole.USER
        elif role_value in {"npc", "non-player character", "non player character"}:
            role = CharacterRole.NPC
        else:
            role = CharacterRole.NPC
            diagnostics.append(CardDiagnostic(
                code=DiagnosticCode.AMBIGUOUS_ROLE,
                severity=DiagnosticSeverity.WARNING,
                message="Role is missing or ambiguous; defaulted to npc",
                field_path="character.role",
                requires_review=True,
            ))
            diagnostics.append(CardDiagnostic(
                code=DiagnosticCode.INFERRED_VALUE,
                severity=DiagnosticSeverity.INFO,
                message="Inferred role as npc",
                field_path="character.role",
                requires_review=True,
            ))

        mechanical = self._mechanical(values, diagnostics)
        character = Character(
            name=name,
            role=role,
            description=values.get("description", ""),
            aliases=lists.get("aliases", []),
            goals=lists.get("goals", []),
            personality=lists.get("personality", []),
            mechanical=mechanical,
            provenance=Provenance(
                source_format=SourceFormat.MARKDOWN,
                source_name=source_name,
                imported_at=datetime.now(UTC),
                repair_status=(
                    RepairStatus.NEEDS_REVIEW if diagnostics else RepairStatus.ORIGINAL
                ),
            ),
            extensions={"markdown_sections": unknown} if unknown else {},
        )
        return CharacterCard(
            character=character,
            raw_content=markdown,
            diagnostics=diagnostics,
            source_format=SourceFormat.MARKDOWN,
        )

    def _assign_value(
        self,
        values: dict[str, str],
        field: str,
        value: str,
        heading: str,
        diagnostics: list[CardDiagnostic],
    ) -> None:
        if field in values and values[field] != value:
            diagnostics.append(
                CardDiagnostic(
                    code=DiagnosticCode.CONFLICTING_FIELD,
                    severity=DiagnosticSeverity.ERROR,
                    message=f"Conflicting values provided for character.{field}",
                    field_path=f"character.{field}",
                    source_section=heading.strip(),
                    requires_review=True,
                )
            )
            return
        values[field] = value

    def _sections(self, markdown: str) -> list[tuple[str, str]]:
        sections: list[tuple[str, str]] = []
        heading: str | None = None
        body: list[str] = []
        for line in markdown.splitlines():
            title = self._heading(line)
            if title is not None:
                if heading is not None:
                    sections.append((heading, "\n".join(body).strip()))
                heading = title
                body = []
            elif heading is not None:
                body.append(line)
        if heading is not None:
            sections.append((heading, "\n".join(body).strip()))
        return sections

    def _heading(self, line: str) -> str | None:
        match = _HEADING.match(line)
        if match is None:
            return None
        title = line[match.end():].strip()
        return title or None

    def _field(self, line: str) -> tuple[str, str] | None:
        text = line.strip()
        if text[:1] in ("-", "*"):
            text = text[1:].lstrip()
        key, separator, value = text.partition(":")
        if not separator or not key:
            return None
        return key, value.strip()

    def _normalize(self, value: str) -> str:
        return re.sub(r"[^a-z0-9 ]", "", value.lower()).strip()

    def _first_line(self, value: str) -> str:
        return next((line.strip() for line in value.splitlines() if line.strip()), "")

    def _items(self, value: str) -> list[str]:
        items: list[str] = []
        for line in value.splitlines():
            line = re.sub(r"^\s*(?:[-*+]\s+|\d+[.)]\s+)", "", line).strip()
            if line:
                items.append(line)
        return items

    def _stat_fields(self, value: str) -> dict[str, str]:
        fields: dict[str, str] = {}
        for line in value.splitlines():
            field = self._field(line)
            if field is not None:
                fields[self._normalize(field[0])] = field[1]
        return fields

    def _mechanical(self, values: dict[str, str], diagnostics: list[CardDiagnostic]) -> MechanicalState | None:
        aliases = {
            "hp": "hit_points_current",
            "hit points": "hit_points_current",
            "max hp": "hit_points_maximum",
            "maximum hit points": "hit_points_maximum",
            "ac": "armor_class",
            "armor class": "armor_class",
            "level": "level",
            "speed": "speed",
        }
        parsed: dict[str, Any] = {}
        for source, target in aliases.items():
            if source in values:
                match = re.search(r"-?\d+", values[source])
                if match is None:
                    diagnostics.append(CardDiagnostic(code=DiagnosticCode.INVALID_NUMERIC_VALUE, severity=DiagnosticSeverity.ERROR, message=f"Invalid numeric stat: {source}", field_path=f"character.mechanical.{target}", requires_review=True))
                else:
                    parsed[target] = int(match.group())
        abilities = {}
        for name in ("strength", "dexterity", "constitution", "intelligence", "wisdom", "charisma"):
            if name in values:
                match = re.search(r"\d+", values[name])
                if match is None:
                    diagnostics.append(CardDiagnostic(code=DiagnosticCode.INVALID_NUMERIC_VALUE, severity=DiagnosticSeverity.ERROR, message=f"Invalid ability score: {name}", field_path=f"character.mechanical.ability_scores.{name}", requires_review=True))
                else:
                    abilities[name] = int(match.group())
        if abilities:
            if len(abilities) < 6:
                diagnostics.append(CardDiagnostic(code=DiagnosticCode.INCOMPLETE_ABILITY_SCORES, severity=DiagnosticSeverity.WARNING, message="Incomplete ability scores", field_path="character.mechanical.ability_scores", requires_review=True))
            else:
                try:
                    parsed["ability_scores"] = AbilityScores(**abilities)
                except ValueError:
                    diagnostics.append(CardDiagnostic(code=DiagnosticCode.OUT_OF_RANGE_ABILITY_SCORE, severity=DiagnosticSeverity.ERROR, message="Ability scores are outside the supported range", field_path="character.mechanical.ability_scores", requires_review=True))
        return MechanicalState(**parsed) if parsed else None
