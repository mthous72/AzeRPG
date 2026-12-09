from collections.abc import Iterator
from typing import Any

import pytest
from fastapi import FastAPI
from fastapi.testclient import TestClient

from app.config import get_settings
from app.domain.schemas import (
    Act,
    Beat,
    BeatStatus,
    Campaign,
    Character,
    CharacterRole,
    NPCMemory,
    NPCState,
    OutlineDraft,
    OutlineMode,
    Relationship,
    Scene,
    Snapshot,
    Turn,
    TurnOutcome,
    TurnProposal,
    Visibility,
    WorldFact,
)
from app.engine.snapshots import state_digest
from app.main import create_app
from app.providers.mock import MockLLMProvider
from app.storage.database import Database


@pytest.fixture(autouse=True)
def _offline_provider_settings(monkeypatch: pytest.MonkeyPatch) -> Iterator[None]:
    """Run every test against the mock provider, never a real key.

    Environment variables take precedence over a developer's `.env`, so a real
    AZERPG_OPENROUTER_API_KEY there cannot reach a test or the network. A test
    that needs another mode sets AZERPG_PROVIDER_MODE itself and calls
    get_settings.cache_clear().
    """
    monkeypatch.setenv("AZERPG_ENVIRONMENT", "development")
    monkeypatch.setenv("AZERPG_PROVIDER_MODE", "mock")
    monkeypatch.setenv("AZERPG_OPENROUTER_API_KEY", "")
    get_settings.cache_clear()
    yield
    get_settings.cache_clear()


@pytest.fixture(autouse=True)
def _close_databases(monkeypatch: pytest.MonkeyPatch) -> Iterator[None]:
    """Close every database a test opened, as the app does when it shuts down.

    Most tests build an app without entering its lifespan, so its database
    would otherwise leave SQLite connections open (#187).
    """
    opened: list[Database] = []
    original_init = Database.__init__

    def tracking_init(self: Database, *args: Any, **kwargs: Any) -> None:
        original_init(self, *args, **kwargs)
        opened.append(self)

    monkeypatch.setattr(Database, "__init__", tracking_init)
    yield
    for database in opened:
        database.close()


@pytest.fixture
def characters() -> tuple[Character, Character]:
    return (
        Character(name="Ari", role=CharacterRole.USER),
        Character(name="Mara", role=CharacterRole.NPC),
    )


@pytest.fixture
def campaign(characters: tuple[Character, Character]) -> Campaign:
    user, npc = characters
    return Campaign(
        title="Ash Coast",
        premise="A storm is coming.",
        user_character_id=user.id,
        primary_npc_id=npc.id,
    )


@pytest.fixture
def npc_state(characters: tuple[Character, Character]) -> NPCState:
    _, npc = characters
    return NPCState(
        character_id=npc.id,
        goals=["Protect the harbor"],
        memories=[NPCMemory(content="The player kept a promise", visibility=Visibility.PLAYER)],
        relationship_records=[
            Relationship(
                subject_id=npc.id,
                object_id=characters[0].id,
                value=0.5,
                label="trust",
                visibility=Visibility.PLAYER,
            )
        ],
        world_facts=[
            WorldFact(statement="The eastern bridge is unsafe", visibility=Visibility.DIRECTOR)
        ],
    )


@pytest.fixture
def outline(campaign: Campaign) -> OutlineDraft:
    beat = Beat(
        title="The first choice",
        objective="Choose whether to cross the harbor",
        status=BeatStatus.PLANNED,
    )
    scene = Scene(title="The docks", objective="Find the harbor master", beat_ids=[beat.id])
    act = Act(title="The storm", purpose="Establish the threat", scene_ids=[scene.id])
    return OutlineDraft(
        campaign_id=campaign.id,
        mode=OutlineMode.GUIDED,
        brief="Reach the harbor.",
        acts=[act],
        scenes=[scene],
        beats=[beat],
    )


@pytest.fixture
def turn(campaign: Campaign) -> Turn:
    return Turn(
        campaign_id=campaign.id,
        player_input="Open the harbor gate",
        narration="The gate groans open.",
        proposed_updates=[
            TurnProposal(
                type="npc_state",
                payload={"emotions": {"alert": 0.5}},
                source="llm",
                reason="The gate opening draws attention.",
            )
        ],
        outcomes=[TurnOutcome(kind="narration", payload={"complete": True})],
    )


@pytest.fixture
def snapshot(campaign: Campaign, turn: Turn) -> Snapshot:
    state = {
        "campaign": campaign.model_dump(mode="json"),
        "turns": [turn.model_dump(mode="json")],
    }
    return Snapshot(
        campaign_id=campaign.id,
        sequence=1,
        state=state,
        integrity_sha256=state_digest(state),
    )


@pytest.fixture
def mock_provider() -> MockLLMProvider:
    return MockLLMProvider('{"narration":"A bell rings.","proposals":[]}')


@pytest.fixture
def app(tmp_path) -> FastAPI:
    return create_app(f"sqlite:///{tmp_path / 'fixture.db'}")


@pytest.fixture
def client(app: FastAPI) -> Iterator[TestClient]:
    with TestClient(app) as test_client:
        yield test_client
