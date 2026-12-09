"""Turns: the streamed turn, turn history, recaps and rule outcomes."""

import hashlib
import json
import logging
import re
from collections.abc import AsyncIterator
from uuid import UUID, uuid4

from fastapi import APIRouter, HTTPException, Request
from fastapi.responses import StreamingResponse
from pydantic import BaseModel, Field
from sqlalchemy import update
from sqlalchemy.exc import IntegrityError

from app.api.deps import (
    CampaignDep,
    SessionDep,
    SettingsDep,
    ensure_sx5,
    find_campaign,
)
from app.domain.schemas import (
    Beat,
    NarrativeCheckRequest,
    NPCProposalStatus,
    NPCState,
    NPCStateUpdateProposal,
    RuleCheckResult,
    Scene,
    SessionRecap,
    Turn,
    TurnOutcome,
)
from app.engine.campaign_context import CampaignContextLoader, effective_model_settings
from app.engine.continuity import ContinuityGenerator
from app.engine.npc_state import NPCStateEngine
from app.engine.rules import NarrativeCheckEngine
from app.engine.turns import TurnGenerationError, TurnGenerator
from app.providers.openrouter import OpenRouterLLMProvider
from app.providers.protocol import LLMProvider
from app.storage.characters import CharacterRepository
from app.storage.models import CampaignRecord, TurnRecord
from app.storage.repositories import (
    CampaignRepository,
)
from app.storage.turns import TurnRepository

logger = logging.getLogger("azerpg.api")

# A plausible API key: 8-256 printable ASCII characters with no spaces. Anything
# else is rejected before it is put in an outgoing Authorization header.
OPENROUTER_KEY_SHAPE = re.compile(r"[\x21-\x7e]{8,256}")


class RecapRequest(BaseModel):
    turns: list[Turn] = Field(default_factory=list, max_length=50)
    active_beat: Beat | None = None


class TurnRequest(BaseModel):
    turn_id: UUID | None = None
    player_input: str = Field(min_length=1, max_length=10000)
    scene: Scene | None = None
    beat: Beat | None = None
    rule_checks: list[NarrativeCheckRequest] = Field(default_factory=list, max_length=10)


class TurnHistoryResponse(BaseModel):
    id: UUID
    player_input: str
    narration: str


router = APIRouter(tags=["turns"])


@router.get("/api/v1/campaigns/{campaign_id}/turns", response_model=list[TurnHistoryResponse])
async def list_turns(
    campaign_id: UUID,
    session: SessionDep,
    _campaign: CampaignDep,
) -> list[TurnHistoryResponse]:
    return [
        TurnHistoryResponse(id=turn.id, player_input=turn.player_input, narration=turn.narration)
        for turn in TurnRepository(session).list_for_campaign(campaign_id)
    ]


@router.post(
    "/api/v1/campaigns/{campaign_id}/recap",
    response_model=SessionRecap,
)
async def generate_recap(
    campaign_id: UUID,
    request: RecapRequest,
    session: SessionDep,
    campaign: CampaignDep,
) -> SessionRecap:
    authoritative_turns = TurnRepository(session).list_for_campaign(campaign_id)
    return ContinuityGenerator().generate(
        campaign,
        authoritative_turns,
        active_beat=request.active_beat,
        npc_state=campaign.primary_npc_state,
    )


@router.get(
    "/api/v1/campaigns/{campaign_id}/rule-outcomes",
    response_model=list[RuleCheckResult],
)
async def list_rule_outcomes(
    campaign_id: UUID,
    session: SessionDep,
    _campaign: CampaignDep,
) -> list[RuleCheckResult]:
    return TurnRepository(session).list_rule_outcomes(campaign_id)


@router.post("/api/v1/campaigns/{campaign_id}/turns/stream")
async def stream_turn(
    campaign_id: UUID,
    request: TurnRequest,
    http_request: Request,
    session: SessionDep,
    settings: SettingsDep,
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
    # Warm the SX-5 cache; the prompt builder below reads the cached framework.
    await ensure_sx5(settings)
    provider: LLMProvider | None = http_request.app.state.llm_provider
    if settings.provider_mode == "backend":
        if settings.is_production and http_request.url.scheme != "https":
            raise HTTPException(status_code=400, detail="Backend provider mode requires TLS")
        user_key = http_request.headers.get("X-OpenRouter-Key", "").strip()
        if not user_key:
            raise HTTPException(status_code=401, detail="OpenRouter key is required")
        if not OPENROUTER_KEY_SHAPE.fullmatch(user_key):
            # Never echo the value: it may still be a real key, mistyped.
            raise HTTPException(status_code=400, detail="OpenRouter key is malformed")
        provider = OpenRouterLLMProvider.from_settings(settings, user_key)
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
