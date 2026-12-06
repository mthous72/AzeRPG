from uuid import uuid4

from fastapi.testclient import TestClient

from app.main import create_app


def test_update_campaign_prompt_settings() -> None:
    client = TestClient(create_app("sqlite://"))
    response = client.post(
        "/api/v1/campaigns",
        json={
            "title": "Ash Coast",
            "user_character_id": str(uuid4()),
            "primary_npc_id": str(uuid4()),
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
    client = TestClient(create_app("sqlite://"))

    response = client.patch(
        f"/api/v1/campaigns/{uuid4()}/prompt-settings",
        json={"custom_instructions": "Test"},
    )

    assert response.status_code == 404
