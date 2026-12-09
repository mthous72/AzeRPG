from collections.abc import Callable
from dataclasses import dataclass
from typing import Any

from app.domain.errors import InvalidInputError
from app.domain.schemas import (
    MechanicalChangeRecord,
    MechanicalChangeType,
    MechanicalState,
    utc_now,
)


@dataclass(frozen=True)
class MechanicalChange:
    """One requested change: `amount` is for hit points, `condition` for conditions."""

    change_type: MechanicalChangeType
    source: str
    reason: str
    amount: int = 0
    condition: str | None = None


class MechanicalStateEngine:
    def apply(self, state: MechanicalState, change: MechanicalChange) -> MechanicalState:
        """The state after `change`, with the change added to its audit history.

        A condition that is already present, or already absent, leaves the
        state unchanged and records nothing.
        """
        if not change.source.strip():
            raise InvalidInputError("change source is required")
        if not change.reason.strip():
            raise InvalidInputError("change reason is required")
        return _STEPS[change.change_type](state, change)

    def damage(
        self, state: MechanicalState, amount: int, *, source: str, reason: str
    ) -> MechanicalState:
        return self.apply(
            state, MechanicalChange(MechanicalChangeType.DAMAGE, source, reason, amount=amount)
        )

    def heal(
        self, state: MechanicalState, amount: int, *, source: str, reason: str
    ) -> MechanicalState:
        return self.apply(
            state, MechanicalChange(MechanicalChangeType.HEALING, source, reason, amount=amount)
        )

    def add_condition(
        self, state: MechanicalState, condition: str, *, source: str, reason: str
    ) -> MechanicalState:
        return self.apply(
            state,
            MechanicalChange(
                MechanicalChangeType.CONDITION_ADDED, source, reason, condition=condition
            ),
        )

    def remove_condition(
        self, state: MechanicalState, condition: str, *, source: str, reason: str
    ) -> MechanicalState:
        return self.apply(
            state,
            MechanicalChange(
                MechanicalChangeType.CONDITION_REMOVED, source, reason, condition=condition
            ),
        )


def _damage(state: MechanicalState, change: MechanicalChange) -> MechanicalState:
    if state.hit_points_current is None:
        raise InvalidInputError("current hit points are required")
    return _set_hit_points(state, change, max(0, state.hit_points_current - change.amount))


def _heal(state: MechanicalState, change: MechanicalChange) -> MechanicalState:
    if state.hit_points_current is None or state.hit_points_maximum is None:
        raise InvalidInputError("current and maximum hit points are required")
    return _set_hit_points(
        state,
        change,
        min(state.hit_points_maximum, state.hit_points_current + change.amount),
    )


def _add_condition(state: MechanicalState, change: MechanicalChange) -> MechanicalState:
    condition = _condition(change)
    if condition in state.conditions:
        return state
    return _record(
        state, change, {"condition": condition}, conditions=[*state.conditions, condition]
    )


def _remove_condition(state: MechanicalState, change: MechanicalChange) -> MechanicalState:
    condition = _condition(change)
    if condition not in state.conditions:
        return state
    conditions = [item for item in state.conditions if item != condition]
    return _record(state, change, {"condition": condition}, conditions=conditions)


_STEPS: dict[
    MechanicalChangeType, Callable[[MechanicalState, MechanicalChange], MechanicalState]
] = {
    MechanicalChangeType.DAMAGE: _damage,
    MechanicalChangeType.HEALING: _heal,
    MechanicalChangeType.CONDITION_ADDED: _add_condition,
    MechanicalChangeType.CONDITION_REMOVED: _remove_condition,
}


def _set_hit_points(
    state: MechanicalState, change: MechanicalChange, resulting: int
) -> MechanicalState:
    if change.amount < 0:
        raise InvalidInputError("change amount cannot be negative")
    record = {
        "amount": change.amount,
        "previous_value": state.hit_points_current,
        "resulting_value": resulting,
    }
    return _record(state, change, record, hit_points_current=resulting)


def _condition(change: MechanicalChange) -> str:
    condition = (change.condition or "").strip()
    if not condition:
        raise InvalidInputError("condition is required")
    return condition


def _record(
    state: MechanicalState,
    change: MechanicalChange,
    record: dict[str, Any],
    **updates: object,
) -> MechanicalState:
    entry = MechanicalChangeRecord(
        change_type=change.change_type,
        source=change.source,
        reason=change.reason,
        created_at=utc_now(),
        **record,
    )
    return state.model_copy(update={**updates, "audit_history": [*state.audit_history, entry]})
