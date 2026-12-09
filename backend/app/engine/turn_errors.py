"""Errors raised while generating a turn."""

import logging

from app.domain.errors import ConflictError, DomainError, UnavailableError

logger = logging.getLogger("azerpg.turns")


class TurnGenerationError(RuntimeError):
    """Raised when a turn cannot be completed.

    The message is shown to the player. ``code`` is a stable identifier for
    logs (see docs/operations/observability.md).
    """

    def __init__(self, message: str, *, code: str = "turn_failed") -> None:
        super().__init__(message)
        self.code = code


class TurnContextError(DomainError):
    """The campaign's context for a turn cannot be loaded.

    Raised while building a turn's prompt, before the provider is called.
    The message is shown to the player; ``code`` is the turn error code. An
    unavailable framework is a 503; a missing character is the campaign's
    state, a 409.
    """

    CHARACTER_MISSING = "context_character_missing"
    SX5_UNAVAILABLE = "context_sx5_unavailable"

    code: str

    def __init__(self, message: str, *, code: str) -> None:
        super().__init__(message, code=code)
        self.status_code = (
            UnavailableError.status_code
            if code == self.SX5_UNAVAILABLE
            else ConflictError.status_code
        )


def invalid_update(exc: Exception) -> TurnGenerationError:
    """The error for a model proposal that failed validation.

    The exception can quote model output, so it is logged by type only and
    never sent to the client.
    """
    logger.warning("turn rejected: invalid model proposal (%s)", type(exc).__name__)
    return TurnGenerationError(
        "The model proposed a change that could not be applied. Try again.",
        code="model_invalid_update",
    )
