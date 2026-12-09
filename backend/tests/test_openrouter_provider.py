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
        with pytest.raises(OpenRouterProviderError, match="rejected the key"):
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
        with pytest.raises(OpenRouterProviderError, match="empty reply"):
            _ = [
                chunk
                async for chunk in OpenRouterLLMProvider("test-key", client=client).stream("prompt")
            ]


def test_openrouter_rejects_invalid_configuration() -> None:
    with pytest.raises(ValueError, match="temperature"):
        OpenRouterLLMProvider("test-key", temperature=3)
    with pytest.raises(ValueError, match="max_output_tokens"):
        OpenRouterLLMProvider("test-key", max_output_tokens=0)
    with pytest.raises(ValueError, match="timeout"):
        OpenRouterLLMProvider("test-key", timeout=0)


# --- Mid-stream failures (#109) ---------------------------------------------


class _BrokenStream(httpx.AsyncByteStream):
    """Yields the given SSE lines, then drops the connection."""

    def __init__(self, lines: list[bytes]) -> None:
        self.lines = lines

    async def __aiter__(self):  # type: ignore[no-untyped-def]
        for line in self.lines:
            yield line
        raise httpx.ReadError("connection reset")


def _sse(content: str, finish_reason: str | None = None) -> bytes:
    choice: dict[str, object] = {"delta": {"content": content}}
    if finish_reason is not None:
        choice["finish_reason"] = finish_reason
    return b"data: " + __import__("json").dumps({"choices": [choice]}).encode() + b"\n\n"


async def _collect(handler, retries: int = 2) -> tuple[list[str], Exception | None]:  # type: ignore[no-untyped-def]
    chunks: list[str] = []
    error: Exception | None = None
    async with httpx.AsyncClient(transport=httpx.MockTransport(handler)) as client:
        provider = OpenRouterLLMProvider(
            "test-key", base_url="https://router.test/api/v1", retries=retries, client=client
        )
        try:
            async for chunk in provider.stream("prompt"):
                chunks.append(chunk)
        except Exception as exc:  # noqa: BLE001 - the test inspects it
            error = exc
    return chunks, error


@pytest.mark.asyncio
async def test_disconnect_after_first_chunk_fails_without_retrying() -> None:
    calls = 0

    async def handler(request: httpx.Request) -> httpx.Response:
        nonlocal calls
        calls += 1
        return httpx.Response(200, stream=_BrokenStream([_sse("The tide ")]))

    chunks, error = await _collect(handler)

    assert calls == 1
    assert chunks == ["The tide "]
    assert isinstance(error, OpenRouterProviderError)
    assert "lost mid-reply" in str(error)


@pytest.mark.asyncio
async def test_disconnect_before_any_text_is_retried() -> None:
    calls = 0

    async def handler(request: httpx.Request) -> httpx.Response:
        nonlocal calls
        calls += 1
        if calls == 1:
            return httpx.Response(200, stream=_BrokenStream([b": OPENROUTER PROCESSING\n\n"]))
        return httpx.Response(200, content=_sse("Whole reply.", "stop") + b"data: [DONE]\n\n")

    chunks, error = await _collect(handler)

    assert error is None
    assert calls == 2
    assert chunks == ["Whole reply."]


@pytest.mark.asyncio
async def test_in_stream_error_object_raises() -> None:
    async def handler(request: httpx.Request) -> httpx.Response:
        return httpx.Response(
            200,
            content=_sse("Partial ")
            + b'data: {"error":{"code":502,"message":"upstream secret detail"}}\n\n',
        )

    chunks, error = await _collect(handler)

    assert chunks == ["Partial "]
    assert isinstance(error, OpenRouterProviderError)
    assert "error during the stream" in str(error)
    assert "secret" not in str(error)


@pytest.mark.asyncio
async def test_error_finish_reason_raises() -> None:
    async def handler(request: httpx.Request) -> httpx.Response:
        return httpx.Response(200, content=_sse("Partial", "error") + b"data: [DONE]\n\n")

    _, error = await _collect(handler)

    assert isinstance(error, OpenRouterProviderError)
    assert "error during the stream" in str(error)


@pytest.mark.asyncio
async def test_truncated_reply_is_rejected() -> None:
    async def handler(request: httpx.Request) -> httpx.Response:
        return httpx.Response(
            200, content=_sse("The envoy begins to", "length") + b"data: [DONE]\n\n"
        )

    chunks, error = await _collect(handler)

    assert chunks == ["The envoy begins to"]
    assert isinstance(error, OpenRouterProviderError)
    assert "cut off" in str(error)
