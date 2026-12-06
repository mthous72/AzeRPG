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
