import json
import math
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

from .common import (
    build_card,
    conflicting_field,
    diagnostic,
    invalid_card,
    resolve_name,
    resolve_role,
)

MAX_NESTING_DEPTH = 64

# Keys the parser maps onto Character fields; every other key is kept as an extension.
_KNOWN_KEYS = frozenset({
    "name", "character_name", "char_name", "role", "type", "character_type",
    "description", "bio", "backstory", "aliases", "nicknames", "goals",
    "motivations", "personality", "traits", "mechanical", "stats", "system",
    "data",
})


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
        payload = self._load(content)
        if isinstance(payload, tuple):
            message, code = payload
            return invalid_card(
                SourceFormat.JSON, content, source_name=source_name, message=message, code=code
            )
        source: dict[str, Any] = payload
        if isinstance(payload.get("data"), dict):
            source = payload["data"]
        diagnostics: list[CardDiagnostic] = []
        self._report_conflicts(
            source, ("name", "character_name", "char_name"), "character.name", diagnostics
        )
        self._report_conflicts(
            source, ("role", "type", "character_type"), "character.role", diagnostics
        )
        name = resolve_name(
            self._string(source, "name", "character_name", "char_name"), diagnostics
        )
        role = resolve_role(self._string(source, "role", "type", "character_type"), diagnostics)
        return build_card(
            SourceFormat.JSON,
            content,
            source_name=source_name,
            diagnostics=diagnostics,
            name=name,
            role=role,
            description=self._string(source, "description", "bio", "backstory"),
            aliases=self._strings(source.get("aliases", source.get("nicknames", []))),
            goals=self._strings(source.get("goals", source.get("motivations", []))),
            personality=self._strings(source.get("personality", source.get("traits", []))),
            mechanical=self._mechanical(source, diagnostics),
            extensions=self._extensions(payload, source),
        )

    @staticmethod
    def _load(content: str) -> dict[str, Any] | tuple[str, DiagnosticCode]:
        """The card's top-level object, or why it cannot be read."""
        too_deep = (
            f"JSON character card is nested more than {MAX_NESTING_DEPTH} levels deep",
            DiagnosticCode.UNSUPPORTED_FIELD,
        )
        try:
            payload = json.loads(
                content, parse_float=_finite_float, parse_constant=_reject_constant
            )
        except json.JSONDecodeError as error:
            return "Invalid JSON character card: " + error.msg, DiagnosticCode.INVALID_JSON
        except ValueError:
            # Non-finite floats, NaN/Infinity, or integers longer than Python's
            # digit limit. JSONDecodeError is a ValueError too, but is caught above.
            return (
                "JSON character card contains a number that is out of range",
                DiagnosticCode.INVALID_NUMERIC_VALUE,
            )
        except RecursionError:
            return too_deep
        if _depth_exceeds(payload, MAX_NESTING_DEPTH):
            return too_deep
        if not isinstance(payload, dict):
            return "JSON character card must contain an object", DiagnosticCode.UNSUPPORTED_FIELD
        return payload

    @staticmethod
    def _extensions(payload: dict[str, Any], source: dict[str, Any]) -> dict[str, Any]:
        # Unmapped card fields (first_mes, scenario, extensions, ...) live in
        # `data` for V2/V3 cards; keep them, plus wrapper fields like `spec`.
        extensions = {key: value for key, value in source.items() if key not in _KNOWN_KEYS}
        if source is not payload:
            for key, value in payload.items():
                if key not in _KNOWN_KEYS:
                    extensions.setdefault(key, value)
        return extensions

    def _mechanical(
        self, source: dict[str, Any], diagnostics: list[CardDiagnostic]
    ) -> MechanicalState | None:
        raw = source.get("mechanical", source.get("stats", source.get("system")))
        if raw is None:
            return None
        if not isinstance(raw, dict):
            diagnostics.append(
                diagnostic(
                    DiagnosticCode.UNSUPPORTED_FIELD,
                    DiagnosticSeverity.ERROR,
                    "Mechanical stats must be an object",
                    "character.mechanical",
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
                        diagnostic(
                            DiagnosticCode.INVALID_NUMERIC_VALUE,
                            DiagnosticSeverity.ERROR,
                            f"Invalid numeric stat: {target}",
                            f"character.mechanical.{target}",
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
                    diagnostic(
                        DiagnosticCode.INCOMPLETE_ABILITY_SCORES,
                        DiagnosticSeverity.WARNING,
                        "Ability scores are incomplete or invalid",
                        "character.mechanical.ability_scores",
                    )
                )
        try:
            return MechanicalState(**values)
        except (TypeError, ValueError, ValidationError):
            diagnostics.append(
                diagnostic(
                    DiagnosticCode.INVALID_NUMERIC_VALUE,
                    DiagnosticSeverity.ERROR,
                    "Mechanical stats failed validation",
                    "character.mechanical",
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
            diagnostics.append(conflicting_field(field_path))

    def _strings(self, value: Any) -> list[str]:
        if isinstance(value, str):
            return [value.strip()] if value.strip() else []
        if isinstance(value, list):
            return [item.strip() for item in value if isinstance(item, str) and item.strip()]
        return []
