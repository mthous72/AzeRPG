"""Server-sent event framing for the turn stream.

The client reads three kinds of event: unnamed `data` events carrying narration
text, one `complete` event naming the saved turn, and an `error` event with a
message and a stable code.
"""

import json
from typing import Any
from uuid import UUID

# Narration text starting with this marker is a state summary, not prose.
STATE_MARKER = "__AZERPG_STATE__:"


def _frame(data: dict[str, Any], event: str | None = None) -> str:
    head = f"event: {event}\n" if event else ""
    return f"{head}data: {json.dumps(data)}\n\n"


def text_event(text: str) -> str:
    """A chunk of narration."""
    return _frame({"text": text})


def state_event(outcomes: list[str]) -> str:
    """A summary of what the turn changed, shown apart from the narration."""
    return text_event(STATE_MARKER + "; ".join(outcomes))


def complete_event(turn_id: UUID) -> str:
    """The turn was saved as `turn_id`."""
    return _frame({"turn_id": str(turn_id)}, "complete")


def error_event(message: str, code: str | None = None) -> str:
    """The turn failed. `message` is shown to the player; `code` is for logs and retries."""
    payload = {"error": message} if code is None else {"error": message, "code": code}
    return _frame(payload, "error")
