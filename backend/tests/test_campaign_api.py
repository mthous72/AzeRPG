from copy import deepcopy
from uuid import uuid4

from factories import campaign_api, create_campaign, make_app, save_characters
from fastapi.testclient import TestClient

from app.domain.schemas import BeatStatus, Character, CharacterRole, Turn
from app.storage.models import SnapshotRecord
from app.storage.turns import TurnRepository


def test_create_and_get_campaign() -> None:
    app = make_app()
    client = TestClient(app)
    user, npc = save_characters(app)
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
    client = TestClient(make_app())

    response = client.get(f"/api/v1/campaigns/{uuid4()}")

    assert response.status_code == 404


def test_campaign_creation_persists_prompt_settings() -> None:
    app = make_app()
    client = TestClient(app)
    campaign_id = create_campaign(
        app,
        client,
        title="Quiet Roads",
        prompt_settings={
            "story_tone": "quiet and atmospheric",
            "content_boundaries": "fade to black",
            "custom_instructions": "Keep the mystery unresolved.",
        },
    )

    restored = client.get(f"/api/v1/campaigns/{campaign_id}").json()
    assert restored["prompt_settings"]["story_tone"] == "quiet and atmospheric"
    assert restored["prompt_settings"]["content_boundaries"] == "fade to black"
    assert restored["prompt_settings"]["custom_instructions"] == (
        "Keep the mystery unresolved."
    )


def test_campaign_creation_rejects_same_user_and_npc_id() -> None:
    client = TestClient(make_app())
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
    client = TestClient(make_app())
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
    app = make_app()
    client = TestClient(app)
    # Swapped: the "player" is an NPC and the "NPC" a player character.
    first, second = save_characters(
        app,
        Character(name="One", role=CharacterRole.NPC),
        Character(name="Two", role=CharacterRole.USER),
    )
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
    client = TestClient(make_app())
    response = client.post(
        "/api/v1/campaigns",
        json={
            "title": "Invalid campaign",
            "user_character_id": "not-a-uuid",
            "primary_npc_id": str(uuid4()),
        },
    )

    assert response.status_code == 422


def test_outline_review_and_beat_transition_are_persisted() -> None:
    api = campaign_api()
    client, campaign = api.client, {"id": api.id}

    generated = client.post(
        f"/api/v1/campaigns/{campaign['id']}/outline",
        json={
            "mode": "guided",
            "brief": "Find the hidden road.",
            "source": "campaign_setup",
            "reason": "Player requested a guided opening.",
        },
    )
    assert generated.status_code == 200
    draft = generated.json()
    assert draft["review_status"] == "draft"
    assert draft["change_history"][0]["source"] == "campaign_setup"

    reviewed = client.post(
        f"/api/v1/campaigns/{campaign['id']}/outlines/1/review",
        json={"status": "accepted", "reason": "Ready to begin play."},
    )
    assert reviewed.status_code == 200
    assert reviewed.json()["review_status"] == "accepted"

    beat = draft["beats"][0]
    transitioned = client.post(
        f"/api/v1/campaigns/{campaign['id']}/outlines/1/beats/{beat['id']}/transition",
        json={
            "target_status": BeatStatus.ACTIVE.value,
            "source": "player_action",
            "reason": "The player approaches the scene.",
        },
    )
    assert transitioned.status_code == 200
    active = next(item for item in transitioned.json()["beats"] if item["id"] == beat["id"])
    assert active["status"] == BeatStatus.ACTIVE.value
    assert transitioned.json()["change_history"][-1]["source"] == "player_action"


def test_snapshot_lists_position_and_restores_campaign_and_turns() -> None:
    api = campaign_api(premise="A storm is coming.")
    app, client, campaign = api.app, api.client, {"id": api.id}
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
    client = TestClient(make_app())
    response = client.post(f"/api/v1/campaigns/{uuid4()}/snapshots/{uuid4()}/restore")
    assert response.status_code == 404


def test_snapshot_integrity_failure_leaves_campaign_unchanged() -> None:
    api = campaign_api(title="Stable")
    app, client, campaign = api.app, api.client, {"id": api.id}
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
    assert response.status_code == 409
    assert response.json()["detail"] == "snapshot integrity check failed"
    assert client.get(f"/api/v1/campaigns/{campaign['id']}").json()["title"] == "Stable"
