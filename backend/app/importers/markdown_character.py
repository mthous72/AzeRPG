import re
from dataclasses import dataclass, field
from typing import Any

from pydantic import ValidationError

from app.domain.schemas import (
    AbilityScores,
    CardDiagnostic,
    CharacterCard,
    DiagnosticCode,
    DiagnosticSeverity,
    MechanicalState,
    SourceFormat,
)

from .common import build_card, conflicting_field, diagnostic, resolve_name, resolve_role

# Untrusted input: avoid regexes with overlapping quantifiers, which backtrack
# quadratically on long lines. Match only the heading marker; trim with str.strip.
_HEADING = re.compile(r"#{1,6}\s")


@dataclass
class _Sections:
    """What the card's sections said, sorted by kind."""

    values: dict[str, str] = field(default_factory=dict)
    lists: dict[str, list[str]] = field(default_factory=dict)
    unknown: dict[str, str] = field(default_factory=dict)
    diagnostics: list[CardDiagnostic] = field(default_factory=list)


class MarkdownCharacterParser:
    """Parse common character-card Markdown without discarding source content."""

    def parse(self, markdown: str, *, source_name: str | None = None) -> CharacterCard:
        found = self._read_sections(markdown)
        diagnostics = found.diagnostics
        name = resolve_name(found.values.get("name", ""), diagnostics)
        role = resolve_role(found.values.get("role", ""), diagnostics)
        mechanical = self._mechanical(found.values, diagnostics)
        return build_card(
            SourceFormat.MARKDOWN,
            markdown,
            source_name=source_name,
            diagnostics=diagnostics,
            name=name,
            role=role,
            description=found.values.get("description", ""),
            aliases=found.lists.get("aliases", []),
            goals=found.lists.get("goals", []),
            personality=found.lists.get("personality", []),
            mechanical=mechanical,
            extensions={"markdown_sections": found.unknown} if found.unknown else {},
        )

    def _read_sections(self, markdown: str) -> _Sections:
        found = _Sections()
        for heading, body in self._sections(markdown):
            key = self._normalize(heading)
            if key in {"name", "character name", "full name"}:
                self._assign_value(found, "name", self._first_line(body), heading)
            elif key in {"role", "type"}:
                self._assign_value(found, "role", self._first_line(body).lower(), heading)
            elif key in {"description", "appearance", "backstory"}:
                self._assign_value(found, "description", body.strip(), heading)
            elif key in {"personality", "traits", "goals", "aliases", "inventory", "languages"}:
                found.lists[key] = self._items(body)
            elif key in {"stats", "abilities", "ability scores", "mechanics"}:
                for stat, value in self._stat_fields(body).items():
                    self._assign_value(found, stat, value, heading)
            else:
                found.unknown[heading.strip()] = body.strip()
                found.diagnostics.append(
                    diagnostic(
                        DiagnosticCode.UNSUPPORTED_FIELD,
                        DiagnosticSeverity.WARNING,
                        f"Unsupported section: {heading.strip()}",
                        source_section=heading.strip(),
                        requires_review=False,
                    )
                )
        return found

    def _assign_value(self, found: _Sections, key: str, value: str, heading: str) -> None:
        if key in found.values and found.values[key] != value:
            found.diagnostics.append(conflicting_field(f"character.{key}", heading.strip()))
            return
        found.values[key] = value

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
                    diagnostics.append(diagnostic(DiagnosticCode.INVALID_NUMERIC_VALUE, DiagnosticSeverity.ERROR, f"Invalid numeric stat: {source}", f"character.mechanical.{target}"))
                else:
                    parsed[target] = int(match.group())
        abilities = {}
        for name in ("strength", "dexterity", "constitution", "intelligence", "wisdom", "charisma"):
            if name in values:
                match = re.search(r"\d+", values[name])
                if match is None:
                    diagnostics.append(diagnostic(DiagnosticCode.INVALID_NUMERIC_VALUE, DiagnosticSeverity.ERROR, f"Invalid ability score: {name}", f"character.mechanical.ability_scores.{name}"))
                else:
                    abilities[name] = int(match.group())
        if abilities:
            if len(abilities) < 6:
                diagnostics.append(diagnostic(DiagnosticCode.INCOMPLETE_ABILITY_SCORES, DiagnosticSeverity.WARNING, "Incomplete ability scores", "character.mechanical.ability_scores"))
            else:
                try:
                    parsed["ability_scores"] = AbilityScores(**abilities)
                except ValueError:
                    diagnostics.append(diagnostic(DiagnosticCode.OUT_OF_RANGE_ABILITY_SCORE, DiagnosticSeverity.ERROR, "Ability scores are outside the supported range", "character.mechanical.ability_scores"))
        if not parsed:
            return None
        try:
            return MechanicalState(**parsed)
        except ValidationError:
            # A stat outside its range (level 25, current HP above maximum)
            # is reported, as the JSON importer reports it, not raised.
            diagnostics.append(
                diagnostic(
                    DiagnosticCode.INVALID_NUMERIC_VALUE,
                    DiagnosticSeverity.ERROR,
                    "Mechanical stats failed validation",
                    "character.mechanical",
                )
            )
            return None
