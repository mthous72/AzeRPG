import asyncio
from collections.abc import AsyncIterator

from app.providers.protocol import TurnPrompt


class MockLLMProviderError(RuntimeError):
    """Deterministic failure raised by the test provider."""


class MockLLMProvider:
    def __init__(
        self,
        response: str = "Mock response.",
        *,
        chunk_size: int | None = None,
        delay_seconds: float = 0,
        fail_after_chunks: int | None = None,
        failure: Exception | None = None,
        timeout: bool = False,
    ) -> None:
        if chunk_size is not None and chunk_size <= 0:
            raise ValueError("chunk_size must be positive")
        if delay_seconds < 0:
            raise ValueError("delay_seconds cannot be negative")
        if fail_after_chunks is not None and fail_after_chunks < 0:
            raise ValueError("fail_after_chunks cannot be negative")
        if timeout and failure is not None:
            raise ValueError("choose timeout or failure, not both")
        self.response = response
        self.chunk_size = chunk_size
        self.delay_seconds = delay_seconds
        self.fail_after_chunks = fail_after_chunks
        self.failure = failure
        self.timeout = timeout
        self.last_prompt: str | TurnPrompt | None = None

    async def stream(self, prompt: str | TurnPrompt) -> AsyncIterator[str]:
        self.last_prompt = prompt
        if self.failure is not None:
            raise self.failure
        if self.timeout:
            raise TimeoutError("mock provider timed out")
        chunks = self._chunks()
        for index, chunk in enumerate(chunks):
            if self.fail_after_chunks is not None and index >= self.fail_after_chunks:
                raise MockLLMProviderError("mock provider failed after configured chunks")
            if self.delay_seconds:
                await asyncio.sleep(self.delay_seconds)
            yield chunk

    def _chunks(self) -> list[str]:
        if self.chunk_size is not None:
            return [
                self.response[index : index + self.chunk_size]
                for index in range(0, len(self.response), self.chunk_size)
            ]
        return [f"{chunk} " for chunk in self.response.split()]
