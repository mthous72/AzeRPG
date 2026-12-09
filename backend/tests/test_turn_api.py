from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from uuid import uuid4

import pytest
from factories import BarrierProvider, ScriptedProvider, campaign_api

from app.config import get_settings
from app.providers.mock import MockLLMProvider
from app.storage.turns import TurnRepository

STRUCTURED_REPLY = (
    '{"narration":"The envoy bows.","proposals":[{"type":"npc_state",'
    '"updates":{"emotions":{"trust":0.5}},"source":"scene",'
    '"reason":"The envoy accepts the parley."}]}'
)
PARLEY_REPLY = (
    '{"narration":"Hello.","proposals":[{"type":"npc_state","updates":'
    '{"emotions":{"trust":0.5}},"source":"scene","reason":"parley"}]}'
)


def _shrine_provider() -> ScriptedProvider:
    return ScriptedProvider("The shrine glows.", " A door opens.")


def _structured_provider() -> ScriptedProvider:
    return ScriptedProvider(STRUCTURED_REPLY)


def test_streamed_turn_persists_after_success() -> None:
    provider = _shrine_provider()
    api = campaign_api(provider)

    response = api.stream_turn("inspect the shrine.")

    assert response.status_code == 200
    assert "Player action: inspect the shrine." in str(provider.last_prompt)
    assert "The shrine glows." in response.text
    assert "A door opens." in response.text
    turns = api.saved_turns()
    assert len(turns) == 1
    assert turns[0].narration == "The shrine glows. A door opens."


def test_streamed_turn_requires_configured_provider(monkeypatch: pytest.MonkeyPatch) -> None:
    # Direct mode with no server key: no provider is configured.
    monkeypatch.setenv("AZERPG_PROVIDER_MODE", "direct")
    get_settings.cache_clear()
    api = campaign_api()

    response = api.stream_turn("wait.")

    assert response.status_code == 503


def test_structured_turn_applies_and_persists_npc_proposal() -> None:
    api = campaign_api(_structured_provider())

    response = api.stream_turn("parley.")

    assert response.status_code == 200
    assert "The envoy bows." in response.text
    campaign = api.client.get(f"/api/v1/campaigns/{api.id}").json()
    turns = api.saved_turns()
    assert campaign["primary_npc_state"]["emotions"] == {"trust": 0.5}
    assert len(turns[0].applied_update_ids) == 1
    assert turns[0].proposed_updates[0]["type"] == "npc_state"


def test_retry_replays_completed_turn_without_applying_twice() -> None:
    api = campaign_api(_structured_provider())
    turn_id = str(uuid4())

    first = api.stream_turn("parley.", turn_id=turn_id)
    second = api.stream_turn("parley.", turn_id=turn_id)

    assert first.status_code == second.status_code == 200
    assert "event: complete" in first.text and "event: complete" in second.text
    assert "The envoy bows." in second.text
    turns = api.client.get(f"/api/v1/campaigns/{api.id}/turns").json()
    assert len(turns) == 1
    assert turns[0]["id"] == turn_id
    assert set(turns[0]) == {"id", "player_input", "narration"}
    conflict = api.stream_turn("another action", turn_id=turn_id)
    assert conflict.status_code == 409
    changed_context = api.stream_turn(
        "parley.",
        turn_id=turn_id,
        rule_checks=[{"check_kind": "ability", "ability": "strength", "ability_score": 10, "dc": 10}],
    )
    assert changed_context.status_code == 409
    assert len(api.client.get(f"/api/v1/campaigns/{api.id}/turns").json()) == 1


def test_interrupted_stream_never_commits_partial_turn() -> None:
    api = campaign_api(
        ScriptedProvider("Incomplete narration", error=RuntimeError("connection lost"))
    )

    response = api.stream_turn("look")

    assert "Incomplete narration" in response.text
    assert "event: error" in response.text
    assert "event: complete" not in response.text
    assert api.client.get(f"/api/v1/campaigns/{api.id}/turns").json() == []


def test_retry_replays_even_when_provider_is_unavailable() -> None:
    api = campaign_api(_structured_provider())
    turn_id = str(uuid4())
    assert "event: complete" in api.stream_turn("parley.", turn_id=turn_id).text

    api.app.state.llm_provider = None
    replay = api.stream_turn("parley.", turn_id=turn_id)

    assert replay.status_code == 200
    assert "event: complete" in replay.text
    assert "The envoy bows." in replay.text


def test_concurrent_retries_apply_one_turn(tmp_path: Path) -> None:
    api = campaign_api(
        BarrierProvider(PARLEY_REPLY),
        database_url=f"sqlite:///{tmp_path / 'concurrent.db'}",
        raise_server_exceptions=False,
    )
    turn_id = str(uuid4())

    with ThreadPoolExecutor(max_workers=2) as executor:
        results = list(executor.map(lambda _: api.stream_turn("parley.", turn_id=turn_id), range(2)))

    assert any("event: complete" in response.text for response in results)
    turns = api.client.get(f"/api/v1/campaigns/{api.id}/turns").json()
    assert len(turns) == 1
    assert set(turns[0]) == {"id", "player_input", "narration"}
    campaign = api.client.get(f"/api/v1/campaigns/{api.id}").json()
    assert len(campaign["primary_npc_state"]["update_history"]) == 1


def test_failed_stream_can_retry_same_id() -> None:
    api = campaign_api(MockLLMProvider("incomplete reply", chunk_size=4, fail_after_chunks=1))
    turn_id = str(uuid4())

    first = api.stream_turn("look", turn_id=turn_id)
    assert "event: error" in first.text
    assert api.client.get(f"/api/v1/campaigns/{api.id}/turns").json() == []

    api.app.state.llm_provider = MockLLMProvider("The shrine glows.")
    retry = api.stream_turn("look", turn_id=turn_id)
    assert "event: complete" in retry.text
    turns = api.client.get(f"/api/v1/campaigns/{api.id}/turns").json()
    assert len(turns) == 1
    assert turns[0]["id"] == turn_id


def test_concurrent_distinct_turns_preserve_both_updates(tmp_path: Path) -> None:
    api = campaign_api(
        BarrierProvider(PARLEY_REPLY),
        database_url=f"sqlite:///{tmp_path / 'distinct.db'}",
        raise_server_exceptions=False,
    )
    payloads = [(f"action {i}", str(uuid4())) for i in range(2)]

    with ThreadPoolExecutor(max_workers=2) as executor:
        results = list(
            executor.map(lambda p: api.stream_turn(p[0], turn_id=p[1]), payloads)
        )

    assert all("event: complete" in response.text for response in results)
    turns = api.client.get(f"/api/v1/campaigns/{api.id}/turns").json()
    assert len(turns) == 2
    campaign = api.client.get(f"/api/v1/campaigns/{api.id}").json()
    assert len(campaign["primary_npc_state"]["update_history"]) == 2


def test_invalid_npc_proposal_emits_error_and_saves_nothing(tmp_path: Path) -> None:
    # A file database, so a write lock left open would block the next turn.
    api = campaign_api(
        ScriptedProvider(
            '{"narration":"The envoy frowns.","proposals":'
            '[{"type":"npc_state","updates":{"mood":"x"}}]}'
        ),
        database_url=f"sqlite:///{(tmp_path / 'turns.db').as_posix()}",
    )

    response = api.stream_turn("parley.")

    assert response.status_code == 200
    assert "event: error" in response.text
    assert "event: complete" not in response.text
    # The error event must not echo model output. (The raw reply itself is
    # still streamed before parsing; that is #107.)
    error_event = response.text.split("event: error", 1)[1]
    assert "mood" not in error_event
    assert api.client.get(f"/api/v1/campaigns/{api.id}/turns").json() == []

    api.app.state.llm_provider = _shrine_provider()
    retry = api.stream_turn("inspect the shrine.")
    assert "event: complete" in retry.text
    assert len(api.client.get(f"/api/v1/campaigns/{api.id}/turns").json()) == 1


def test_malformed_proposal_shape_emits_error_and_saves_nothing() -> None:
    api = campaign_api(
        ScriptedProvider(
            '{"narration":"The envoy frowns.","proposals":'
            '[{"type":"npc_state","updates":["not","a","mapping"]}]}'
        )
    )

    response = api.stream_turn("parley.")

    assert "event: error" in response.text
    assert "event: complete" not in response.text
    assert api.client.get(f"/api/v1/campaigns/{api.id}/turns").json() == []


def test_non_object_json_reply_is_saved_as_shown() -> None:
    # Only a reply starting with "{" is structured (#107); anything else,
    # including a JSON string, is plain narration saved exactly as streamed.
    api = campaign_api(ScriptedProvider('"Quoted narration."'))

    response = api.stream_turn("look")

    assert "event: error" not in response.text
    assert "event: complete" in response.text
    turns = api.client.get(f"/api/v1/campaigns/{api.id}/turns").json()
    assert [turn["narration"] for turn in turns] == ['"Quoted narration."']


def test_unexpected_persistence_failure_emits_error(monkeypatch: pytest.MonkeyPatch) -> None:
    api = campaign_api(_shrine_provider())

    def broken_save(self, turn, commit=True):  # type: ignore[no-untyped-def]
        raise RuntimeError("disk full at /secret/path")

    monkeypatch.setattr(TurnRepository, "save", broken_save)
    response = api.stream_turn("inspect the shrine.")

    assert "event: error" in response.text
    assert "event: complete" not in response.text
    assert "/secret/path" not in response.text
