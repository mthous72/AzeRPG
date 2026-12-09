from collections.abc import AsyncIterator
from dataclasses import dataclass
from typing import Literal, Protocol

# A rough size for display: about four characters per token for English text.
CHARS_PER_TOKEN = 4


def estimate_tokens(text: str) -> int:
    """An approximate token count for `text`, at least 1."""
    return max(1, len(text) // CHARS_PER_TOKEN)


class ProviderError(RuntimeError):
    """A provider failure whose message is safe to show the player.

    Messages must be fixed text written by us, never upstream response bodies.
    ``code`` is a stable identifier for logs and dashboards (see
    docs/operations/observability.md); ``http_status`` is the upstream status,
    when there was one.
    """

    def __init__(
        self,
        message: str,
        *,
        code: str = "provider_error",
        http_status: int | None = None,
    ) -> None:
        super().__init__(message)
        self.code = code
        self.http_status = http_status


@dataclass(frozen=True)
class ChatMessage:
    role: Literal["system", "user"]
    content: str


@dataclass(frozen=True)
class ModelOverrides:
    """Model settings for one request, overriding the provider's defaults."""

    model: str
    temperature: float
    max_output_tokens: int


@dataclass(frozen=True)
class TurnPrompt:
    """A role-separated prompt (ADR-006).

    Protected layers travel as ``system`` messages; campaign context and player
    input are separate ``user`` messages, so they cannot pose as instructions.
    """

    messages: tuple[ChatMessage, ...]
    model: ModelOverrides | None = None

    @property
    def text(self) -> str:
        return "\n\n".join(f"<{message.role}>\n{message.content}" for message in self.messages)

    def __contains__(self, item: str) -> bool:
        return item in self.text

    def __str__(self) -> str:
        return self.text


class LLMProvider(Protocol):
    def stream(self, prompt: str | TurnPrompt) -> AsyncIterator[str]:
        """Yield generated text chunks for a prompt.

        A plain string is sent as a single user message.
        """
        ...
