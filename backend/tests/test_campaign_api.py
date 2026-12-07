from uuid import uuid4

from fastapi.testclient import TestClient

from app.domain.schemas import Character, CharacterRole, Turn
from app.main import create_app
from app.storage.characters import CharacterRepository
from app.storage.turns import TurnRepository


def test_create_and_get_campaign() -> None:
    app = create_app("sqlite://")
    client = TestClient(app)
    user = Character(name="Ari", role=CharacterRole.USER)
    npc = Character(name="Mara", role=CharacterRole.NPC)
    with app.state.database.session_factory() as session:
        characters = CharacterRepository(session)
        characters.save(user)
        characters.save(npc)
    user_id, npc_id = str(user.id), str(npc.id)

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
    app = create_app("sqlite://")
    client = TestClient(app)
    user = Character(name="Ari", role=CharacterRole.USER)
    npc = Character(name="Mara", role=CharacterRole.NPC)
    with app.state.database.session_factory() as session:
        characters = CharacterRepository(session)
        characters.save(user)
        characters.save(npc)
    response = client.post(
        "/api/v1/campaigns",
        json={
            "title": "Quiet Roads",
            "user_character_id": str(user.id),
            "primary_npc_id": str(npc.id),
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


def test_campaign_creation_rejects_missing_characters() -> None:
    client = TestClient(create_app("sqlite://"))
    response = client.post(
        "/api/v1/campaigns",
        json={
            "title": "Missing",
            "user_character_id": str(uuid4()),
            "primary_npc_id": str(uuid4()),
        },
    )
    assert response.status_code == 404


def test_campaign_creation_rejects_mismatched_character_roles() -> None:
    app = create_app("sqlite://")
    client = TestClient(app)
    first = Character(name="One", role=CharacterRole.NPC)
    second = Character(name="Two", role=CharacterRole.USER)
    with app.state.database.session_factory() as session:
        characters = CharacterRepository(session)
        characters.save(first)
        characters.save(second)
    response = client.post(
        "/api/v1/campaigns",
        json={
            "title": "Wrong roles",
            "user_character_id": str(first.id),
            "primary_npc_id": str(second.id),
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



def test_recap_uses_persisted_turns_not_request_payload() -> None:
    app = create_app("sqlite://")
    client = TestClient(app)
    user = Character(name="Ari", role=CharacterRole.USER)
    npc = Character(name="Mara", role=CharacterRole.NPC)
    with app.state.database.session_factory() as session:
        characters = CharacterRepository(session)
        characters.save(user)
        characters.save(npc)
    campaign_id = client.post(
        "/api/v1/campaigns",
        json={
            "title": "Ash Coast",
            "user_character_id": str(user.id),
            "primary_npc_id": str(npc.id),
        },
    ).json()["id"]
    from uuid import UUID

    with app.state.database.session_factory() as session:
        TurnRepository(session).save(
            Turn(
                campaign_id=UUID(campaign_id),
                player_input="Open the gate",
                narration="The gate opens.",
            )
        )
    fake = Turn(
        campaign_id=UUID(campaign_id),
        player_input="Fabricated action",
        narration="This must not appear.",
    )

    response = client.post(
        f"/api/v1/campaigns/{campaign_id}/recap",
        json={"turns": [fake.model_dump(mode="json")]},
    )

    assert response.status_code == 200
    assert response.json()["turn_ids"]
    assert "The gate opens." in response.json()["summary"]
    assert "This must not appear." not in response.json()["summary"]



def test_outline_versions_are_persisted_and_retrievable() -> None:
    app = create_app("sqlite://")
    client = TestClient(app)
    user = Character(name="Ari", role=CharacterRole.USER)
    npc = Character(name="Mara", role=CharacterRole.NPC)
    with app.state.database.session_factory() as session:
        characters = CharacterRepository(session)
        characters.save(user)
        characters.save(npc)
    campaign_id = client.post(
        "/api/v1/campaigns",
        json={
            "title": "Ash Coast",
            "user_character_id": str(user.id),
            "primary_npc_id": str(npc.id),
        },
    ).json()["id"]

    first = client.post(
        f"/api/v1/campaigns/{campaign_id}/outline",
        json={"mode": "guided", "brief": "Find the road."},
    )
    second = client.post(
        f"/api/v1/campaigns/{campaign_id}/outline",
        json={"mode": "guided", "brief": "Return to the harbor."},
    )

    assert first.status_code == 200
    assert second.status_code == 200
    assert first.json()["version"] == 1
    assert first.json()["previous_version"] is None
    assert second.json()["version"] == 2
    assert second.json()["previous_version"] == 1

    history = client.get(f"/api/v1/campaigns/{campaign_id}/outlines")
    restored = client.get(f"/api/v1/campaigns/{campaign_id}/outlines/1")
    assert [draft["version"] for draft in history.json()] == [1, 2]
    assert restored.json()["brief"] == "Find the road."
