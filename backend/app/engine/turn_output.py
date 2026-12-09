"""The turn output contract, and parsing of what the model returns.

``STRUCTURED_OUTPUT_CONTRACT`` tells the model how to reply;
``parse_provider_response`` reads the whole reply and ``NarrationStream``
picks the player-visible narration out of it while it streams.
"""

import json
from enum import Enum, auto
from typing import Any

from app.domain.schemas import NPCStateUpdates
from app.engine.turn_errors import TurnGenerationError

# The fields a proposal may update, from the model that validates them.
_UPDATE_FIELDS = "\n".join(
    f'- "{name}": {field.description}' for name, field in NPCStateUpdates.model_fields.items()
)

# Appended to every turn prompt so models know how to return state proposals.
STRUCTURED_OUTPUT_CONTRACT = f"""\
Respond with exactly one JSON object and nothing else: no Markdown and no code fences.
Put "narration" first. It is the only text the player sees.
{{"narration": "<player-visible narration>", "proposals": [<zero or more proposals>]}}
Each proposal changes the primary NPC's state and is checked by the backend before it is applied:
{{"type": "npc_state", "updates": {{...}}, "reason": "<why the scene justifies it>"}}
Allowed "updates" fields, each optional:
{_UPDATE_FIELDS}
Never put director-only information in "narration". Use "proposals": [] when nothing changes."""

INVALID_OUTPUT = "model_invalid_output"
INVALID_OUTPUT_MESSAGE = "The model returned a reply that could not be read. Try again."

_FENCE = "```"


def _strip_code_fence(text: str) -> str:
    """Remove one Markdown code fence wrapped around the whole response, if any."""
    stripped = text.strip()
    if not stripped.startswith(_FENCE):
        return stripped
    _, _, body = stripped.partition("\n")
    body = body.rstrip()
    body = body.removesuffix(_FENCE)
    return body.strip()


def parse_provider_response(raw: str) -> tuple[str, list[dict[str, Any]]]:
    """Extract narration and structured proposals from a provider response.

    A response whose first non-space character is ``{`` (optionally inside a
    code fence) is structured: an object with a required ``narration`` string
    and an optional ``proposals`` list. Anything else, including JSON that is
    not an object, is plain narration and is kept exactly as received, so the
    saved narration always matches what was streamed to the player.
    """
    body = _strip_code_fence(raw)
    if not body.startswith("{"):
        return raw, []
    try:
        payload = json.loads(body, strict=False)
    except (ValueError, RecursionError) as exc:  # ValueError: invalid JSON or a number too long
        raise TurnGenerationError(INVALID_OUTPUT_MESSAGE, code=INVALID_OUTPUT) from exc
    narration = payload.get("narration") if isinstance(payload, dict) else None
    proposals = payload.get("proposals", []) if isinstance(payload, dict) else None
    if (
        not isinstance(narration, str)
        or not narration.strip()
        or not isinstance(proposals, list)
        or not all(isinstance(item, dict) for item in proposals)
    ):
        # Not an object, no narration, or proposals that are not objects.
        raise TurnGenerationError(INVALID_OUTPUT_MESSAGE, code=INVALID_OUTPUT)
    return narration, proposals


class _KeyState(Enum):
    """Where the scan is relative to the top-level ``narration`` key."""

    OTHER = auto()  # Not reading a top-level key.
    KEY = auto()  # The next top-level string is a key.
    NARRATION_KEY = auto()  # Just read the key "narration"; a colon is next.
    NARRATION_VALUE = auto()  # After "narration": the next string is the narration.


class NarrationStream:
    """Turn provider chunks into player-visible text as they arrive.

    Plain-text responses pass through unchanged. For a structured response only
    the decoded value of the top-level ``narration`` string is emitted; proposals
    and any other fields are never sent to the player.
    """

    # Longest escape that can be cut off at a chunk boundary: a surrogate pair.
    _MAX_PARTIAL_ESCAPE = len(r"\uD83D\uDE0")

    def __init__(self) -> None:
        self._buffer = ""
        self._mode: str | None = None  # "plain" or "structured"
        self._scan = 0
        self._depth = 0
        self._in_string = False
        self._escape = False
        self._string_start = 0
        self._key = _KeyState.OTHER
        self._value_start: int | None = None
        self._closed = False
        self.emitted = ""

    @property
    def structured(self) -> bool:
        return self._mode == "structured"

    def feed(self, chunk: str) -> str:
        self._buffer += chunk
        if self._mode is None:
            self._decide_mode()
            if self._mode is None:
                return ""
            if self._mode == "plain":
                return self._emit_plain(self._buffer)
        elif self._mode == "plain":
            return self._emit_plain(chunk)
        return self._advance()

    def finish(self) -> str:
        """Flush anything held back while the response format was undecided."""
        if self._mode is None:
            self._mode = "plain"
            return self._emit_plain(self._buffer)
        return ""

    def _emit_plain(self, text: str) -> str:
        self.emitted += text
        return text

    def _decide_mode(self) -> None:
        stripped = self._buffer.lstrip()
        if not stripped:
            return
        offset = len(self._buffer) - len(stripped)
        if stripped.startswith("{"):
            self._start_structured(offset)
        elif stripped.startswith(_FENCE) or _FENCE.startswith(stripped):
            if len(stripped) < len(_FENCE) or "\n" not in stripped:
                return  # Wait for the whole fence line.
            after_fence = stripped.index("\n") + 1
            body = stripped[after_fence:].lstrip()
            if not body:
                return
            if body.startswith("{"):
                self._start_structured(len(self._buffer) - len(body))
            else:
                self._mode = "plain"
        else:
            self._mode = "plain"

    def _start_structured(self, index: int) -> None:
        self._mode = "structured"
        self._scan = index


    def _advance(self) -> str:
        buffer = self._buffer
        index = self._scan
        while index < len(buffer) and not self._closed:
            char = buffer[index]
            if self._value_start is not None:
                if self._string_closes(char):
                    self._closed = True
                    self._scan = index
                    return self._emit_narration(buffer[self._value_start : index], final=True)
            elif self._in_string:
                if self._string_closes(char):
                    self._in_string = False
                    self._end_string(buffer[self._string_start : index])
            else:
                self._structure_step(char, index)
            index += 1
        self._scan = index
        if self._value_start is not None and not self._closed:
            return self._emit_narration(buffer[self._value_start : index], final=False)
        return ""

    def _string_closes(self, char: str) -> bool:
        """Step through one character inside a string; True if it ends the string."""
        if self._escape:
            self._escape = False
            return False
        if char == "\\":
            self._escape = True
            return False
        return char == '"'

    def _end_string(self, text: str) -> None:
        if self._depth == 1 and self._key is _KeyState.KEY:
            self._key = _KeyState.NARRATION_KEY if text == "narration" else _KeyState.OTHER

    def _open_string(self, start: int) -> None:
        if self._key is _KeyState.NARRATION_VALUE:
            self._value_start = start
            return
        self._in_string = True
        self._string_start = start
        if self._key is _KeyState.NARRATION_KEY:
            self._key = _KeyState.OTHER

    def _structure_step(self, char: str, index: int) -> None:
        """Step through one character outside any string."""
        if char == '"':
            self._open_string(index + 1)
        elif char == ":":
            if self._key is _KeyState.NARRATION_KEY:
                self._key = _KeyState.NARRATION_VALUE
        elif not char.isspace():
            if self._key in (_KeyState.NARRATION_KEY, _KeyState.NARRATION_VALUE):
                self._key = _KeyState.OTHER
            if char in "{[":
                self._depth += 1
                is_top = char == "{" and self._depth == 1
                self._key = _KeyState.KEY if is_top else _KeyState.OTHER
            elif char in "}]":
                self._depth -= 1
            elif char == "," and self._depth == 1:
                self._key = _KeyState.KEY

    def _emit_narration(self, raw: str, *, final: bool) -> str:
        # A chunk can end inside an escape sequence: decode the longest prefix
        # that is complete. Invalid escapes are left for the final parse to reject.
        decoded: str | None = None
        for cut in range(1 if final else self._MAX_PARTIAL_ESCAPE + 1):
            try:
                decoded = json.loads(f'"{raw[: len(raw) - cut]}"', strict=False)
                break
            except json.JSONDecodeError:
                continue
        if decoded is None:
            return ""
        if not final and decoded and "\ud800" <= decoded[-1] <= "\udbff":
            decoded = decoded[:-1]  # Wait for the low surrogate.
        delta = decoded[len(self.emitted) :]
        self.emitted = decoded
        return delta
