from factories import (
    ScriptedProvider,
    campaign_api,
    completed_turn_id,
    parse_sse,
    streamed_narration,
)
from fastapi import FastAPI
from fastapi.testclient import TestClient

from app.domain.schemas import CharacterRole
from app.providers.mock import MockLLMProvider


def test_shared_fixtures_cover_the_playable_domain(
    campaign,
    characters,
    npc_state,
    outline,
    turn,
    snapshot,
    mock_provider: MockLLMProvider,
) -> None:
    user, npc = characters
    assert campaign.user_character_id == user.id
    assert campaign.primary_npc_id == npc.id
    assert user.role is CharacterRole.USER
    assert npc_state.character_id == npc.id
    assert outline.acts[0].scene_ids == [outline.scenes[0].id]
    assert turn.campaign_id == campaign.id
    assert snapshot.integrity_sha256
    assert mock_provider.response


def test_shared_client_fixture_starts_api(client: TestClient) -> None:
    response = client.get("/api/v1/health")

    assert response.status_code == 200


def test_shared_app_fixture_is_fastapi(app: FastAPI) -> None:
    assert isinstance(app, FastAPI)


def test_campaign_api_factory_plays_a_turn_end_to_end() -> None:
    provider = ScriptedProvider("The tide ", "turns.")
    api = campaign_api(provider, title="Factory Coast")

    response = api.stream_turn("look")

    events = parse_sse(response.text)
    assert events[-1][0] == "complete"
    assert streamed_narration(response.text) == "The tide turns."
    assert completed_turn_id(response.text) == str(api.saved_turns()[0].id)
    assert "Player action: look" in str(provider.last_prompt)
    campaign = api.client.get(f"/api/v1/campaigns/{api.id}").json()
    assert campaign["title"] == "Factory Coast"


def test_scripted_provider_raises_after_its_chunks() -> None:
    api = campaign_api(ScriptedProvider("Partial", error=RuntimeError("lost")))

    response = api.stream_turn()

    assert [name for name, _ in parse_sse(response.text)][-1] == "error"
    assert api.saved_turns() == []
