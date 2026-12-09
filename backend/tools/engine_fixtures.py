"""The shared engine fixtures: what the campaign engine gives for set inputs.

The device runs a Dart port of this engine (`client/lib/engine`, ADR-009).
Both engines run the cases in `fixtures/engine/*.json` and must agree:

- `backend/tests/test_engine_fixtures.py` runs them against this engine;
- `client/test/engine/parity_test.dart` runs them against the port.

Write the files again after changing the engine or the cases below:

    cd backend
    python tools/engine_fixtures.py

Then run both tests. If the device differs, fix the port.

A case names an operation (`op`), its `input` and the `expected` result:
`{"ok": value}` or `{"error": {...}}`. `run_case` holds the operations.
Values the engine makes up, new IDs and the current time, differ on every
run; `run_masked` runs a case twice and writes them as `<id:1>` and `<now>`.
"""

import asyncio
import json
import math
import os
import re
import sys
import time
from pathlib import Path
from types import UnionType
from typing import Annotated, Any, ForwardRef, Union, get_args, get_origin

os.environ.setdefault("AZERPG_ENVIRONMENT", "development")
os.environ.setdefault("AZERPG_PROVIDER_MODE", "mock")
os.environ.setdefault("AZERPG_OPENROUTER_API_KEY", "")
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import random
from datetime import datetime
from enum import Enum
from uuid import UUID, uuid4

from pydantic import BaseModel, ValidationError
from pydantic_core import PydanticUndefined

from app.domain import schemas
from app.domain.errors import ConflictError, InvalidInputError
from app.engine import (
    beat_transitions,
    campaign_context,
    continuity,
    turn_history,
    turn_output,
)
from app.engine.beat_transitions import BeatTransitionEngine
from app.engine.campaign_context import CampaignContextLoader
from app.engine.context import ContextAssembler, ProtectedInstructions
from app.engine.continuity import ContinuityGenerator
from app.engine.mechanics import MechanicalChange, MechanicalStateEngine
from app.engine.npc_state import NPCStateEngine
from app.engine.outline import DeterministicOutlineProvider, OutlineGenerator
from app.engine.pacing import PacingSuggestionEngine
from app.engine.rules import NarrativeCheckEngine
from app.engine.turn_errors import TurnContextError, TurnGenerationError
from app.engine.turn_history import TurnHistory
from app.engine.turns import _build_turn
from app.providers.protocol import CHARS_PER_TOKEN, estimate_tokens
from app.resources.sx5 import DEFAULT_SX5, SX5Framework
from app.storage.turn_application import NPC_STATE_PROPOSAL, TurnApplicationService

FIXTURES = Path(__file__).resolve().parents[2] / "fixtures" / "engine"

# --- Schema descriptions ----------------------------------------------------


def _constraints(metadata: Any, names: dict[str, str]) -> str:
    found = []
    for attribute, label in names.items():
        for item in metadata:
            value = getattr(item, attribute, None)
            if value is not None:
                found.append(f"{label}={value}")
    return f"[{','.join(found)}]" if found else ""


def describe_type(annotation: Any, metadata: Any = ()) -> str:
    """A compact name for a field's type, which the port's schema tables repeat."""
    if isinstance(annotation, (str, ForwardRef)):
        name = annotation if isinstance(annotation, str) else annotation.__forward_arg__
        annotation = getattr(schemas, name)
    origin = get_origin(annotation)
    if origin is Annotated:
        base, *extra = get_args(annotation)
        inner: list[Any] = []
        for item in extra:
            inner.extend(getattr(item, "metadata", None) or [item])
        return describe_type(base, [*inner, *metadata])
    if origin in (Union, UnionType):
        options = [item for item in get_args(annotation) if item is not type(None)]
        assert len(options) == 1, annotation
        return describe_type(options[0], metadata) + "?"
    if origin is list:
        (item,) = get_args(annotation)
        return f"list<{describe_type(item)}>" + _constraints(metadata, {"min_length": "min"})
    if origin is dict:
        key, value = get_args(annotation)
        assert key is str, annotation
        return f"map<{describe_type(value)}>"
    if annotation is Any:
        return "any"
    if annotation is str:
        return "str" + _constraints(metadata, {"min_length": "min", "max_length": "max"})
    if annotation in (int, float):
        return annotation.__name__ + _constraints(metadata, {"ge": "ge", "le": "le"})
    if annotation is bool:
        return "bool"
    if annotation is UUID:
        return "uuid"
    if annotation is datetime:
        return "datetime"
    if isinstance(annotation, type) and issubclass(annotation, Enum):
        return f"enum({'|'.join(item.value for item in annotation)})"
    if isinstance(annotation, type) and issubclass(annotation, BaseModel):
        return f"model:{annotation.__name__}"
    raise TypeError(f"no description for {annotation!r}")


def _describe_default(field: Any) -> dict[str, Any]:
    if field.is_required():
        return {"required": True}
    if field.default_factory is uuid4:
        return {"default": "<id>"}
    if field.default_factory is schemas.utc_now:
        return {"default": "<now>"}
    value = field.get_default(call_default_factory=True)
    assert value is not PydanticUndefined
    if isinstance(value, BaseModel):
        value = value.model_dump(mode="json")
    elif isinstance(value, Enum):
        value = value.value
    return {"default": value}


def describe_schemas() -> dict[str, Any]:
    """Every domain model: its fields in order, retired fields and model checks."""
    models = {}
    for name, model in vars(schemas).items():
        if not (isinstance(model, type) and issubclass(model, schemas.DomainModel)):
            continue
        if model in (schemas.DomainModel, schemas.VersionedEntity):
            continue
        checks = sorted(
            check
            for check in model.__pydantic_decorators__.model_validators
            if check != "drop_retired_fields"
        )
        models[name] = {
            "fields": [
                {"name": key, "type": describe_type(field.annotation, field.metadata)}
                | _describe_default(field)
                for key, field in model.model_fields.items()
            ],
            "retired": sorted(model.retired_fields),
            "checks": checks,
        }
    return models


def constants() -> dict[str, Any]:
    """Text and limits the port must repeat exactly."""
    return {
        "schema_version": schemas.SCHEMA_VERSION,
        "player_input_max_length": schemas.PLAYER_INPUT_MAX_LENGTH,
        "journal_title_max_length": schemas.JOURNAL_TITLE_MAX_LENGTH,
        "journal_summary_max_length": schemas.JOURNAL_SUMMARY_MAX_LENGTH,
        "default_model": schemas.DEFAULT_MODEL,
        "default_temperature": schemas.DEFAULT_TEMPERATURE,
        "default_max_output_tokens": schemas.DEFAULT_MAX_OUTPUT_TOKENS,
        "engine_instructions": campaign_context.ENGINE_INSTRUCTIONS,
        "rules_instructions": campaign_context.RULES_INSTRUCTIONS,
        "structured_output_contract": turn_output.STRUCTURED_OUTPUT_CONTRACT,
        "invalid_output": turn_output.INVALID_OUTPUT,
        "invalid_output_message": turn_output.INVALID_OUTPUT_MESSAGE,
        "history_turn_limit": turn_history.HISTORY_TURN_LIMIT,
        "history_token_budget": turn_history.HISTORY_TOKEN_BUDGET,
        "chars_per_token": CHARS_PER_TOKEN,
        "recap_turn_limit": continuity.RECAP_TURN_LIMIT,
        "npc_state_proposal": NPC_STATE_PROPOSAL,
        "default_sx5": DEFAULT_SX5.instructions,
        "default_sx5_sha256": DEFAULT_SX5.content_sha256,
        "beat_transitions": {
            status.value: sorted(item.value for item in allowed)
            for status, allowed in beat_transitions._ALLOWED.items()
        },
    }


# --- Operations -------------------------------------------------------------


def _dump(value: Any) -> Any:
    if isinstance(value, BaseModel):
        return value.model_dump(mode="json")
    if isinstance(value, (list, tuple)):
        return [_dump(item) for item in value]
    return value


def _optional(model: type[BaseModel], value: Any) -> Any:
    return None if value is None else model.model_validate(value)


class _Characters:
    def __init__(self, *characters: schemas.Character | None) -> None:
        self.by_id = {item.id: item for item in characters if item is not None}

    def get(self, character_id: UUID) -> schemas.Character | None:
        return self.by_id.get(character_id)


def _load_context(data: dict[str, Any]) -> campaign_context.LoadedCampaignContext:
    campaign = schemas.Campaign.model_validate(data["campaign"])
    characters = _Characters(
        _optional(schemas.Character, data.get("user")),
        _optional(schemas.Character, data.get("npc")),
    )
    original = campaign_context.load_sx5
    campaign_context.load_sx5 = lambda *_: SX5Framework(1, data.get("sx5", ""))  # type: ignore[assignment]
    try:
        return CampaignContextLoader(characters).load(  # type: ignore[arg-type]
            campaign,
            _optional(schemas.Scene, data.get("scene")),
            _optional(schemas.Beat, data.get("beat")),
        )
    finally:
        campaign_context.load_sx5 = original


def _history(data: dict[str, Any] | None) -> TurnHistory | None:
    if data is None:
        return None
    return TurnHistory(recap=data.get("recap", ""), recent=tuple(data.get("recent", ())))


def _layers(assembly: Any) -> dict[str, Any]:
    return {
        "layers": _dump(assembly.layers),
        "text": assembly.text,
        "protected_text": assembly.protected_text,
        "context_text": assembly.context_text,
    }


def _stream(chunks: list[str]) -> dict[str, Any]:
    stream = turn_output.NarrationStream()
    deltas = [stream.feed(chunk) for chunk in chunks]
    return {
        "deltas": deltas,
        "finish": stream.finish(),
        "emitted": stream.emitted,
        "structured": stream.structured,
    }


def _apply_turn(data: dict[str, Any]) -> dict[str, Any]:
    """What `TurnApplicationService` does to a turn and its campaign, without storage."""
    turn = schemas.Turn.model_validate(data["turn"])
    campaign = schemas.Campaign.model_validate(data["campaign"])
    checks = [
        schemas.NarrativeCheckRequest.model_validate(item)
        for item in data.get("rule_checks", [])
    ]
    state, applied = TurnApplicationService._apply_npc_proposals(
        turn,
        campaign.primary_npc_state or schemas.NPCState(character_id=campaign.primary_npc_id),
    )
    results = [NarrativeCheckEngine().resolve(check) for check in checks]
    finalized = turn.model_copy(
        update={
            "applied_update_ids": applied,
            "rules_results": results,
            "outcomes": [
                schemas.TurnOutcome(kind="rule_check", payload=result.model_dump(mode="json"))
                for result in results
            ],
        }
    )
    return {
        "turn": _dump(finalized),
        "campaign": _dump(campaign.model_copy(update={"primary_npc_state": state})),
    }


def _randints(data: dict[str, Any]) -> list[int]:
    seed = None if data["seed"] is None else int(data["seed"])
    rng = random.Random(seed)
    return [rng.randint(data.get("low", 1), data.get("high", 20)) for _ in range(data["count"])]


def _transition(data: dict[str, Any]) -> Any:
    related = data.get("related_beat_id")
    return BeatTransitionEngine().transition(
        schemas.Beat.model_validate(data["beat"]),
        schemas.BeatStatus(data["target_status"]),
        source=data["source"],
        reason=data["reason"],
        outline_version=data.get("outline_version", 1),
        related_beat_id=None if related is None else UUID(related),
    )


def _mechanics(data: dict[str, Any]) -> Any:
    change = data["change"]
    return MechanicalStateEngine().apply(
        schemas.MechanicalState.model_validate(data["state"]),
        MechanicalChange(
            schemas.MechanicalChangeType(change["change_type"]),
            change["source"],
            change["reason"],
            amount=change.get("amount", 0),
            condition=change.get("condition"),
        ),
    )


def _outline(data: dict[str, Any]) -> Any:
    campaign = schemas.Campaign.model_validate(data["campaign"])
    request = schemas.OutlineRequest.model_validate(data["request"])
    return asyncio.run(OutlineGenerator(DeterministicOutlineProvider()).generate(campaign, request))


def _with_change(data: dict[str, Any]) -> Any:
    draft = schemas.OutlineDraft.model_validate(data["draft"])
    return draft.with_change(
        source=data["source"], reason=data["reason"], **data.get("updates", {})
    )


def _text(data: dict[str, Any]) -> dict[str, Any]:
    text: str = data["text"]
    return {
        "len": len(text),
        "strip": text.strip(),
        "lstrip": text.lstrip(),
        "rstrip": text.rstrip(),
        "repr": repr(text),
        "tokens": estimate_tokens(text),
        "head": text[: data.get("cut", 3)],
        "tail": text[data.get("cut", 3) :],
    }


def _json_loads(data: dict[str, Any]) -> Any:
    try:
        return {"value": json.loads(data["text"], strict=False)}
    except (ValueError, RecursionError):
        return {"invalid": True}


def run_case(op: str, data: Any) -> Any:
    """The engine's result for one operation, as JSON."""
    campaign = lambda: schemas.Campaign.model_validate(data["campaign"])
    turns = lambda: [schemas.Turn.model_validate(item) for item in data["turns"]]
    match op:
        case "constants":
            return constants()
        case "validate":
            return _dump(getattr(schemas, data["model"]).model_validate(data["value"]))
        case "text":
            return _text(data)
        case "float_repr":
            return [repr(float(item)) for item in data["values"]]
        case "float_map_repr":
            return str({key: float(value) for key, value in data["value"].items()})
        case "json_loads":
            return _json_loads(data)
        case "randints":
            return _randints(data)
        case "context.assemble":
            assembly = ContextAssembler(ProtectedInstructions(**data["instructions"])).assemble(
                campaign(),
                schemas.Character.model_validate(data["user"]),
                schemas.Character.model_validate(data["npc"]),
                scene_context=data.get("scene_context", ""),
            )
            return _layers(assembly)
        case "context.load":
            return _layers(_load_context(data).assembly)
        case "context.turn_prompt":
            prompt = _load_context(data).turn_prompt(
                data["player_input"], history=_history(data.get("history"))
            )
            return {
                "messages": [
                    {"role": item.role, "content": item.content} for item in prompt.messages
                ],
                "text": prompt.text,
            }
        case "history.from_turns":
            options = {key: data[key] for key in ("budget", "turn_limit") if key in data}
            history = TurnHistory.from_turns(campaign(), turns(), **options)
            return {"recap": history.recap, "recent": list(history.recent), "text": history.text}
        case "output.parse":
            narration, proposals = turn_output.parse_provider_response(data["raw"])
            return {"narration": narration, "proposals": proposals}
        case "output.stream":
            return _stream(data["chunks"])
        case "turns.build":
            turn_id = data.get("turn_id")
            return _dump(
                _build_turn(
                    campaign(),
                    data["player_input"],
                    None if turn_id is None else UUID(turn_id),
                    data["raw"],
                    data["shown"],
                )
            )
        case "turns.apply":
            return _apply_turn(data)
        case "beats.transition":
            return _dump(_transition(data))
        case "rules.resolve":
            request = schemas.NarrativeCheckRequest.model_validate(data["request"])
            return _dump(NarrativeCheckEngine().resolve(request))
        case "mechanics.apply":
            return _dump(_mechanics(data))
        case "npc.apply":
            return _dump(
                NPCStateEngine().apply(
                    schemas.NPCState.model_validate(data["state"]),
                    schemas.NPCStateUpdateProposal.model_validate(data["proposal"]),
                )
            )
        case "continuity.generate":
            return _dump(
                ContinuityGenerator().generate(
                    campaign(),
                    turns(),
                    active_beat=_optional(schemas.Beat, data.get("active_beat")),
                    npc_state=_optional(schemas.NPCState, data.get("npc_state")),
                )
            )
        case "pacing.suggest":
            return _dump(
                PacingSuggestionEngine().suggest(
                    _optional(schemas.Scene, data.get("scene")),
                    _optional(schemas.Beat, data.get("beat")),
                )
            )
        case "outline.prompt":
            return OutlineGenerator.build_prompt(
                campaign(), schemas.OutlineRequest.model_validate(data["request"])
            )
        case "outline.generate":
            return _dump(_outline(data))
        case "outline.with_change":
            return _dump(_with_change(data))
    raise ValueError(f"unknown operation {op!r}")


# --- Results ----------------------------------------------------------------

# UUIDs and timestamps are parsed by different libraries on each side, so
# their errors are compared by kind and place only.
_LOOSE_ERRORS = ("uuid", "datetime")


def _validation_errors(error: ValidationError) -> list[dict[str, Any]]:
    problems = []
    for item in error.errors(include_url=False, include_input=False, include_context=False):
        loose = next((kind for kind in _LOOSE_ERRORS if item["type"].startswith(kind)), None)
        problem = {"type": loose or item["type"], "loc": list(item["loc"])}
        if loose is None:
            problem["msg"] = item["msg"]
        problems.append(problem)
    return problems


def run_result(op: str, data: Any) -> dict[str, Any]:
    """`{"ok": value}`, or `{"error": ...}` for a failure the engine names."""
    try:
        return {"ok": _plain(run_case(op, data))}
    except ValidationError as exc:
        return {"error": {"kind": "validation", "errors": _validation_errors(exc)}}
    except InvalidInputError as exc:
        return {"error": {"kind": "invalid_input", "message": str(exc)}}
    except ConflictError as exc:
        return {"error": {"kind": "conflict", "message": str(exc)}}
    except TurnContextError as exc:
        return {"error": {"kind": "turn_context", "code": exc.code, "message": str(exc)}}
    except TurnGenerationError as exc:
        return {"error": {"kind": "turn_generation", "code": exc.code, "message": str(exc)}}


def _plain(value: Any) -> Any:
    """`value` as JSON can hold it: a number that is not finite becomes a marker."""
    if isinstance(value, float) and not math.isfinite(value):
        return {"$float": repr(value)}
    if isinstance(value, dict):
        return {key: _plain(item) for key, item in value.items()}
    if isinstance(value, (list, tuple)):
        return [_plain(item) for item in value]
    return value


_UUID = re.compile(r"[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}")


def mask_generated(first: Any, second: Any, seen: dict[str, str] | None = None) -> Any:
    """`first` with every value that differs in `second` replaced by a marker.

    The two are results of the same case, so they differ only where the
    engine made up an ID or read the clock.
    """
    seen = {} if seen is None else seen
    if isinstance(first, dict) and isinstance(second, dict) and first.keys() == second.keys():
        return {key: mask_generated(first[key], second[key], seen) for key in sorted(first)}
    if isinstance(first, list) and isinstance(second, list) and len(first) == len(second):
        return [mask_generated(a, b, seen) for a, b in zip(first, second, strict=True)]
    if first == second:
        return first
    if not (isinstance(first, str) and isinstance(second, str)):
        raise TypeError(f"results differ between runs: {first!r} and {second!r}")
    if _UUID.fullmatch(first):
        return seen.setdefault(first, f"<id:{len(seen) + 1}>")
    return "<now>"


def run_masked(op: str, data: Any) -> dict[str, Any]:
    first = run_result(op, data)
    time.sleep(0.002)  # So the clock has moved on.
    return mask_generated(first, run_result(op, data))  # type: ignore[no-any-return]


# --- Cases ------------------------------------------------------------------


def uid(number: int) -> str:
    return f"00000000-0000-4000-8000-{number:012d}"


CAMPAIGN_ID, USER_ID, NPC_ID = uid(1), uid(2), uid(3)
T0 = "2026-12-09T10:00:00Z"

USER = {"id": USER_ID, "name": "Mara", "role": "user", "description": "A harbour pilot."}
NPC = {"id": NPC_ID, "name": "Edrin", "role": "npc", "description": "A wary smuggler."}
CAMPAIGN = {
    "id": CAMPAIGN_ID,
    "title": "Ash Coast",
    "premise": "A storm is coming.",
    "user_character_id": USER_ID,
    "primary_npc_id": NPC_ID,
}
NPC_STATE = {
    "character_id": NPC_ID,
    "emotions": {"fear": 0.5, "hope": 1, "anger": -0.25},
    "goals": ["Protect the harbour", "Stay hidden"],
    "knowledge": ["The tide tables"],
    "memories": [
        {"id": uid(20), "content": "The player kept a promise", "visibility": "player",
         "created_at": T0},
        {"id": uid(21), "content": "The ledger is forged", "visibility": "director",
         "created_at": T0},
    ],
    "relationship_records": [
        {"id": uid(22), "subject_id": NPC_ID, "object_id": USER_ID, "value": 0.5,
         "label": "trust", "visibility": "player", "updated_at": T0},
        {"id": uid(23), "subject_id": NPC_ID, "object_id": USER_ID, "value": -1,
         "label": "debt", "visibility": "director", "updated_at": T0},
        {"id": uid(24), "subject_id": NPC_ID, "object_id": USER_ID, "value": 1e-05,
         "label": "", "visibility": "player", "updated_at": T0},
        # No value: the default is a whole number, and prints as one.
        {"id": uid(27), "subject_id": NPC_ID, "object_id": USER_ID, "label": "new",
         "visibility": "player", "updated_at": T0},
        {"id": uid(28), "subject_id": NPC_ID, "object_id": USER_ID, "label": "zero", "value": 0,
         "visibility": "player", "updated_at": T0},
    ],
    "world_facts": [
        {"id": uid(25), "statement": "The eastern bridge is unsafe", "visibility": "director",
         "created_at": T0},
        {"id": uid(26), "statement": "The lighthouse is dark", "visibility": "player",
         "created_at": T0},
    ],
}
SCENE = {"id": uid(30), "title": "The docks", "objective": "Find the harbour master",
         "beat_ids": [uid(40)], "active_beat_id": uid(40)}
BEAT = {"id": uid(40), "title": "The first choice", "objective": "Cross the harbour or wait"}
INSTRUCTIONS = {"engine": "ENGINE", "sx5": "SX5", "rules": "RULES", "safety": "No gore."}


def turn(number: int, player_input: str, narration: str, **fields: Any) -> dict[str, Any]:
    return {
        "id": uid(100 + number),
        "campaign_id": CAMPAIGN_ID,
        "player_input": player_input,
        "narration": narration,
        "created_at": f"2026-12-09T10:{number:02d}:00Z",
        **fields,
    }


def case(name: str, op: str, data: Any = None) -> dict[str, Any]:
    return {"name": name, "op": op, "input": data}


def validate(name: str, model: str, value: Any) -> dict[str, Any]:
    return case(name, "validate", {"model": model, "value": value})


def _coercion_cases() -> list[dict[str, Any]]:
    cases = []
    numbers: list[Any] = [
        0, 1, 2, 1.5, -1, 3, True, False, None, "1", "1.5", " 1.5 ", "\t2\n", "1.", ".5", "+.5",
        "-.5", "1e0", "1E-2", "inf", "-inf", "nan", "NaN", "Infinity", "infinity", "-Infinity",
        "1_0", "1_0.5", "0.1_5", "1e1_0", "1__0", "_1", "1_", "", " ", "0x1", "\uff11", "abc",
        "1,5", "1 5", [], {}, "0", "-0", "+1", "1e400", "00", "01.5", "1.5.5", "1e", "e1", "1_.5", "1._5", "+_1", "1_e5", "+inf", "-nan", "+nan", ".", "+", "1e+_5",
        " 1_0", "1_0 ", "\t1_5e-1\n", " 1_0e-1", "1E1_0",
    ]
    for index, value in enumerate(numbers):
        cases.append(validate(f"float {index}: {value!r}", "ModelSettings", {"temperature": value}))
        cases.append(
            validate(f"free float {index}: {value!r}", "NPCState",
                     {"character_id": NPC_ID, "emotions": {"x": value}})
        )
    integers: list[Any] = [
        0, 1, 128, 200.0, 200.5, -5, True, False, None, "200", " 200 ", "+200", "-200", "200.0",
        "200.5", "2e2", "1_000", "1__000", "_200", "200_", "", "0x80", "\uff12\uff10\uff10",
        "abc", 1e20, 9007199254740993, "9007199254740993", [], {}, "0200", "200.", "200.00",
        "inf", "nan", " ", "2 00", "1_000.0", "--5", "+-5", 32768, 32769, 127, "+1_000", "-_5", "1_0.0", "1.0_0", "-0", "+0.0", "1_000_", " 1 0 ",
        "0-200", "00-5", "0-5.0", "+0-5", "0_-5", "0-1_0", "0-_5", "0__-5", "0-00", "0-05", "-0-5",
        "-_5", "+-5", "-+5", "--5", "5.", "0.", "-0.0", "-005", "-00.0", "0_", "0_0", "0_.0", "00",
        "-", "+", "0-", "0-0", "9223372036854775807", "-9223372036854775808",
    ]
    for index, value in enumerate(integers):
        cases.append(
            validate(f"int {index}: {value!r}", "ModelSettings", {"max_output_tokens": value})
        )
        cases.append(
            validate(f"free int {index}: {value!r}", "MechanicalState", {"skills": {"x": value}})
        )
    # Beyond 64 bits: past a limit like any other number. (With no limit the
    # backend holds it and the port cannot, so there is no shared case.)
    for value in ("9223372036854775808", "-9223372036854775809", "1" + "0" * 30):
        cases.append(
            validate(f"int beyond 64 bits: {value}", "ModelSettings", {"max_output_tokens": value})
        )
    booleans: list[Any] = [
        True, False, 0, 1, 2, -1, 0.0, 1.0, -0.0, 0.5, None, "true", "True", "TRUE", "t", "T",
        "yes", "y", "on", "1", "false", "F", "no", "N", "off", "OFF", "0", " true", "true ", "",
        "2", "tru", "enabled", [], {}, "1.0", 2.0, -1.0, 1e300,
        2**63 - 1, -(2**63), 2**63, 9.2e18, 9223372036854774784.0, 9223372036854775808.0,
        -9223372036854775808.0, -9.3e18,
    ]
    for index, value in enumerate(booleans):
        cases.append(
            validate(f"bool {index}: {value!r}", "PromptLayer",
                     {"name": "scene", "protected": value})
        )
    strings: list[Any] = [
        "Ash", "  Ash  ", "\u00a0Ash\u3000", "\x1fAsh\x1f", "\u200bAsh", "", "   ", 5, 1.5, True,
        None, [], {}, "x" * 200, "x" * 201, " " + "x" * 200 + " ", "\U0001f600" * 200,
        "\U0001f600" * 201, "\x85Ash\u2028\u2029", "\ufeffAsh", "A\x00sh", "\u180eAsh",
    ]
    for index, value in enumerate(strings):
        cases.append(
            validate(f"string {index}", "PossibleOutcome", {"label": value})
        )
    enums: list[Any] = ["planned", "Planned", " planned", "", None, 1, True, [], "replaced"]
    for index, value in enumerate(enums):
        cases.append(
            validate(f"enum {index}: {value!r}", "Beat",
                     {"id": uid(1), "title": "T", "objective": "O", "status": value})
        )
    return cases


def _id_and_time_cases() -> list[dict[str, Any]]:
    cases = []
    ids: list[Any] = [
        uid(7), uid(7).upper(), uid(7).replace("-", ""), "{" + uid(7) + "}", "urn:uuid:" + uid(7),
        "ABCDEF00-0000-4000-8000-00000000000a", " " + uid(7), uid(7) + " ", "", "not-a-uuid",
        uid(7)[:-1], uid(7) + "0", 7, None, True, [], {}, "0000000-00000-4000-8000-000000000007",
        "g0000000-0000-4000-8000-000000000007",
        "URN:UUID:" + uid(7), "Urn:uuid:" + uid(7), "urn:UUID:" + uid(7), "urn:uuid:" + uid(7).upper(),
        "{urn:uuid:" + uid(7) + "}", "urn:uuid:" + uid(7).replace("-", ""), "uuid:" + uid(7),
    ]
    for index, value in enumerate(ids):
        cases.append(validate(f"uuid {index}: {value!r}", "Memory", {"id": value, "content": "x"}))
    times: list[Any] = [
        "2026-12-09T10:00:00Z", "2026-12-09T10:00:00", "2026-12-09T10:00:00+00:00",
        "2026-12-09T10:00:00+02:00", "2026-12-09T10:00:00-0530", "2026-12-09 10:00:00",
        "2026-12-09t10:00:00z", "2026-12-09T10:00", "2026-12-09T10:00Z", "2026-12-09",
        "2026-12-09T10:00:00.5Z", "2026-12-09T10:00:00.123456Z", "2026-12-09T10:00:00.1234567Z",
        "2026-12-09T10:00:00,25Z", "2026-12-09T10:00:00.000000Z", "2026-12-09T10:00:00.000001Z",
        "2026-12-09T23:30:00-01:00", "2026-01-01T00:30:00+01:00", "2024-02-29T12:00:00Z",
        "2026-02-29T12:00:00Z", "2026-13-01T00:00:00Z", "2026-12-32T00:00:00Z",
        "2026-12-09T24:00:00Z", "2026-12-09T23:59:60Z", "2026-12-09T10:60:00Z",
        "2026-12-09T10:00:00+01", "2026-12-09T10:00:00 +01:00", "2026-12-09T10:00:00+24:00",
        "2026-12-09T10:00:00+23:59", "2026-12-09T10:00:00-23:59", "2026-12-09T10:00:00+00:60",
        "", " 2026-12-09T10:00:00Z", "2026-12-09T10:00:00Z ", "yesterday", "20261209T100000Z",
        "2026-12-9T10:00:00Z", "26-12-09T10:00:00Z", "2026-12-09T1:00:00Z", "2026/12/09 10:00:00",
        0, 1, 1765274400, 1765274400.5, 1765274400.123456, 1765274400123, -1, -86400.5,
        20000000000, 20000000001, -20000000000, -20000000001, 1e11, "1765274400",
        "1765274400.5", "1765274400123", "-1", True, False, None, [], {}, "0000-01-01T00:00:00Z",
        "9999-12-31T23:59:59Z", "10000-01-01T00:00:00Z", "1970-01-01T00:00:00Z",
        "1969-12-31T23:59:59.999999Z", "0001-01-01T00:00:00Z", "1600-02-29T00:00:00Z",
        "1900-02-29T00:00:00Z", "2026-12-09T10:00:00.Z", "2026-12-09T10:00:00.1", "2026-12-09T",
        "2026-12-09T10", "2026-12-09T10:00:00+0100", "2026-12-09T10:00:00-00:00",
        "2026-12-09T10:00:00+1:00", "2026-12-09T10:00:00.999999999Z", "2026-W50-3",
        "2026-12-09T10:00:00UTC", "1e9", "1765274400.", ".5", "0", "+5", "1_000", "253402300799",
        253402300799, 253402300800, "2026-12-09T10:00:00.5+02:00", "2026-06-15T00:00:00+14:00", -86400.25, 1765274400123.5, 0.9999999, -0.5, "-.5", "-1.5",
        "2026-12-09T10:00+02:00", "2026-12-09T10:00:00.5", "2026-12-09Z", "2026-12-09T10:00:00.1234564+01:00",
        "2026-12-09_10:00:00", "2026-12-09_10:00Z", "2026-12-09T10:00:00\u221201:00",
        "2026-12-09 10:00:00.5\u22120100", "2026-12-09T10:00:00\u2212",
        "1.e9", "2.1e1", "1.0e3", "1e3", ".5e1", "-4.E5", "+9.44e-6", "75.e-7", "1.5e", "1.5e+", ".e1",
        "39281108330925.88", "-169006103251089.88", "583646751669020.", "20000000001.e0",
        "20000000000.e0", "-20000000001.E3", "1214851166245.e5", "3.e17", "1.e18", "2.e18",
        20000000000.5, 20000000000.999, -20000000000.5, 20000000001.5, 19999999999.5,
        20000000000000, 20000000000001, 253402300799999, 253402300800000, -62135596800000,
        -62135596800001, 1e17, 1e18, 1e19,
    ]
    for index, value in enumerate(times):
        cases.append(
            validate(f"datetime {index}: {value!r}", "OutlineChange",
                     {"source": "s", "reason": "r", "version": 1, "created_at": value})
        )
    return cases


def _model_cases() -> list[dict[str, Any]]:
    beat = {**BEAT, "possible_outcomes": [{"label": " Win "}], "status": "active"}
    scene_two = {"id": uid(31), "title": "Storm", "beat_ids": [uid(41)]}
    beat_two = {"id": uid(41), "title": "Second", "objective": "Hold", "parent_beat_id": uid(40)}
    act = {"id": uid(50), "title": "Act", "scene_ids": [uid(30), uid(31)]}
    draft = {"campaign_id": CAMPAIGN_ID, "mode": "guided", "brief": "Reach the harbour.",
             "acts": [act], "scenes": [SCENE, scene_two], "beats": [BEAT, beat_two]}
    check = {"check_kind": "skill", "ability": "dexterity", "ability_score": 14, "dc": 12}
    proposal_cases = [
        {"type": "npc_state", "updates": {"goals": ["Run"]}, "reason": "r"},
        {"type": "npc_state", "data": {"goals": ["Run"]}},
        {"type": "npc_state", "data": {"a": 1}, "updates": {"b": 2}},
        {"updates": {"goals": ["Run"]}},
        {"type": "npc_state", "updates": "soon"},
        {"type": "npc_state", "updates": None},
        {"type": "npc_state", "updates": ["a"]},
        {"type": "npc_state", "payload": {"goals": ["Run"]}, "updates": {}},
        {"type": "npc_state", "payload": "soon"},
        {"type": "npc_state", "mood": "grim"},
        {"type": "", "updates": {}},
        {"type": 5, "updates": {}},
        {"type": " npc_state ", "updates": {" spaced ": 1}, "source": " llm ", "reason": " why "},
        {"id": uid(9), "type": "x", "payload": {}, "source": "", "reason": "r" * 1001},
        {},
        "npc_state",
        None,
        [],
        {"type": "npc_state", "payload": {}, "source": "s" * 100, "reason": "r" * 1000},
    ]
    update_cases = [
        {},
        {"emotions": {"fear": 0.5}},
        {"emotions": {"fear": 1.5}},
        {"emotions": {"fear": -1.5, "hope": "high"}, "goals": ["", "x"], "mood": "grim"},
        {"emotions": {"fear": True}},
        {"emotions": {"": 0.5, " padded ": 0.25}},
        {"emotions": {"fear": "0.5"}},
        {"emotions": {"fear": "nan"}},
        {"emotions": {"fear": None}},
        {"emotions": None, "goals": None},
        {"emotions": None, "mood": None},
        {"relationships": {"player": -1}, "knowledge": ["k"], "private_notes": [" note "]},
        {"goals": "survive"},
        {"goals": [1]},
        {"goals": ["  "]},
        {"memory": {"content": "Saw the fire", "visibility": "player"}},
        {"memory": {"content": "", "extra": 1}},
        {"memory": {"content": "x", "importance": 2, "confidence": -1}},
        {"memory": "Saw the fire"},
        {"memory": {"id": uid(8), "content": "x", "source_turn_id": uid(101), "created_at": T0}},
        {"mood": "grim", "memory": {"extra": 1}},
        "emotions",
        None,
        [],
        {"emotions": []},
        {"emotions": {"fear": 0.5}, "relationships": {"x": 2}, "goals": [], "knowledge": None},
        {"emotions": {" fear ": 5}, "relationships": {" a ": 0.1, "a": 0.2}},
        {"emotions": {"a": 0.1, " a ": 0.2}},
    ]
    cases = [
        validate("campaign defaults", "Campaign", CAMPAIGN),
        validate("campaign retired fields", "Campaign",
                 {**CAMPAIGN, "boundaries": "x", "act_ids": [], "location_ids": [],
                  "active_act_id": None, "active_scene_id": uid(30)}),
        validate("campaign unknown field", "Campaign", {**CAMPAIGN, "zeta": 1, "alpha": 2}),
        validate("campaign missing fields", "Campaign", {"premise": 5}),
        validate("campaign not an object", "Campaign", "Ash Coast"),
        validate("campaign full", "Campaign",
                 {**CAMPAIGN, "schema_version": "1", "primary_npc_state": NPC_STATE,
                  "prompt_settings": {
                      "story_tone": " Grim ", "world_rules": "Low magic",
                      "custom_instructions": "", "content_boundaries": "No gore.",
                      "model_settings": {"model": "x/y", "temperature": 2, "max_output_tokens": 128},
                      "prompt_version": 3}}),
        validate("campaign nested errors", "Campaign",
                 {**CAMPAIGN, "title": "", "primary_npc_state": {"emotions": {"x": "y"}, "z": 1},
                  "prompt_settings": {"model_settings": {"model": "", "temperature": 3,
                                                         "max_output_tokens": 1},
                                      "prompt_version": 0, "extra": True}}),
        validate("prompt settings wrong types", "CampaignPromptSettings",
                 {"story_tone": None, "model_settings": None, "prompt_version": None}),
        validate("prompt layer retired version", "PromptLayer",
                 {"name": "engine", "content": " x ", "version": 3}),
        validate("prompt layer bad name", "PromptLayer", {"name": "other"}),
        validate("character", "Character", USER),
        validate("character full", "Character",
                 {**NPC, "aliases": [" Ed "], "goals": ["g"], "personality": ["dry"],
                  "source_document_id": uid(5), "extensions": {" k ": {" n ": " v "}},
                  "provenance": {"source_format": "png", "source_document_id": uid(6),
                                 "source_name": "card.png", "imported_at": "2026-12-09T10:00:00",
                                 "repair_status": "repaired", "confidence": 0.5},
                  "mechanical": {
                      "ability_scores": {"strength": 10, "dexterity": 30, "constitution": 1,
                                         "intelligence": "12", "wisdom": 8.0, "charisma": True},
                      "armor_class": 15, "hit_points_current": 7, "hit_points_maximum": 9,
                      "level": 20, "proficiency_bonus": 6, "hit_dice": "3d8", "speed": 30,
                      "saving_throws": {"dex": 4}, "skills": {" stealth ": -1},
                      "languages": ["Common"], "resources": {"ki": 2}, "conditions": ["prone"],
                      "audit_history": [{"change_type": "damage", "amount": 2, "source": "s",
                                         "reason": "r", "previous_value": 9, "resulting_value": 7,
                                         "created_at": T0}]}}),
        validate("character errors", "Character",
                 {"id": uid(2), "name": "x" * 201, "role": "pc",
                  "mechanical": {"ability_scores": {"strength": 0, "dexterity": 31},
                                 "level": 21, "proficiency_bonus": 1, "hit_dice": "d" * 51,
                                 "armor_class": -1, "audit_history": [{"change_type": "burn"}]},
                  "provenance": {"confidence": 1.5, "source_name": "n" * 301},
                  "aliases": "Ed", "extensions": []}),
        validate("hit points over maximum", "MechanicalState",
                 {"hit_points_current": 10, "hit_points_maximum": 9}),
        validate("hit points at maximum", "MechanicalState",
                 {"hit_points_current": 9, "hit_points_maximum": 9}),
        validate("hit points check waits for field errors", "MechanicalState",
                 {"hit_points_current": 10, "hit_points_maximum": 9, "level": 0}),
        validate("npc state", "NPCState", NPC_STATE),
        validate("npc state errors", "NPCState",
                 {"emotions": {"a": 2}, "goals": [1, " g "], "relationship_records": [{}],
                  "world_facts": [{"statement": "", "status": "secret", "confidence": 2}],
                  "memories": [{"content": "c" * 2001}], "update_history": [{"updates": 1}]}),
        validate("relationship", "Relationship",
                 {"subject_id": NPC_ID, "object_id": USER_ID, "label": "l" * 100, "value": "0.5"}),
        validate("relationship errors", "Relationship",
                 {"subject_id": NPC_ID, "object_id": USER_ID, "label": "l" * 101, "value": 1.01}),
        validate("world fact", "WorldFact", {"statement": " The pier burned ", "status": "private"}),
        validate("npc proposal", "NPCStateUpdateProposal",
                 {"updates": {" k ": 1}, "source": "llm", "reason": "why"}),
        validate("npc proposal errors", "NPCStateUpdateProposal",
                 {"updates": [], "source": "s" * 101, "reason": "", "status": "done"}),
        validate("beat", "Beat", beat),
        validate("beat full", "Beat",
                 {**beat, "parent_beat_id": uid(41), "revision_reason": " late ",
                  "transition_history": [{"from_status": "planned", "to_status": "active",
                                          "source": "player", "reason": "go", "created_at": T0,
                                          "related_beat_id": uid(41)}]}),
        validate("beat errors", "Beat",
                 {"title": "", "objective": " ", "possible_outcomes": [{"label": ""}, {}, 3],
                  "transition_history": [{"from_status": "x", "to_status": "active", "source": "",
                                          "reason": "", "outline_version": 0}]}),
        validate("scene", "Scene", SCENE),
        validate("scene duplicate beats", "Scene", {**SCENE, "beat_ids": [uid(40), uid(40)]}),
        validate("scene duplicate beats, written differently", "Scene",
                 {**SCENE, "beat_ids": [uid(40), uid(40).replace("-", "")]}),
        validate("scene active beat is not in the scene", "Scene",
                 {**SCENE, "active_beat_id": uid(41)}),
        validate("act", "Act", act),
        validate("act duplicate scenes", "Act", {**act, "scene_ids": [uid(30), uid(30)]}),
        validate("outline request", "OutlineRequest",
                 {"mode": "surprise_me", "brief": " A heist. ", "constraints": [" no deaths "]}),
        validate("outline request limits", "OutlineRequest",
                 {"mode": "guided", "brief": "b" * 10001, "act_count": 7, "scenes_per_act": 0,
                  "beats_per_scene": 13, "campaign_id": CAMPAIGN_ID}),
        validate("outline draft", "OutlineDraft", draft),
        validate("outline draft version 2", "OutlineDraft",
                 {**draft, "version": 2, "previous_version": 1, "review_status": "accepted",
                  "change_history": [{"source": "s", "reason": "r", "version": 2,
                                      "created_at": T0}]}),
        validate("outline version 1 with previous", "OutlineDraft", {**draft, "previous_version": 1}),
        validate("outline version without link", "OutlineDraft", {**draft, "version": 3}),
        validate("outline version wrong link", "OutlineDraft",
                 {**draft, "version": 3, "previous_version": 1}),
        validate("outline duplicate ids", "OutlineDraft", {**draft, "beats": [BEAT, BEAT]}),
        validate("outline act names a missing scene", "OutlineDraft", {**draft, "scenes": [SCENE]}),
        validate("outline scene names a missing beat", "OutlineDraft", {**draft, "beats": [BEAT]}),
        validate("outline beat parent is missing", "OutlineDraft",
                 {**draft, "beats": [BEAT, {**beat_two, "parent_beat_id": uid(49)}]}),
        validate("outline beat is its own parent", "OutlineDraft",
                 {**draft, "beats": [BEAT, {**beat_two, "parent_beat_id": uid(41)}]}),
        validate("outline empty lists", "OutlineDraft",
                 {**draft, "acts": [], "scenes": [], "beats": []}),
        validate("pacing suggestion", "PacingSuggestion", {"message": "m" * 1000}),
        validate("pacing suggestion too long", "PacingSuggestion", {"message": "m" * 1001}),
        validate("check request", "NarrativeCheckRequest", check),
        validate("check request full", "NarrativeCheckRequest",
                 {**check, "skill_or_save": "stealth", "proficiency_bonus": 20, "proficient": 1,
                  "other_modifier": -100, "advantage": "disadvantage", "seed": -42}),
        validate("check request errors", "NarrativeCheckRequest",
                 {"check_kind": "luck", "ability": "", "ability_score": 31, "dc": 101,
                  "proficiency_bonus": 21, "other_modifier": 101, "advantage": "lucky",
                  "seed": 1.5, "skill_or_save": "s" * 101}),
        validate("roll breakdown", "RollBreakdown",
                 {"rolls": [3, 17], "selected_roll": 17, "ability_modifier": -1, "total": 16,
                  "dc": 15, "success": True}),
        validate("roll breakdown errors", "RollBreakdown",
                 {"rolls": [], "selected_roll": 21, "ability_modifier": "x", "total": None,
                  "dc": -1, "success": "maybe"}),
        validate("turn", "Turn", turn(1, "  Open the gate  ", "  It opens.  ")),
        validate("turn defaults", "Turn", {"campaign_id": CAMPAIGN_ID, "player_input": "look"}),
        validate("turn full", "Turn",
                 turn(2, "look", "n", request_fingerprint="abc", applied_update_ids=[uid(9)],
                      proposed_updates=[proposal_cases[0], proposal_cases[2]],
                      outcomes=[{"kind": "rule_check", "payload": {"a": [1, 2.5, None]}}],
                      rules_results=[{"check_kind": "ability", "ability": "strength",
                                      "explanation": "e",
                                      "breakdown": {"rolls": [3], "selected_roll": 3,
                                                    "ability_modifier": 0, "total": 3, "dc": 10,
                                                    "success": False}}])),
        validate("turn errors", "Turn",
                 {"campaign_id": CAMPAIGN_ID, "player_input": "   ",
                  "proposed_updates": [{"type": ""}, 5], "outcomes": [{"kind": ""}],
                  "applied_update_ids": ["x"], "rules_results": [{}]}),
        validate("turn outcome", "TurnOutcome", {"kind": "k" * 100, "authoritative": "no"}),
        validate("journal entry", "JournalEntry",
                 {"campaign_id": CAMPAIGN_ID, "turn_id": uid(101), "title": "t" * 200,
                  "summary": "s" * 2000, "event_type": "narrative", "beat_id": uid(40)}),
        validate("journal entry errors", "JournalEntry",
                 {"campaign_id": CAMPAIGN_ID, "turn_id": uid(101), "title": "t" * 201,
                  "summary": "s" * 2001, "event_type": ""}),
        validate("session recap", "SessionRecap",
                 {"campaign_id": CAMPAIGN_ID, "turn_ids": [uid(101)], "summary": " s "}),
        validate("model settings", "ModelSettings",
                 {"model": " m ", "temperature": 0, "max_output_tokens": 32768}),
        validate("ability scores missing", "AbilityScores", {"strength": 10}),
        validate("mechanical change record", "MechanicalChangeRecord",
                 {"change_type": "condition_added", "condition": " prone ", "source": "s",
                  "reason": "r"}),
        validate("outline change errors", "OutlineChange", {"source": "s", "reason": "r"}),
        validate("possible outcome", "PossibleOutcome",
                 {"label": "l", "player_summary": " p ", "director_notes": " d "}),
    ]
    # Half of a surrogate pair, which a model can send as a JSON escape. It is
    # not text that can be stored, so it is rejected wherever text is read.
    lone = chr(0xD83D)
    surrogate_cases = [
        ("NPCState", {"character_id": NPC_ID, "emotions": {"a" + lone: 0.5}}),
        ("NPCState", {"character_id": NPC_ID, "emotions": {"a" + lone: "x", "b": "y"}}),
        ("NPCState", {"character_id": NPC_ID, "goals": ["a" + lone, 5]}),
        ("TurnProposal", {"type": "x", "payload": {"k" + lone: 1}}),
        ("TurnProposal", {"type": "x", "payload": {"k": "v" + lone, "n": [lone]}}),
        ("TurnProposal", {"type": "x" + lone, "payload": {}}),
        ("NPCState", {"character_id": NPC_ID + lone}),
        ("Memory", {"id": uid(7) + lone, "content": "x"}),
        ("Beat", {"id": uid(1), "title": "t", "objective": "o", "status": "planned" + lone}),
        ("NPCStateUpdates", {"goals" + lone: None}),
        ("NPCStateUpdates", {"goals" + lone: 1}),
        ("NPCStateUpdates", {"goals" + lone: 1, "emotions": 5, "mood": 1}),
        ("Campaign", {**CAMPAIGN, "title": "", lone: 1}),
        ("Campaign", {**CAMPAIGN, "prompt_settings": {lone + "x": 1, "story_tone": 5}}),
        ("Campaign", {**CAMPAIGN, "boundaries" + lone: 1}),
        ("PromptLayer", {"name": "scene", "protected": "true" + lone}),
        ("ModelSettings", {"temperature": "1" + lone}),
        ("ModelSettings", {"max_output_tokens": "200" + lone}),
        ("OutlineChange", {"source": "s", "reason": "r", "version": 1,
                           "created_at": "2026-01-01" + lone}),
        ("PossibleOutcome", {"label": lone}),
        ("PossibleOutcome", {"label": " " + chr(0xDC00) + " "}),
        ("PossibleOutcome", {"label": "a" + chr(0xDE00) + chr(0xD83D) + "b"}),
        ("MechanicalState", {"skills": {lone + lone: 1, "ok": 2}}),
    ]
    cases += [
        validate(f"half a surrogate pair {index}", model, value)
        for index, (model, value) in enumerate(surrogate_cases)
    ]
    cases += [
        validate(f"turn proposal {index}", "TurnProposal", value)
        for index, value in enumerate(proposal_cases)
    ]
    cases += [
        validate(f"npc updates {index}", "NPCStateUpdates", value)
        for index, value in enumerate(update_cases)
    ]
    return cases


def _text_cases() -> list[dict[str, Any]]:
    texts = [
        "", "plain", "  padded  ", "\t\n\r\x0b\x0c ends \x1c\x1d\x1e\x1f", "\x85next\xa0",
        "\u1680\u2000\u200a\u2028\u2029\u202f\u205f\u3000x\u3000", "\u200bzero\u200b",
        "\ufeffbom", "it's", 'say "hi"', "it's \"both\"", "back\\slash", "tab\there",
        "line\nbreak\rreturn", "\x00\x01\x7f\x80\x9f\xa0\xad", "caf\u00e9 \u4e2d\u6587",
        "\U0001f600 smile \U0001f468\u200d\U0001f469", "\ue000\ufffe\uffff",
        "\U0001f600" * 4, "a\U0001f600b", "\u2028\u2029", "\u0600\u061c\u06dd\u070f\u180e",
        "\U000e0001\U000f0000\U0010ffff\U0001fffe", "x" * 9, "\u00ff\u0100\u00b5\u00d7",
        "\u034f\u115f\u3164\uffa0", "\u00a1\u00ac\u00ae", "\U00011000\U000110bd\U0001d173",
        "\u2060\u2064\u2066\u206f\u2070", "\ufff9\ufffb\ufffc\ufffd", " ~",
    ]
    cases = [case(f"text {index}", "text", {"text": text}) for index, text in enumerate(texts)]
    cases.append(case("float repr", "float_repr", {"values": [
        0, 1, -1, 0.5, -0.25, 0.1, 1e-05, 0.0001, 0.00012345, 1e16, 1e15, 9999999999999998.0,
        1.2345678901234568e17, 1e22, 1e-7, 123456.789, 5e-324, 1.7976931348623157e308, 2.5,
        100.0, 0.30000000000000004, 1 / 3, 2e-05, 1.5e-05, 123456789012345680.0, 1e100, -1e-10,
        0.001, 0.01, 12345678.9, 4.35, 0.07, 1e21, 1.1e16, 99999999999999990.0, -0.0,
    ]}))
    cases.append(case("float map repr", "float_map_repr",
                      {"value": {"fear": 0.5, "it's": 1, 'q"': -0.25, "tab\t": 1e-05}}))
    cases.append(case("empty float map repr", "float_map_repr", {"value": {}}))
    documents = [
        "{}", "[]", '""', "0", "-0", "1.5", "-1.5e3", "1E+2", "1e-2", "true", "false", "null",
        "NaN", "Infinity", "-Infinity", "-NaN", "nan", "1e999", "-1e999", " \t\n\r{} \t\n\r",
        '{"a":1,"a":2}', '{"a":{"b":[1,2,{"c":null}]}}', '"\\u00e9\\n\\t\\"\\\\\\/\\b\\f\\r"',
        '"\\ud83d\\ude00"', '"\\ud83d"', '"\\ude00\\ud83d"', '"\\ud83dx"', '"\\uD83D\\uDE00"',
        '"line\nbreak\ttab\x00nul\x1f"', "01", "1.", ".5", "+1", "0x10", "[1,]", '{"a":1,}',
        "{} x", "\ufeff{}", "'a'", '"\\x41"', '"\\u12"', '"\\u12g4"', '"\\"', '"open', "",
        " ", "{", "[", '{"a"}', '{"a":}', "{a:1}", '{"a":1 "b":2}', "[1 2]", "\x0c{}",
        "\xa0{}", "12345678901234567890", "-9223372036854775808", "9223372036854775807",
        "9223372036854775808", "1.0", "100", "1e2", "0.1", "-0.0", "0e0", "1E5", "1e+", "1e",
        "-", "--1", "tru", "nul", "truex", "[true,false,null]", '{"":""}', '{"a":[]}',
        '{"\\u0061":1}', "[[[[[[[[[[1]]]]]]]]]]", "2.5e-3", "123456789.123456789", '"\x7f"',
        '"\\u0000"', "[1,2", "[,1]", "{,}", '{"a":1,,"b":2}', "[1,,2]", '"a" "b"', "1 2",
        "Infinityx", "-Infinit", "0.", "0.e1", "0e", "00", "-01", "-0.5", "1.5E-10",
        '{"narration":"A bell rings.","proposals":[{"type":"npc_state","updates":{}}]}',
        "9007199254740993", "[" * 60 + "]" * 60, "0.1e1", "1e1.5", '"\\u00E9"',
        '"\\U00e9"', '["\\ud800\\udc00","\\udbff\\udfff"]', '{"a":NaN}', "[Infinity,-Infinity]",
        "\"tab\\\there\"", '"\u00e9"', '"\U0001f600"', "true ", " null", "\ttrue\n", "[ 1 , 2 ]",
        '{ "a" : 1 }', "\r\n[]\r\n", "\x0b[]", "\u2028[]", "[]\x00", "1e309", "-1e309", "1e-400",
    ]
    cases += [
        case(f"json {index}", "json_loads", {"text": text}) for index, text in enumerate(documents)
    ]
    seeds: list[Any] = [
        "0", "1", "-1", "42", "-42", "2", "7", "123456789", "4294967295", "4294967296",
        "4294967297", "9223372036854775807", "-9223372036854775808", "18446744073709551621",
        "123456789012345678901234567890", "2147483648", "65536", "999999999999", "19650218",
        str(2**96 + 12345), str(2**4000), "5489",
    ]
    cases += [
        case(f"random seed {seed}", "randints", {"seed": seed, "count": 40}) for seed in seeds
    ]
    cases.append(case("random 700 draws", "randints", {"seed": "3", "count": 700}))
    for low, high in ((1, 6), (0, 1), (5, 5), (1, 100), (-3, 3), (1, 1000), (0, 255)):
        cases.append(case(f"random {low} to {high}", "randints",
                          {"seed": "11", "count": 30, "low": low, "high": high}))
    return cases


def _context_cases() -> list[dict[str, Any]]:
    base = {"campaign": CAMPAIGN, "user": USER, "npc": NPC}
    with_state = {**CAMPAIGN, "primary_npc_state": NPC_STATE}
    settings = {"story_tone": "Grim", "world_rules": "Low magic", "custom_instructions": "Short.",
                "content_boundaries": "No gore."}
    odd_state = {
        "character_id": NPC_ID,
        "emotions": {"it's": 1, 'say "hi"': -1, "both ' \"": 0, "tab\t": 0.1, "caf\u00e9": 1e-05,
                     "\x7f": 0.30000000000000004, "\U0001f600": -0.0, "big": 1e16, "huge": 1e17},
    }
    return [
        case("no state, no scene", "context.assemble", {**base, "instructions": INSTRUCTIONS}),
        case("npc state", "context.assemble",
             {**base, "campaign": with_state, "instructions": INSTRUCTIONS,
              "scene_context": "Scene: The docks"}),
        case("empty npc state", "context.assemble",
             {**base, "campaign": {**CAMPAIGN, "primary_npc_state": {"character_id": NPC_ID}},
              "instructions": INSTRUCTIONS}),
        case("emotions print as Python prints them", "context.assemble",
             {**base, "campaign": {**CAMPAIGN, "primary_npc_state": odd_state},
              "instructions": INSTRUCTIONS}),
        case("campaign settings", "context.assemble",
             {**base, "campaign": {**CAMPAIGN, "prompt_settings": settings},
              "instructions": INSTRUCTIONS}),
        case("empty layers are left out", "context.assemble",
             {"campaign": {**CAMPAIGN, "premise": ""},
              "user": {**USER, "description": ""}, "npc": {**NPC, "description": ""},
              "instructions": {"engine": "E", "sx5": "", "rules": "", "safety": ""}}),
        case("load: plain", "context.load", {**base, "sx5": "SX-5 text"}),
        case("load: scene and beat", "context.load",
             {**base, "campaign": {**with_state, "prompt_settings": settings},
              "scene": SCENE, "beat": BEAT, "sx5": "SX-5 text"}),
        case("load: scene only", "context.load", {**base, "scene": SCENE, "sx5": "S"}),
        case("load: beat only", "context.load", {**base, "beat": BEAT, "sx5": "S"}),
        case("load: scene without objective", "context.load",
             {**base, "scene": {"id": uid(30), "title": "Docks"}, "sx5": "S"}),
        case("load: no player character", "context.load", {**base, "user": None}),
        case("load: no npc", "context.load", {**base, "npc": None}),
        case("load: player character has the npc role", "context.load",
             {**base, "user": {**USER, "role": "npc"}}),
        case("load: npc has the user role", "context.load",
             {**base, "npc": {**NPC, "role": "user"}}),
        case("load: both missing", "context.load", {"campaign": CAMPAIGN}),
        case("turn prompt", "context.turn_prompt",
             {**base, "sx5": "SX-5 text", "player_input": "Open the gate"}),
        case("turn prompt with history", "context.turn_prompt",
             {**base, "sx5": "SX-5 text", "player_input": "Open the gate",
              "history": {"recap": "Earlier.", "recent": ["Player: a\nNarrator: b"]}}),
        case("turn prompt with empty history", "context.turn_prompt",
             {**base, "sx5": "S", "player_input": "look", "history": {}}),
        case("turn prompt without context", "context.turn_prompt",
             {"campaign": {**CAMPAIGN, "title": "T", "premise": ""},
              "user": {**USER, "name": "U", "description": ""},
              "npc": {**NPC, "name": "N", "description": ""}, "sx5": "", "player_input": "x"}),
    ]


def _history_cases() -> list[dict[str, Any]]:
    few = [turn(1, "Open the gate", "It opens."), turn(2, "Walk in", "The yard is empty.")]
    many = [turn(n, f"Action {n}", f"Result {n}.") for n in range(1, 13)]
    long = [turn(n, f"Action {n}", "word " * 600) for n in range(1, 6)]
    emoji = [turn(1, "look", "\U0001f600" * 50), turn(2, "wait", "\u00e9" * 50)]
    base = {"campaign": CAMPAIGN}
    return [
        case("no turns", "history.from_turns", {**base, "turns": []}),
        case("two turns", "history.from_turns", {**base, "turns": few}),
        case("twelve turns: eight quoted, four in the recap", "history.from_turns",
             {**base, "turns": many}),
        case("long turns fill the budget", "history.from_turns", {**base, "turns": long}),
        case("the latest turn alone is over budget", "history.from_turns",
             {**base, "turns": few, "budget": 5}),
        case("the budget is used exactly", "history.from_turns",
             {**base, "turns": few, "budget": 16}),
        case("a budget of one token", "history.from_turns", {**base, "turns": few, "budget": 1}),
        *[case(f"one turn of {22 + n} characters in ten tokens", "history.from_turns",
               {**base, "turns": [turn(1, "look", "n" * n)], "budget": 10})
          for n in range(15, 22)],
        *[case(f"a recap of {n} characters in what is left", "history.from_turns",
               {**base, "turns": [turn(1, "a", "r" * n), turn(2, "look", "ok")],
                "turn_limit": 1, "budget": 16})
          for n in range(36, 46)],
        case("recap is cut to what is left", "history.from_turns",
             {**base, "turns": many, "budget": 60}),
        case("no turn limit: every turn is quoted", "history.from_turns",
             {**base, "turns": many, "turn_limit": 0}),
        case("a turn limit below zero leaves out the oldest", "history.from_turns",
             {**base, "turns": many, "turn_limit": -1}),
        case("a turn limit further below zero than there are turns", "history.from_turns",
             {**base, "turns": few, "turn_limit": -5}),
        case("turn limit of two", "history.from_turns",
             {**base, "turns": many, "turn_limit": 2}),
        case("turn limit of one, small budget", "history.from_turns",
             {**base, "turns": many, "turn_limit": 1, "budget": 20}),
        case("counts characters, not UTF-16 units", "history.from_turns",
             {**base, "turns": emoji, "budget": 20}),
        case("emoji cut", "history.from_turns", {**base, "turns": emoji, "budget": 9}),
        case("older turns with no narration", "history.from_turns",
             {**base, "turns": [turn(1, "look", ""), turn(2, "wait", "   "), *few],
              "turn_limit": 2}),
        case("sixty turns", "history.from_turns",
             {**base, "turns": [turn(n % 60, f"A{n}", f"R{n}.", id=uid(1000 + n))
                                for n in range(60)]}),
        case("a turn of another campaign is in the recap", "history.from_turns",
             {**base, "turns": [{**few[0], "campaign_id": uid(99)}, few[1]], "turn_limit": 1}),
    ]


def _output_cases() -> list[dict[str, Any]]:
    replies = [
        "A bell rings.",
        "",
        "   ",
        '{"narration":"A bell rings.","proposals":[]}',
        '{"narration":"A bell rings."}',
        '  \n{"narration": "A bell rings.", "proposals": [{"type": "npc_state", "updates": {}}]}\n',
        '```json\n{"narration":"A bell rings.","proposals":[]}\n```',
        '```\n{"narration":"A bell rings."}\n```\n',
        '```json\n{"narration":"A bell rings."}',
        '```json {"narration":"A bell rings."}```',
        "```\nA bell rings.\n```",
        "```",
        "```json",
        '```json\n\n  {"narration":"x"}  \n```  ',
        '```json\n{"narration":"x"}\n``` trailing',
        '{"narration":"x"}```',
        '{"narration":""}',
        '{"narration":"   "}',
        '{"narration":5}',
        '{"narration":null}',
        '{"proposals":[]}',
        '{"narration":"x","proposals":{}}',
        '{"narration":"x","proposals":[1]}',
        '{"narration":"x","proposals":null}',
        '{"narration":"x","proposals":[{}, {"a":1}]}',
        '{"narration":"x","extra":true}',
        '{"narration":"first","narration":"second"}',
        '{"narration":"x"',
        '{"narration":"x"} trailing',
        "{not json}",
        "[1,2]",
        '"just a string"',
        "42",
        'Sure! {"narration":"x"}',
        '{"narration":"line\nbreak\ttab"}',
        '{"narration":"\\ud83d\\ude00 \\u00e9 \\"quoted\\""}',
        '{"narration":"x","proposals":[{"type":"npc_state","updates":{"emotions":{"fear":NaN}}}]}',
        '{"narration":"\u00a0x\u00a0"}',
        '{"narration":"\x1f"}',
        '\x1f{"narration":"x"}\x1f',
        '\u00a0{"narration":"x"}',
        '\ufeff{"narration":"x"}',
        '{"narration":"x","proposals":[]}{"narration":"y"}',
        "{" * 5000,
        '```json\r\n{"narration":"x"}\r\n```',
        '`` `\n{"narration":"x"}',
        '````\n{"narration":"x"}\n````',
        '{"narration":"x","proposals":[[]]}',
        '{"Narration":"x"}',
        '{"narration":"\\u0020"}',
    ]
    cases = [case(f"parse {index}", "output.parse", {"raw": raw})
             for index, raw in enumerate(replies)]
    structured = '{"narration":"The gate \\"groans\\" open.\\nRain falls.","proposals":[]}'
    emoji = '{"narration":"Smile \\ud83d\\ude00 and caf\\u00e9 \U0001f600!","proposals":[]}'
    nested = '{"meta":{"narration":"hidden"},"list":["narration",":"],"narration":"shown","x":1}'
    streams: list[tuple[str, list[str]]] = [
        ("plain text", ["A bell ", "rings."]),
        ("plain after spaces", ["  ", "\n", "A bell"]),
        ("only spaces", ["  ", "\n"]),
        ("nothing", []),
        ("empty chunks", ["", "", "A", ""]),
        ("structured, whole", [structured]),
        ("structured, by character", list(structured)),
        ("structured, by threes", [structured[i:i + 3] for i in range(0, len(structured), 3)]),
        ("emoji escapes, by character", list(emoji)),
        ("emoji escapes, by fives", [emoji[i:i + 5] for i in range(0, len(emoji), 5)]),
        ("emoji escapes, by sevens", [emoji[i:i + 7] for i in range(0, len(emoji), 7)]),
        ("narration is not the first key", list(nested)),
        ("nested keys, whole", [nested]),
        ("fenced, whole", ['```json\n{"narration":"x y"}\n```']),
        ("fenced, by character", list('```json\n{"narration":"x y"}\n```')),
        ("fence then text", ["```", "\nA bell rings.\n```"]),
        ("fence never finishes its line", ["``", "`json"]),
        ("one backtick then text", ["`", "quoted` text"]),
        ("fence, blank lines, object", ["```\n", "\n  ", '{"narration":"x"}']),
        ("object after spaces", [" \n\t", '{"narration"', ':"x"}']),
        ("no narration key", ['{"proposals":[],', '"other":"x"}']),
        ("narration is a number", ['{"narration":5,"other":"x"}']),
        ("narration is an object", ['{"narration":{"narration":"inner"},"b":"c"}']),
        ("duplicate narration", ['{"narration":"first",', '"narration":"second"}']),
        ("text after the narration", ['{"narration":"x"', ',"proposals":[{"reason":"y"}]} tail']),
        ("unfinished narration", ['{"narration":"The gate']),
        ("unfinished escape", ['{"narration":"x\\']),
        ("unfinished unicode escape", ['{"narration":"x\\u00']),
        ("high surrogate waits for its pair", ['{"narration":"x\\ud83d', '\\ude00"}']),
        ("high surrogate with no pair", ['{"narration":"x\\ud83d', 'y"}']),
        ("high surrogate ends the narration", ['{"narration":"x\\ud83d"', "}"]),
        ("invalid escape", ['{"narration":"a\\xb', 'c"}']),
        ("invalid escape, long tail", ['{"narration":"a\\x' + "b" * 20, '"}']),
        ("invalid escape before emoji", ['{"narration":"ab\\x' + "\U0001f600" * 8]),
        ("invalid escape before many emoji", ['{"narration":"ab\\x' + "\U0001f600" * 12]),
        ("raw control characters", ['{"narration":"a\nb\tc"}']),
        ("colon and comma in strings", ['{"a:b":"c,d","narration":"e:f,g"}']),
        ("key narration inside an array", ['["narration","x"]']),
        ("space around the colon", ['{ "narration" \n : \t "spaced" }']),
        ("escaped quote at a chunk edge", ['{"narration":"a\\', '"b"}']),
        ("escaped backslash before the quote", ['{"narration":"a\\\\"', ',"x":1}']),
        ("value follows another top-level value", ['{"a":1,"narration":"x"}']),
        ("narration key then a nested value", ['{"narration":["x"],"b":"y"}']),
        ("nbsp before the object is plain text", ['\u00a0{"narration":"x"}']),
        ("unit separator before the object", ['\x1f{"narration":"x"}']),
        ("astral text outside strings", ['{\U0001f600"narration":"x"}']),
        ("fence line with a carriage return", ['```json\r\n{"narration":"x"}']),
        ("two objects", ['{"narration":"x"}{"narration":"y"}']),
        ("empty narration", ['{"narration":""}']),
        ("emoji narration, raw, by character", list('{"narration":"\U0001f600\U0001f600"}')),
        ("key with an escape", ['{"narr\\u0061tion":"x","narration":"y"}']),
        ("deep close then narration", ['{"a":{"b":[{}]},"narration":"z"}']),
        ("unbalanced close", ['}{"narration":"x"}']),
    ]
    cases += [case(f"stream: {name}", "output.stream", {"chunks": chunks})
              for name, chunks in streams]
    return cases


def _turn_cases() -> list[dict[str, Any]]:
    def build(name: str, raw: str, shown: str, **fields: Any) -> dict[str, Any]:
        return case(name, "turns.build", {"campaign": CAMPAIGN, "player_input": "look",
                                          "turn_id": uid(101), "raw": raw, "shown": shown,
                                          **fields})

    def reply(*proposals: Any, narration: str = "A bell rings.") -> str:
        return json.dumps({"narration": narration, "proposals": list(proposals)})

    def proposal(updates: Any, **fields: Any) -> dict[str, Any]:
        return {"id": uid(60), "type": "npc_state", "payload": updates, **fields}

    def apply(name: str, proposals: list[Any], **fields: Any) -> dict[str, Any]:
        return case(name, "turns.apply",
                    {"turn": turn(1, "look", "n", proposed_updates=proposals),
                     "campaign": {**CAMPAIGN, "primary_npc_state": NPC_STATE}, **fields})

    check = {"check_kind": "skill", "ability": "dexterity", "ability_score": 14, "dc": 12,
             "seed": 42}
    return [
        build("plain narration", "A bell rings.", "A bell rings."),
        build("structured", reply(), "A bell rings."),
        build("new turn id", reply(), "A bell rings.", turn_id=None),
        build("proposals", reply({"type": "npc_state", "updates": {"goals": ["Run"]},
                                 "reason": "The bell."}, {"type": "other", "data": 5}),
              "A bell rings."),
        build("shown text differs", reply(), "A bell"),
        build("duplicate narration key", '{"narration":"a","narration":"b"}', "a"),
        build("invalid proposal", reply({"type": ""}), "A bell rings."),
        build("proposal with unknown field", reply({"type": "npc_state", "mood": 1}),
              "A bell rings."),
        build("unreadable reply", '{"narration":', ""),
        build("narration is trimmed when saved", reply(narration="  A bell rings.  "),
              "  A bell rings.  "),
        build("player input is trimmed", "ok", "ok", player_input="  look  "),
        build("blank player input", "ok", "ok", player_input="   "),
        build("empty reply", "", ""),
        build("narration with half a surrogate pair", '{"narration":"a' + chr(92) + 'ud83d"}',
              "a" + chr(0xD83D)),
        build("proposal text with half a surrogate pair",
              '{"narration":"a","proposals":[{"type":"npc_state","updates":{"goals":["' + chr(92)
              + 'ud83d"]},"reason":"' + chr(92) + 'ude00"}]}', "a"),
        apply("no proposals", []),
        apply("no state yet", [proposal({"goals": ["Run"]})],
              campaign=CAMPAIGN),
        apply("one proposal", [proposal({"emotions": {"fear": 1}, "goals": ["Run"]},
                                        reason="The bell.")]),
        apply("proposal with no reason", [proposal({"knowledge": ["k"]})]),
        apply("memory is added", [proposal({"memory": {"content": "Saw the fire",
                                                       "visibility": "player"}})]),
        apply("two proposals and one skipped",
              [proposal({"goals": ["Run"]}),
               {"id": uid(61), "type": "world", "payload": {"x": 1}},
               {"id": uid(62), "type": "npc_state", "payload": {"goals": ["Hide"]},
                "source": "director", "reason": "Second thoughts."}]),
        apply("empty updates still count", [proposal({})]),
        apply("out of range", [proposal({"emotions": {"fear": 2}})]),
        apply("unknown field", [proposal({"mood": "grim"})]),
        apply("null field", [proposal({"goals": None})]),
        apply("first is applied, second is rejected",
              [proposal({"goals": ["Run"]}), {"id": uid(61), "type": "npc_state",
                                              "payload": {"goals": [""]}}]),
        apply("rule checks", [], rule_checks=[check, {**check, "advantage": "advantage"},
                                              {**check, "seed": 7, "proficient": True,
                                               "proficiency_bonus": 3, "other_modifier": -2}]),
        apply("proposal and rule check", [proposal({"goals": ["Run"]})], rule_checks=[check]),
    ]


def _engine_cases() -> list[dict[str, Any]]:
    def transition(name: str, status: str, target: str, **fields: Any) -> dict[str, Any]:
        return case(f"transition: {name}", "beats.transition",
                    {"beat": {**BEAT, "status": status}, "target_status": target,
                     "source": "player", "reason": "The scene moved on.", **fields})

    statuses = ["planned", "active", "completed", "skipped", "invalidated", "replaced"]
    cases = [
        transition(f"{status} to {target}", status, target)
        for status in statuses for target in statuses
    ]
    cases += [
        transition("blank source", "planned", "active", source="   "),
        transition("blank reason", "planned", "active", reason="\t"),
        transition("unit separator is blank", "planned", "active", source="\x1f"),
        transition("blank source is checked before the transition", "completed", "active",
                   source=""),
        transition("source too long", "planned", "active", source="s" * 101),
        transition("reason is trimmed", "planned", "active", reason="  go  "),
        transition("outline version and related beat", "active", "replaced", outline_version=3,
                   related_beat_id=uid(41)),
        transition("outline version zero", "planned", "active", outline_version=0),
        case("transition: history is kept", "beats.transition",
             {"beat": {**BEAT, "status": "active", "revision_reason": "old",
                       "transition_history": [{"from_status": "planned", "to_status": "active",
                                               "source": "s", "reason": "r", "created_at": T0}]},
              "target_status": "completed", "source": "player", "reason": "Done."}),
    ]

    check = {"check_kind": "skill", "ability": "dexterity", "skill_or_save": "stealth",
             "ability_score": 14, "dc": 12}
    for seed in (0, 1, 2, 3, 42, -42, 7, 99, 2**31, 2**32 + 5, 2**53 - 1, -(2**53 - 1)):
        for advantage in ("normal", "advantage", "disadvantage"):
            cases.append(case(f"check seed {seed} {advantage}", "rules.resolve",
                              {"request": {**check, "seed": seed, "advantage": advantage}}))
    for dc in range(1, 26):  # Seed 5 totals somewhere in here: a tie succeeds.
        cases.append(case(f"check: dc {dc} against one roll", "rules.resolve",
                          {"request": {**check, "seed": 5, "dc": dc}}))
    for score in (1, 2, 9, 10, 11, 12, 29, 30):
        cases.append(case(f"ability score {score}", "rules.resolve",
                          {"request": {**check, "seed": 5, "ability_score": score}}))
    cases += [
        case("check: proficient", "rules.resolve",
             {"request": {**check, "seed": 5, "proficient": True, "proficiency_bonus": 4}}),
        case("check: bonus without proficiency", "rules.resolve",
             {"request": {**check, "seed": 5, "proficiency_bonus": 4}}),
        case("check: negative modifier", "rules.resolve",
             {"request": {**check, "seed": 5, "other_modifier": -7, "check_kind": "saving_throw"}}),
        case("check: dc zero", "rules.resolve", {"request": {**check, "seed": 5, "dc": 0}}),
        case("check: dc hundred", "rules.resolve", {"request": {**check, "seed": 5, "dc": 100}}),
        case("check: ability check", "rules.resolve",
             {"request": {"check_kind": "ability", "ability": " strength ", "ability_score": 8,
                          "dc": 10, "seed": 12}}),
        case("check: invalid request", "rules.resolve", {"request": {**check, "dc": 101}}),
    ]

    state = {"hit_points_current": 7, "hit_points_maximum": 10, "conditions": ["prone"]}

    def change(name: str, change_type: str, state: dict[str, Any] = state,
               **fields: Any) -> dict[str, Any]:
        return case(f"mechanics: {name}", "mechanics.apply",
                    {"state": state, "change": {"change_type": change_type, "source": "rules",
                                                "reason": "A hit.", **fields}})

    cases += [
        change("damage", "damage", amount=3),
        change("damage stops at zero", "damage", amount=30),
        change("damage of zero", "damage", amount=0),
        change("negative damage", "damage", amount=-1),
        change("damage without hit points", "damage", {}, amount=1),
        change("damage without a maximum", "damage", {"hit_points_current": 5}, amount=2),
        change("healing", "healing", amount=2),
        change("healing stops at the maximum", "healing", amount=30),
        change("negative healing", "healing", amount=-1),
        change("healing without a maximum", "healing", {"hit_points_current": 5}, amount=1),
        change("healing without hit points", "healing", {"hit_points_maximum": 5}, amount=1),
        change("condition added", "condition_added", condition=" stunned "),
        change("condition already there", "condition_added", condition="prone"),
        change("condition removed", "condition_removed", condition="prone"),
        change("condition already gone", "condition_removed", condition="stunned"),
        change("condition missing", "condition_added"),
        change("condition blank", "condition_removed", condition="  \x1f "),
        change("blank source", "damage", amount=1, source=" "),
        change("blank reason", "damage", amount=1, reason=""),
        change("blank source is checked before the amount", "damage", amount=-1, source=""),
        change("source too long", "damage", amount=1, source="s" * 101),
        change("reason too long", "healing", amount=1, reason="r" * 2001),
        change("source is trimmed", "damage", amount=1, source=" rules ", reason=" hit "),
        change("history is kept", "damage",
               {**state, "audit_history": [{"change_type": "healing", "amount": 1,
                                            "source": "s", "reason": "r", "created_at": T0}]},
               amount=1),
        change("every copy of a condition is removed", "condition_removed",
               {"conditions": ["prone", "stunned", "prone"]}, condition="prone"),
    ]

    def npc(name: str, updates: Any, state: dict[str, Any] = NPC_STATE,
            **fields: Any) -> dict[str, Any]:
        return case(f"npc: {name}", "npc.apply",
                    {"state": state,
                     "proposal": {"id": uid(70), "updates": updates, "source": "llm",
                                  "reason": "The scene.", "status": "approved",
                                  "created_at": T0, **fields}})

    cases += [
        npc("no updates", {}),
        npc("emotions replace the old ones", {"emotions": {"calm": 0.75}}),
        npc("every list field", {"goals": ["Run"], "knowledge": [" k "], "private_notes": ["n"],
                                 "relationships": {"player": -0.5}}),
        npc("memory", {"memory": {"content": "Saw the fire", "visibility": "player"}}),
        npc("memory with its own id", {"memory": {"id": uid(71), "content": "x",
                                                  "created_at": T0, "importance": 1}}),
        npc("empty lists clear fields", {"goals": [], "emotions": {}}),
        npc("pending", {"goals": ["Run"]}, status="pending"),
        npc("rejected", {"goals": ["Run"]}, status="rejected"),
        npc("out of range", {"emotions": {"fear": 1.5}}),
        npc("unknown field", {"mood": "grim"}),
        npc("unknown nested field", {"memory": {"content": "x", "extra": 1}}),
        npc("null fields", {"goals": None, "emotions": None}),
        npc("several problems", {"emotions": {"fear": 2, "hope": "x"}, "goals": [""],
                                 "mood": 1, "memory": {}}),
        npc("key with a quote is named", {"it's": None, 'say "x"': None}),
        npc("empty state", {"goals": ["Run"]}, {"character_id": NPC_ID}),
        npc("second proposal", {"goals": ["Hide"]},
            {**NPC_STATE, "update_history": [{"id": uid(69), "updates": {"goals": ["Run"]},
                                              "source": "llm", "reason": "r",
                                              "status": "approved", "created_at": T0}]}),
        npc("padded keys", {"emotions": {" fear ": 0.5}}),
        npc("string numbers", {"emotions": {"fear": "0.5"}, "relationships": {"x": True}}),
        npc("wrong shapes", {"emotions": [], "goals": {}, "memory": []}),
    ]

    turns = [turn(1, "Open the gate", "It opens."),
             turn(2, "Roll", "", rules_results=[{
                 "check_kind": "ability", "ability": "strength", "explanation": "e",
                 "breakdown": {"rolls": [3], "selected_roll": 3, "ability_modifier": 0,
                               "total": 3, "dc": 10, "success": False}}]),
             turn(3, "Talk", "  Edrin nods.  ", applied_update_ids=[uid(60)],
                  rules_results=[])]
    base = {"campaign": CAMPAIGN}
    cases += [
        case("recap: no turns", "continuity.generate", {**base, "turns": []}),
        case("recap: turns", "continuity.generate", {**base, "turns": turns}),
        case("recap: active beat and npc state", "continuity.generate",
             {**base, "turns": turns, "active_beat": {**BEAT, "status": "active"},
              "npc_state": NPC_STATE}),
        case("recap: planned beat", "continuity.generate",
             {**base, "turns": turns[:1], "active_beat": BEAT}),
        case("recap: finished beat", "continuity.generate",
             {**base, "turns": turns[:1], "active_beat": {**BEAT, "status": "completed"}}),
        case("recap: another campaign's turn", "continuity.generate",
             {**base, "turns": [turns[0], {**turns[1], "campaign_id": uid(99)}]}),
        case("recap: long input and narration", "continuity.generate",
             {**base, "turns": [turn(1, "p" * 300, "n" * 2500),
                                turn(2, "\U0001f600" * 250, "\U0001f600" * 2100)]}),
        case("recap: sixty turns keeps fifty", "continuity.generate",
             {**base, "turns": [turn(n % 60, f"A{n}", f"R{n}.", id=uid(1000 + n))
                                for n in range(60)]}),
        case("recap: old turn of another campaign is ignored", "continuity.generate",
             {**base, "turns": [{**turns[0], "campaign_id": uid(99)},
                                *[turn(n % 60, "a", "b", id=uid(1000 + n)) for n in range(50)]]}),
        case("recap: narration of unit separators", "continuity.generate",
             {**base, "turns": [turn(1, "look", "\x1f\x1f")]}),
    ]

    cases += [
        case("pacing: active beat", "pacing.suggest",
             {"scene": SCENE, "beat": {**BEAT, "status": "active"}}),
        case("pacing: planned beat", "pacing.suggest", {"scene": SCENE, "beat": BEAT}),
        case("pacing: no scene", "pacing.suggest", {"beat": BEAT}),
        case("pacing: no beat", "pacing.suggest", {"scene": SCENE}),
        case("pacing: message too long", "pacing.suggest",
             {"scene": SCENE, "beat": {**BEAT, "objective": "o" * 1000}}),
    ]
    cases += [
        case(f"pacing: {status} beat", "pacing.suggest",
             {"scene": SCENE, "beat": {**BEAT, "status": status}})
        for status in statuses[2:]
    ]

    request = {"mode": "guided", "brief": "Reach the harbour."}
    draft = {"campaign_id": CAMPAIGN_ID, "mode": "guided", "brief": "b",
             "acts": [{"id": uid(50), "title": "Act", "scene_ids": [uid(30)]}],
             "scenes": [SCENE], "beats": [BEAT]}
    cases += [
        case("outline prompt", "outline.prompt", {**base, "request": request}),
        case("outline prompt: constraints", "outline.prompt",
             {**base, "request": {**request, "mode": "freeform", "act_count": 3,
                                  "constraints": ["No deaths", " Keep it short "]}}),
        case("outline prompt: surprise me", "outline.prompt",
             {**base, "request": {**request, "mode": "surprise_me", "campaign_id": uid(99)}}),
        case("outline: defaults", "outline.generate", {**base, "request": request}),
        case("outline: one of each", "outline.generate",
             {**base, "request": {**request, "scenes_per_act": 1, "beats_per_scene": 1}}),
        case("outline: larger", "outline.generate",
             {**base, "request": {**request, "mode": "surprise_me", "act_count": 2,
                                  "scenes_per_act": 3, "beats_per_scene": 2}}),
        case("outline: the campaign's id wins", "outline.generate",
             {**base, "request": {**request, "campaign_id": uid(99)}}),
        case("outline: invalid request", "outline.generate",
             {**base, "request": {**request, "act_count": 0}}),
        case("outline change", "outline.with_change",
             {"draft": draft, "source": "player", "reason": "Reviewed."}),
        case("outline change with updates", "outline.with_change",
             {"draft": draft, "source": "player", "reason": "Accepted.",
              "updates": {"review_status": "accepted", "version": 2, "previous_version": 1}}),
        case("outline change to something an outline does not have", "outline.with_change",
             {"draft": draft, "source": "player", "reason": "Accepted.",
              "updates": {"zzz": 1, "version": 2, "previous_version": 1}}),
        case("outline change with a blank reason", "outline.with_change",
             {"draft": draft, "source": "player", "reason": " "}),
    ]
    return cases


def fixture_files() -> dict[str, list[dict[str, Any]]]:
    return {
        "constants": [case("constants", "constants")],
        "coercion": _coercion_cases(),
        "ids_and_times": _id_and_time_cases(),
        "models": _model_cases(),
        "text": _text_cases(),
        "context": _context_cases(),
        "history": _history_cases(),
        "turn_output": _output_cases(),
        "turns": _turn_cases(),
        "engines": _engine_cases(),
    }


def encode_cases(cases: list[dict[str, Any]]) -> str:
    """The cases as JSON, one to a line so a changed case is one changed line."""
    lines = ",\n".join(json.dumps(item, ensure_ascii=True) for item in cases)
    return '{"cases": [\n' + lines + "\n]}\n"


def main() -> None:
    FIXTURES.mkdir(parents=True, exist_ok=True)
    total = 0
    for name, cases in fixture_files().items():
        names = [item["name"] for item in cases]
        assert len(names) == len(set(names)), f"{name}: case names must be unique"
        for item in cases:
            item["expected"] = run_masked(item["op"], item["input"])
        (FIXTURES / f"{name}.json").write_text(
            encode_cases(cases), encoding="ascii", newline="\n"
        )
        total += len(cases)
    (FIXTURES / "schemas.json").write_text(
        json.dumps(describe_schemas(), indent=1) + "\n", encoding="ascii", newline="\n"
    )
    print(f"wrote {total} cases to {FIXTURES}")


if __name__ == "__main__":
    main()
