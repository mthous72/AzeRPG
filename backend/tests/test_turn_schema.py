from uuid import uuid4

import pytest

from app.domain.schemas import Turn, TurnOutcome, TurnProposal


def test_turn_separates_proposals_from_authoritative_outcomes() -> None:
    turn = Turn(
        campaign_id=uuid4(),
        player_input="Open the sealed door",
        narration="The lock clicks.",
        proposed_updates=[
            {"type": "npc_state", "updates": {"mood": "alert"}, "source": "llm"}
        ],
        outcomes=[
            TurnOutcome(kind="rule_check", payload={"success": True})
        ],
    )

    assert isinstance(turn.proposed_updates[0], TurnProposal)
    assert turn.proposed_updates[0].payload == {"mood": "alert"}
    assert turn.outcomes[0].authoritative is True


def test_turn_rejects_malformed_proposals() -> None:
    with pytest.raises(ValueError):
        Turn(campaign_id=uuid4(), player_input="Act", proposed_updates=[{"type": ""}])
