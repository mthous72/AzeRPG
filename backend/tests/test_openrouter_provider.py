import httpx
import pytest

from app.providers.openrouter import OpenRouterLLMProvider, OpenRouterProviderError


@pytest.mark.asyncio
async def test_openrouter_streams_sse_content_and_request_settings() -> None:
    requests: list[httpx.Request] = []

    async def handler(request: httpx.Request) -> httpx.Response:
        requests.append(request)
        return httpx.Response(
            200,
            headers={"content-type": "text/event-stream"},
            content=(
                b'data: {"choices":[{"delta":{"content":"Hello"}}]}\n\n'
                b'data: {"choices":[{"delta":{"content":" world"}}]}\n\n'
                b"data: [DONE]\n\n"
            ),
        )

    transport = httpx.MockTransport(handler)
    async with httpx.AsyncClient(transport=transport) as client:
        provider = OpenRouterLLMProvider(
            "test-key",
            base_url="https://router.test/api/v1",
            model="test/model",
            temperature=0.3,
            max_output_tokens=99,
            client=client,
        )
        chunks = [chunk async for chunk in provider.stream("Say hello.")]

    assert "".join(chunks) == "Hello world"
    assert requests[0].headers["authorization"] == "Bearer test-key"
    payload = __import__("json").loads(requests[0].content)
    assert payload["model"] == "test/model"
    assert payload["temperature"] == 0.3
    assert payload["max_tokens"] == 99
    assert payload["stream"] is True


@pytest.mark.asyncio
async def test_openrouter_retries_transient_status() -> None:
    attempts = 0

    async def handler(request: httpx.Request) -> httpx.Response:
        nonlocal attempts
        attempts += 1
        if attempts == 1:
            return httpx.Response(503, text="busy")
        return httpx.Response(
            200,
            content=b'data: {"choices":[{"delta":{"content":"ok"}}]}\n\ndata: [DONE]\n\n',
        )

    async with httpx.AsyncClient(transport=httpx.MockTransport(handler)) as client:
        chunks = [
            chunk
            async for chunk in OpenRouterLLMProvider(
                "test-key", retries=1, client=client
            ).stream("prompt")
        ]

    assert attempts == 2
    assert "".join(chunks) == "ok"


@pytest.mark.asyncio
async def test_openrouter_fails_after_retry_budget() -> None:
    async def handler(request: httpx.Request) -> httpx.Response:
        return httpx.Response(401, text="unauthorized")

    async with httpx.AsyncClient(transport=httpx.MockTransport(handler)) as client:
        with pytest.raises(OpenRouterProviderError, match="401"):
            _ = [
                chunk
                async for chunk in OpenRouterLLMProvider(
                    "test-key", retries=2, client=client
                ).stream("prompt")
            ]


@pytest.mark.asyncio
async def test_openrouter_redacts_upstream_error_body() -> None:
    async def handler(request: httpx.Request) -> httpx.Response:
        return httpx.Response(401, text="provider secret details")

    async with httpx.AsyncClient(transport=httpx.MockTransport(handler)) as client:
        with pytest.raises(OpenRouterProviderError) as error:
            _ = [
                chunk
                async for chunk in OpenRouterLLMProvider("test-key", client=client).stream("prompt")
            ]

    assert "provider secret details" not in str(error.value)


@pytest.mark.asyncio
async def test_openrouter_rejects_empty_successful_stream() -> None:
    async def handler(request: httpx.Request) -> httpx.Response:
        return httpx.Response(200, content=b"data: [DONE]\n\n")

    async with httpx.AsyncClient(transport=httpx.MockTransport(handler)) as client:
        with pytest.raises(OpenRouterProviderError, match="empty stream"):
            _ = [
                chunk
                async for chunk in OpenRouterLLMProvider("test-key", client=client).stream("prompt")
            ]


def test_openrouter_rejects_invalid_configuration() -> None:
    with pytest.raises(ValueError, match="temperature"):
        OpenRouterLLMProvider("test-key", temperature=3)
    with pytest.raises(ValueError, match="max_output_tokens"):
        OpenRouterLLMProvider("test-key", max_output_tokens=64)
    with pytest.raises(ValueError, match="timeout"):
        OpenRouterLLMProvider("test-key", timeout=0)
