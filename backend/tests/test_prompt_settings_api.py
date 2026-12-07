from uuid import uuid4

from fastapi.testclient import TestClient

from app.domain.schemas import Character, CharacterRole
from app.main import create_app
from app.storage.characters import CharacterRepository


def _campaign_characters(app):
    user = Character(name="Ari", role=CharacterRole.USER)
    npc = Character(name="Mara", role=CharacterRole.NPC)
    with app.state.database.session_factory() as session:
        characters = CharacterRepository(session)
        characters.save(user)
        characters.save(npc)
    return user, npc


def test_update_campaign_prompt_settings() -> None:
    app = create_app("sqlite://")
    client = TestClient(app)
    user, npc = _campaign_characters(app)
    response = client.post(
        "/api/v1/campaigns",
        json={
            "title": "Ash Coast",
            "user_character_id": str(user.id),
            "primary_npc_id": str(npc.id),
        },
    )
    campaign_id = response.json()["id"]

    updated = client.patch(
        f"/api/v1/campaigns/{campaign_id}/prompt-settings",
        json={
            "story_tone": "Quiet and atmospheric.",
            "world_rules": "Magic has a cost.",
            "custom_instructions": "Favor meaningful NPC reactions.",
            "content_boundaries": "Respect campaign boundaries.",
        },
    )

    assert updated.status_code == 200
    assert updated.json()["prompt_settings"]["custom_instructions"] == (
        "Favor meaningful NPC reactions."
    )


def test_update_prompt_settings_requires_existing_campaign() -> None:
    app = create_app("sqlite://")
    client = TestClient(app)

    response = client.patch(
        f"/api/v1/campaigns/{uuid4()}/prompt-settings",
        json={"custom_instructions": "Test"},
    )

    assert response.status_code == 404


def test_prompt_settings_version_preview_and_reset() -> None:
    app = create_app("sqlite://")
    client = TestClient(app)
    user, npc = _campaign_characters(app)
    response = client.post(
        "/api/v1/campaigns",
        json={
            "title": "Ash Coast",
            "user_character_id": str(user.id),
            "primary_npc_id": str(npc.id),
        },
    )
    campaign_id = response.json()["id"]

    updated = client.patch(
        f"/api/v1/campaigns/{campaign_id}/prompt-settings",
        json={
            "custom_instructions": "Use atmospheric prose.",
            "model_settings": {
                "model": "test/model",
                "temperature": 0.4,
                "max_output_tokens": 1000,
            },
        },
    )
    assert updated.json()["prompt_settings"]["prompt_version"] == 2
    assert updated.json()["prompt_settings"]["model_settings"]["model"] == "test/model"

    preview = client.post(
        f"/api/v1/campaigns/{campaign_id}/prompt-preview",
        json={"engine_instructions": "protected engine"},
    )
    assert preview.status_code == 200
    assert preview.json()["estimated_tokens"] > 0
    assert preview.json()["layers"][0]["protected"] is True
    assert "[campaign]" in preview.json()["text"]

    reset = client.post(f"/api/v1/campaigns/{campaign_id}/prompt-settings/reset")
    assert reset.status_code == 200
    assert reset.json()["prompt_settings"]["custom_instructions"] == ""
    assert reset.json()["prompt_settings"]["prompt_version"] == 3
