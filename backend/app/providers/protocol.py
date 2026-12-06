from collections.abc import AsyncIterator
from typing import Protocol


class LLMProvider(Protocol):
    async def stream(self, prompt: str) -> AsyncIterator[str]:
        """Yield generated text chunks for a prompt."""
        ...
