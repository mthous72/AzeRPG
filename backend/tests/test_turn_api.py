from fastapi.testclient import TestClient

from app.domain.schemas import Character, CharacterRole
from app.main import create_app
from app.storage.characters import CharacterRepository
from app.storage.turns import TurnRepository


class Provider:
    async def stream(self, prompt: str):
        assert "Player action: inspect the shrine." in prompt
        yield "The shrine glows."
        yield " A door opens."


class StructuredProvider:
    async def stream(self, prompt: str):
        del prompt
        yield (
            '{"narration":"The envoy bows.","proposals":[{"type":"npc_state",'
            '"updates":{"emotions":{"trust":0.5}},"source":"scene",'
            '"reason":"The envoy accepts the parley."}]}'
        )


def test_streamed_turn_persists_after_success() -> None:
    app = create_app("sqlite://")
    app.state.llm_provider = Provider()
    client = TestClient(app)
    user_character = Character(name="Mara", role=CharacterRole.USER)
    primary_npc = Character(name="Edrin", role=CharacterRole.NPC)
    with app.state.database.session_factory() as session:
        characters = CharacterRepository(session)
        characters.save(user_character)
        characters.save(primary_npc)

    campaign_response = client.post(
        "/api/v1/campaigns",
        json={
            "title": "Ash Coast",
            "user_character_id": str(user_character.id),
            "primary_npc_id": str(primary_npc.id),
        },
    )
    assert campaign_response.status_code == 201
    campaign_id = campaign_response.json()["id"]

    response = client.post(
        f"/api/v1/campaigns/{campaign_id}/turns/stream",
        json={"player_input": "inspect the shrine."},
    )

    assert response.status_code == 200
    assert "The shrine glows." in response.text
    assert "A door opens." in response.text
    with app.state.database.session_factory() as session:
        from uuid import UUID

        turns = TurnRepository(session).list_for_campaign(UUID(campaign_id))
        assert len(turns) == 1
        assert turns[0].narration == "The shrine glows. A door opens."


def test_streamed_turn_requires_configured_provider() -> None:
    app = create_app("sqlite://")
    client = TestClient(app)
    user_character = Character(name="Mara", role=CharacterRole.USER)
    primary_npc = Character(name="Edrin", role=CharacterRole.NPC)
    with app.state.database.session_factory() as session:
        characters = CharacterRepository(session)
        characters.save(user_character)
        characters.save(primary_npc)
    campaign_response = client.post(
        "/api/v1/campaigns",
        json={
            "title": "Ash Coast",
            "user_character_id": str(user_character.id),
            "primary_npc_id": str(primary_npc.id),
        },
    )
    campaign_id = campaign_response.json()["id"]

    response = client.post(
        f"/api/v1/campaigns/{campaign_id}/turns/stream",
        json={"player_input": "wait."},
    )

    assert response.status_code == 503


def test_structured_turn_applies_and_persists_npc_proposal() -> None:
    app = create_app("sqlite://")
    app.state.llm_provider = StructuredProvider()
    client = TestClient(app)
    user_character = Character(name="Mara", role=CharacterRole.USER)
    primary_npc = Character(name="Edrin", role=CharacterRole.NPC)
    with app.state.database.session_factory() as session:
        characters = CharacterRepository(session)
        characters.save(user_character)
        characters.save(primary_npc)
    campaign_response = client.post(
        "/api/v1/campaigns",
        json={
            "title": "Ash Coast",
            "user_character_id": str(user_character.id),
            "primary_npc_id": str(primary_npc.id),
        },
    )
    campaign_id = campaign_response.json()["id"]

    response = client.post(
        f"/api/v1/campaigns/{campaign_id}/turns/stream",
        json={"player_input": "parley."},
    )

    assert response.status_code == 200
    assert "The envoy bows." in response.text
    with app.state.database.session_factory() as session:
        from uuid import UUID

        campaign = client.get(f"/api/v1/campaigns/{campaign_id}").json()
        turns = TurnRepository(session).list_for_campaign(UUID(campaign_id))
        assert campaign["primary_npc_state"]["emotions"] == {"trust": 0.5}
        assert len(turns[0].applied_update_ids) == 1
        assert turns[0].proposed_updates[0]["type"] == "npc_state"
