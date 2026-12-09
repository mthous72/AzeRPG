import json
from uuid import UUID

import pytest
from factories import ScriptedProvider, player_prompt

from app.api.sse import error_event
from app.domain.schemas import Campaign
from app.engine.turn_errors import TurnGenerationError
from app.engine.turn_output import parse_provider_response
from app.engine.turns import TurnGenerator


@pytest.mark.asyncio
async def test_turn_generator_persists_only_after_success() -> None:
    campaign = Campaign(
        title="Ash Coast",
        user_character_id=UUID(int=1),
        primary_npc_id=UUID(int=2),
    )
    saved = []
    provider = ScriptedProvider("The gate opens.", " A bell rings.")
    chunks = [
        chunk
        async for chunk in TurnGenerator(
            provider,
            apply_turn=lambda turn: saved.append(turn) or turn,
            prompt_builder=player_prompt,
        ).stream(campaign, "open the gate.")
    ]
    assert "Player action: open the gate." in provider.last_prompt.text
    assert "".join(chunks) == "The gate opens. A bell rings."
    assert len(saved) == 1
    assert saved[0].narration == "".join(chunks)


@pytest.mark.asyncio
async def test_turn_generator_does_not_persist_failed_generation() -> None:
    campaign = Campaign(
        title="Ash Coast",
        user_character_id=UUID(int=1),
        primary_npc_id=UUID(int=2),
    )
    saved = []
    generator = TurnGenerator(
        ScriptedProvider("Partial.", error=TimeoutError("timed out")),
        apply_turn=lambda turn: saved.append(turn) or turn,
        prompt_builder=player_prompt,
    )
    with pytest.raises(TurnGenerationError):
        _ = [chunk async for chunk in generator.stream(campaign, "open the gate.")]
    assert len(saved) == 0


def test_error_event_is_client_readable() -> None:
    event = error_event("turn generation failed")
    assert event.startswith("event: error")
    assert json.loads(event.split("data: ", 1)[1].strip())["error"]


def test_structured_provider_response_extracts_proposals() -> None:
    narration, proposals = parse_provider_response(
        '{"narration":"The envoy bows.","proposals":[{"type":"npc_state",'
        '"updates":{"emotions":{"trust":0.5}},"source":"scene",'
        '"reason":"The envoy accepts the parley."}]}'
    )
    assert narration == "The envoy bows."
    assert proposals[0]["type"] == "npc_state"


def test_plain_provider_response_remains_supported() -> None:
    assert parse_provider_response("The gate opens.") == ("The gate opens.", [])
