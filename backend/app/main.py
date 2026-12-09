import asyncio
import hashlib
import json
import logging
import re
from collections.abc import AsyncIterator, Generator
from typing import Annotated
from uuid import UUID, uuid4

from fastapi import Depends, FastAPI, HTTPException, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import StreamingResponse
from pydantic import BaseModel, Field, model_validator
from sqlalchemy import update
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from .api.characters import character_router
from .config import get_settings
from .domain.schemas import (
    Beat,
    BeatStatus,
    Campaign,
    CampaignPromptSettings,
    CharacterRole,
    MechanicalChangeType,
    MechanicalState,
    NarrativeCheckRequest,
    NPCProposalStatus,
    NPCState,
    NPCStateUpdateProposal,
    OutlineDraft,
    OutlineMode,
    OutlineRequest,
    OutlineReviewStatus,
    PacingSuggestion,
    RuleCheckResult,
    Scene,
    SessionRecap,
    Snapshot,
    Turn,
    TurnOutcome,
)
from .engine.beat_transitions import BeatTransitionEngine
from .engine.campaign_context import CampaignContextLoader, effective_model_settings
from .engine.continuity import ContinuityGenerator
from .engine.mechanics import MechanicalStateEngine
from .engine.npc_state import NPCStateEngine
from .engine.outline import DeterministicOutlineProvider, OutlineGenerator
from .engine.pacing import PacingSuggestionEngine
from .engine.rules import NarrativeCheckEngine
from .engine.snapshots import state_digest
from .engine.turns import TurnGenerationError, TurnGenerator
from .observability import RequestLoggingMiddleware, configure_logging
from .providers.mock import MockLLMProvider
from .providers.openrouter import OpenRouterLLMProvider
from .providers.protocol import LLMProvider
from .resources.sx5 import load_sx5
from .storage.characters import CharacterRepository
from .storage.database import Database
from .storage.models import CampaignRecord, TurnRecord
from .storage.repositories import (
    CampaignRepository,
    OutlineRepository,
    OutlineVersionConflict,
    SnapshotRepository,
)
from .storage.turns import TurnRepository

logger = logging.getLogger("azerpg.turns")

# A plausible API key: 8-256 printable ASCII characters with no spaces. Anything
# else is rejected before it is put in an outgoing Authorization header.
OPENROUTER_KEY_SHAPE = re.compile(r"[\x21-\x7e]{8,256}")


class RecapRequest(BaseModel):
    turns: list[Turn] = Field(default_factory=list, max_length=50)
    active_beat: Beat | None = None


class MechanicalChangeRequest(BaseModel):
    state: MechanicalState
    change_type: MechanicalChangeType
    amount: int = Field(default=0, ge=0)
    condition: str | None = None
    source: str = Field(min_length=1, max_length=100)
    reason: str = Field(min_length=1, max_length=2000)


class PacingSuggestionRequest(BaseModel):
    scene: Scene | None = None
    beat: Beat | None = None


class TurnRequest(BaseModel):
    turn_id: UUID | None = None
    player_input: str = Field(min_length=1, max_length=10000)
    scene: Scene | None = None
    beat: Beat | None = None
    rule_checks: list[NarrativeCheckRequest] = Field(default_factory=list, max_length=10)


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


class PromptPreviewRequest(BaseModel):
    """The same inputs as a turn: the preview is built exactly like a real prompt."""

    player_input: str = Field(default="(player action)", min_length=1, max_length=10000)
    scene: Scene | None = None
    beat: Beat | None = None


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


class HealthResponse(BaseModel):
    status: str
    environment: str


class CampaignSummaryResponse(BaseModel):
    id: UUID
    title: str


class TurnHistoryResponse(BaseModel):
    id: UUID
    player_input: str
    narration: str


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


def create_app(database_url: str | None = None) -> FastAPI:
    settings = get_settings()
    configure_logging(settings.log_level)
    database = Database(database_url or "sqlite:///./azerpg.db")
    database.create_schema()
    app = FastAPI(title=settings.app_name, version="0.1.0")
    app.add_middleware(RequestLoggingMiddleware)
    if settings.environment == "development":
        app.add_middleware(
            CORSMiddleware,
            allow_origin_regex=r"http://(localhost|127\.0\.0\.1)(:\d+)?",
            allow_methods=["*"],
            allow_headers=["*"],
            expose_headers=["X-Request-ID"],
        )
    app.state.database = database
    app.state.llm_provider = (
        MockLLMProvider("The shrine glows.", chunk_size=12)
        if settings.provider_mode == "mock"
        else OpenRouterLLMProvider(
            settings.openrouter_api_key,
            base_url=settings.openrouter_base_url,
            model=settings.openrouter_model,
            temperature=settings.openrouter_temperature,
            max_output_tokens=settings.openrouter_max_output_tokens,
            timeout=settings.openrouter_timeout,
            retries=settings.openrouter_retries,
            mode=settings.provider_mode,
        )
        if settings.openrouter_api_key
        else None
    )

    def get_session() -> Generator[Session, None, None]:
        session = database.session_factory()
        try:
            yield session
        finally:
            session.close()

    app.include_router(character_router(get_session))

    def find_campaign(campaign_id: UUID, session: Session) -> Campaign:
        campaign = CampaignRepository(session).get(campaign_id)
        if campaign is None:
            raise HTTPException(status_code=404, detail="campaign not found")
        return campaign

    @app.get("/api/v1/health", response_model=HealthResponse)
    async def health() -> HealthResponse:
        return HealthResponse(status="ok", environment=settings.environment)

    @app.post("/api/v1/campaigns", response_model=Campaign, status_code=201)
    async def create_campaign(
        request: CreateCampaignRequest,
        session: Annotated[Session, Depends(get_session)],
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

    @app.get("/api/v1/campaigns", response_model=list[CampaignSummaryResponse])
    async def list_campaigns(
        session: Annotated[Session, Depends(get_session)],
    ) -> list[CampaignSummaryResponse]:
        return [
            CampaignSummaryResponse(id=campaign.id, title=campaign.title)
            for campaign in CampaignRepository(session).list_all()
        ]

    @app.get("/api/v1/campaigns/{campaign_id}", response_model=Campaign)
    async def get_campaign(
        campaign_id: UUID,
        session: Annotated[Session, Depends(get_session)],
    ) -> Campaign:
        return find_campaign(campaign_id, session)

    @app.post(
        "/api/v1/campaigns/{campaign_id}/snapshots",
        response_model=Snapshot,
        status_code=201,
    )
    async def create_snapshot(
        campaign_id: UUID,
        session: Annotated[Session, Depends(get_session)],
    ) -> Snapshot:
        campaign = find_campaign(campaign_id, session)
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

    @app.get(
        "/api/v1/campaigns/{campaign_id}/snapshots",
        response_model=list[Snapshot],
    )
    async def list_snapshots(
        campaign_id: UUID,
        session: Annotated[Session, Depends(get_session)],
    ) -> list[Snapshot]:
        find_campaign(campaign_id, session)
        return SnapshotRepository(session).list_for_campaign(campaign_id)

    @app.post(
        "/api/v1/campaigns/{campaign_id}/snapshots/{snapshot_id}/restore",
        response_model=Campaign,
    )
    async def restore_snapshot(
        campaign_id: UUID,
        snapshot_id: UUID,
        session: Annotated[Session, Depends(get_session)],
    ) -> Campaign:
        find_campaign(campaign_id, session)
        snapshot = SnapshotRepository(session).get(snapshot_id)
        if snapshot is None or snapshot.campaign_id != campaign_id:
            raise HTTPException(status_code=404, detail="snapshot not found")
        try:
            campaign, _ = SnapshotRepository(session).restore(snapshot)
        except ValueError as error:
            session.rollback()
            raise HTTPException(status_code=422, detail=str(error)) from error
        return campaign

    @app.patch("/api/v1/campaigns/{campaign_id}/prompt-settings", response_model=Campaign)
    async def update_prompt_settings(
        campaign_id: UUID,
        settings_update: CampaignPromptSettings,
        session: Annotated[Session, Depends(get_session)],
    ) -> Campaign:
        campaign = find_campaign(campaign_id, session)
        next_settings = settings_update.model_copy(
            update={"prompt_version": campaign.prompt_settings.prompt_version + 1}
        )
        updated = campaign.model_copy(update={"prompt_settings": next_settings})
        CampaignRepository(session).save(updated)
        return updated

    @app.post(
        "/api/v1/campaigns/{campaign_id}/prompt-preview",
        response_model=PromptPreviewResponse,
    )
    async def preview_prompt(
        campaign_id: UUID,
        request: PromptPreviewRequest,
        session: Annotated[Session, Depends(get_session)],
    ) -> PromptPreviewResponse:
        campaign = find_campaign(campaign_id, session)
        try:
            await asyncio.to_thread(load_sx5, settings.sx5_source_url, settings.sx5_sha256)
        except (OSError, ValueError) as exc:
            raise HTTPException(
                status_code=503, detail="SX-5 framework is unavailable"
            ) from exc
        try:
            context = CampaignContextLoader(CharacterRepository(session)).load(
                campaign, request.scene, request.beat
            )
        except ValueError as exc:
            raise HTTPException(status_code=409, detail=str(exc)) from exc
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
            estimated_tokens=max(1, len(prompt.text) // 4),
            layers=layers,
            messages=[
                PromptMessagePreview(role=message.role, content=message.content)
                for message in prompt.messages
            ],
            text=prompt.text,
        )

    @app.get("/api/v1/campaigns/{campaign_id}/turns", response_model=list[TurnHistoryResponse])
    async def list_turns(
        campaign_id: UUID,
        session: Annotated[Session, Depends(get_session)],
    ) -> list[TurnHistoryResponse]:
        find_campaign(campaign_id, session)
        return [
            TurnHistoryResponse(id=turn.id, player_input=turn.player_input, narration=turn.narration)
            for turn in TurnRepository(session).list_for_campaign(campaign_id)
        ]

    @app.post(
        "/api/v1/campaigns/{campaign_id}/recap",
        response_model=SessionRecap,
    )
    async def generate_recap(
        campaign_id: UUID,
        request: RecapRequest,
        session: Annotated[Session, Depends(get_session)],
    ) -> SessionRecap:
        campaign = find_campaign(campaign_id, session)
        authoritative_turns = TurnRepository(session).list_for_campaign(campaign_id)
        return ContinuityGenerator().generate(
            campaign,
            authoritative_turns,
            active_beat=request.active_beat,
            npc_state=campaign.primary_npc_state,
        )

    @app.get(
        "/api/v1/campaigns/{campaign_id}/rule-outcomes",
        response_model=list[RuleCheckResult],
    )
    async def list_rule_outcomes(
        campaign_id: UUID,
        session: Annotated[Session, Depends(get_session)],
    ) -> list[RuleCheckResult]:
        find_campaign(campaign_id, session)
        return TurnRepository(session).list_rule_outcomes(campaign_id)

    @app.post(
        "/api/v1/campaigns/{campaign_id}/primary-npc/state",
        response_model=Campaign,
    )
    async def update_primary_npc_state(
        campaign_id: UUID,
        proposal: NPCStateUpdateProposal,
        session: Annotated[Session, Depends(get_session)],
    ) -> Campaign:
        campaign = find_campaign(campaign_id, session)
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

    @app.post("/api/v1/rules/mechanical-change", response_model=MechanicalState)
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

    @app.post("/api/v1/rules/check", response_model=RuleCheckResult)
    async def resolve_narrative_check(
        request: NarrativeCheckRequest,
    ) -> RuleCheckResult:
        return NarrativeCheckEngine().resolve(request)

    @app.post("/api/v1/campaigns/{campaign_id}/turns/stream")
    async def stream_turn(
        campaign_id: UUID,
        request: TurnRequest,
        http_request: Request,
        session: Annotated[Session, Depends(get_session)],
    ) -> StreamingResponse:
        campaign = find_campaign(campaign_id, session)
        request_body = await http_request.json()
        request_body.pop("turn_id", None)
        request_fingerprint = hashlib.sha256(
            json.dumps(request_body, sort_keys=True).encode()
        ).hexdigest()
        if request.turn_id is not None:
            existing = session.get(TurnRecord, str(request.turn_id))
            if existing is not None:
                stored = Turn.model_validate(existing.payload)
                if (
                    stored.campaign_id != campaign_id
                    or (stored.request_fingerprint is not None
                        and stored.request_fingerprint != request_fingerprint)
                    or (stored.request_fingerprint is None
                        and stored.player_input != request.player_input.strip())
                ):
                    raise HTTPException(status_code=409, detail="Turn ID was already used for a different action")

                async def replay() -> AsyncIterator[str]:
                    yield f"data: {json.dumps({'text': stored.narration})}\n\n"
                    yield f"event: complete\ndata: {json.dumps({'turn_id': str(stored.id)})}\n\n"

                return StreamingResponse(replay(), media_type="text/event-stream")
        try:
            # Warm the SX-5 cache in a worker thread: the first fetch of a remote
            # source is blocking I/O and must not stall the event loop. The
            # prompt builder below then reads the cached framework.
            await asyncio.to_thread(load_sx5, settings.sx5_source_url, settings.sx5_sha256)
        except (OSError, ValueError) as exc:
            raise HTTPException(
                status_code=503, detail="SX-5 framework is unavailable"
            ) from exc
        provider: LLMProvider | None = app.state.llm_provider
        if settings.provider_mode == "backend":
            if settings.environment in {"production", "prod"} and http_request.url.scheme != "https":
                raise HTTPException(status_code=400, detail="Backend provider mode requires TLS")
            user_key = http_request.headers.get("X-OpenRouter-Key", "").strip()
            if not user_key:
                raise HTTPException(status_code=401, detail="OpenRouter key is required")
            if not OPENROUTER_KEY_SHAPE.fullmatch(user_key):
                # Never echo the value: it may still be a real key, mistyped.
                raise HTTPException(status_code=400, detail="OpenRouter key is malformed")
            provider = OpenRouterLLMProvider(
                user_key,
                base_url=settings.openrouter_base_url,
                model=settings.openrouter_model,
                temperature=settings.openrouter_temperature,
                max_output_tokens=settings.openrouter_max_output_tokens,
                timeout=settings.openrouter_timeout,
                retries=settings.openrouter_retries,
                mode=settings.provider_mode,
            )
        if provider is None:
            raise HTTPException(status_code=503, detail="OpenRouter is not configured")

        def apply_turn(turn: Turn) -> Turn:
            # apply_turn_locked holds the campaign write lock; release it on
            # every failure so a bad proposal cannot block later turns.
            try:
                return apply_turn_locked(turn)
            except BaseException:
                session.rollback()
                raise

        def apply_turn_locked(turn: Turn) -> Turn:
            # Acquire a write lock before reading state, so concurrent turns
            # apply to the latest campaign and commit together with their turn.
            session.execute(
                update(CampaignRecord)
                .where(CampaignRecord.id == str(campaign_id))
                .values(id=CampaignRecord.id)
            )
            session.expire_all()
            existing_turn = session.get(TurnRecord, str(turn.id))
            if existing_turn is not None:
                stored = Turn.model_validate(existing_turn.payload)
                if (stored.campaign_id != campaign_id
                        or stored.request_fingerprint != request_fingerprint):
                    session.rollback()
                    raise TurnGenerationError(
                        "Turn ID was already used for a different action",
                        code="turn_id_conflict",
                    )
                session.rollback()
                return stored
            current_campaign = find_campaign(campaign_id, session)
            current_state = current_campaign.primary_npc_state or NPCState(
                character_id=current_campaign.primary_npc_id
            )
            next_state = current_state
            applied_update_ids: list[UUID] = []
            for turn_proposal in turn.proposed_updates:
                if turn_proposal.type != "npc_state":
                    continue
                npc_proposal = NPCStateUpdateProposal(
                    updates=turn_proposal.payload,
                    source=turn_proposal.source,
                    reason=turn_proposal.reason or "accepted turn outcome",
                    status=NPCProposalStatus.APPROVED,
                )
                next_state = NPCStateEngine().apply(next_state, npc_proposal)
                applied_update_ids.append(npc_proposal.id)
            rule_results = [
                NarrativeCheckEngine().resolve(check) for check in request.rule_checks
            ]
            finalized_turn = turn.model_copy(
                update={
                    "applied_update_ids": applied_update_ids,
                    "request_fingerprint": request_fingerprint,
                    "rules_results": rule_results,
                    # Validated models, so each outcome gets its id once and the
                    # id is persisted; raw dicts would get a new id on every load.
                    "outcomes": [
                        TurnOutcome(
                            kind="rule_check",
                            payload=result.model_dump(mode="json"),
                        )
                        for result in rule_results
                    ],
                }
            )
            try:
                # Insert first so a duplicate id cannot commit campaign changes.
                TurnRepository(session).save(finalized_turn, commit=False)
                session.flush()
                CampaignRepository(session).save(
                    current_campaign.model_copy(update={"primary_npc_state": next_state}),
                    commit=False,
                )
                session.commit()
            except (IntegrityError, ValueError) as exc:
                session.rollback()
                raise TurnGenerationError(
                    "This turn is already being processed; reload to recover",
                    code="turn_in_progress",
                ) from exc
            return finalized_turn

        generator = TurnGenerator(
            provider,
            lambda turn: TurnRepository(session).save(turn),
            apply_turn=apply_turn,
            prompt_builder=lambda campaign, player_input: (
                CampaignContextLoader(CharacterRepository(session))
                .load(campaign, request.scene, request.beat)
                .turn_prompt(player_input, effective_model_settings(campaign, settings))
            ),
        )

        # Fix the id up front so `complete` and the outcome summary refer to this
        # turn, never to another turn of the campaign that finished meanwhile.
        turn_id = request.turn_id or uuid4()

        async def events() -> AsyncIterator[str]:
            try:
                async for chunk in generator.stream(campaign, request.player_input, turn_id):
                    yield f"data: {json.dumps({'text': chunk})}\n\n"
                turns = TurnRepository(session).list_for_campaign(campaign_id)
                turn = next((item for item in turns if item.id == turn_id), None)
                if turn is not None:
                    outcomes: list[str] = []
                    if turn.applied_update_ids:
                        outcomes.append(
                            f"Applied state updates: {len(turn.applied_update_ids)}"
                        )
                    if turn.rules_results:
                        outcomes.append(
                            f"Resolved deterministic rules: {len(turn.rules_results)}"
                        )
                    if outcomes:
                        yield f"data: {json.dumps({'text': '__AZERPG_STATE__:' + '; '.join(outcomes)})}\n\n"
                yield f"event: complete\ndata: {json.dumps({'turn_id': str(turn_id)})}\n\n"
            except TurnGenerationError as exc:
                session.rollback()
                yield generator.error_event(str(exc), exc.code)
            except Exception:
                # Never end the stream silently: the client needs an error
                # event to recover. Details stay in the server log.
                session.rollback()
                logger.exception("turn stream failed unexpectedly")
                yield generator.error_event(
                    "The turn could not be completed; try again", "turn_unexpected"
                )

        return StreamingResponse(
            events(),
            media_type="text/event-stream",
            headers={"Cache-Control": "no-cache", "X-Accel-Buffering": "no"},
        )

    @app.post(
        "/api/v1/campaigns/{campaign_id}/pacing-suggestion",
        response_model=PacingSuggestion | None,
    )
    async def pacing_suggestion(
        campaign_id: UUID,
        request: PacingSuggestionRequest,
        session: Annotated[Session, Depends(get_session)],
    ) -> PacingSuggestion | None:
        find_campaign(campaign_id, session)
        return PacingSuggestionEngine().suggest(request.scene, request.beat)

    @app.post(
        "/api/v1/campaigns/{campaign_id}/outline",
        response_model=OutlineDraft,
    )
    async def generate_outline(
        campaign_id: UUID,
        request: OutlineGenerationRequest,
        session: Annotated[Session, Depends(get_session)],
    ) -> OutlineDraft:
        campaign = find_campaign(campaign_id, session)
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

    @app.get(
        "/api/v1/campaigns/{campaign_id}/outlines",
        response_model=list[OutlineDraft],
    )
    async def list_outlines(
        campaign_id: UUID,
        session: Annotated[Session, Depends(get_session)],
    ) -> list[OutlineDraft]:
        find_campaign(campaign_id, session)
        return OutlineRepository(session).list_for_campaign(campaign_id)

    @app.get(
        "/api/v1/campaigns/{campaign_id}/outlines/{version}",
        response_model=OutlineDraft,
    )
    async def get_outline(
        campaign_id: UUID,
        version: int,
        session: Annotated[Session, Depends(get_session)],
    ) -> OutlineDraft:
        find_campaign(campaign_id, session)
        draft = OutlineRepository(session).get(campaign_id, version)
        if draft is None:
            raise HTTPException(status_code=404, detail="outline version not found")
        return draft

    @app.post(
        "/api/v1/campaigns/{campaign_id}/outlines/{version}/review",
        response_model=OutlineDraft,
    )
    async def review_outline(
        campaign_id: UUID,
        version: int,
        request: OutlineReviewRequest,
        session: Annotated[Session, Depends(get_session)],
    ) -> OutlineDraft:
        find_campaign(campaign_id, session)
        repository = OutlineRepository(session)
        draft = repository.get(campaign_id, version)
        if draft is None:
            raise HTTPException(status_code=404, detail="outline version not found")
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

    @app.post(
        "/api/v1/campaigns/{campaign_id}/outlines/{version}/beats/{beat_id}/transition",
        response_model=OutlineDraft,
    )
    async def transition_outline_beat(
        campaign_id: UUID,
        version: int,
        beat_id: UUID,
        request: BeatTransitionRequest,
        session: Annotated[Session, Depends(get_session)],
    ) -> OutlineDraft:
        find_campaign(campaign_id, session)
        repository = OutlineRepository(session)
        draft = repository.get(campaign_id, version)
        if draft is None:
            raise HTTPException(status_code=404, detail="outline version not found")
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

    @app.post(
        "/api/v1/campaigns/{campaign_id}/prompt-settings/reset",
        response_model=Campaign,
    )
    async def reset_prompt_settings(
        campaign_id: UUID,
        session: Annotated[Session, Depends(get_session)],
    ) -> Campaign:
        campaign = find_campaign(campaign_id, session)
        reset = CampaignPromptSettings(
            prompt_version=campaign.prompt_settings.prompt_version + 1,
        )
        updated = campaign.model_copy(update={"prompt_settings": reset})
        CampaignRepository(session).save(updated)
        return updated

    return app
