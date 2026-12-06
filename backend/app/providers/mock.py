from collections.abc import AsyncIterator


class MockLLMProvider:
    def __init__(self, response: str = "Mock response.") -> None:
        self.response = response

    async def stream(self, prompt: str) -> AsyncIterator[str]:
        del prompt
        for chunk in self.response.split():
            yield f"{chunk} "
