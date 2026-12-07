from uuid import UUID

from fastapi.testclient import TestClient

from app.domain.schemas import Character, CharacterRole
from app.main import create_app
from app.storage.characters import CharacterRepository
from app.storage.turns import TurnRepository


class SmokeProvider:
    def __init__(self) -> None:
        self.last_prompt: str | None = None

    async def stream(self, prompt: str):
        self.last_prompt = prompt
        yield "The shrine "
        yield "glows."


def test_first_session_smoke_covers_setup_context_streaming_and_persistence() -> None:
    """The no-credential release smoke path for the first playable session."""
    app = create_app("sqlite://")
    provider = SmokeProvider()
    app.state.llm_provider = provider
    client = TestClient(app)

    user = Character(name="Ari", role=CharacterRole.USER)
    npc = Character(name="Mara", role=CharacterRole.NPC)
    with app.state.database.session_factory() as session:
        CharacterRepository(session).save(user)
        CharacterRepository(session).save(npc)

    campaign_response = client.post(
        "/api/v1/campaigns",
        json={
            "title": "Smoke Campaign",
            "premise": "A testable opening.",
            "user_character_id": str(user.id),
            "primary_npc_id": str(npc.id),
        },
    )
    assert campaign_response.status_code == 201, "campaign creation stage failed"
    campaign_id = campaign_response.json()["id"]

    response = client.post(
        f"/api/v1/campaigns/{campaign_id}/turns/stream",
        json={"player_input": "Inspect the shrine."},
    )
    assert response.status_code == 200, "streaming stage failed"
    assert "The shrine " in response.text, "narration stage failed: first chunk missing"
    assert "glows." in response.text, "narration stage failed: final chunk missing"
    assert provider.last_prompt is not None, "context stage failed: no prompt was sent"
    assert "SX-5 roleplay framework v1." in provider.last_prompt
    assert "User character: Ari" in provider.last_prompt
    assert "Primary NPC: Mara" in provider.last_prompt

    with app.state.database.session_factory() as session:
        turns = TurnRepository(session).list_for_campaign(UUID(campaign_id))

    assert len(turns) == 1, "persistence stage failed: turn was not saved"
    assert turns[0].player_input == "Inspect the shrine."
    assert turns[0].narration == "The shrine glows."
