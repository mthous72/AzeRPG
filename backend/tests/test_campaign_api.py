from uuid import uuid4

from fastapi.testclient import TestClient

from app.main import create_app


def test_create_and_get_campaign() -> None:
    client = TestClient(create_app("sqlite://"))
    user_id = str(uuid4())
    npc_id = str(uuid4())

    response = client.post(
        "/api/v1/campaigns",
        json={
            "title": "Ash Coast",
            "premise": "A storm is coming.",
            "user_character_id": user_id,
            "primary_npc_id": npc_id,
        },
    )

    assert response.status_code == 201
    campaign = response.json()
    assert campaign["title"] == "Ash Coast"

    restored = client.get(f"/api/v1/campaigns/{campaign['id']}")
    assert restored.status_code == 200
    assert restored.json() == campaign


def test_get_missing_campaign_returns_404() -> None:
    client = TestClient(create_app("sqlite://"))

    response = client.get(f"/api/v1/campaigns/{uuid4()}")

    assert response.status_code == 404


def test_campaign_creation_persists_prompt_settings() -> None:
    client = TestClient(create_app("sqlite://"))
    user_id = str(uuid4())
    npc_id = str(uuid4())
    response = client.post(
        "/api/v1/campaigns",
        json={
            "title": "Quiet Roads",
            "user_character_id": user_id,
            "primary_npc_id": npc_id,
            "prompt_settings": {
                "story_tone": "quiet and atmospheric",
                "content_boundaries": "fade to black",
                "custom_instructions": "Keep the mystery unresolved.",
            },
        },
    )

    assert response.status_code == 201
    campaign_id = response.json()["id"]
    restored = client.get(f"/api/v1/campaigns/{campaign_id}").json()
    assert restored["prompt_settings"]["story_tone"] == "quiet and atmospheric"
    assert restored["prompt_settings"]["content_boundaries"] == "fade to black"
    assert restored["prompt_settings"]["custom_instructions"] == (
        "Keep the mystery unresolved."
    )


def test_campaign_creation_rejects_same_user_and_npc_id() -> None:
    client = TestClient(create_app("sqlite://"))
    character_id = str(uuid4())
    response = client.post(
        "/api/v1/campaigns",
        json={
            "title": "Invalid campaign",
            "user_character_id": character_id,
            "primary_npc_id": character_id,
        },
    )

    assert response.status_code == 422


def test_campaign_creation_rejects_invalid_uuid() -> None:
    client = TestClient(create_app("sqlite://"))
    response = client.post(
        "/api/v1/campaigns",
        json={
            "title": "Invalid campaign",
            "user_character_id": "not-a-uuid",
            "primary_npc_id": str(uuid4()),
        },
    )

    assert response.status_code == 422
