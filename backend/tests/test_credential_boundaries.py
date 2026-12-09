"""The player's OpenRouter key in backend mode: where it may go, and where it never may (#91).

In backend mode the client sends its key as ``X-OpenRouter-Key`` with each turn.
The server must use it only for the outgoing OpenRouter request and keep it out
of the database, logs, exceptions, stream events and response bodies.

These tests run the real ``OpenRouterLLMProvider`` against an in-process fake of
OpenRouter (``httpx.MockTransport``), so no network or real key is involved.
"""

import asyncio
import hashlib
import json
import logging
from collections.abc import Awaitable, Callable, Iterator
from pathlib import Path
from typing import Any

import httpx
import pytest
from fastapi import FastAPI
from fastapi.testclient import TestClient

from app import main
from app.config import get_settings
from app.domain.schemas import Character, CharacterRole
from app.observability import StructuredFormatter
from app.providers.mock import MockLLMProvider
from app.storage.characters import CharacterRepository

KEY = "sk-or-v1-boundary0123456789abcdef0123456789"
OTHER_KEY = "sk-or-v1-otherplayer9876543210fedcba98765"
Handler = Callable[[httpx.Request], Awaitable[httpx.Response]]


def _reply(text: str) -> httpx.Response:
    chunk = {"choices": [{"delta": {"content": text}}]}
    return httpx.Response(200, content=f"data: {json.dumps(chunk)}\n\ndata: [DONE]\n\n".encode())


class _Logs(logging.Handler):
    def __init__(self) -> None:
        super().__init__(logging.DEBUG)
        self.setFormatter(StructuredFormatter())
        self.lines: list[str] = []

    def emit(self, record: logging.LogRecord) -> None:
        self.lines.append(self.format(record))


class Backend:
    """A backend-mode app whose OpenRouter calls go to ``handler``."""

    def __init__(self, app: FastAPI, logs: _Logs, *, https: bool = False) -> None:
        self.app = app
        self.logs = logs
        self.client = TestClient(app, base_url="https://testserver" if https else "http://testserver")
        self.requests: list[httpx.Request] = []

    def campaign(self, title: str = "Key boundary") -> str:
        user = Character(name="Ari", role=CharacterRole.USER)
        npc = Character(name="Mara", role=CharacterRole.NPC)
        with self.app.state.database.session_factory() as session:
            CharacterRepository(session).save(user)
            CharacterRepository(session).save(npc)
        response = self.client.post(
            "/api/v1/campaigns",
            json={"title": title, "user_character_id": str(user.id), "primary_npc_id": str(npc.id)},
        )
        assert response.status_code == 201
        campaign_id: str = response.json()["id"]
        return campaign_id

    def turn(
        self, campaign_id: str, key: str | None = KEY, *, turn_id: str | None = None
    ) -> httpx.Response:
        body: dict[str, Any] = {"player_input": "Hi"}
        if turn_id:
            body["turn_id"] = turn_id
        headers = {} if key is None else {"X-OpenRouter-Key": key}
        return self.client.post(
            f"/api/v1/campaigns/{campaign_id}/turns/stream", json=body, headers=headers
        )

    def database_dump(self) -> str:
        raw = self.app.state.database.engine.raw_connection()
        try:
            return "\n".join(raw.driver_connection.iterdump())
        finally:
            raw.close()

    def assert_key_absent(self, *responses: httpx.Response, key: str = KEY) -> None:
        """The key is in no response body or header, row, or log line."""
        for response in responses:
            assert key not in response.text
            assert key not in json.dumps(dict(response.headers))
        assert key not in self.database_dump()
        assert key not in "\n".join(self.logs.lines)


@pytest.fixture
def logs() -> Iterator[_Logs]:
    capture = _Logs()
    yield capture
    logging.getLogger().removeHandler(capture)


@pytest.fixture
def backend(
    monkeypatch: pytest.MonkeyPatch, logs: _Logs
) -> Callable[..., Backend]:
    """Build a backend-mode app. Call it with the OpenRouter fake to use."""

    def build(
        handler: Handler, *, retries: int = 0, environment: str = "development",
        https: bool = False, sx5: Path | None = None,
    ) -> Backend:
        monkeypatch.setenv("AZERPG_PROVIDER_MODE", "backend")
        monkeypatch.setenv("AZERPG_ENVIRONMENT", environment)
        monkeypatch.setenv("AZERPG_OPENROUTER_RETRIES", str(retries))
        if sx5 is not None:
            monkeypatch.setenv("AZERPG_SX5_SOURCE_URL", sx5.as_uri())
            monkeypatch.setenv(
                "AZERPG_SX5_SHA256", hashlib.sha256(sx5.read_bytes()).hexdigest()
            )
        get_settings.cache_clear()
        state: dict[str, Backend] = {}

        async def recording(request: httpx.Request) -> httpx.Response:
            state["backend"].requests.append(request)
            return await handler(request)

        real_provider = main.OpenRouterLLMProvider

        def provider(api_key: str, **kwargs: Any) -> main.OpenRouterLLMProvider:
            client = httpx.AsyncClient(transport=httpx.MockTransport(recording))
            return real_provider(api_key, client=client, **kwargs)

        monkeypatch.setattr(main, "OpenRouterLLMProvider", provider)
        app = main.create_app("sqlite://")
        # create_app resets the root logger, so listen after it, at every level.
        root = logging.getLogger()
        root.addHandler(logs)
        monkeypatch.setattr(root, "level", logging.DEBUG)
        state["backend"] = Backend(app, logs, https=https)
        return state["backend"]

    return build


async def _ok(request: httpx.Request) -> httpx.Response:
    return _reply("The harbour is calm.")


# --- Missing and malformed keys -------------------------------------------


def test_missing_or_blank_key_is_refused_before_any_request(
    backend: Callable[..., Backend],
) -> None:
    app = backend(_ok)
    campaign_id = app.campaign()

    for key in (None, "", "   "):
        response = app.turn(campaign_id, key)
        assert response.status_code == 401
        assert response.json()["detail"] == "OpenRouter key is required"

    assert app.requests == []
    # No server key is configured in backend mode, so no shared provider exists.
    assert app.app.state.llm_provider is None


@pytest.mark.parametrize(
    "bad_key",
    ["short", "sk-or-v1 has spaces in it", "sk-" + "x" * 300, "sk-or-v1-\x7fcontrol"],
)
def test_malformed_key_is_refused_without_echoing_it(
    backend: Callable[..., Backend], bad_key: str
) -> None:
    app = backend(_ok)
    campaign_id = app.campaign()

    response = app.turn(campaign_id, bad_key)

    assert response.status_code == 400
    assert response.json()["detail"] == "OpenRouter key is malformed"
    assert app.requests == []
    app.assert_key_absent(response, key=bad_key)


# --- TLS -------------------------------------------------------------------


def test_production_refuses_a_key_over_plain_http(
    backend: Callable[..., Backend], tmp_path: Path
) -> None:
    sx5 = tmp_path / "sx5.txt"
    sx5.write_text("Pinned SX-5 text.", encoding="utf-8")
    app = backend(_ok, environment="production", sx5=sx5)
    campaign_id = app.campaign()

    response = app.turn(campaign_id)

    assert response.status_code == 400
    assert response.json()["detail"] == "Backend provider mode requires TLS"
    assert app.requests == []
    app.assert_key_absent(response)


def test_production_accepts_a_key_over_https(
    backend: Callable[..., Backend], tmp_path: Path
) -> None:
    sx5 = tmp_path / "sx5.txt"
    sx5.write_text("Pinned SX-5 text.", encoding="utf-8")
    app = backend(_ok, environment="production", sx5=sx5, https=True)
    campaign_id = app.campaign()

    response = app.turn(campaign_id)

    assert "event: complete" in response.text
    assert len(app.requests) == 1


# --- Where the key goes ----------------------------------------------------


def test_key_goes_only_to_openrouter(backend: Callable[..., Backend]) -> None:
    app = backend(_ok)
    campaign_id = app.campaign()

    response = app.turn(campaign_id)

    assert "event: complete" in response.text
    [sent] = app.requests
    assert sent.headers["Authorization"] == f"Bearer {KEY}"
    assert KEY not in sent.content.decode()  # not in the prompt either
    turns = app.client.get(f"/api/v1/campaigns/{campaign_id}/turns")
    campaign = app.client.get(f"/api/v1/campaigns/{campaign_id}")
    recap = app.client.post(f"/api/v1/campaigns/{campaign_id}/recap", json={})
    # The log capture works: the provider call itself was logged.
    assert any('"event": "provider_request"' in line for line in app.logs.lines)
    app.assert_key_absent(response, turns, campaign, recap)


# --- Provider failures -------------------------------------------------------


@pytest.mark.parametrize(
    ("status", "code", "advice"),
    [
        (401, "provider_auth", "Check it in OpenRouter settings."),
        (402, "provider_payment_required", "Add credit and try again."),
        (400, "provider_rejected", "Check the campaign's model settings."),
    ],
)
def test_provider_error_that_quotes_the_key_stays_safe(
    backend: Callable[..., Backend], status: int, code: str, advice: str
) -> None:
    async def rejects(request: httpx.Request) -> httpx.Response:
        return httpx.Response(status, json={"error": {"message": f"bad key {KEY}"}})

    app = backend(rejects)
    campaign_id = app.campaign()

    response = app.turn(campaign_id)

    error = json.loads(response.text.split("event: error\ndata: ", 1)[1].split("\n", 1)[0])
    assert error["code"] == code
    assert error["error"].endswith(advice)
    assert app.client.get(f"/api/v1/campaigns/{campaign_id}/turns").json() == []
    app.assert_key_absent(response)


def test_transport_exception_that_quotes_the_key_stays_safe(
    backend: Callable[..., Backend],
) -> None:
    async def fails(request: httpx.Request) -> httpx.Response:
        raise httpx.ConnectError(f"could not connect with {KEY}")

    app = backend(fails)
    campaign_id = app.campaign()

    response = app.turn(campaign_id)

    assert '"code": "provider_network"' in response.text
    app.assert_key_absent(response)


def test_timeouts_are_retried_then_reported(backend: Callable[..., Backend]) -> None:
    async def slow(request: httpx.Request) -> httpx.Response:
        raise httpx.ReadTimeout("slow")

    app = backend(slow, retries=2)
    campaign_id = app.campaign()

    response = app.turn(campaign_id)

    assert len(app.requests) == 3
    assert '"code": "provider_timeout"' in response.text
    assert "OpenRouter did not respond in time. Try again shortly." in response.text
    app.assert_key_absent(response)


def test_transient_failure_is_retried_with_the_same_key(backend: Callable[..., Backend]) -> None:
    attempts = 0

    async def flaky(request: httpx.Request) -> httpx.Response:
        nonlocal attempts
        attempts += 1
        return httpx.Response(503) if attempts == 1 else _reply("Recovered.")

    app = backend(flaky, retries=2)
    campaign_id = app.campaign()

    response = app.turn(campaign_id)

    assert "event: complete" in response.text
    assert [r.headers["Authorization"] for r in app.requests] == [f"Bearer {KEY}"] * 2
    app.assert_key_absent(response)


# --- Concurrency and replay --------------------------------------------------


def test_concurrent_players_each_use_their_own_key(backend: Callable[..., Backend]) -> None:
    async def by_key(request: httpx.Request) -> httpx.Response:
        await asyncio.sleep(0.01)  # overlap the two requests
        player = "first" if request.headers["Authorization"] == f"Bearer {KEY}" else "second"
        return _reply(f"Reply for the {player} player.")

    app = backend(by_key)
    first, second = app.campaign("First"), app.campaign("Second")

    async def both() -> list[httpx.Response]:
        transport = httpx.ASGITransport(app=app.app)
        async with httpx.AsyncClient(transport=transport, base_url="http://testserver") as client:
            return await asyncio.gather(
                *(
                    client.post(
                        f"/api/v1/campaigns/{campaign_id}/turns/stream",
                        json={"player_input": "Hi"},
                        headers={"X-OpenRouter-Key": key},
                    )
                    for campaign_id, key in ((first, KEY), (second, OTHER_KEY))
                )
            )

    first_response, second_response = asyncio.run(both())

    assert "Reply for the first player." in first_response.text
    assert "Reply for the second player." in second_response.text
    assert sorted(r.headers["Authorization"] for r in app.requests) == sorted(
        [f"Bearer {KEY}", f"Bearer {OTHER_KEY}"]
    )
    for key in (KEY, OTHER_KEY):
        app.assert_key_absent(first_response, second_response, key=key)


def test_replay_needs_no_key_and_makes_no_request(backend: Callable[..., Backend]) -> None:
    app = backend(_ok)
    campaign_id = app.campaign()
    turn_id = "00000000-0000-4000-8000-000000000091"

    first = app.turn(campaign_id, turn_id=turn_id)
    without_key = app.turn(campaign_id, None, turn_id=turn_id)
    other_key = app.turn(campaign_id, OTHER_KEY, turn_id=turn_id)

    assert len(app.requests) == 1
    for response in (first, without_key, other_key):
        assert "The harbour is calm." in response.text
        assert "event: complete" in response.text
    app.assert_key_absent(first, without_key, other_key)
    app.assert_key_absent(other_key, key=OTHER_KEY)


# --- The mock provider ---------------------------------------------------------


def test_mock_provider_is_the_default_for_tests() -> None:
    app = main.create_app("sqlite://")

    assert isinstance(app.state.llm_provider, MockLLMProvider)
    assert get_settings().openrouter_api_key in (None, "")


def test_mock_provider_is_deterministic() -> None:
    async def collect() -> list[str]:
        provider = MockLLMProvider("The shrine glows brighter now.", chunk_size=7)
        return [chunk async for chunk in provider.stream("anything")]

    assert asyncio.run(collect()) == asyncio.run(collect())
    assert asyncio.run(collect()) == ["The shr", "ine glo", "ws brig", "hter no", "w."]
