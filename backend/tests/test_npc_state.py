from typing import Any
from uuid import UUID

import pytest

from app.domain.schemas import (
    Memory,
    NPCProposalStatus,
    NPCState,
    NPCStateUpdateProposal,
    NPCStateUpdates,
    Visibility,
)
from app.engine.npc_state import NPCStateEngine
from app.engine.turn_output import STRUCTURED_OUTPUT_CONTRACT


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
    with pytest.raises(ValueError, match=r"relationships\.player: .*less than or equal to 1"):
        engine.apply(state, invalid)


def _approved(updates: dict[str, Any]) -> NPCStateUpdateProposal:
    return NPCStateUpdateProposal(
        updates=updates,
        source="turn",
        reason="Test.",
        status=NPCProposalStatus.APPROVED,
    )


@pytest.mark.parametrize(
    ("updates", "problem"),
    [
        ({"wings": True}, "unsupported NPC update field: wings"),
        ({"goals": ["Hold", "  "]}, "goals.1: String should have at least 1 character"),
        ({"knowledge": "the gate"}, "knowledge: Input should be a valid list"),
        ({"emotions": {"fear": -1.5}}, "emotions.fear: Input should be greater than or equal to -1"),
        ({"emotions": {"fear": "high"}}, "emotions.fear: Input should be a valid number"),
        ({"memory": {"content": ""}}, "memory.content: String should have at least 1 character"),
        ({"memory": {"content": "x", "secret": 1}}, "unsupported NPC update field: memory.secret"),
        ({"goals": None}, "must not be null: ['goals']"),
    ],
)
def test_invalid_updates_are_rejected_with_each_problem(
    updates: dict[str, Any], problem: str
) -> None:
    state = NPCState(character_id=UUID(int=1))
    with pytest.raises(ValueError, match="invalid NPC update") as raised:
        NPCStateEngine().apply(state, _approved(updates))
    assert problem in str(raised.value)


def test_only_the_updated_fields_change() -> None:
    state = NPCState(
        character_id=UUID(int=1),
        goals=["Keep the light"],
        emotions={"calm": 0.5},
        memories=[Memory(content="The storm of '09.")],
    )

    updated = NPCStateEngine().apply(
        state,
        _approved({
            "knowledge": ["  The west gate is open  "],
            "relationships": {"player": -1, "harbor master": 1},
            "memory": {"content": "The player lied.", "visibility": "director"},
        }),
    )

    assert updated.goals == ["Keep the light"]
    assert updated.emotions == {"calm": 0.5}
    assert updated.knowledge == ["The west gate is open"]
    assert updated.relationships == {"player": -1.0, "harbor master": 1.0}
    assert [memory.content for memory in updated.memories] == [
        "The storm of '09.",
        "The player lied.",
    ]
    assert len(updated.update_history) == 1


def test_an_empty_update_only_records_the_proposal() -> None:
    state = NPCState(character_id=UUID(int=1), goals=["Wait"])
    updated = NPCStateEngine().apply(state, _approved({}))
    assert updated.goals == ["Wait"]
    assert len(updated.update_history) == 1


def test_the_turn_prompt_lists_every_update_field() -> None:
    for name, field in NPCStateUpdates.model_fields.items():
        assert f'- "{name}": {field.description}' in STRUCTURED_OUTPUT_CONTRACT
    assert set(NPCStateUpdates.model_fields) == {
        "emotions", "relationships", "goals", "knowledge", "private_notes", "memory",
    }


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
