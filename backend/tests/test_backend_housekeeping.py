"""Regression tests for the backend housekeeping fixes in #116."""

import base64
import json
import os
import struct
import subprocess
import sys
import zlib
from collections.abc import Iterator
from pathlib import Path
from uuid import UUID

import pytest
from fastapi.testclient import TestClient

from app.config import get_settings
from app.domain.schemas import Character, CharacterRole
from app.importers.json_character import JSONCharacterParser
from app.importers.png_character import PNGCharacterParser
from app.main import create_app
from app.resources import sx5
from app.resources.sx5 import clear_sx5_cache, load_sx5
from app.storage.characters import CharacterRepository
from app.storage.turns import TurnRepository

BACKEND_ROOT = Path(__file__).resolve().parents[1]


@pytest.fixture(autouse=True)
def _fresh_sx5_cache() -> Iterator[None]:
    clear_sx5_cache()
    yield
    clear_sx5_cache()


# --- SX-5 loading ---------------------------------------------------------


def test_sx5_file_url_with_spaces_and_escapes(tmp_path: Path) -> None:
    folder = tmp_path / "with space%"
    folder.mkdir()
    source = folder / "sx5.txt"
    source.write_text("SX-5 from a spaced path", encoding="utf-8")
    assert "%20" in source.as_uri()

    assert load_sx5(source.as_uri()).instructions == "SX-5 from a spaced path"


def test_sx5_failures_are_cached_then_retried(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch
) -> None:
    missing = (tmp_path / "missing.txt").as_uri()
    calls = 0
    real_loader = sx5._load_sx5_uncached_failures

    def counting_loader(url: str | None, sha: str | None) -> sx5.SX5Framework:
        nonlocal calls
        calls += 1
        return real_loader(url, sha)

    clock = [1000.0]
    # Undo the patches inside the test, before the cache fixture clears the
    # real (lru-cached) loader.
    with monkeypatch.context() as patch:
        patch.setattr(sx5, "_load_sx5_uncached_failures", counting_loader)
        patch.setattr(sx5.time, "monotonic", lambda: clock[0])

        for _ in range(3):
            with pytest.raises(OSError):
                load_sx5(missing)
        assert calls == 1

        clock[0] += sx5.FAILURE_RETRY_SECONDS + 1
        with pytest.raises(OSError):
            load_sx5(missing)
        assert calls == 2


def _campaign(client: TestClient, app_state: object) -> str:
    user = Character(name="Ari", role=CharacterRole.USER)
    npc = Character(name="Mara", role=CharacterRole.NPC)
    with app_state.database.session_factory() as session:  # type: ignore[attr-defined]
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


class _Provider:
    async def stream(self, prompt: str):  # type: ignore[no-untyped-def]
        del prompt
        yield "The tide turns."


def test_turn_returns_503_when_sx5_is_unavailable(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch
) -> None:
    monkeypatch.setenv("AZERPG_SX5_SOURCE_URL", (tmp_path / "missing.txt").as_uri())
    get_settings.cache_clear()
    try:
        app = create_app("sqlite://")
        app.state.llm_provider = _Provider()
        client = TestClient(app)
        campaign_id = _campaign(client, app.state)
        response = client.post(
            f"/api/v1/campaigns/{campaign_id}/turns/stream", json={"player_input": "look"}
        )
        assert response.status_code == 503
        assert response.json()["detail"] == "SX-5 framework is unavailable"
    finally:
        get_settings.cache_clear()


# --- App creation ---------------------------------------------------------


def test_importing_main_creates_no_database(tmp_path: Path) -> None:
    env = {**os.environ, "PYTHONPATH": str(BACKEND_ROOT)}
    subprocess.run(
        [sys.executable, "-c", "import app.main"], cwd=tmp_path, env=env, check=True
    )
    assert list(tmp_path.iterdir()) == []


# --- Turn outcomes --------------------------------------------------------


def test_turn_outcome_ids_are_persisted_and_stable() -> None:
    app = create_app("sqlite://")
    app.state.llm_provider = _Provider()
    client = TestClient(app)
    campaign_id = _campaign(client, app.state)
    response = client.post(
        f"/api/v1/campaigns/{campaign_id}/turns/stream",
        json={
            "player_input": "lift the gate",
            "rule_checks": [
                {"check_kind": "ability", "ability": "strength", "ability_score": 10, "dc": 10}
            ],
        },
    )
    assert response.status_code == 200
    with app.state.database.session_factory() as session:
        repository = TurnRepository(session)
        first = repository.list_for_campaign(UUID(campaign_id))
        second = repository.list_for_campaign(UUID(campaign_id))
        assert len(first) == 1 and len(first[0].outcomes) == 1
        assert first[0].outcomes[0].id == second[0].outcomes[0].id
        # Saving the reloaded turn again is a no-op, not an immutability error.
        assert repository.save(first[0]) == first[0]


# --- Character cards ------------------------------------------------------


V2_CARD = {
    "spec": "chara_card_v2",
    "spec_version": "2.0",
    "data": {
        "name": "Mara",
        "description": "A guarded guide.",
        "first_mes": "Mind the tide.",
        "scenario": "A storm is coming.",
        "extensions": {"depth_prompt": {"depth": 4}},
    },
}


def test_v2_card_keeps_data_level_extensions() -> None:
    card = JSONCharacterParser().parse(json.dumps(V2_CARD))
    extensions = card.character.extensions
    assert card.character.name == "Mara"
    assert extensions["first_mes"] == "Mind the tide."
    assert extensions["scenario"] == "A storm is coming."
    assert extensions["extensions"] == {"depth_prompt": {"depth": 4}}
    assert extensions["spec"] == "chara_card_v2"
    assert "data" not in extensions


def _chunk(chunk_type: bytes, data: bytes) -> bytes:
    crc = zlib.crc32(chunk_type + data)
    return struct.pack(">I", len(data)) + chunk_type + data + struct.pack(">I", crc)


def _png(*chunks: bytes) -> bytes:
    return b"\x89PNG\r\n\x1a\n" + b"".join(chunks) + _chunk(b"IEND", b"")


def _b64(card: dict[str, object]) -> bytes:
    return base64.b64encode(json.dumps(card).encode())


def test_png_reads_base64_chara_card() -> None:
    card = PNGCharacterParser().parse(_png(_chunk(b"tEXt", b"chara\x00" + _b64(V2_CARD))))
    assert card.character.name == "Mara"
    assert card.character.extensions["first_mes"] == "Mind the tide."


def test_png_prefers_ccv3_over_chara() -> None:
    v3 = {"spec": "chara_card_v3", "data": {"name": "Mara V3"}}
    content = _png(
        _chunk(b"tEXt", b"chara\x00" + _b64(V2_CARD)),
        _chunk(b"tEXt", b"ccv3\x00" + _b64(v3)),
    )
    assert PNGCharacterParser().parse(content).character.name == "Mara V3"


def test_png_skips_unrelated_text_chunks() -> None:
    content = _png(
        _chunk(b"tEXt", b"Comment\x00made with an editor"),
        _chunk(b"tEXt", b"chara\x00" + _b64(V2_CARD)),
    )
    assert PNGCharacterParser().parse(content).character.name == "Mara"
