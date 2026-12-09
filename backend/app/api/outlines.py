"""Outlines: generation, versions, review, beat transitions and pacing."""

from uuid import UUID

from fastapi import APIRouter, HTTPException
from pydantic import BaseModel, Field

from app.api.deps import (
    CampaignDep,
    SessionDep,
    outline_or_404,
)
from app.domain.schemas import (
    Beat,
    BeatStatus,
    OutlineDraft,
    OutlineMode,
    OutlineRequest,
    OutlineReviewStatus,
    PacingSuggestion,
    Scene,
)
from app.engine.beat_transitions import BeatTransitionEngine
from app.engine.outline import DeterministicOutlineProvider, OutlineGenerator
from app.engine.pacing import PacingSuggestionEngine
from app.storage.repositories import (
    OutlineRepository,
    OutlineVersionConflict,
)


class PacingSuggestionRequest(BaseModel):
    scene: Scene | None = None
    beat: Beat | None = None


class OutlineGenerationRequest(BaseModel):
    mode: OutlineMode
    brief: str = Field(min_length=1, max_length=10000)
    act_count: int = Field(default=1, ge=1, le=6)
    scenes_per_act: int = Field(default=2, ge=1, le=8)
    beats_per_scene: int = Field(default=3, ge=1, le=12)
    constraints: list[str] = []
    source: str = Field(default="user", min_length=1, max_length=100)
    reason: str = Field(default="Generated from campaign setup.", min_length=1, max_length=2000)


class OutlineReviewRequest(BaseModel):
    status: OutlineReviewStatus
    reason: str = Field(min_length=1, max_length=2000)


class BeatTransitionRequest(BaseModel):
    target_status: BeatStatus
    source: str = Field(min_length=1, max_length=100)
    reason: str = Field(min_length=1, max_length=2000)


router = APIRouter(tags=["outlines"])


@router.post(
    "/api/v1/campaigns/{campaign_id}/pacing-suggestion",
    response_model=PacingSuggestion | None,
)
async def pacing_suggestion(
    campaign_id: UUID,
    request: PacingSuggestionRequest,
    session: SessionDep,
    _campaign: CampaignDep,
) -> PacingSuggestion | None:
    return PacingSuggestionEngine().suggest(request.scene, request.beat)


@router.post(
    "/api/v1/campaigns/{campaign_id}/outline",
    response_model=OutlineDraft,
)
async def generate_outline(
    campaign_id: UUID,
    request: OutlineGenerationRequest,
    session: SessionDep,
    campaign: CampaignDep,
) -> OutlineDraft:
    outline_request = OutlineRequest(
        campaign_id=campaign_id,
        mode=request.mode,
        brief=request.brief,
        act_count=request.act_count,
        scenes_per_act=request.scenes_per_act,
        beats_per_scene=request.beats_per_scene,
        constraints=request.constraints,
    )
    repository = OutlineRepository(session)
    previous = repository.list_for_campaign(campaign_id)
    previous_version = previous[-1].version if previous else None
    generated = await OutlineGenerator(DeterministicOutlineProvider()).generate(
        campaign, outline_request
    )
    draft = generated.model_copy(
        update={
            "version": (previous_version or 0) + 1,
            "previous_version": previous_version,
            "change_history": [
                {
                    "source": request.source,
                    "reason": request.reason,
                    "version": (previous_version or 0) + 1,
                }
            ],
        }
    )
    try:
        return repository.create(draft)
    except OutlineVersionConflict as exc:
        # Another generation for this campaign saved the same version first.
        raise HTTPException(
            status_code=409,
            detail=f"{exc}; another outline was saved first. Reload and try again.",
        ) from exc


@router.get(
    "/api/v1/campaigns/{campaign_id}/outlines",
    response_model=list[OutlineDraft],
)
async def list_outlines(
    campaign_id: UUID,
    session: SessionDep,
    _campaign: CampaignDep,
) -> list[OutlineDraft]:
    return OutlineRepository(session).list_for_campaign(campaign_id)


@router.get(
    "/api/v1/campaigns/{campaign_id}/outlines/{version}",
    response_model=OutlineDraft,
)
async def get_outline(
    campaign_id: UUID,
    version: int,
    session: SessionDep,
    _campaign: CampaignDep,
) -> OutlineDraft:
    return outline_or_404(session, campaign_id, version)


@router.post(
    "/api/v1/campaigns/{campaign_id}/outlines/{version}/review",
    response_model=OutlineDraft,
)
async def review_outline(
    campaign_id: UUID,
    version: int,
    request: OutlineReviewRequest,
    session: SessionDep,
    _campaign: CampaignDep,
) -> OutlineDraft:
    repository = OutlineRepository(session)
    draft = outline_or_404(session, campaign_id, version)
    if request.status not in {OutlineReviewStatus.ACCEPTED, OutlineReviewStatus.REJECTED}:
        raise HTTPException(status_code=422, detail="review must accept or reject a draft")
    reviewed = draft.model_copy(
        update={
            "review_status": request.status,
            "change_history": [
                *draft.change_history,
                {
                    "source": "review",
                    "reason": request.reason,
                    "version": draft.version,
                },
            ],
        }
    )
    return repository.update(reviewed)


@router.post(
    "/api/v1/campaigns/{campaign_id}/outlines/{version}/beats/{beat_id}/transition",
    response_model=OutlineDraft,
)
async def transition_outline_beat(
    campaign_id: UUID,
    version: int,
    beat_id: UUID,
    request: BeatTransitionRequest,
    session: SessionDep,
    _campaign: CampaignDep,
) -> OutlineDraft:
    repository = OutlineRepository(session)
    draft = outline_or_404(session, campaign_id, version)
    beat = next((item for item in draft.beats if item.id == beat_id), None)
    if beat is None:
        raise HTTPException(status_code=404, detail="beat not found")
    try:
        updated_beat = BeatTransitionEngine().transition(
            beat,
            request.target_status,
            source=request.source,
            reason=request.reason,
            outline_version=draft.version,
        )
    except ValueError as exc:
        # The beat's current status does not allow this transition.
        raise HTTPException(status_code=409, detail=str(exc)) from exc
    updated = draft.model_copy(
        update={
            "beats": [updated_beat if item.id == beat_id else item for item in draft.beats],
            "change_history": [
                *draft.change_history,
                {"source": request.source, "reason": request.reason, "version": draft.version},
            ],
        }
    )
    return repository.update(updated)
