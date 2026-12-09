from typing import Any
from uuid import UUID

from fastapi.testclient import TestClient

from app.domain.schemas import (
    BeatStatus,
    Character,
    CharacterRole,
    CheckKind,
    NarrativeCheckRequest,
    Snapshot,
    Turn,
)
from app.engine.rules import NarrativeCheckEngine
from app.engine.snapshots import state_digest
from app.main import create_app
from app.storage.characters import CharacterRepository
from app.storage.repositories import SnapshotRepository
from app.storage.turns import TurnRepository


def _setup() -> tuple[Any, TestClient, str]:
    app = create_app("sqlite://")
    client = TestClient(app)
    user = Character(name="Ari", role=CharacterRole.USER)
    npc = Character(name="Mara", role=CharacterRole.NPC)
    with app.state.database.session_factory() as session:
        CharacterRepository(session).save(user)
        CharacterRepository(session).save(npc)
    campaign = client.post(
        "/api/v1/campaigns",
        json={
            "title": "Ash Coast",
            "user_character_id": str(user.id),
            "primary_npc_id": str(npc.id),
        },
    ).json()
    campaign_id = campaign["id"]
    assert client.post(
        f"/api/v1/campaigns/{campaign_id}/outline",
        json={
            "mode": "guided",
            "brief": "Find the hidden road.",
            "source": "campaign_setup",
            "reason": "Opening outline.",
        },
    ).status_code == 200
    return app, client, campaign_id


def _play_turn(app: Any, campaign_id: str, action: str) -> None:
    result = NarrativeCheckEngine().resolve(
        NarrativeCheckRequest(
            check_kind=CheckKind.ABILITY, ability="strength", ability_score=14, dc=10, seed=1
        )
    )
    turn = Turn(
        campaign_id=UUID(campaign_id),
        player_input=action,
        narration=f"You {action}.",
        rules_results=[result],
    )
    with app.state.database.session_factory() as session:
        TurnRepository(session).save(turn)


def _first_beat(client: TestClient, campaign_id: str) -> dict[str, Any]:
    outline = client.get(f"/api/v1/campaigns/{campaign_id}/outlines").json()[-1]
    return outline["beats"][0]


def _activate_first_beat(client: TestClient, campaign_id: str) -> None:
    beat = _first_beat(client, campaign_id)
    response = client.post(
        f"/api/v1/campaigns/{campaign_id}/outlines/1/beats/{beat['id']}/transition",
        json={
            "target_status": BeatStatus.ACTIVE.value,
            "source": "player_action",
            "reason": "The player approaches the scene.",
        },
    )
    assert response.status_code == 200


def test_restore_rolls_back_turns_rule_outcomes_outline_and_later_snapshots() -> None:
    app, client, campaign_id = _setup()
    _play_turn(app, campaign_id, "open the gate")
    early = client.post(f"/api/v1/campaigns/{campaign_id}/snapshots").json()
    planned_status = _first_beat(client, campaign_id)["status"]

    _activate_first_beat(client, campaign_id)
    _play_turn(app, campaign_id, "cross the bridge")
    late = client.post(f"/api/v1/campaigns/{campaign_id}/snapshots").json()
    assert late["sequence"] == 2
    assert len(client.get(f"/api/v1/campaigns/{campaign_id}/rule-outcomes").json()) == 2

    response = client.post(
        f"/api/v1/campaigns/{campaign_id}/snapshots/{early['id']}/restore"
    )

    assert response.status_code == 200
    assert len(client.get(f"/api/v1/campaigns/{campaign_id}/turns").json()) == 1
    assert len(client.get(f"/api/v1/campaigns/{campaign_id}/rule-outcomes").json()) == 1
    assert _first_beat(client, campaign_id)["status"] == planned_status
    snapshots = client.get(f"/api/v1/campaigns/{campaign_id}/snapshots").json()
    assert [item["id"] for item in snapshots] == [early["id"]]


def test_play_after_restore_lists_one_snapshot_per_turn() -> None:
    app, client, campaign_id = _setup()
    _play_turn(app, campaign_id, "open the gate")
    first = client.post(f"/api/v1/campaigns/{campaign_id}/snapshots").json()
    _play_turn(app, campaign_id, "cross the bridge")
    client.post(f"/api/v1/campaigns/{campaign_id}/snapshots")

    client.post(f"/api/v1/campaigns/{campaign_id}/snapshots/{first['id']}/restore")
    _play_turn(app, campaign_id, "climb the wall")
    client.post(f"/api/v1/campaigns/{campaign_id}/snapshots")

    sequences = sorted(
        item["sequence"]
        for item in client.get(f"/api/v1/campaigns/{campaign_id}/snapshots").json()
    )
    assert sequences == [1, 2]


def test_snapshot_without_outlines_leaves_outlines_unchanged() -> None:
    app, client, campaign_id = _setup()
    _activate_first_beat(client, campaign_id)
    campaign = client.get(f"/api/v1/campaigns/{campaign_id}").json()
    # The format used before outlines were captured.
    state = {"campaign": campaign, "turns": []}
    legacy = Snapshot(
        campaign_id=UUID(campaign_id),
        sequence=0,
        state=state,
        integrity_sha256=state_digest(state),
    )
    with app.state.database.session_factory() as session:
        SnapshotRepository(session).save(legacy)

    response = client.post(
        f"/api/v1/campaigns/{campaign_id}/snapshots/{legacy.id}/restore"
    )

    assert response.status_code == 200
    assert _first_beat(client, campaign_id)["status"] == BeatStatus.ACTIVE.value


def test_invalid_snapshot_state_returns_422_and_changes_nothing() -> None:
    app, client, campaign_id = _setup()
    _play_turn(app, campaign_id, "open the gate")
    for state in (
        {"campaign": "not an object", "turns": []},
        {"campaign": {"id": campaign_id}, "turns": []},
        {
            "campaign": client.get(f"/api/v1/campaigns/{campaign_id}").json(),
            "turns": [],
            "outlines": "not a list",
        },
    ):
        bad = Snapshot(
            campaign_id=UUID(campaign_id),
            sequence=0,
            state=state,
            integrity_sha256=state_digest(state),
        )
        with app.state.database.session_factory() as session:
            SnapshotRepository(session).save(bad)

        response = client.post(
            f"/api/v1/campaigns/{campaign_id}/snapshots/{bad.id}/restore"
        )

        assert response.status_code == 422
        assert response.json()["detail"] == "snapshot state is invalid"
        assert len(client.get(f"/api/v1/campaigns/{campaign_id}/turns").json()) == 1
