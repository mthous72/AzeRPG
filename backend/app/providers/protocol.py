from collections.abc import AsyncIterator
from typing import Protocol


class ProviderError(RuntimeError):
    """A provider failure whose message is safe to show the player.

    Messages must be fixed text written by us, never upstream response bodies.
    """


class LLMProvider(Protocol):
    def stream(self, prompt: str) -> AsyncIterator[str]:
        """Yield generated text chunks for a prompt."""
        ...
