from uuid import UUID

import pytest

from app.domain.schemas import Campaign, OutlineMode, OutlineRequest
from app.engine.outline import DeterministicOutlineProvider, OutlineGenerator


@pytest.mark.anyio
async def test_outline_generation_supports_all_modes() -> None:
    campaign = Campaign(
        title="Ash Coast",
        premise="A storm hides an ancient road.",
        user_character_id=UUID(int=1),
        primary_npc_id=UUID(int=2),
    )
    for mode in OutlineMode:
        request = OutlineRequest(mode=mode, brief="Find the road.")
        draft = await OutlineGenerator(
            DeterministicOutlineProvider()
        ).generate(campaign, request)
        assert draft.mode == mode
        assert draft.campaign_id == campaign.id
        assert draft.version == 1
        assert len(draft.acts) == 1
        assert len(draft.scenes) == 2
        assert len(draft.beats) == 6
        assert draft.beats[0].possible_outcomes[0].director_notes


@pytest.mark.anyio
async def test_outline_generator_rejects_wrong_campaign() -> None:
    campaign = Campaign(
        title="Ash Coast",
        user_character_id=UUID(int=1),
        primary_npc_id=UUID(int=2),
    )

    class WrongProvider(DeterministicOutlineProvider):
        async def generate(self, prompt: str, request: OutlineRequest):
            draft = await super().generate(prompt, request)
            return draft.model_copy(update={"campaign_id": UUID(int=99)})

    with pytest.raises(ValueError, match="wrong campaign"):
        await OutlineGenerator(WrongProvider()).generate(
            campaign, OutlineRequest(mode=OutlineMode.GUIDED, brief="Test")
        )


def test_outline_request_bounds_generation() -> None:
    with pytest.raises(ValueError):
        OutlineRequest(
            mode=OutlineMode.GUIDED,
            brief="Test",
            act_count=7,
        )
