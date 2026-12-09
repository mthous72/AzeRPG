from typing import Final
from uuid import UUID

from app.domain.errors import ConflictError, InvalidInputError
from app.domain.schemas import Beat, BeatStatus, BeatTransition, utc_now

_ALLOWED: Final[dict[BeatStatus, frozenset[BeatStatus]]] = {
    BeatStatus.PLANNED: frozenset(
        {
            BeatStatus.ACTIVE,
            BeatStatus.SKIPPED,
            BeatStatus.INVALIDATED,
            BeatStatus.REPLACED,
        }
    ),
    BeatStatus.ACTIVE: frozenset(
        {
            BeatStatus.COMPLETED,
            BeatStatus.SKIPPED,
            BeatStatus.INVALIDATED,
            BeatStatus.REPLACED,
        }
    ),
    BeatStatus.COMPLETED: frozenset(),
    BeatStatus.SKIPPED: frozenset(),
    BeatStatus.INVALIDATED: frozenset(),
    BeatStatus.REPLACED: frozenset(),
}


class BeatTransitionEngine:
    def transition(
        self,
        beat: Beat,
        target_status: BeatStatus,
        *,
        source: str,
        reason: str,
        outline_version: int = 1,
        related_beat_id: UUID | None = None,
    ) -> Beat:
        if not source.strip():
            raise InvalidInputError("transition source is required")
        if not reason.strip():
            raise InvalidInputError("transition reason is required")
        if target_status not in _ALLOWED[beat.status]:
            raise ConflictError(
                f"invalid beat transition: {beat.status.value} -> {target_status.value}"
            )
        event = BeatTransition(
            from_status=beat.status,
            to_status=target_status,
            source=source,
            reason=reason,
            outline_version=outline_version,
            created_at=utc_now(),
            related_beat_id=related_beat_id,
        )
        return beat.model_copy(
            update={
                "status": target_status,
                "transition_history": [*beat.transition_history, event],
                "revision_reason": reason,
            }
        )
