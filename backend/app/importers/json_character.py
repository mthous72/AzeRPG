import json
import math
from datetime import UTC, datetime
from typing import Any

from pydantic import ValidationError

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

MAX_NESTING_DEPTH = 64


class _NonFiniteNumberError(ValueError):
    pass


def _finite_float(text: str) -> float:
    value = float(text)
    if not math.isfinite(value):
        raise _NonFiniteNumberError(text)
    return value


def _reject_constant(text: str) -> float:
    raise _NonFiniteNumberError(text)


def _depth_exceeds(value: Any, limit: int) -> bool:
    """Iteratively check nesting so deep input cannot exhaust the call stack."""
    stack: list[tuple[Any, int]] = [(value, 1)]
    while stack:
        item, depth = stack.pop()
        if isinstance(item, dict):
            children: Any = item.values()
        elif isinstance(item, list):
            children = item
        else:
            continue
        if depth > limit:
            return True
        stack.extend((child, depth + 1) for child in children)
    return False


class JSONCharacterParser:
    """Normalize common JSON character-card shapes without losing source data."""

    def parse(self, content: str, *, source_name: str | None = None) -> CharacterCard:
        try:
            payload = json.loads(
                content, parse_float=_finite_float, parse_constant=_reject_constant
            )
        except json.JSONDecodeError as error:
            return self._invalid_card(
                content,
                source_name,
                "Invalid JSON character card: " + error.msg,
                DiagnosticCode.INVALID_JSON,
            )
        except ValueError:
            # Non-finite floats, NaN/Infinity, or integers longer than Python's
            # digit limit. JSONDecodeError is a ValueError too, but is caught above.
            return self._invalid_card(
                content,
                source_name,
                "JSON character card contains a number that is out of range",
                DiagnosticCode.INVALID_NUMERIC_VALUE,
            )
        except RecursionError:
            return self._nesting_error(content, source_name)
        if _depth_exceeds(payload, MAX_NESTING_DEPTH):
            return self._nesting_error(content, source_name)
        if not isinstance(payload, dict):
            return self._invalid_card(
                content,
                source_name,
                "JSON character card must contain an object",
                DiagnosticCode.UNSUPPORTED_FIELD,
            )

        source: dict[str, Any] = payload
        if isinstance(payload.get("data"), dict):
            source = payload["data"]
        diagnostics: list[CardDiagnostic] = []
        self._report_conflicts(
            source,
            ("name", "character_name", "char_name"),
            "character.name",
            diagnostics,
        )
        self._report_conflicts(
            source,
            ("role", "type", "character_type"),
            "character.role",
            diagnostics,
        )
        name = self._string(source, "name", "character_name", "char_name")
        if not name:
            diagnostics.append(self._missing("character.name"))
            name = "Unnamed character"
        role_value = self._string(source, "role", "type", "character_type").lower()
        if role_value in {"user", "player", "protagonist", "pc"}:
            role = CharacterRole.USER
        elif role_value in {"npc", "non-player character", "non player character"}:
            role = CharacterRole.NPC
        else:
            role = CharacterRole.NPC
            diagnostics.append(
                CardDiagnostic(
                    code=DiagnosticCode.AMBIGUOUS_ROLE,
                    severity=DiagnosticSeverity.WARNING,
                    message="Role is missing or ambiguous; defaulted to npc",
                    field_path="character.role",
                    requires_review=True,
                )
            )

        description = self._string(source, "description", "bio", "backstory")
        aliases = self._strings(source.get("aliases", source.get("nicknames", [])))
        goals = self._strings(source.get("goals", source.get("motivations", [])))
        personality = self._strings(
            source.get("personality", source.get("traits", []))
        )
        mechanical = self._mechanical(source, diagnostics)
        known = {
            "name", "character_name", "char_name", "role", "type", "character_type",
            "description", "bio", "backstory", "aliases", "nicknames", "goals",
            "motivations", "personality", "traits", "mechanical", "stats", "system",
            "data",
        }
        # Unmapped card fields (first_mes, scenario, extensions, ...) live in
        # `data` for V2/V3 cards; keep them, plus wrapper fields like `spec`.
        extensions = {key: value for key, value in source.items() if key not in known}
        if source is not payload:
            for key, value in payload.items():
                if key not in known:
                    extensions.setdefault(key, value)
        character = Character(
            name=name,
            role=role,
            description=description,
            aliases=aliases,
            goals=goals,
            personality=personality,
            mechanical=mechanical,
            provenance=Provenance(
                source_format=SourceFormat.JSON,
                source_name=source_name,
                imported_at=datetime.now(UTC),
                repair_status=(
                    RepairStatus.NEEDS_REVIEW if diagnostics else RepairStatus.ORIGINAL
                ),
            ),
            extensions=extensions,
        )
        return CharacterCard(
            character=character,
            raw_content=content,
            diagnostics=diagnostics,
            source_format=SourceFormat.JSON,
        )

    def _nesting_error(self, content: str, source_name: str | None) -> CharacterCard:
        return self._invalid_card(
            content,
            source_name,
            f"JSON character card is nested more than {MAX_NESTING_DEPTH} levels deep",
            DiagnosticCode.UNSUPPORTED_FIELD,
        )

    def _invalid_card(
        self,
        content: str,
        source_name: str | None,
        message: str,
        code: DiagnosticCode,
    ) -> CharacterCard:
        character = Character(
            name="Unnamed character",
            role=CharacterRole.NPC,
            provenance=Provenance(
                source_format=SourceFormat.JSON,
                source_name=source_name,
                imported_at=datetime.now(UTC),
                repair_status=RepairStatus.NEEDS_REVIEW,
            ),
        )
        return CharacterCard(
            character=character,
            raw_content=content,
            diagnostics=[
                CardDiagnostic(
                    code=code,
                    severity=DiagnosticSeverity.ERROR,
                    message=message,
                    requires_review=True,
                )
            ],
            source_format=SourceFormat.JSON,
        )

    def _mechanical(
        self, source: dict[str, Any], diagnostics: list[CardDiagnostic]
    ) -> MechanicalState | None:
        raw = source.get("mechanical", source.get("stats", source.get("system")))
        if raw is None:
            return None
        if not isinstance(raw, dict):
            diagnostics.append(
                CardDiagnostic(
                    code=DiagnosticCode.UNSUPPORTED_FIELD,
                    severity=DiagnosticSeverity.ERROR,
                    message="Mechanical stats must be an object",
                    field_path="character.mechanical",
                    requires_review=True,
                )
            )
            return None
        values: dict[str, Any] = {}
        for target, aliases in {
            "level": ("level",),
            "armor_class": ("armor_class", "armorClass", "ac"),
            "hit_points_current": ("hit_points_current", "current_hp", "hp"),
            "hit_points_maximum": ("hit_points_maximum", "max_hp", "hp_max"),
            "speed": ("speed",),
        }.items():
            value = next((raw[key] for key in aliases if key in raw), None)
            if value is not None:
                try:
                    values[target] = int(value)
                except (TypeError, ValueError, OverflowError):
                    diagnostics.append(
                        CardDiagnostic(
                            code=DiagnosticCode.INVALID_NUMERIC_VALUE,
                            severity=DiagnosticSeverity.ERROR,
                            message=f"Invalid numeric stat: {target}",
                            field_path=f"character.mechanical.{target}",
                            requires_review=True,
                        )
                    )
        abilities = raw.get("ability_scores", raw.get("abilities"))
        if isinstance(abilities, dict):
            try:
                values["ability_scores"] = AbilityScores(**{
                    key: int(abilities[key])
                    for key in AbilityScores.model_fields
                    if key in abilities
                })
            except (KeyError, TypeError, ValueError, OverflowError, ValidationError):
                diagnostics.append(
                    CardDiagnostic(
                        code=DiagnosticCode.INCOMPLETE_ABILITY_SCORES,
                        severity=DiagnosticSeverity.WARNING,
                        message="Ability scores are incomplete or invalid",
                        field_path="character.mechanical.ability_scores",
                        requires_review=True,
                    )
                )
        try:
            return MechanicalState(**values)
        except (TypeError, ValueError, ValidationError):
            diagnostics.append(
                CardDiagnostic(
                    code=DiagnosticCode.INVALID_NUMERIC_VALUE,
                    severity=DiagnosticSeverity.ERROR,
                    message="Mechanical stats failed validation",
                    field_path="character.mechanical",
                    requires_review=True,
                )
            )
            return None

    def _string(self, source: dict[str, Any], *keys: str) -> str:
        for key in keys:
            value = source.get(key)
            if isinstance(value, str) and value.strip():
                return value.strip()
        return ""

    def _report_conflicts(
        self,
        source: dict[str, Any],
        keys: tuple[str, ...],
        field_path: str,
        diagnostics: list[CardDiagnostic],
    ) -> None:
        values = [
            source[key].strip()
            for key in keys
            if isinstance(source.get(key), str) and source[key].strip()
        ]
        if len(set(values)) > 1:
            diagnostics.append(
                CardDiagnostic(
                    code=DiagnosticCode.CONFLICTING_FIELD,
                    severity=DiagnosticSeverity.ERROR,
                    message=f"Conflicting values provided for {field_path}",
                    field_path=field_path,
                    requires_review=True,
                )
            )

    def _strings(self, value: Any) -> list[str]:
        if isinstance(value, str):
            return [value.strip()] if value.strip() else []
        if isinstance(value, list):
            return [item.strip() for item in value if isinstance(item, str) and item.strip()]
        return []

    def _missing(self, field_path: str) -> CardDiagnostic:
        return CardDiagnostic(
            code=DiagnosticCode.MISSING_REQUIRED_FIELD,
            severity=DiagnosticSeverity.ERROR,
            message="Missing character name",
            field_path=field_path,
            requires_review=True,
        )
