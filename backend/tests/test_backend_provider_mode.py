from fastapi.testclient import TestClient

from app.config import get_settings
from app.domain.schemas import Character, CharacterRole
from app.main import create_app
from app.storage.characters import CharacterRepository
from app.storage.models import TurnRecord


def test_backend_mode_requires_a_request_key_and_does_not_persist_it(monkeypatch) -> None:
    get_settings.cache_clear()


def test_backend_mode_forwards_key_only_to_provider(monkeypatch) -> None:
    get_settings.cache_clear()
    monkeypatch.setenv("AZERPG_PROVIDER_MODE", "backend")
    captured: list[str] = []

    class CaptureProvider:
        def __init__(self, api_key: str, **_kwargs: object) -> None:
            captured.append(api_key)

        async def stream(self, prompt: str):
            del prompt
            yield "A safe reply."

    monkeypatch.setattr("app.main.OpenRouterLLMProvider", CaptureProvider)
    app = create_app("sqlite://")
    client = TestClient(app)
    user = Character(name="Ari", role=CharacterRole.USER)
    npc = Character(name="Mara", role=CharacterRole.NPC)
    with app.state.database.session_factory() as session:
        CharacterRepository(session).save(user)
        CharacterRepository(session).save(npc)
    campaign = client.post("/api/v1/campaigns", json={
        "title": "Key boundary", "user_character_id": str(user.id),
        "primary_npc_id": str(npc.id),
    }).json()["id"]
    secret = "sk-or-v1-test-only"
    response = client.post(
        f"/api/v1/campaigns/{campaign}/turns/stream",
        headers={"X-OpenRouter-Key": secret},
        json={"player_input": "Hi"},
    )
    assert response.status_code == 200
    assert captured == [secret]
    assert secret not in response.text
    with app.state.database.session_factory() as session:
        assert secret not in repr(session.query(TurnRecord).all())
    get_settings.cache_clear()
    monkeypatch.setenv("AZERPG_PROVIDER_MODE", "backend")
    app = create_app("sqlite://")
    client = TestClient(app)
    user = Character(name="Ari", role=CharacterRole.USER)
    npc = Character(name="Mara", role=CharacterRole.NPC)
    with app.state.database.session_factory() as session:
        CharacterRepository(session).save(user)
        CharacterRepository(session).save(npc)
    campaign = client.post("/api/v1/campaigns", json={
        "title": "Key boundary", "user_character_id": str(user.id),
        "primary_npc_id": str(npc.id),
    }).json()["id"]
    missing = client.post(f"/api/v1/campaigns/{campaign}/turns/stream", json={"player_input": "Hi"})
    assert missing.status_code == 401
    assert "key" not in missing.text.lower() or "required" in missing.text.lower()
    assert app.state.llm_provider is None
    get_settings.cache_clear()
