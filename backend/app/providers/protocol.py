from collections.abc import AsyncIterator
from dataclasses import dataclass
from typing import Literal, Protocol


class ProviderError(RuntimeError):
    """A provider failure whose message is safe to show the player.

    Messages must be fixed text written by us, never upstream response bodies.
    """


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
