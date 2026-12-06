import pytest

from app.providers.mock import MockLLMProvider


@pytest.mark.asyncio
async def test_mock_provider_streams_deterministic_chunks() -> None:
    chunks = [chunk async for chunk in MockLLMProvider("hello world").stream("prompt")]

    assert "".join(chunks) == "hello world "
