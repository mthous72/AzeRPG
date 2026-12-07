from uuid import UUID

import pytest

from app.domain.schemas import (
    NPCMemory,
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
            "memory": NPCMemory(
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
    from app.engine.context import ContextAssembler

    campaign = Campaign(
        title="Ash Coast",
        user_character_id=UUID(int=2),
        primary_npc_id=UUID(int=1),
    )
    state = NPCState(
        character_id=UUID(int=1),
        goals=["Find the truth"],
        memories=[
            NPCMemory(content="Public promise", visibility=Visibility.PLAYER),
            NPCMemory(content="Secret betrayal", visibility=Visibility.DIRECTOR),
        ],
    )
    context = ContextAssembler().assemble(
        campaign,
        Character(name="Ari", role=CharacterRole.USER),
        Character(name="Mara", role=CharacterRole.NPC),
        npc_state=state,
        engine_instructions="engine",
        sx5_instructions="sx5",
        rules_instructions="rules",
        safety_instructions="safety",
    )

    assert "Public promise" in context.text
    assert "Secret betrayal" not in context.text
