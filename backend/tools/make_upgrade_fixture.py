"""Save a backend database from this build as an upgrade fixture (#253).

Run it from a checkout of the build to keep, usually each release candidate:

    cd backend
    python tools/make_upgrade_fixture.py ../fixtures/upgrade/backend/<label>

It builds a campaign through the HTTP API only, so it works on older builds
too, with the mock provider and no network. It writes two files:

- ``<label>.sql``: the SQLite database as SQL, which ``sqlite3`` can restore;
- ``<label>.json``: what the campaign held, which the upgrade test checks
  after the current build has migrated the database.

To make a fixture from an older commit, check that commit out in its own
worktree and run this file from there with ``PYTHONPATH=.``.
"""

import json
import os
import sqlite3
import subprocess
import sys
import tempfile
from pathlib import Path
from typing import Any

os.environ.update(
    AZERPG_ENVIRONMENT="development",
    AZERPG_PROVIDER_MODE="mock",
    AZERPG_OPENROUTER_API_KEY="",
)

from fastapi.testclient import TestClient

from app.main import create_app

API = "/api/v1"


def _ok(response: Any, *statuses: int) -> Any:
    if response.status_code not in (statuses or (200,)):
        raise SystemExit(f"{response.request.url}: HTTP {response.status_code} {response.text}")
    return response.json()


def _character(client: TestClient, card: dict[str, str]) -> dict[str, Any]:
    preview = _ok(
        client.post(f"{API}/characters/preview", json={"format": "json", "content": json.dumps(card)})
    )
    character: dict[str, Any] = preview["character"]
    _ok(
        client.post(
            f"{API}/characters", json={"character": character, "expected_role": card["role"]}
        ),
        201,
    )
    return character


def _turn(client: TestClient, campaign_id: str, action: str) -> None:
    response = client.post(f"{API}/campaigns/{campaign_id}/turns/stream", json={"player_input": action})
    if "event: complete" not in response.text:
        raise SystemExit(f"turn failed: {response.text[:500]}")


def _seed(client: TestClient) -> dict[str, Any]:
    user = _character(
        client, {"name": "Ari Tidewell", "role": "user", "description": "A tide-reader."}
    )
    npc = _character(
        client, {"name": "Edrin Vale", "role": "npc", "description": "The harbor master."}
    )
    campaign = _ok(
        client.post(
            f"{API}/campaigns",
            json={
                "title": "The Sea Gate",
                "premise": "A harbor town waits for a ship that never comes.",
                "user_character_id": user["id"],
                "primary_npc_id": npc["id"],
            },
        ),
        201,
    )
    campaign_id = campaign["id"]
    _ok(
        client.patch(
            f"{API}/campaigns/{campaign_id}/prompt-settings",
            json={"custom_instructions": "Keep scenes short."},
        )
    )
    _ok(
        client.post(
            f"{API}/campaigns/{campaign_id}/outline",
            json={"mode": "guided", "brief": "Find out why the ship is late."},
        )
    )
    _turn(client, campaign_id, "I climb the lighthouse.")
    _turn(client, campaign_id, "I ask Edrin about the ship.")
    snapshot = _ok(client.post(f"{API}/campaigns/{campaign_id}/snapshots"), 201)
    _turn(client, campaign_id, "I row out past the sea gate.")

    turns = _ok(client.get(f"{API}/campaigns/{campaign_id}/turns"))
    outlines = _ok(client.get(f"{API}/campaigns/{campaign_id}/outlines"))
    return {
        "campaign_id": campaign_id,
        "title": campaign["title"],
        "character_ids": [user["id"], npc["id"]],
        "turns": [{"id": t["id"], "player_input": t["player_input"]} for t in turns],
        "outline_versions": [outline["version"] for outline in outlines],
        "snapshot": {"id": snapshot["id"], "turn_ids": [t["id"] for t in turns[:2]]},
    }


def _commit() -> str:
    try:
        return subprocess.run(
            ["git", "rev-parse", "--short", "HEAD"], capture_output=True, text=True, check=True
        ).stdout.strip()
    except (OSError, subprocess.CalledProcessError):
        return "unknown"


def main(target: str) -> None:
    out = Path(target)
    out.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as folder:
        database = Path(folder) / "azerpg.db"
        app = create_app(f"sqlite:///{database}")
        with TestClient(app) as client:
            manifest = _seed(client)
        # Builds before #187 leave their connections open on shutdown.
        app.state.database.engine.dispose()
        connection = sqlite3.connect(database)
        try:
            version = connection.execute("SELECT max(version) FROM schema_migrations").fetchone()[0]
            dump = "\n".join(connection.iterdump()) + "\n"
        finally:
            connection.close()
    manifest = {"commit": _commit(), "schema_version": version, **manifest}
    out.with_suffix(".sql").write_text(dump, encoding="utf-8", newline="\n")
    out.with_suffix(".json").write_text(
        json.dumps(manifest, indent=2) + "\n", encoding="utf-8", newline="\n"
    )
    print(f"wrote {out.with_suffix('.sql')} (schema version {version})")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        raise SystemExit(__doc__)
    main(sys.argv[1])
