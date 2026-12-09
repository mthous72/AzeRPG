"""Each turn failure is reported with the code that names its cause (#183).

A campaign whose context cannot be loaded is not a provider failure, and an
unexpected error while saving a turn is not a turn "in progress".
"""

from collections.abc import AsyncIterator
from typing import Any
from uuid import uuid4

import pytest
from factories import ScriptedProvider, campaign_api, parse_sse, player_prompt
from sqlalchemy import delete

from app.domain.schemas import Campaign, Turn
from app.engine import campaign_context
from app.engine.turn_errors import TurnContextError, TurnGenerationError
from app.engine.turns import TurnGenerator
from app.providers.protocol import TurnPrompt
from app.storage.models import CharacterRecord

REPLY = '{"narration": "The tide turns.", "proposals": []}'


def _error(body: str) -> dict[str, Any]:
    [data] = [data for name, data in parse_sse(body) if name == "error"]
    return data


def _remove_npc(api: Any) -> None:
    campaign = api.client.get(f"/api/v1/campaigns/{api.id}").json()
    with api.app.state.database.session_factory() as session:
        session.execute(
            delete(CharacterRecord).where(CharacterRecord.id == campaign["primary_npc_id"])
        )
        session.commit()


def _sx5_unavailable(monkeypatch: pytest.MonkeyPatch) -> None:
    # The turn route warms the cache first; the failure is in the context
    # loader's own read, as when the cached framework was cleared meanwhile.
    def fail(*_: Any) -> None:
        raise OSError("framework source unreachable: /secret/path")

    monkeypatch.setattr(campaign_context, "load_sx5", fail)


def test_a_missing_character_during_a_turn_is_a_context_error() -> None:
    provider = ScriptedProvider(REPLY)
    api = campaign_api(provider)
    _remove_npc(api)

    error = _error(api.stream_turn("look").text)

    assert error == {
        "error": "The campaign's primary NPC is missing.",
        "code": "context_character_missing",
    }
    assert provider.prompts == [], "the provider is never called"
    assert api.saved_turns() == []


def test_an_sx5_failure_during_a_turn_is_a_context_error(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    provider = ScriptedProvider(REPLY)
    api = campaign_api(provider)
    _sx5_unavailable(monkeypatch)

    body = api.stream_turn("look").text

    assert _error(body) == {
        "error": "The SX-5 framework is unavailable. Try again later.",
        "code": "context_sx5_unavailable",
    }
    assert "/secret/path" not in body
    assert provider.prompts == []


def test_the_prompt_preview_reports_the_same_causes(monkeypatch: pytest.MonkeyPatch) -> None:
    api = campaign_api()
    path = f"/api/v1/campaigns/{api.id}/prompt-preview"

    _sx5_unavailable(monkeypatch)
    response = api.client.post(path, json={"player_input": "look"})
    assert response.status_code == 503
    assert response.json() == {
        "detail": "The SX-5 framework is unavailable. Try again later.",
        "code": "context_sx5_unavailable",
    }

    monkeypatch.undo()
    _remove_npc(api)
    response = api.client.post(path, json={"player_input": "look"})
    assert response.status_code == 409
    assert response.json() == {
        "detail": "The campaign's primary NPC is missing.",
        "code": "context_character_missing",
    }


def test_an_npc_change_the_engine_rejects_is_an_invalid_update() -> None:
    reply = (
        '{"narration": "Edrin bristles.", "proposals": '
        '[{"type": "npc_state", "updates": {"hit_points": 3}, "reason": "hurt"}]}'
    )
    api = campaign_api(ScriptedProvider(reply))

    error = _error(api.stream_turn("look").text)

    assert error["code"] == "model_invalid_update"
    assert "hit_points" not in error["error"], "model output is never echoed"
    assert api.saved_turns() == []


async def _drain(generator: TurnGenerator) -> None:
    campaign = Campaign(
        title="Ash Coast", user_character_id=uuid4(), primary_npc_id=uuid4()
    )
    async for _ in generator.stream(campaign, "look"):
        pass


async def test_a_context_error_from_the_prompt_builder_keeps_its_code() -> None:
    provider = ScriptedProvider(REPLY)

    def builder(campaign: Campaign, player_input: str) -> TurnPrompt:
        raise TurnContextError("campaign user character is missing", code="context_character_missing")

    generator = TurnGenerator(provider, apply_turn=lambda turn: turn, prompt_builder=builder)

    with pytest.raises(TurnGenerationError) as error:
        await _drain(generator)

    assert error.value.code == "context_character_missing"
    assert provider.prompts == []


async def test_an_unexpected_error_while_saving_is_not_relabelled() -> None:
    def broken_save(turn: Turn) -> Turn:
        raise ValueError("a bug in the repository")

    generator = TurnGenerator(
        ScriptedProvider(REPLY), apply_turn=broken_save, prompt_builder=player_prompt
    )

    # Not model_invalid_update or turn_in_progress: the route reports it as
    # turn_unexpected and logs it.
    with pytest.raises(ValueError, match="a bug in the repository"):
        await _drain(generator)


async def test_a_provider_failure_is_still_provider_failed() -> None:
    class Broken:
        async def stream(self, prompt: Any) -> AsyncIterator[str]:
            raise RuntimeError("boom")
            yield ""

    generator = TurnGenerator(Broken(), apply_turn=lambda turn: turn, prompt_builder=player_prompt)

    with pytest.raises(TurnGenerationError) as error:
        await _drain(generator)

    assert error.value.code == "provider_failed"

