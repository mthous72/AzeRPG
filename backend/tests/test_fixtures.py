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
