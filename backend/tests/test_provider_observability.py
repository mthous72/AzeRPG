"""Provider and turn events: correlated, classified, and free of secrets (#93)."""

import json
import logging
from collections.abc import Awaitable, Callable, Iterator
from typing import Any

import httpx
import pytest
from fastapi.testclient import TestClient

from app.domain.schemas import Character, CharacterRole
from app.main import create_app
from app.observability import StructuredFormatter, redact
from app.providers.mock import MockLLMProvider
from app.providers.openrouter import OpenRouterLLMProvider, OpenRouterProviderError
from app.storage.characters import CharacterRepository

KEY = "sk-or-v1-0123456789abcdef0123456789abcdef"
PROMPT_MARKER = "PROMPT-MARKER-lantern"
REPLY_MARKER = "REPLY-MARKER-harbour"


class _Capture(logging.Handler):
    """Collects the formatted JSON lines, exactly as an operator would see them."""

    def __init__(self) -> None:
        super().__init__(logging.DEBUG)
        self.setFormatter(StructuredFormatter())
        self.lines: list[str] = []

    def emit(self, record: logging.LogRecord) -> None:
        self.lines.append(self.format(record))

    def events(self, name: str) -> list[dict[str, Any]]:
        parsed = [json.loads(line) for line in self.lines]
        return [line for line in parsed if line.get("event") == name]


@pytest.fixture
def logs() -> Iterator[_Capture]:
    capture = _Capture()
    logger = logging.getLogger("azerpg")
    previous = logger.level
    logger.setLevel(logging.DEBUG)
    logger.addHandler(capture)
    try:
        yield capture
    finally:
        logger.removeHandler(capture)
        logger.setLevel(previous)


Handler = Callable[[httpx.Request], Awaitable[httpx.Response]]


async def _run(handler: Handler, *, retries: int = 0) -> tuple[list[str], OpenRouterProviderError | None]:
    chunks: list[str] = []
    async with httpx.AsyncClient(transport=httpx.MockTransport(handler)) as client:
        provider = OpenRouterLLMProvider(
            KEY,
            base_url="https://router.test/api/v1",
            model="test/model",
            retries=retries,
            client=client,
            mode="backend",
        )
        try:
            async for chunk in provider.stream(f"Describe the {PROMPT_MARKER}."):
                chunks.append(chunk)
        except OpenRouterProviderError as exc:
            return chunks, exc
    return chunks, None


def _sse(*events: bytes) -> httpx.Response:
    return httpx.Response(200, content=b"".join(events) + b"data: [DONE]\n\n")


def _chunk(text: str, finish_reason: str | None = None) -> bytes:
    choice: dict[str, Any] = {"delta": {"content": text}}
    if finish_reason:
        choice["finish_reason"] = finish_reason
    return f"data: {json.dumps({'choices': [choice]})}\n\n".encode()


def _status(code: int) -> Handler:
    async def handler(request: httpx.Request) -> httpx.Response:
        return httpx.Response(code, text=f"upstream said {KEY} and {PROMPT_MARKER}")

    return handler


def _raises(exc: Exception) -> Handler:
    async def handler(request: httpx.Request) -> httpx.Response:
        raise exc

    return handler


def _responds(response: httpx.Response) -> Handler:
    async def handler(request: httpx.Request) -> httpx.Response:
        return response

    return handler


class _DropsMidReply(httpx.AsyncByteStream):
    async def __aiter__(self):  # type: ignore[no-untyped-def]
        yield _chunk(REPLY_MARKER)
        raise httpx.ReadError("connection reset")


@pytest.mark.asyncio
@pytest.mark.parametrize(
    ("handler", "code", "http_status"),
    [
        (_status(401), "provider_auth", 401),
        (_status(403), "provider_auth", 403),
        (_status(402), "provider_payment_required", 402),
        (_status(429), "provider_rate_limited", 429),
        (_status(503), "provider_unavailable", 503),
        (_status(400), "provider_rejected", 400),
        (_raises(httpx.ReadTimeout("slow")), "provider_timeout", None),
        (_raises(httpx.ConnectError("refused")), "provider_network", None),
        (_responds(httpx.Response(200, content=b"data: {not json\n\n")),
         "provider_malformed_stream", 200),
        (_responds(_sse()), "provider_empty_stream", 200),
        (_responds(_sse(_chunk(REPLY_MARKER, "length"))), "provider_truncated", 200),
        (_responds(_sse(b'data: {"error": {"message": "x"}}\n\n')), "provider_stream_error", 200),
        (_responds(httpx.Response(200, stream=_DropsMidReply())), "provider_disconnected", 200),
    ],
)
async def test_failures_have_distinct_codes_and_one_event(
    logs: _Capture, handler: Handler, code: str, http_status: int | None
) -> None:
    _, error = await _run(handler)

    assert isinstance(error, OpenRouterProviderError)
    assert error.code == code
    [event] = logs.events("provider_request")
    assert event["level"] == "warning"
    assert event["outcome"] == "error"
    assert event["error_code"] == code
    assert event["http_status"] == http_status
    assert event["operation"] == "chat_stream"
    assert event["provider"] == "openrouter"
    assert event["provider_mode"] == "backend"
    assert isinstance(event["duration_ms"], float)


@pytest.mark.asyncio
async def test_success_event_counts_retries(logs: _Capture) -> None:
    attempts = 0

    async def handler(request: httpx.Request) -> httpx.Response:
        nonlocal attempts
        attempts += 1
        if attempts == 1:
            return httpx.Response(503)
        return _sse(_chunk("A "), _chunk(REPLY_MARKER))

    chunks, error = await _run(handler, retries=2)

    assert error is None
    assert "".join(chunks) == f"A {REPLY_MARKER}"
    [event] = logs.events("provider_request")
    assert event["level"] == "info"
    assert event["outcome"] == "ok"
    assert event["error_code"] is None
    assert event["retry_count"] == 1
    assert event["http_status"] == 200
    assert event["chunks"] == 2
    assert event["model"] == "test/model"


@pytest.mark.asyncio
async def test_provider_logs_hold_no_key_prompt_or_reply(logs: _Capture) -> None:
    await _run(_status(401))
    await _run(_responds(_sse(_chunk(REPLY_MARKER))))
    await _run(_responds(httpx.Response(200, stream=_DropsMidReply())))

    output = "\n".join(logs.lines)
    assert len(logs.events("provider_request")) == 3
    for secret in (KEY, "0123456789abcdef", PROMPT_MARKER, REPLY_MARKER):
        assert secret not in output


@pytest.mark.parametrize(
    ("text", "secret"),
    [
        ("Authorization: Bearer abc.def-123", "abc.def-123"),
        ("authorization=Basic dXNlcjpwYXNz", "dXNlcjpwYXNz"),
        ('{"X-OpenRouter-Key": "player-key-value"}', "player-key-value"),
        ("x-openrouter-key: player-key-value", "player-key-value"),
        ('{"api_key": "abc123"}', "abc123"),
        ("password=hunter2 next", "hunter2"),
        ("access_token=tok-1", "tok-1"),
        (f"the key {KEY} leaked", "0123456789abcdef"),
        ("sk-ant-api03-shortish-key", "shortish-key"),
        ("token " + "Ab9" * 12 + " here", "Ab9" * 12),
    ],
)
def test_redact_removes_credentials_and_key_like_values(text: str, secret: str) -> None:
    safe = redact(text)

    assert secret not in safe
    assert "[REDACTED]" in safe


def test_redact_keeps_identifiers_readable() -> None:
    text = "turn 3f2b8c1e-9d4a-4f6b-8a2e-7c1d5e9f0a3b index ux_outline_drafts_campaign_version"

    assert redact(text) == text


def test_formatter_drops_exception_messages_and_bounds_text() -> None:
    try:
        raise ValueError(f"model said {REPLY_MARKER}")
    except ValueError:
        import sys

        exc_info = sys.exc_info()
    record = logging.LogRecord(
        "azerpg.test", logging.ERROR, __file__, 1, "x" * 1000, (), exc_info
    )
    record.event_fields = {"event": "sample", "count": 3, "note": None}

    payload = json.loads(StructuredFormatter().format(record))

    assert payload["error_type"] == "ValueError"
    assert REPLY_MARKER not in json.dumps(payload)
    assert len(str(payload["message"])) < 400
    assert payload["event"] == "sample"
    assert payload["count"] == 3
    assert payload["note"] is None


def _client(provider: object) -> tuple[TestClient, str]:
    app = create_app("sqlite://")
    app.state.llm_provider = provider
    client = TestClient(app)
    user = Character(name="Mara", role=CharacterRole.USER)
    npc = Character(name="Edrin", role=CharacterRole.NPC)
    with app.state.database.session_factory() as session:
        CharacterRepository(session).save(user)
        CharacterRepository(session).save(npc)
    campaign_id: str = client.post(
        "/api/v1/campaigns",
        json={
            "title": "CAMPAIGN-MARKER-reef",
            "premise": "A premise with CAMPAIGN-MARKER-tide.",
            "user_character_id": str(user.id),
            "primary_npc_id": str(npc.id),
        },
    ).json()["id"]
    return client, campaign_id


def _attach(capture: _Capture) -> None:
    # create_app reconfigures the root logger; listen on the app's loggers.
    logger = logging.getLogger("azerpg")
    if capture not in logger.handlers:
        logger.addHandler(capture)


def test_turn_events_are_correlated_with_the_request(logs: _Capture) -> None:
    client, campaign_id = _client(MockLLMProvider(f"The {REPLY_MARKER} is quiet."))
    _attach(logs)

    response = client.post(
        f"/api/v1/campaigns/{campaign_id}/turns/stream",
        json={"player_input": "INPUT-MARKER-oar"},
        headers={"X-Request-ID": "req-93", "X-OpenRouter-Key": KEY},
    )

    assert "event: complete" in response.text
    assert response.headers["X-Request-ID"] == "req-93"
    [turn] = logs.events("turn_generation")
    assert turn["request_id"] == "req-93"
    assert turn["outcome"] == "ok"
    assert turn["operation"] == "turn"
    assert turn["provider"] == "MockLLMProvider"
    requests = [
        event
        for event in logs.events("request_completed")
        if event["route"] == "/api/v1/campaigns/{campaign_id}/turns/stream"
    ]
    assert requests[0]["request_id"] == "req-93"
    assert requests[0]["status"] == 200
    assert requests[0]["method"] == "POST"
    output = "\n".join(logs.lines)
    for secret in (KEY, REPLY_MARKER, "INPUT-MARKER", "CAMPAIGN-MARKER", campaign_id):
        assert secret not in output


def test_failed_turn_reports_its_code_to_the_client_and_the_log(logs: _Capture) -> None:
    class _RateLimited:
        async def stream(self, prompt: object):  # type: ignore[no-untyped-def]
            del prompt
            raise OpenRouterProviderError(
                "OpenRouter returned HTTP 429", code="provider_rate_limited", http_status=429
            )
            yield ""  # pragma: no cover - makes this an async generator

    client, campaign_id = _client(_RateLimited())
    _attach(logs)

    response = client.post(
        f"/api/v1/campaigns/{campaign_id}/turns/stream", json={"player_input": "look"}
    )

    error = json.loads(response.text.split("event: error\ndata: ", 1)[1].split("\n", 1)[0])
    assert error == {"error": "OpenRouter returned HTTP 429", "code": "provider_rate_limited"}
    [turn] = logs.events("turn_generation")
    assert turn["outcome"] == "error"
    assert turn["error_code"] == "provider_rate_limited"
    assert turn["level"] == "warning"


def test_unsafe_request_id_is_replaced(logs: _Capture) -> None:
    client, _ = _client(MockLLMProvider("ok"))
    _attach(logs)

    response = client.get("/api/v1/health", headers={"X-Request-ID": f"bad id {KEY}"})

    request_id = response.headers["X-Request-ID"]
    assert KEY not in request_id
    assert len(request_id) == 36
