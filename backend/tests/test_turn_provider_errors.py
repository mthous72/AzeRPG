"""Provider failures end the turn with a specific, safe error and save nothing (#109)."""

from fastapi.testclient import TestClient

from app.domain.schemas import Character, CharacterRole
from app.main import create_app
from app.providers.openrouter import OpenRouterProviderError
from app.storage.characters import CharacterRepository


class _CutOffProvider:
    async def stream(self, prompt: str):  # type: ignore[no-untyped-def]
        del prompt
        yield "The envoy begins to"
        raise OpenRouterProviderError("The reply was cut off at the output token limit")


class _CrashingProvider:
    async def stream(self, prompt: str):  # type: ignore[no-untyped-def]
        del prompt
        yield "Text"
        raise RuntimeError("internal detail /secret/path")


def _post_turn(provider: object) -> tuple[TestClient, str, str]:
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
        json={"title": "Ash Coast", "user_character_id": str(user.id), "primary_npc_id": str(npc.id)},
    ).json()["id"]
    response = client.post(
        f"/api/v1/campaigns/{campaign_id}/turns/stream", json={"player_input": "look"}
    )
    return client, campaign_id, response.text


def test_provider_error_message_reaches_the_player_and_nothing_is_saved() -> None:
    client, campaign_id, body = _post_turn(_CutOffProvider())

    assert "event: error" in body
    assert "cut off at the output token limit" in body
    assert "event: complete" not in body
    assert client.get(f"/api/v1/campaigns/{campaign_id}/turns").json() == []


def test_unexpected_provider_failure_stays_generic() -> None:
    _, _, body = _post_turn(_CrashingProvider())

    assert "event: error" in body
    assert "turn generation failed" in body
    assert "/secret/path" not in body
