from uuid import UUID

import pytest

from app.domain.schemas import (
    JOURNAL_SUMMARY_MAX_LENGTH,
    JOURNAL_TITLE_MAX_LENGTH,
    PLAYER_INPUT_MAX_LENGTH,
    Beat,
    BeatStatus,
    Campaign,
    Memory,
    NPCState,
    Turn,
    Visibility,
)
from app.engine.continuity import ContinuityGenerator


def campaign() -> Campaign:
    return Campaign(
        title="Ash Coast",
        user_character_id=UUID(int=1),
        primary_npc_id=UUID(int=2),
    )


def test_recap_uses_authoritative_turns_and_links_journal_entries() -> None:
    current = campaign()
    turns = [
        Turn(
            campaign_id=current.id,
            player_input="Open the gate",
            narration="The gate groans open.",
        ),
        Turn(
            campaign_id=current.id,
            player_input="Search the tower",
            narration="You find a broken seal.",
        ),
    ]
    beat = Beat(
        title="The broken seal",
        objective="Discover who broke the seal.",
        status=BeatStatus.ACTIVE,
    )
    recap = ContinuityGenerator().generate(current, turns, active_beat=beat)

    assert recap.turn_ids == [turn.id for turn in turns]
    assert len(recap.journal_entries) == 2
    assert recap.journal_entries[0].turn_id == turns[0].id
    assert recap.journal_entries[1].campaign_id == current.id
    assert recap.current_objective == "Discover who broke the seal."
    assert "The gate groans open." in recap.summary
    assert recap.unresolved_tensions == [
        "The broken seal: Discover who broke the seal."
    ]


def test_recap_includes_public_npc_goals_but_not_private_memories() -> None:
    current = campaign()
    npc = NPCState(
        character_id=current.primary_npc_id,
        goals=["Protect the harbor"],
        memories=[
            Memory(content="Private betrayal", visibility=Visibility.DIRECTOR),
            Memory(content="Public promise", visibility=Visibility.PLAYER),
        ],
    )
    recap = ContinuityGenerator().generate(current, [], npc_state=npc)

    assert "NPC goal: Protect the harbor" in recap.unresolved_tensions
    assert "Private betrayal" not in recap.summary
    assert "Public promise" not in recap.summary


def test_recap_rejects_foreign_turns_and_is_bounded() -> None:
    current = campaign()
    foreign = Turn(
        campaign_id=UUID(int=99),
        player_input="Foreign event",
    )
    with pytest.raises(ValueError, match="belong"):
        ContinuityGenerator().generate(current, [foreign])

    turns = [
        Turn(campaign_id=current.id, player_input=f"Action {index}")
        for index in range(51)
    ]
    recap = ContinuityGenerator().generate(current, turns)
    assert len(recap.turn_ids) == 50


def test_journal_entries_fit_the_schema_limits() -> None:
    current = campaign()
    turn = Turn(
        campaign_id=current.id,
        player_input="x" * PLAYER_INPUT_MAX_LENGTH,
        narration="y" * (JOURNAL_SUMMARY_MAX_LENGTH + 1),
    )
    entry = ContinuityGenerator().generate(current, [turn]).journal_entries[0]

    assert entry.title.startswith("Turn: x")
    assert len(entry.title) == JOURNAL_TITLE_MAX_LENGTH
    assert len(entry.summary) == JOURNAL_SUMMARY_MAX_LENGTH
