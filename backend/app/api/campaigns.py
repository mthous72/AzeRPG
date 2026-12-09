"""Campaigns: create and read, prompt settings and preview, snapshots, NPC state."""

from uuid import UUID

from fastapi import APIRouter, HTTPException
from pydantic import BaseModel, Field, model_validator

from app.api.deps import (
    CampaignDep,
    SessionDep,
    SettingsDep,
    bump_prompt_version,
    ensure_sx5,
)
from app.api.turns import PlayerAction
from app.domain.schemas import (
    PLAYER_INPUT_MAX_LENGTH,
    Campaign,
    CampaignPromptSettings,
    CharacterRole,
    NPCState,
    NPCStateUpdateProposal,
    Snapshot,
)
from app.engine.campaign_context import CampaignContextLoader, effective_model_settings
from app.engine.npc_state import NPCStateEngine
from app.engine.snapshots import state_digest
from app.engine.turns import TurnContextError
from app.providers.protocol import estimate_tokens
from app.storage.repositories import (
    CampaignRepository,
    CharacterRepository,
    OutlineRepository,
    SnapshotRepository,
    TurnRepository,
)


class CreateCampaignRequest(BaseModel):
    title: str = Field(min_length=1, max_length=200)
    premise: str = ""
    user_character_id: UUID
    primary_npc_id: UUID
    prompt_settings: CampaignPromptSettings = Field(default_factory=CampaignPromptSettings)

    @model_validator(mode="after")
    def validate_distinct_roles(self) -> "CreateCampaignRequest":
        if self.user_character_id == self.primary_npc_id:
            raise ValueError("user character and primary NPC must be different")
        return self


class CampaignSummaryResponse(BaseModel):
    id: UUID
    title: str


class PromptPreviewRequest(PlayerAction):
    """The same inputs as a turn: the preview is built exactly like a real prompt."""

    player_input: str = Field(
        default="(player action)", min_length=1, max_length=PLAYER_INPUT_MAX_LENGTH
    )


class PromptMessagePreview(BaseModel):
    role: str
    content: str


class PromptLayerPreview(BaseModel):
    name: str
    content: str
    protected: bool
    visible_to_player: bool


class PromptPreviewResponse(BaseModel):
    prompt_version: int
    model_settings: dict[str, object]
    estimated_tokens: int
    layers: list[PromptLayerPreview]
    messages: list[PromptMessagePreview]
    text: str


router = APIRouter(tags=["campaigns"])


@router.post("/api/v1/campaigns", response_model=Campaign, status_code=201)
async def create_campaign(
    request: CreateCampaignRequest,
    session: SessionDep,
) -> Campaign:
    characters = CharacterRepository(session)
    user_character = characters.get(request.user_character_id)
    primary_npc = characters.get(request.primary_npc_id)
    if user_character is None or primary_npc is None:
        raise HTTPException(
            status_code=404,
            detail="campaign characters must be created or imported first",
        )
    if user_character.role is not CharacterRole.USER:
        raise HTTPException(status_code=422, detail="user character must have user role")
    if primary_npc.role is not CharacterRole.NPC:
        raise HTTPException(status_code=422, detail="primary NPC must have NPC role")
    campaign = Campaign(
        title=request.title,
        premise=request.premise,
        user_character_id=request.user_character_id,
        primary_npc_id=request.primary_npc_id,
        prompt_settings=request.prompt_settings,
    )
    CampaignRepository(session).save(campaign)
    return campaign


@router.get("/api/v1/campaigns", response_model=list[CampaignSummaryResponse])
async def list_campaigns(
    session: SessionDep,
) -> list[CampaignSummaryResponse]:
    return [
        CampaignSummaryResponse(id=campaign.id, title=campaign.title)
        for campaign in CampaignRepository(session).list_all()
    ]


@router.get("/api/v1/campaigns/{campaign_id}", response_model=Campaign)
async def get_campaign(campaign: CampaignDep) -> Campaign:
    return campaign


@router.post(
    "/api/v1/campaigns/{campaign_id}/snapshots",
    response_model=Snapshot,
    status_code=201,
)
async def create_snapshot(
    campaign_id: UUID,
    session: SessionDep,
    campaign: CampaignDep,
) -> Snapshot:
    turns = TurnRepository(session).list_for_campaign(campaign_id)
    # The campaign record carries NPC state; outlines carry beat status.
    state = {
        "campaign": campaign.model_dump(mode="json"),
        "turns": [turn.model_dump(mode="json") for turn in turns],
        "outlines": [
            draft.model_dump(mode="json")
            for draft in OutlineRepository(session).list_for_campaign(campaign_id)
        ],
    }
    snapshot = Snapshot(
        campaign_id=campaign_id,
        sequence=len(turns),
        state=state,
        integrity_sha256=state_digest(state),
    )
    return SnapshotRepository(session).save(snapshot)


@router.get(
    "/api/v1/campaigns/{campaign_id}/snapshots",
    response_model=list[Snapshot],
)
async def list_snapshots(
    campaign_id: UUID,
    session: SessionDep,
    _campaign: CampaignDep,
) -> list[Snapshot]:
    return SnapshotRepository(session).list_for_campaign(campaign_id)


@router.post(
    "/api/v1/campaigns/{campaign_id}/snapshots/{snapshot_id}/restore",
    response_model=Campaign,
)
async def restore_snapshot(
    campaign_id: UUID,
    snapshot_id: UUID,
    session: SessionDep,
    _campaign: CampaignDep,
) -> Campaign:
    snapshot = SnapshotRepository(session).get(snapshot_id)
    if snapshot is None or snapshot.campaign_id != campaign_id:
        raise HTTPException(status_code=404, detail="snapshot not found")
    try:
        campaign, _ = SnapshotRepository(session).restore(snapshot)
    except ValueError as error:
        session.rollback()
        raise HTTPException(status_code=422, detail=str(error)) from error
    return campaign


@router.patch("/api/v1/campaigns/{campaign_id}/prompt-settings", response_model=Campaign)
async def update_prompt_settings(
    campaign_id: UUID,
    settings_update: CampaignPromptSettings,
    session: SessionDep,
    campaign: CampaignDep,
) -> Campaign:
    updated = bump_prompt_version(campaign, settings_update)
    CampaignRepository(session).save(updated)
    return updated


@router.post(
    "/api/v1/campaigns/{campaign_id}/prompt-preview",
    response_model=PromptPreviewResponse,
)
async def preview_prompt(
    campaign_id: UUID,
    request: PromptPreviewRequest,
    session: SessionDep,
    settings: SettingsDep,
    campaign: CampaignDep,
) -> PromptPreviewResponse:
    await ensure_sx5(settings)
    try:
        context = CampaignContextLoader(CharacterRepository(session)).load(
            campaign, request.scene, request.beat
        )
    except TurnContextError as exc:
        # As for a turn: an unavailable framework is a 503, as ensure_sx5
        # answers; a missing character is the campaign's state, a 409.
        status = 503 if exc.code == TurnContextError.SX5_UNAVAILABLE else 409
        raise HTTPException(status_code=status, detail=str(exc)) from exc
    model = effective_model_settings(campaign, settings)
    prompt = context.turn_prompt(request.player_input, model)
    assembly = context.assembly
    layers = [
        PromptLayerPreview(
            name=layer.name.value,
            content=layer.content,
            protected=layer.protected,
            visible_to_player=layer.visible_to_player,
        )
        for layer in assembly.layers
    ]
    return PromptPreviewResponse(
        prompt_version=campaign.prompt_settings.prompt_version,
        model_settings={
            "model": model.model,
            "temperature": model.temperature,
            "max_output_tokens": model.max_output_tokens,
        },
        estimated_tokens=estimate_tokens(prompt.text),
        layers=layers,
        messages=[
            PromptMessagePreview(role=message.role, content=message.content)
            for message in prompt.messages
        ],
        text=prompt.text,
    )


@router.post(
    "/api/v1/campaigns/{campaign_id}/prompt-settings/reset",
    response_model=Campaign,
)
async def reset_prompt_settings(
    campaign_id: UUID,
    session: SessionDep,
    campaign: CampaignDep,
) -> Campaign:
    updated = bump_prompt_version(campaign, CampaignPromptSettings())
    CampaignRepository(session).save(updated)
    return updated


@router.post(
    "/api/v1/campaigns/{campaign_id}/primary-npc/state",
    response_model=Campaign,
)
async def update_primary_npc_state(
    campaign_id: UUID,
    proposal: NPCStateUpdateProposal,
    session: SessionDep,
    campaign: CampaignDep,
) -> Campaign:
    current = campaign.primary_npc_state or NPCState(
        character_id=campaign.primary_npc_id
    )
    try:
        updated_state = NPCStateEngine().apply(current, proposal)
    except ValueError as exc:
        raise HTTPException(status_code=422, detail=str(exc)) from exc
    updated = campaign.model_copy(update={"primary_npc_state": updated_state})
    CampaignRepository(session).save(updated)
    return updated
