import httpx
import pytest
from factories import openrouter_delta, user_prompt
from pydantic import ValidationError

from app.config import OpenRouterOptions, Settings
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
        options = OpenRouterOptions(
            base_url="https://router.test/api/v1",
            model="test/model",
            temperature=0.3,
            max_output_tokens=99,
        )
        provider = OpenRouterLLMProvider("test-key", options, client=client)
        chunks = [chunk async for chunk in provider.stream(user_prompt("Say hello."))]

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
                "test-key", OpenRouterOptions(retries=1), client=client
            ).stream(user_prompt("prompt"))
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
                    "test-key", OpenRouterOptions(retries=2), client=client
                ).stream(user_prompt("prompt"))
            ]


@pytest.mark.asyncio
async def test_openrouter_redacts_upstream_error_body() -> None:
    async def handler(request: httpx.Request) -> httpx.Response:
        return httpx.Response(401, text="provider secret details")

    async with httpx.AsyncClient(transport=httpx.MockTransport(handler)) as client:
        with pytest.raises(OpenRouterProviderError) as error:
            _ = [
                chunk
                async for chunk in OpenRouterLLMProvider("test-key", client=client).stream(user_prompt("prompt"))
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
                async for chunk in OpenRouterLLMProvider("test-key", client=client).stream(user_prompt("prompt"))
            ]


def test_openrouter_rejects_invalid_configuration() -> None:
    with pytest.raises(ValueError, match="API key"):
        OpenRouterLLMProvider(" ")
    with pytest.raises(ValidationError, match="temperature"):
        OpenRouterOptions(temperature=3)
    with pytest.raises(ValidationError, match="max_output_tokens"):
        OpenRouterOptions(max_output_tokens=0)
    with pytest.raises(ValidationError, match="timeout"):
        OpenRouterOptions(timeout=0)
    with pytest.raises(ValidationError, match="retries"):
        OpenRouterOptions(retries=-1)
    with pytest.raises(ValidationError, match="model"):
        OpenRouterOptions(model="  ")


@pytest.mark.parametrize(
    ("field", "value"),
    [
        ("openrouter_temperature", 3),
        ("openrouter_max_output_tokens", 0),
        ("openrouter_timeout", 0),
        ("openrouter_retries", -1),
        ("openrouter_base_url", " "),
    ],
)
def test_settings_reject_invalid_openrouter_values(field: str, value: object) -> None:
    with pytest.raises(ValidationError, match=field):
        Settings(_env_file=None, **{field: value})  # type: ignore[arg-type]


def test_provider_from_settings_uses_the_settings_options() -> None:
    settings = Settings(
        _env_file=None,
        openrouter_model="test/model",
        openrouter_retries=0,
        provider_mode="backend",
    )
    provider = OpenRouterLLMProvider.from_settings(settings, "test-key")
    assert provider.options == settings.openrouter_options
    assert provider.options.model == "test/model"
    assert provider.options.retries == 0
    assert provider.mode == "backend"


# --- Mid-stream failures (#109) ---------------------------------------------


class _BrokenStream(httpx.AsyncByteStream):
    """Yields the given SSE lines, then drops the connection."""

    def __init__(self, lines: list[bytes]) -> None:
        self.lines = lines

    async def __aiter__(self):  # type: ignore[no-untyped-def]
        for line in self.lines:
            yield line
        raise httpx.ReadError("connection reset")


async def _collect(handler, retries: int = 2) -> tuple[list[str], Exception | None]:  # type: ignore[no-untyped-def]
    chunks: list[str] = []
    error: Exception | None = None
    async with httpx.AsyncClient(transport=httpx.MockTransport(handler)) as client:
        options = OpenRouterOptions(base_url="https://router.test/api/v1", retries=retries)
        provider = OpenRouterLLMProvider("test-key", options, client=client)
        try:
            async for chunk in provider.stream(user_prompt("prompt")):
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
        return httpx.Response(200, stream=_BrokenStream([openrouter_delta("The tide ")]))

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
        return httpx.Response(200, content=openrouter_delta("Whole reply.", "stop") + b"data: [DONE]\n\n")

    chunks, error = await _collect(handler)

    assert error is None
    assert calls == 2
    assert chunks == ["Whole reply."]


@pytest.mark.asyncio
async def test_in_stream_error_object_raises() -> None:
    async def handler(request: httpx.Request) -> httpx.Response:
        return httpx.Response(
            200,
            content=openrouter_delta("Partial ")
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
        return httpx.Response(200, content=openrouter_delta("Partial", "error") + b"data: [DONE]\n\n")

    _, error = await _collect(handler)

    assert isinstance(error, OpenRouterProviderError)
    assert "error during the stream" in str(error)


@pytest.mark.asyncio
async def test_truncated_reply_is_rejected() -> None:
    async def handler(request: httpx.Request) -> httpx.Response:
        return httpx.Response(
            200, content=openrouter_delta("The envoy begins to", "length") + b"data: [DONE]\n\n"
        )

    chunks, error = await _collect(handler)

    assert chunks == ["The envoy begins to"]
    assert isinstance(error, OpenRouterProviderError)
    assert "cut off" in str(error)


@pytest.mark.parametrize(
    ("status", "code", "retried"),
    [
        (400, "provider_rejected", False),
        (401, "provider_auth", False),
        (403, "provider_auth", False),
        (402, "provider_payment_required", False),
        (408, "provider_timeout", False),
        (429, "provider_rate_limited", True),
        (500, "provider_unavailable", True),
        (503, "provider_unavailable", True),
    ],
)
@pytest.mark.asyncio
async def test_each_error_status_maps_to_one_code(status: int, code: str, retried: bool) -> None:
    calls = 0

    async def handler(request: httpx.Request) -> httpx.Response:
        nonlocal calls
        calls += 1
        return httpx.Response(status, text="upstream body with test-key")

    async with httpx.AsyncClient(transport=httpx.MockTransport(handler)) as client:
        provider = OpenRouterLLMProvider("test-key", OpenRouterOptions(retries=1), client=client)
        provider._backoff = _no_backoff  # type: ignore[method-assign]
        with pytest.raises(OpenRouterProviderError) as error:
            _ = [chunk async for chunk in provider.stream(user_prompt("hello"))]
    assert error.value.code == code
    assert error.value.http_status == status
    assert "test-key" not in str(error.value)
    assert calls == (2 if retried else 1)


async def _no_backoff(attempt: int) -> None:
    return None


def test_model_defaults_are_defined_once() -> None:
    from app.config import Settings
    from app.domain.schemas import (
        DEFAULT_MAX_OUTPUT_TOKENS,
        DEFAULT_MODEL,
        DEFAULT_TEMPERATURE,
        ModelSettings,
    )

    provider = OpenRouterLLMProvider("test-key")
    settings = Settings()
    assert provider.options.model == settings.openrouter_model == DEFAULT_MODEL
    assert (
        provider.options.temperature == settings.openrouter_temperature == DEFAULT_TEMPERATURE
    )
    assert (
        provider.options.max_output_tokens
        == settings.openrouter_max_output_tokens
        == DEFAULT_MAX_OUTPUT_TOKENS
    )
    # A campaign sets nothing until the player chooses: the server decides.
    assert ModelSettings().model_dump() == {
        "model": None,
        "temperature": None,
        "max_output_tokens": None,
    }
