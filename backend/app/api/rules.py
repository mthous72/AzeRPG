"""Deterministic rules: mechanical changes and narrative checks."""


from fastapi import APIRouter, HTTPException
from pydantic import BaseModel, Field

from app.domain.schemas import (
    MechanicalChangeType,
    MechanicalState,
    NarrativeCheckRequest,
    Reason,
    RuleCheckResult,
    Source,
)
from app.engine.mechanics import MechanicalChange, MechanicalStateEngine
from app.engine.rules import NarrativeCheckEngine


class MechanicalChangeRequest(BaseModel):
    state: MechanicalState
    change_type: MechanicalChangeType
    amount: int = Field(default=0, ge=0)
    condition: str | None = None
    source: Source
    reason: Reason


router = APIRouter(tags=["rules"])


@router.post("/api/v1/rules/mechanical-change", response_model=MechanicalState)
async def apply_mechanical_change(
    request: MechanicalChangeRequest,
) -> MechanicalState:
    change = MechanicalChange(
        change_type=request.change_type,
        source=request.source,
        reason=request.reason,
        amount=request.amount,
        condition=request.condition,
    )
    try:
        return MechanicalStateEngine().apply(request.state, change)
    except ValueError as exc:
        raise HTTPException(status_code=422, detail=str(exc)) from exc


@router.post("/api/v1/rules/check", response_model=RuleCheckResult)
async def resolve_narrative_check(
    request: NarrativeCheckRequest,
) -> RuleCheckResult:
    return NarrativeCheckEngine().resolve(request)
