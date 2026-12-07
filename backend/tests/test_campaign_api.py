from copy import deepcopy
from uuid import uuid4

from fastapi.testclient import TestClient

from app.domain.schemas import Character, CharacterRole, Turn
from app.main import create_app
from app.storage.characters import CharacterRepository
from app.storage.turns import TurnRepository
from app.storage.models import SnapshotRecord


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


def test_snapshot_lists_position_and_restores_campaign_and_turns() -> None:
    app = create_app("sqlite://")
    client = TestClient(app)
    user = Character(name="Ari", role=CharacterRole.USER)
    npc = Character(name="Mara", role=CharacterRole.NPC)
    with app.state.database.session_factory() as session:
        characters = CharacterRepository(session)
        characters.save(user)
        characters.save(npc)
    campaign = client.post(
        "/api/v1/campaigns",
        json={
            "title": "Ash Coast",
            "premise": "A storm is coming.",
            "user_character_id": str(user.id),
            "primary_npc_id": str(npc.id),
        },
    ).json()
    turn = Turn(
        campaign_id=campaign["id"],
        player_input="Open the old gate.",
        narration="The gate groans open.",
    )
    with app.state.database.session_factory() as session:
        TurnRepository(session).save(turn)

    snapshot_response = client.post(f"/api/v1/campaigns/{campaign['id']}/snapshots")
    assert snapshot_response.status_code == 201
    snapshot = snapshot_response.json()
    assert snapshot["sequence"] == 1
    assert len(snapshot["integrity_sha256"]) == 64
    assert len(client.get(f"/api/v1/campaigns/{campaign['id']}/snapshots").json()) == 1

    client.patch(
        f"/api/v1/campaigns/{campaign['id']}/prompt-settings",
        json={"story_tone": "grim"},
    )
    restored = client.post(
        f"/api/v1/campaigns/{campaign['id']}/snapshots/{snapshot['id']}/restore"
    )
    assert restored.status_code == 200
    assert restored.json()["prompt_settings"]["story_tone"] == ""
    with app.state.database.session_factory() as session:
        assert len(TurnRepository(session).list_for_campaign(campaign["id"])) == 1


def test_snapshot_restore_rejects_wrong_campaign_without_mutation() -> None:
    app = create_app("sqlite://")
    client = TestClient(app)
    response = client.post(f"/api/v1/campaigns/{uuid4()}/snapshots/{uuid4()}/restore")
    assert response.status_code == 404


def test_snapshot_integrity_failure_leaves_campaign_unchanged() -> None:
    app = create_app("sqlite://")
    client = TestClient(app)
    user = Character(name="Ari", role=CharacterRole.USER)
    npc = Character(name="Mara", role=CharacterRole.NPC)
    with app.state.database.session_factory() as session:
        characters = CharacterRepository(session)
        characters.save(user)
        characters.save(npc)
    campaign = client.post(
        "/api/v1/campaigns",
        json={
            "title": "Stable",
            "user_character_id": str(user.id),
            "primary_npc_id": str(npc.id),
        },
    ).json()
    snapshot = client.post(f"/api/v1/campaigns/{campaign['id']}/snapshots").json()
    with app.state.database.session_factory() as session:
        record = session.get(SnapshotRecord, snapshot["id"])
        assert record is not None
        payload = deepcopy(record.payload)
        payload["state"]["campaign"]["title"] = "Tampered"
        record.payload = payload
        session.commit()
    response = client.post(
        f"/api/v1/campaigns/{campaign['id']}/snapshots/{snapshot['id']}/restore"
    )
    assert response.status_code == 422
    assert client.get(f"/api/v1/campaigns/{campaign['id']}").json()["title"] == "Stable"
