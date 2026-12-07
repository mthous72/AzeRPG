from datetime import UTC, datetime

from app.domain.schemas import (
    MechanicalChangeRecord,
    MechanicalChangeType,
    MechanicalState,
)


class MechanicalStateEngine:
    def damage(
        self,
        state: MechanicalState,
        amount: int,
        *,
        source: str,
        reason: str,
    ) -> MechanicalState:
        self._validate_metadata(source, reason)
        self._validate_amount(amount)
        if state.hit_points_current is None:
            raise ValueError("current hit points are required")
        next_hp = max(0, state.hit_points_current - amount)
        return self._record(
            state,
            MechanicalChangeRecord(
                change_type=MechanicalChangeType.DAMAGE,
                amount=amount,
                previous_value=state.hit_points_current,
                resulting_value=next_hp,
                source=source,
                reason=reason,
                created_at=datetime.now(UTC),
            ),
            hit_points_current=next_hp,
        )

    def heal(
        self,
        state: MechanicalState,
        amount: int,
        *,
        source: str,
        reason: str,
    ) -> MechanicalState:
        self._validate_metadata(source, reason)
        self._validate_amount(amount)
        if state.hit_points_current is None or state.hit_points_maximum is None:
            raise ValueError("current and maximum hit points are required")
        next_hp = min(state.hit_points_maximum, state.hit_points_current + amount)
        return self._record(
            state,
            MechanicalChangeRecord(
                change_type=MechanicalChangeType.HEALING,
                amount=amount,
                previous_value=state.hit_points_current,
                resulting_value=next_hp,
                source=source,
                reason=reason,
                created_at=datetime.now(UTC),
            ),
            hit_points_current=next_hp,
        )

    def add_condition(
        self,
        state: MechanicalState,
        condition: str,
        *,
        source: str,
        reason: str,
    ) -> MechanicalState:
        self._validate_metadata(source, reason)
        normalized = condition.strip()
        if not normalized:
            raise ValueError("condition is required")
        if normalized in state.conditions:
            return state
        conditions = [*state.conditions, normalized]
        return self._record(
            state,
            MechanicalChangeRecord(
                change_type=MechanicalChangeType.CONDITION_ADDED,
                condition=normalized,
                source=source,
                reason=reason,
                created_at=datetime.now(UTC),
            ),
            conditions=conditions,
        )

    def remove_condition(
        self,
        state: MechanicalState,
        condition: str,
        *,
        source: str,
        reason: str,
    ) -> MechanicalState:
        self._validate_metadata(source, reason)
        normalized = condition.strip()
        if not normalized:
            raise ValueError("condition is required")
        if normalized not in state.conditions:
            return state
        conditions = [item for item in state.conditions if item != normalized]
        return self._record(
            state,
            MechanicalChangeRecord(
                change_type=MechanicalChangeType.CONDITION_REMOVED,
                condition=normalized,
                source=source,
                reason=reason,
                created_at=datetime.now(UTC),
            ),
            conditions=conditions,
        )

    @staticmethod
    def _record(
        state: MechanicalState,
        record: MechanicalChangeRecord,
        **updates: object,
    ) -> MechanicalState:
        return state.model_copy(
            update={
                **updates,
                "audit_history": [*state.audit_history, record],
            }
        )

    @staticmethod
    def _validate_metadata(source: str, reason: str) -> None:
        if not source.strip():
            raise ValueError("change source is required")
        if not reason.strip():
            raise ValueError("change reason is required")

    @staticmethod
    def _validate_amount(amount: int) -> None:
        if amount < 0:
            raise ValueError("change amount cannot be negative")
