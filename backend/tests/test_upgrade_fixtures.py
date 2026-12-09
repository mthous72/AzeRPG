"""Databases saved by earlier builds upgrade and still load and restore (#253).

Each fixture in fixtures/upgrade/backend was written by
tools/make_upgrade_fixture.py from an earlier build. See the README there.
"""

import json
import sqlite3
from pathlib import Path
from typing import Any

import pytest
from fastapi.testclient import TestClient

from app.main import create_app
from app.storage.migrations import LATEST_VERSION

FIXTURES = Path(__file__).resolve().parents[2] / "fixtures" / "upgrade" / "backend"
API = "/api/v1"


def _fixtures() -> list[Path]:
    return sorted(FIXTURES.glob("*.sql"))


def test_there_are_upgrade_fixtures() -> None:
    assert _fixtures(), f"no upgrade fixtures in {FIXTURES}"
    for dump in _fixtures():
        assert dump.with_suffix(".json").exists(), f"{dump.name} has no manifest"


@pytest.fixture(params=_fixtures(), ids=lambda path: path.stem)
def upgraded(request: pytest.FixtureRequest, tmp_path: Path) -> tuple[TestClient, dict[str, Any]]:
    dump: Path = request.param
    database = tmp_path / "azerpg.db"
    connection = sqlite3.connect(database)
    try:
        connection.executescript(dump.read_text(encoding="utf-8"))
    finally:
        connection.close()
    manifest = json.loads(dump.with_suffix(".json").read_text(encoding="utf-8"))
    client = TestClient(create_app(f"sqlite:///{database}"))
    return client, manifest


def test_the_database_is_migrated_to_the_latest_version(
    upgraded: tuple[TestClient, dict[str, Any]],
) -> None:
    client, manifest = upgraded
    assert manifest["schema_version"] <= LATEST_VERSION
    database = client.app.state.database  # type: ignore[attr-defined]
    with database.engine.connect() as connection:
        versions = [row[0] for row in connection.exec_driver_sql(
            "SELECT version FROM schema_migrations ORDER BY version"
        )]
    assert versions == list(range(1, LATEST_VERSION + 1))


def test_campaign_characters_turns_and_outlines_still_load(
    upgraded: tuple[TestClient, dict[str, Any]],
) -> None:
    client, manifest = upgraded
    campaign_id = manifest["campaign_id"]

    campaigns = client.get(f"{API}/campaigns")
    assert campaigns.status_code == 200
    assert campaign_id in [campaign["id"] for campaign in campaigns.json()]
    campaign = client.get(f"{API}/campaigns/{campaign_id}")
    assert campaign.status_code == 200
    assert campaign.json()["title"] == manifest["title"]
    assert [campaign.json()["user_character_id"], campaign.json()["primary_npc_id"]] == manifest[
        "character_ids"
    ]

    turns = client.get(f"{API}/campaigns/{campaign_id}/turns")
    assert turns.status_code == 200
    assert [{"id": t["id"], "player_input": t["player_input"]} for t in turns.json()] == manifest[
        "turns"
    ]

    outlines = client.get(f"{API}/campaigns/{campaign_id}/outlines")
    assert outlines.status_code == 200
    assert [outline["version"] for outline in outlines.json()] == manifest["outline_versions"]


def test_the_snapshot_restores(upgraded: tuple[TestClient, dict[str, Any]]) -> None:
    client, manifest = upgraded
    campaign_id = manifest["campaign_id"]
    snapshot = manifest["snapshot"]

    snapshots = client.get(f"{API}/campaigns/{campaign_id}/snapshots")
    assert snapshots.status_code == 200
    assert snapshot["id"] in [item["id"] for item in snapshots.json()]

    restored = client.post(f"{API}/campaigns/{campaign_id}/snapshots/{snapshot['id']}/restore")
    assert restored.status_code == 200, restored.text
    turns = client.get(f"{API}/campaigns/{campaign_id}/turns").json()
    assert [turn["id"] for turn in turns] == snapshot["turn_ids"]


def test_play_continues_after_the_upgrade(upgraded: tuple[TestClient, dict[str, Any]]) -> None:
    client, manifest = upgraded
    campaign_id = manifest["campaign_id"]

    response = client.post(
        f"{API}/campaigns/{campaign_id}/turns/stream", json={"player_input": "I look around."}
    )
    assert "event: complete" in response.text
    turns = client.get(f"{API}/campaigns/{campaign_id}/turns").json()
    assert len(turns) == len(manifest["turns"]) + 1


def test_old_default_model_settings_now_use_the_server(
    upgraded: tuple[TestClient, dict[str, Any]],
) -> None:
    """Migration 3 (#159) applies to campaigns saved before it."""
    client, manifest = upgraded
    campaign = client.get(f"{API}/campaigns/{manifest['campaign_id']}").json()
    assert campaign["prompt_settings"]["model_settings"] == {
        "model": None,
        "temperature": None,
        "max_output_tokens": None,
    }
