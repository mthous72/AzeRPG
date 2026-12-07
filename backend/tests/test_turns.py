import json
from uuid import UUID

import pytest

from app.domain.schemas import Campaign
from app.engine.turns import TurnGenerationError, TurnGenerator


class Provider:
    async def stream(self, prompt: str):
        assert "Player action: open the gate." in prompt
        yield "The gate opens."
        yield " A bell rings."


class FailingProvider:
    async def stream(self, prompt: str):
        del prompt
        yield "Partial."
        raise TimeoutError("timed out")


@pytest.mark.asyncio
async def test_turn_generator_persists_only_after_success() -> None:
    campaign = Campaign(
        title="Ash Coast",
        user_character_id=UUID(int=1),
        primary_npc_id=UUID(int=2),
    )
    saved = []
    chunks = [
        chunk
        async for chunk in TurnGenerator(
            Provider(), lambda turn: saved.append(turn) or turn
        ).stream(campaign, "open the gate.")
    ]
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
    generator = TurnGenerator(FailingProvider(), lambda turn: saved.append(turn) or turn)
    with pytest.raises(TurnGenerationError):
        _ = [chunk async for chunk in generator.stream(campaign, "open the gate.")]
    assert len(saved) == 0


def test_error_event_is_client_readable() -> None:
    event = TurnGenerator.error_event("turn generation failed")
    assert event.startswith("event: error")
    assert json.loads(event.split("data: ", 1)[1].strip())["error"]
