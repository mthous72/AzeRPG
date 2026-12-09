import json
import logging
import time
from collections.abc import AsyncIterator, Callable
from typing import Any
from uuid import UUID, uuid4

from app.domain.errors import ConflictError, DomainError, UnavailableError
from app.domain.schemas import Campaign, NPCStateUpdates, Turn, TurnProposal
from app.observability import log_event
from app.providers.protocol import LLMProvider, ProviderError, TurnPrompt

logger = logging.getLogger("azerpg.turns")


class TurnGenerationError(RuntimeError):
    """Raised when a turn cannot be completed.

    The message is shown to the player. ``code`` is a stable identifier for
    logs (see docs/operations/observability.md).
    """

    def __init__(self, message: str, *, code: str = "turn_failed") -> None:
        super().__init__(message)
        self.code = code


class TurnContextError(DomainError):
    """The campaign's context for a turn cannot be loaded.

    Raised while building a turn's prompt, before the provider is called.
    The message is shown to the player; ``code`` is the turn error code. An
    unavailable framework is a 503; a missing character is the campaign's
    state, a 409.
    """

    CHARACTER_MISSING = "context_character_missing"
    SX5_UNAVAILABLE = "context_sx5_unavailable"

    code: str

    def __init__(self, message: str, *, code: str) -> None:
        super().__init__(message, code=code)
        self.status_code = (
            UnavailableError.status_code
            if code == self.SX5_UNAVAILABLE
            else ConflictError.status_code
        )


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
        self._expect_key = False
        self._awaiting_narration = False
        self._seen_colon = False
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
                if self._escape:
                    self._escape = False
                elif char == "\\":
                    self._escape = True
                elif char == '"':
                    self._closed = True
                    self._scan = index
                    return self._emit_narration(buffer[self._value_start : index], final=True)
            elif self._in_string:
                if self._escape:
                    self._escape = False
                elif char == "\\":
                    self._escape = True
                elif char == '"':
                    self._in_string = False
                    if self._depth == 1 and self._expect_key:
                        self._expect_key = False
                        key = buffer[self._string_start : index]
                        self._awaiting_narration = key == "narration"
                        self._seen_colon = False
            elif char == '"':
                if self._awaiting_narration and self._seen_colon and self._depth == 1:
                    self._value_start = index + 1
                else:
                    self._in_string = True
                    self._string_start = index + 1
                self._awaiting_narration = False
            elif char == ":" and self._awaiting_narration:
                self._seen_colon = True
            elif not char.isspace():
                self._awaiting_narration = False
                if char in "{[":
                    self._depth += 1
                    self._expect_key = char == "{" and self._depth == 1
                elif char in "}]":
                    self._depth -= 1
                elif char == "," and self._depth == 1:
                    self._expect_key = True
            index += 1
        self._scan = index
        if self._value_start is not None and not self._closed:
            return self._emit_narration(buffer[self._value_start : index], final=False)
        return ""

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


class TurnGenerator:
    def __init__(
        self,
        provider: LLMProvider,
        *,
        apply_turn: Callable[[Turn], Turn],
        prompt_builder: Callable[[Campaign, str], TurnPrompt],
    ) -> None:
        """Streams turns from ``provider``.

        ``prompt_builder`` builds each turn's prompt from the campaign's
        context; ``apply_turn`` saves a finished turn with its state changes.
        """
        self.provider = provider
        self.apply_turn = apply_turn
        self.prompt_builder = prompt_builder

    async def stream(
        self, campaign: Campaign, player_input: str, turn_id: UUID | None = None
    ) -> AsyncIterator[str]:
        """Yield narration for the player, then save the turn.

        Logs one ``turn_generation`` event when the turn ends, with its
        outcome, error code and duration, and nothing the player or model wrote.
        """
        started = time.perf_counter()
        outcome = "cancelled"
        error_code: str | None = None
        try:
            async for text in self._generate(campaign, player_input, turn_id):
                yield text
            outcome = "ok"
        except TurnGenerationError as exc:
            outcome, error_code = "error", exc.code
            raise
        except Exception:
            outcome, error_code = "error", "turn_unexpected"
            raise
        finally:
            log_event(
                logger,
                "turn_generation",
                level=logging.INFO if outcome == "ok" else logging.WARNING,
                operation="turn",
                provider=type(self.provider).__name__,
                outcome=outcome,
                error_code=error_code,
                duration_ms=round((time.perf_counter() - started) * 1000, 1),
            )

    async def _generate(
        self, campaign: Campaign, player_input: str, turn_id: UUID | None
    ) -> AsyncIterator[str]:
        chunks: list[str] = []
        visible = NarrationStream()
        # Built before the provider is called, so a campaign whose context
        # cannot be loaded is reported as that, not as a provider failure.
        try:
            prompt = self.prompt_builder(campaign, player_input)
        except TurnContextError as exc:
            raise TurnGenerationError(str(exc), code=exc.code) from exc
        try:
            async for chunk in self.provider.stream(prompt):
                chunks.append(chunk)
                text = visible.feed(chunk)
                if text:
                    yield text
        except ProviderError as exc:
            raise TurnGenerationError(str(exc), code=exc.code) from exc
        except TimeoutError as exc:
            raise TurnGenerationError(
                "The model did not reply in time. Try again.", code="provider_timeout"
            ) from exc
        except Exception as exc:
            raise TurnGenerationError(
                "The turn could not be generated. Try again.", code="provider_failed"
            ) from exc
        tail = visible.finish()
        if tail:
            yield tail
        if not chunks:
            raise TurnGenerationError(
                "The model returned an empty reply. Try again.", code="model_empty_reply"
            )
        narration, proposals = parse_provider_response("".join(chunks))
        if narration != visible.emitted:
            # For example a duplicated "narration" key: never save text
            # that differs from what the player was shown.
            raise TurnGenerationError(INVALID_OUTPUT_MESSAGE, code=INVALID_OUTPUT)
        try:
            proposed = [TurnProposal.model_validate(proposal) for proposal in proposals]
        except ValueError as exc:
            raise invalid_update(exc) from exc
        # Only the model's proposals are checked above. Failures while
        # applying the turn raise their own TurnGenerationError (an NPC
        # change the engine rejects is model_invalid_update); anything else
        # is unexpected and reported as turn_unexpected.
        self.apply_turn(
            Turn(
                id=turn_id or uuid4(),
                campaign_id=campaign.id,
                player_input=player_input,
                narration=narration,
                proposed_updates=proposed,
            )
        )


def invalid_update(exc: Exception) -> TurnGenerationError:
    """The error for a model proposal that failed validation.

    The exception can quote model output, so it is logged by type only and
    never sent to the client.
    """
    logger.warning("turn rejected: invalid model proposal (%s)", type(exc).__name__)
    return TurnGenerationError(
        "The model proposed a change that could not be applied. Try again.",
        code="model_invalid_update",
    )
