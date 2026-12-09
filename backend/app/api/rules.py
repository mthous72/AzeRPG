"""Deterministic rules: mechanical changes and narrative checks."""


from fastapi import APIRouter, HTTPException
from pydantic import BaseModel, Field

from app.domain.schemas import (
    MechanicalChangeType,
    MechanicalState,
    NarrativeCheckRequest,
    RuleCheckResult,
)
from app.engine.mechanics import MechanicalStateEngine
from app.engine.rules import NarrativeCheckEngine


class MechanicalChangeRequest(BaseModel):
    state: MechanicalState
    change_type: MechanicalChangeType
    amount: int = Field(default=0, ge=0)
    condition: str | None = None
    source: str = Field(min_length=1, max_length=100)
    reason: str = Field(min_length=1, max_length=2000)


router = APIRouter(tags=["rules"])


@router.post("/api/v1/rules/mechanical-change", response_model=MechanicalState)
async def apply_mechanical_change(
    request: MechanicalChangeRequest,
) -> MechanicalState:
    engine = MechanicalStateEngine()
    try:
        if request.change_type == MechanicalChangeType.DAMAGE:
            return engine.damage(
                request.state,
                request.amount,
                source=request.source,
                reason=request.reason,
            )
        if request.change_type == MechanicalChangeType.HEALING:
            return engine.heal(
                request.state,
                request.amount,
                source=request.source,
                reason=request.reason,
            )
        if request.condition is None:
            raise ValueError("condition is required for condition changes")
        if request.change_type == MechanicalChangeType.CONDITION_ADDED:
            return engine.add_condition(
                request.state,
                request.condition,
                source=request.source,
                reason=request.reason,
            )
        return engine.remove_condition(
            request.state,
            request.condition,
            source=request.source,
            reason=request.reason,
        )
    except ValueError as exc:
        raise HTTPException(status_code=422, detail=str(exc)) from exc


@router.post("/api/v1/rules/check", response_model=RuleCheckResult)
async def resolve_narrative_check(
    request: NarrativeCheckRequest,
) -> RuleCheckResult:
    return NarrativeCheckEngine().resolve(request)
