"""Invalid requests get a 4xx with a message, never a 500 (#115)."""

import json
from datetime import UTC, datetime, timedelta
from uuid import UUID, uuid4

import pytest
from fastapi import FastAPI
from fastapi.testclient import TestClient

from app.domain.schemas import BeatStatus, Character, CharacterRole, Turn
from app.main import create_app
from app.storage.characters import CharacterRepository
from app.storage.turns import TurnRepository


class NarratingProvider:
    async def stream(self, prompt: str):  # type: ignore[no-untyped-def]
        del prompt
        yield "The tide turns."


@pytest.fixture
def api() -> tuple[FastAPI, TestClient]:
    app = create_app("sqlite://")
    # raise_server_exceptions=False so a regression shows up as a 500, not a crash.
    return app, TestClient(app, raise_server_exceptions=False)


def _campaign(app: FastAPI, client: TestClient) -> str:
    user = Character(name="Ari", role=CharacterRole.USER)
    npc = Character(name="Mara", role=CharacterRole.NPC)
    with app.state.database.session_factory() as session:
        characters = CharacterRepository(session)
        characters.save(user)
        characters.save(npc)
    response = client.post(
        "/api/v1/campaigns",
        json={
            "title": "Ash Coast",
            "user_character_id": str(user.id),
            "primary_npc_id": str(npc.id),
        },
    )
    assert response.status_code == 201
    campaign_id: str = response.json()["id"]
    return campaign_id


def _detail(response) -> str:  # type: ignore[no-untyped-def]
    return json.dumps(response.json()["detail"])


def test_unknown_outline_mode_returns_422(api: tuple[FastAPI, TestClient]) -> None:
    app, client = api
    campaign_id = _campaign(app, client)
    response = client.post(
        f"/api/v1/campaigns/{campaign_id}/outline",
        json={"mode": "chaotic", "brief": "Find the hidden road."},
    )
    assert response.status_code == 422
    assert "mode" in _detail(response)


def test_illegal_beat_transition_returns_409(api: tuple[FastAPI, TestClient]) -> None:
    app, client = api
    campaign_id = _campaign(app, client)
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
    campaign_id = _campaign(app, client)
    response = client.post(
        f"/api/v1/campaigns/{campaign_id}/primary-npc/state",
        json={"updates": {"goals": ["Guard the gate"]}, "source": "scene", "reason": "Test"},
    )
    assert response.status_code == 422
    assert "approved" in _detail(response)


def test_unsupported_npc_state_field_returns_422(api: tuple[FastAPI, TestClient]) -> None:
    app, client = api
    campaign_id = _campaign(app, client)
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


def _complete_turn_id(body: str) -> str | None:
    marker = "event: complete\ndata: "
    assert marker in body
    payload = json.loads(body.split(marker, 1)[1].split("\n", 1)[0])
    value: str | None = payload["turn_id"]
    return value


def test_complete_event_includes_generated_turn_id(api: tuple[FastAPI, TestClient]) -> None:
    app, client = api
    app.state.llm_provider = NarratingProvider()
    campaign_id = _campaign(app, client)
    response = client.post(
        f"/api/v1/campaigns/{campaign_id}/turns/stream", json={"player_input": "look"}
    )
    assert response.status_code == 200
    turn_id = _complete_turn_id(response.text)
    assert turn_id is not None
    with app.state.database.session_factory() as session:
        turns = TurnRepository(session).list_for_campaign(UUID(campaign_id))
    assert [str(turn.id) for turn in turns] == [turn_id]


def test_outcome_summary_ignores_other_turns(api: tuple[FastAPI, TestClient]) -> None:
    app, client = api
    app.state.llm_provider = NarratingProvider()
    campaign_id = _campaign(app, client)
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
    assert _complete_turn_id(response.text) is not None
