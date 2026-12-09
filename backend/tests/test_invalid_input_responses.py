"""Invalid requests get a 4xx with a message, never a 500 (#115)."""

import json
from datetime import UTC, datetime, timedelta
from uuid import UUID, uuid4

import pytest
from factories import ScriptedProvider, completed_turn_id, create_campaign
from fastapi import FastAPI
from fastapi.testclient import TestClient

from app.domain.schemas import BeatStatus, Turn
from app.main import create_app
from app.storage.turns import TurnRepository


@pytest.fixture
def api() -> tuple[FastAPI, TestClient]:
    app = create_app("sqlite://")
    # raise_server_exceptions=False so a regression shows up as a 500, not a crash.
    return app, TestClient(app, raise_server_exceptions=False)


def _detail(response) -> str:  # type: ignore[no-untyped-def]
    return json.dumps(response.json()["detail"])


def test_unknown_outline_mode_returns_422(api: tuple[FastAPI, TestClient]) -> None:
    app, client = api
    campaign_id = create_campaign(app, client)
    response = client.post(
        f"/api/v1/campaigns/{campaign_id}/outline",
        json={"mode": "chaotic", "brief": "Find the hidden road."},
    )
    assert response.status_code == 422
    assert "mode" in _detail(response)


def test_illegal_beat_transition_returns_409(api: tuple[FastAPI, TestClient]) -> None:
    app, client = api
    campaign_id = create_campaign(app, client)
    draft = client.post(
        f"/api/v1/campaigns/{campaign_id}/outline",
        json={"mode": "guided", "brief": "Find the hidden road."},
    ).json()
    beat = draft["beats"][0]
    assert beat["status"] == BeatStatus.PLANNED.value
    response = client.post(
        f"/api/v1/campaigns/{campaign_id}/outlines/{draft['version']}/beats/{beat['id']}/transition",
        json={
            "target_status": BeatStatus.COMPLETED.value,
            "source": "player_action",
            "reason": "Skip straight to the end.",
        },
    )
    assert response.status_code == 409
    assert "invalid beat transition" in _detail(response)


def test_unapproved_npc_state_proposal_returns_422(api: tuple[FastAPI, TestClient]) -> None:
    app, client = api
    campaign_id = create_campaign(app, client)
    response = client.post(
        f"/api/v1/campaigns/{campaign_id}/primary-npc/state",
        json={"updates": {"goals": ["Guard the gate"]}, "source": "scene", "reason": "Test"},
    )
    assert response.status_code == 422
    assert "approved" in _detail(response)


def test_unsupported_npc_state_field_returns_422(api: tuple[FastAPI, TestClient]) -> None:
    app, client = api
    campaign_id = create_campaign(app, client)
    response = client.post(
        f"/api/v1/campaigns/{campaign_id}/primary-npc/state",
        json={
            "updates": {"wings": True},
            "source": "scene",
            "reason": "Test",
            "status": "approved",
        },
    )
    assert response.status_code == 422
    assert "unsupported" in _detail(response)


@pytest.mark.parametrize("change_type", ["damage", "healing"])
def test_hp_change_without_hit_points_returns_422(
    api: tuple[FastAPI, TestClient], change_type: str
) -> None:
    _, client = api
    response = client.post(
        "/api/v1/rules/mechanical-change",
        json={
            "state": {},
            "change_type": change_type,
            "amount": 3,
            "source": "trap",
            "reason": "Test",
        },
    )
    assert response.status_code == 422
    assert "hit points" in _detail(response)


def test_condition_change_without_condition_returns_422(
    api: tuple[FastAPI, TestClient],
) -> None:
    _, client = api
    response = client.post(
        "/api/v1/rules/mechanical-change",
        json={"state": {}, "change_type": "condition_added", "source": "s", "reason": "r"},
    )
    assert response.status_code == 422
    assert "condition is required" in _detail(response)


def test_complete_event_includes_generated_turn_id(api: tuple[FastAPI, TestClient]) -> None:
    app, client = api
    app.state.llm_provider = ScriptedProvider("The tide turns.")
    campaign_id = create_campaign(app, client)
    response = client.post(
        f"/api/v1/campaigns/{campaign_id}/turns/stream", json={"player_input": "look"}
    )
    assert response.status_code == 200
    turn_id = completed_turn_id(response.text)
    assert turn_id is not None
    with app.state.database.session_factory() as session:
        turns = TurnRepository(session).list_for_campaign(UUID(campaign_id))
    assert [str(turn.id) for turn in turns] == [turn_id]


def test_outcome_summary_ignores_other_turns(api: tuple[FastAPI, TestClient]) -> None:
    app, client = api
    app.state.llm_provider = ScriptedProvider("The tide turns.")
    campaign_id = create_campaign(app, client)
    # A concurrent turn with outcomes that sorts after the streamed one; it must
    # not be summarized as the outcome of the turn streamed below.
    with app.state.database.session_factory() as session:
        TurnRepository(session).save(
            Turn(
                id=uuid4(),
                campaign_id=UUID(campaign_id),
                player_input="other",
                narration="Elsewhere.",
                applied_update_ids=[uuid4()],
                created_at=datetime.now(UTC).replace(tzinfo=None) + timedelta(hours=1),
            )
        )
    response = client.post(
        f"/api/v1/campaigns/{campaign_id}/turns/stream", json={"player_input": "look"}
    )
    assert response.status_code == 200
    assert "__AZERPG_STATE__" not in response.text
    assert completed_turn_id(response.text) is not None
