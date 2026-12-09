"""Outlines: generation, versions, review, beat transitions and pacing."""

from uuid import UUID

from fastapi import APIRouter, HTTPException
from pydantic import BaseModel, ConfigDict

from app.api.deps import (
    CampaignDep,
    SessionDep,
    outline_or_404,
)
from app.domain.schemas import (
    Beat,
    BeatStatus,
    OutlineChange,
    OutlineDraft,
    OutlineParameters,
    OutlineRequest,
    OutlineReviewStatus,
    PacingSuggestion,
    Reason,
    Scene,
    Source,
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


class OutlineGenerationRequest(OutlineParameters):
    # Unknown fields are ignored here, as they were before this shared the
    # outline parameters, so older clients keep working.
    model_config = ConfigDict(extra="ignore")

    source: Source = "user"
    reason: Reason = "Generated from campaign setup."


class OutlineReviewRequest(BaseModel):
    status: OutlineReviewStatus
    reason: Reason


class BeatTransitionRequest(BaseModel):
    target_status: BeatStatus
    source: Source
    reason: Reason


router = APIRouter(tags=["outlines"])


def updated_or_404(repository: OutlineRepository, draft: OutlineDraft) -> OutlineDraft:
    saved = repository.update(draft)
    if saved is None:
        # Deleted (for example by a snapshot restore) since it was read.
        raise HTTPException(status_code=404, detail="outline version not found")
    return saved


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
        **request.model_dump(include=set(OutlineParameters.model_fields)),
    )
    repository = OutlineRepository(session)
    previous = repository.list_for_campaign(campaign_id)
    previous_version = previous[-1].version if previous else None
    generated = await OutlineGenerator(DeterministicOutlineProvider()).generate(
        campaign, outline_request
    )
    version = (previous_version or 0) + 1
    draft = generated.model_copy(
        update={
            "version": version,
            "previous_version": previous_version,
            "change_history": [
                OutlineChange(source=request.source, reason=request.reason, version=version)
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
                OutlineChange(source="review", reason=request.reason, version=draft.version),
            ],
        }
    )
    return updated_or_404(repository, reviewed)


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
                OutlineChange(
                    source=request.source, reason=request.reason, version=draft.version
                ),
            ],
        }
    )
    return updated_or_404(repository, updated)
