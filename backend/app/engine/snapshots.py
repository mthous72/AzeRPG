import hashlib
import json
from typing import Any


def state_digest(state: dict[str, Any]) -> str:
    """Return a stable digest for the authoritative snapshot payload."""
    encoded = json.dumps(
        state,
        ensure_ascii=False,
        sort_keys=True,
        separators=(",", ":"),
    ).encode("utf-8")
    return hashlib.sha256(encoded).hexdigest()
