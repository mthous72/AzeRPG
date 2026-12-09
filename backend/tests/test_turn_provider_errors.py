"""Provider failures end the turn with a specific, safe error and save nothing (#109)."""

from factories import ScriptedProvider, campaign_api
from fastapi.testclient import TestClient

from app.providers.openrouter import OpenRouterProviderError


def _cut_off_provider() -> ScriptedProvider:
    return ScriptedProvider(
        "The envoy begins to",
        error=OpenRouterProviderError("The reply was cut off at the output token limit"),
    )


def _crashing_provider() -> ScriptedProvider:
    return ScriptedProvider("Text", error=RuntimeError("internal detail /secret/path"))


def _post_turn(provider: object) -> tuple[TestClient, str, str]:
    api = campaign_api(provider)
    return api.client, api.id, api.stream_turn("look").text


def test_provider_error_message_reaches_the_player_and_nothing_is_saved() -> None:
    client, campaign_id, body = _post_turn(_cut_off_provider())

    assert "event: error" in body
    assert "cut off at the output token limit" in body
    assert "event: complete" not in body
    assert client.get(f"/api/v1/campaigns/{campaign_id}/turns").json() == []


def test_unexpected_provider_failure_stays_generic() -> None:
    _, _, body = _post_turn(_crashing_provider())

    assert "event: error" in body
    assert "The turn could not be generated. Try again." in body
    assert "/secret/path" not in body
