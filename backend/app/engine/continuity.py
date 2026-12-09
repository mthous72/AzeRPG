from app.domain.errors import InvalidInputError
from app.domain.schemas import (
    JOURNAL_SUMMARY_MAX_LENGTH,
    JOURNAL_TITLE_MAX_LENGTH,
    Beat,
    BeatStatus,
    Campaign,
    JournalEntry,
    NPCState,
    SessionRecap,
    Turn,
)

# A recap covers at most this many of the campaign's latest turns.
RECAP_TURN_LIMIT = 50


class ContinuityGenerator:
    def generate(
        self,
        campaign: Campaign,
        turns: list[Turn],
        *,
        active_beat: Beat | None = None,
        npc_state: NPCState | None = None,
    ) -> SessionRecap:
        bounded_turns = turns[-RECAP_TURN_LIMIT:]
        if any(turn.campaign_id != campaign.id for turn in bounded_turns):
            raise InvalidInputError("all turns must belong to the campaign")
        entries = [
            self._journal_entry(campaign, turn, active_beat)
            for turn in bounded_turns
        ]
        objective = active_beat.objective if active_beat is not None else ""
        tensions: list[str] = []
        if active_beat is not None and active_beat.status in {
            BeatStatus.PLANNED,
            BeatStatus.ACTIVE,
        }:
            tensions.append(f"{active_beat.title}: {active_beat.objective}")
        if npc_state is not None:
            tensions.extend(f"NPC goal: {goal}" for goal in npc_state.goals)
        summary = " ".join(entry.summary for entry in entries)
        return SessionRecap(
            campaign_id=campaign.id,
            turn_ids=[turn.id for turn in bounded_turns],
            summary=summary,
            current_objective=objective,
            unresolved_tensions=tensions,
            journal_entries=entries,
        )

    @staticmethod
    def _journal_entry(
        campaign: Campaign,
        turn: Turn,
        active_beat: Beat | None,
    ) -> JournalEntry:
        narration = turn.narration.strip() or "The player took an action."
        event_type = "narrative"
        if turn.rules_results:
            event_type = "rule_resolution"
        if turn.applied_update_ids:
            event_type = "state_update"
        return JournalEntry(
            campaign_id=campaign.id,
            turn_id=turn.id,
            title=f"Turn: {turn.player_input}"[:JOURNAL_TITLE_MAX_LENGTH],
            summary=narration[:JOURNAL_SUMMARY_MAX_LENGTH],
            event_type=event_type,
            beat_id=active_beat.id if active_beat is not None else None,
            created_at=turn.created_at,
        )
