"""Earlier turns for a turn's prompt, within a token budget (#237).

The latest turns are quoted in full, newest first until the budget or
``HISTORY_TURN_LIMIT`` is reached. Older turns are summarised by the recap,
cut to what is left of the budget. Direct mode does the same with its last
8 turns (``client/lib/services/direct_turn_prompt.dart``).
"""

from dataclasses import dataclass

from app.domain.schemas import Campaign, Turn
from app.engine.continuity import ContinuityGenerator
from app.providers.protocol import CHARS_PER_TOKEN, estimate_tokens

# How many of the latest turns are quoted in full.
HISTORY_TURN_LIMIT = 8

# The most tokens the history may add to a turn's prompt.
HISTORY_TOKEN_BUDGET = 3000

_ELLIPSIS = "…"


@dataclass(frozen=True)
class TurnHistory:
    """The recap of older turns and the text of the latest ones."""

    recap: str = ""
    recent: tuple[str, ...] = ()

    @classmethod
    def from_turns(
        cls,
        campaign: Campaign,
        turns: list[Turn],
        *,
        budget: int = HISTORY_TOKEN_BUDGET,
        turn_limit: int = HISTORY_TURN_LIMIT,
    ) -> "TurnHistory":
        """The history for the next turn; ``turns`` are oldest first."""
        recent: list[str] = []
        used = 0
        for turn in reversed(turns[-turn_limit:]):
            entry = _entry(turn)
            cost = estimate_tokens(entry)
            if used + cost > budget:
                if not recent:
                    # The latest turn alone is over budget: keep its end.
                    recent.append(_keep_end(entry, budget))
                    used = budget
                break
            recent.append(entry)
            used += cost
        recent.reverse()
        older = turns[: len(turns) - len(recent)]
        recap = ""
        if older and used < budget:
            summary = ContinuityGenerator().generate(campaign, older).summary.strip()
            recap = _keep_end(summary, budget - used) if summary else ""
        return cls(recap=recap, recent=tuple(recent))

    @property
    def text(self) -> str:
        """The history as one user message, or "" when there is none."""
        parts = []
        if self.recap:
            parts.append(f"[Story so far]\n{self.recap}")
        if self.recent:
            parts.append("[Recent turns]\n" + "\n\n".join(self.recent))
        return "\n\n".join(parts)


def _entry(turn: Turn) -> str:
    return f"Player: {turn.player_input}\nNarrator: {turn.narration}"


def _keep_end(text: str, tokens: int) -> str:
    """The end of ``text``, cut to about ``tokens`` tokens."""
    limit = tokens * CHARS_PER_TOKEN
    if len(text) <= limit:
        return text
    return _ELLIPSIS + text[len(text) - limit + len(_ELLIPSIS) :]
