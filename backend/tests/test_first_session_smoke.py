from uuid import UUID

from factories import ScriptedProvider, make_app, save_characters
from fastapi.testclient import TestClient

from app.domain.schemas import Character, CharacterRole
from app.storage.turns import TurnRepository


def test_first_session_smoke_covers_setup_context_streaming_and_persistence() -> None:
    """The no-credential release smoke path for the first playable session."""
    provider = ScriptedProvider("The shrine ", "glows.")
    app = make_app(provider)
    client = TestClient(app)
    user, npc = save_characters(
        app,
        Character(name="Ari", role=CharacterRole.USER),
        Character(name="Mara", role=CharacterRole.NPC),
    )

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
    assert "SX-5 roleplay framework v1." in provider.last_prompt.text
    assert "User character: Ari" in provider.last_prompt.text
    assert "Primary NPC: Mara" in provider.last_prompt.text

    with app.state.database.session_factory() as session:
        turns = TurnRepository(session).list_for_campaign(UUID(campaign_id))

    assert len(turns) == 1, "persistence stage failed: turn was not saved"
    assert turns[0].player_input == "Inspect the shrine."
    assert turns[0].narration == "The shrine glows."
