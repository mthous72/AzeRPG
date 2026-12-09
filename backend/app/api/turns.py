"""Turns: the streamed turn, turn history, recaps and rule outcomes."""
import logging
import re
from collections.abc import AsyncIterator
from uuid import UUID, uuid4

from fastapi import APIRouter, HTTPException, Request
from fastapi.responses import StreamingResponse
from pydantic import BaseModel, Field

from app.api.deps import (
    CampaignDep,
    SessionDep,
    SettingsDep,
    ensure_sx5,
    find_campaign,
)
from app.api.sse import complete_event, error_event, state_event, text_event
from app.config import ProviderMode, Settings
from app.domain.errors import ConflictError
from app.domain.schemas import (
    PLAYER_INPUT_MAX_LENGTH,
    Beat,
    NarrativeCheckRequest,
    RuleCheckResult,
    Scene,
    SessionRecap,
    Turn,
)
from app.engine.campaign_context import CampaignContextLoader, effective_model_settings
from app.engine.continuity import ContinuityGenerator
from app.engine.turn_errors import TurnGenerationError
from app.engine.turn_history import TurnHistory
from app.engine.turns import TurnGenerator
from app.providers.openrouter import OpenRouterLLMProvider
from app.providers.protocol import LLMProvider
from app.storage.repositories import CharacterRepository, TurnRepository
from app.storage.turn_application import (
    TurnApplicationService,
    is_same_request,
    request_fingerprint,
)

logger = logging.getLogger("azerpg.api")

# A plausible API key: 8-256 printable ASCII characters with no spaces. Anything
# else is rejected before it is put in an outgoing Authorization header.
OPENROUTER_KEY_SHAPE = re.compile(r"[\x21-\x7e]{8,256}")


class RecapRequest(BaseModel):
    # The recap is built from the saved turns; older clients that still send
    # a `turns` list have it ignored.
    active_beat: Beat | None = None


class PlayerAction(BaseModel):
    """What the player did, and where in the story."""

    player_input: str = Field(min_length=1, max_length=PLAYER_INPUT_MAX_LENGTH)
    scene: Scene | None = None
    beat: Beat | None = None


class TurnRequest(PlayerAction):
    turn_id: UUID | None = None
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


def select_provider(http_request: Request, settings: Settings) -> LLMProvider:
    """The provider for this turn: the player's own OpenRouter key in backend
    mode, otherwise the server's configured provider."""
    if settings.provider_mode is not ProviderMode.BACKEND:
        provider: LLMProvider | None = http_request.app.state.llm_provider
        if provider is None:
            raise HTTPException(status_code=503, detail="OpenRouter is not configured")
        return provider
    if settings.is_production and http_request.url.scheme != "https":
        raise HTTPException(status_code=400, detail="Backend provider mode requires TLS")
    user_key = http_request.headers.get("X-OpenRouter-Key", "").strip()
    if not user_key:
        raise HTTPException(status_code=401, detail="OpenRouter key is required")
    if not OPENROUTER_KEY_SHAPE.fullmatch(user_key):
        # Never echo the value: it may still be a real key, mistyped.
        raise HTTPException(status_code=400, detail="OpenRouter key is malformed")
    return OpenRouterLLMProvider.from_settings(settings, user_key)


def outcome_summary(turn: Turn) -> list[str]:
    """What the turn changed, in words the player sees after the narration."""
    outcomes: list[str] = []
    if turn.applied_update_ids:
        outcomes.append(f"Applied state updates: {len(turn.applied_update_ids)}")
    if turn.rules_results:
        outcomes.append(f"Resolved deterministic rules: {len(turn.rules_results)}")
    return outcomes


async def replay(turn: Turn) -> AsyncIterator[str]:
    yield text_event(turn.narration)
    yield complete_event(turn.id)


@router.post("/api/v1/campaigns/{campaign_id}/turns/stream")
async def stream_turn(
    campaign_id: UUID,
    request: TurnRequest,
    http_request: Request,
    session: SessionDep,
    settings: SettingsDep,
) -> StreamingResponse:
    campaign = find_campaign(campaign_id, session)
    fingerprint = request_fingerprint(await http_request.json())
    turns = TurnRepository(session)
    if request.turn_id is not None:
        stored = turns.get(request.turn_id)
        if stored is not None:
            if not is_same_request(stored, campaign_id, fingerprint, request.player_input):
                raise ConflictError(
                    "This turn ID was already used for a different action.",
                    code="turn_id_conflict",
                )
            return StreamingResponse(replay(stored), media_type="text/event-stream")
    # Warm the SX-5 cache; the prompt builder below reads the cached framework.
    await ensure_sx5(settings)
    provider = select_provider(http_request, settings)

    application = TurnApplicationService(
        session,
        campaign_id,
        fingerprint=fingerprint,
        player_input=request.player_input,
        rule_checks=request.rule_checks,
    )
    generator = TurnGenerator(
        provider,
        apply_turn=application.apply,
        prompt_builder=lambda campaign, player_input: (
            CampaignContextLoader(CharacterRepository(session))
            .load(campaign, request.scene, request.beat)
            .turn_prompt(
                player_input,
                effective_model_settings(campaign, settings),
                TurnHistory.from_turns(campaign, turns.list_for_campaign(campaign.id)),
            )
        ),
    )

    # Fix the id up front so `complete` and the outcome summary refer to this
    # turn, never to another turn of the campaign that finished meanwhile.
    turn_id = request.turn_id or uuid4()

    async def events() -> AsyncIterator[str]:
        try:
            async for chunk in generator.stream(campaign, request.player_input, turn_id):
                yield text_event(chunk)
            saved = turns.get(turn_id)
            if saved is not None and (outcomes := outcome_summary(saved)):
                yield state_event(outcomes)
            yield complete_event(turn_id)
        except TurnGenerationError as exc:
            session.rollback()
            yield error_event(str(exc), exc.code)
        except Exception:
            # Never end the stream silently: the client needs an error
            # event to recover. Details stay in the server log.
            session.rollback()
            logger.exception("turn stream failed unexpectedly")
            yield error_event("The turn could not be completed. Try again.", "turn_unexpected")

    return StreamingResponse(
        events(),
        media_type="text/event-stream",
        headers={"Cache-Control": "no-cache", "X-Accel-Buffering": "no"},
    )
