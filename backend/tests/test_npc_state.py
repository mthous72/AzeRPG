from uuid import UUID

import pytest

from app.domain.schemas import (
    Memory,
    NPCProposalStatus,
    NPCState,
    NPCStateUpdateProposal,
    Visibility,
)
from app.engine.npc_state import NPCStateEngine


def test_approved_updates_persist_relationships_and_memories() -> None:
    state = NPCState(character_id=UUID(int=1))
    proposal = NPCStateUpdateProposal(
        updates={
            "goals": ["Protect the harbor"],
            "knowledge": ["The west gate is compromised"],
            "emotions": {"fear": 0.4},
            "relationships": {"player": 0.75},
            "memory": Memory(
                content="The player spared a wounded guard.",
                visibility=Visibility.PLAYER,
            ),
        },
        source="turn",
        reason="The scene revealed durable changes.",
        status=NPCProposalStatus.APPROVED,
    )

    updated = NPCStateEngine().apply(state, proposal)

    assert updated.goals == ["Protect the harbor"]
    assert updated.relationships["player"] == 0.75
    assert updated.memories[0].visibility == Visibility.PLAYER
    assert updated.update_history[0].id == proposal.id


def test_pending_proposals_and_invalid_ranges_are_rejected() -> None:
    engine = NPCStateEngine()
    state = NPCState(character_id=UUID(int=1))
    pending = NPCStateUpdateProposal(
        updates={"goals": ["Wait"]},
        source="turn",
        reason="Pending review.",
    )
    with pytest.raises(ValueError, match="approved"):
        engine.apply(state, pending)

    invalid = pending.model_copy(
        update={
            "status": NPCProposalStatus.APPROVED,
            "updates": {"relationships": {"player": 1.1}},
        }
    )
    with pytest.raises(ValueError, match="between"):
        engine.apply(state, invalid)


def test_context_excludes_private_memory_and_preserves_public_memory() -> None:
    from app.domain.schemas import Campaign, Character, CharacterRole
    from app.engine.context import ContextAssembler, ProtectedInstructions

    campaign = Campaign(
        title="Ash Coast",
        user_character_id=UUID(int=2),
        primary_npc_id=UUID(int=1),
    )
    state = NPCState(
        character_id=UUID(int=1),
        goals=["Find the truth"],
        memories=[
            Memory(content="Public promise", visibility=Visibility.PLAYER),
            Memory(content="Secret betrayal", visibility=Visibility.DIRECTOR),
        ],
    )
    campaign.primary_npc_state = state
    context = ContextAssembler(
        ProtectedInstructions(
            engine="engine",
            sx5="sx5",
            rules="rules",
            safety="safety",
        )
    ).assemble(
        campaign,
        Character(name="Ari", role=CharacterRole.USER),
        Character(name="Mara", role=CharacterRole.NPC),
    )

    assert "Public promise" in context.text
    assert "Secret betrayal" not in context.text
