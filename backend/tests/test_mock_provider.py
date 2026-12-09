import pytest
from factories import user_prompt

from app.providers.mock import MockLLMProvider, MockLLMProviderError


@pytest.mark.asyncio
async def test_mock_provider_streams_deterministic_chunks() -> None:
    chunks = [chunk async for chunk in MockLLMProvider("hello world").stream(user_prompt("prompt"))]

    assert "".join(chunks) == "hello world "


@pytest.mark.asyncio
async def test_mock_provider_supports_deterministic_fixed_chunks() -> None:
    chunks = [
        chunk
        async for chunk in MockLLMProvider("abcdefghij", chunk_size=3).stream(user_prompt("prompt"))
    ]

    assert chunks == ["abc", "def", "ghi", "j"]


@pytest.mark.asyncio
async def test_mock_provider_can_fail_after_emitting_chunks() -> None:
    provider = MockLLMProvider("hello world", fail_after_chunks=1)

    with pytest.raises(MockLLMProviderError, match="after configured chunks"):
        _ = [chunk async for chunk in provider.stream(user_prompt("prompt"))]


@pytest.mark.asyncio
async def test_mock_provider_can_simulate_timeout_without_a_key() -> None:
    with pytest.raises(TimeoutError, match="timed out"):
        _ = [chunk async for chunk in MockLLMProvider(timeout=True).stream(user_prompt("prompt"))]


def test_mock_provider_rejects_conflicting_failure_configuration() -> None:
    with pytest.raises(ValueError, match="timeout or failure"):
        MockLLMProvider(timeout=True, failure=RuntimeError("failure"))
