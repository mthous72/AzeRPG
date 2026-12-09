"""Streams a turn from the provider and saves it."""

import logging
from collections.abc import AsyncIterator, Callable
from uuid import UUID, uuid4

from app.domain.schemas import Campaign, Turn, TurnProposal
from app.engine.turn_errors import TurnContextError, TurnGenerationError, invalid_update
from app.engine.turn_output import (
    INVALID_OUTPUT,
    INVALID_OUTPUT_MESSAGE,
    NarrationStream,
    parse_provider_response,
)
from app.observability import logged_outcome
from app.providers.protocol import LLMProvider, ProviderError, TurnPrompt

logger = logging.getLogger("azerpg.turns")


class TurnGenerator:
    def __init__(
        self,
        provider: LLMProvider,
        *,
        apply_turn: Callable[[Turn], Turn],
        prompt_builder: Callable[[Campaign, str], TurnPrompt],
    ) -> None:
        """Streams turns from ``provider``.

        ``prompt_builder`` builds each turn's prompt from the campaign's
        context; ``apply_turn`` saves a finished turn with its state changes.
        """
        self.provider = provider
        self.apply_turn = apply_turn
        self.prompt_builder = prompt_builder

    async def stream(
        self, campaign: Campaign, player_input: str, turn_id: UUID | None = None
    ) -> AsyncIterator[str]:
        """Yield narration for the player, then save the turn.

        Logs one ``turn_generation`` event when the turn ends, with its
        outcome, error code and duration, and nothing the player or model wrote.
        """
        with logged_outcome(
            logger,
            "turn_generation",
            coded=TurnGenerationError,
            unexpected_code="turn_unexpected",
            operation="turn",
            provider=type(self.provider).__name__,
        ):
            async for text in self._generate(campaign, player_input, turn_id):
                yield text

    async def _generate(
        self, campaign: Campaign, player_input: str, turn_id: UUID | None
    ) -> AsyncIterator[str]:
        # Built before the provider is called, so a campaign whose context
        # cannot be loaded is reported as that, not as a provider failure.
        try:
            prompt = self.prompt_builder(campaign, player_input)
        except TurnContextError as exc:
            raise TurnGenerationError(str(exc), code=exc.code) from exc
        visible = NarrationStream()
        chunks: list[str] = []
        async for text in self._collect(prompt, visible, chunks):
            yield text
        # Failures while applying the turn raise their own
        # TurnGenerationError (an NPC change the engine rejects is
        # model_invalid_update); anything else is reported as turn_unexpected.
        self.apply_turn(
            _build_turn(campaign, player_input, turn_id, "".join(chunks), visible.emitted)
        )

    async def _collect(
        self, prompt: TurnPrompt, visible: NarrationStream, chunks: list[str]
    ) -> AsyncIterator[str]:
        """Stream the reply into ``chunks``, yielding the narration the player sees."""
        try:
            async for chunk in self.provider.stream(prompt):
                chunks.append(chunk)
                text = visible.feed(chunk)
                if text:
                    yield text
        except ProviderError as exc:
            raise TurnGenerationError(str(exc), code=exc.code) from exc
        except TimeoutError as exc:
            raise TurnGenerationError(
                "The model did not reply in time. Try again.", code="provider_timeout"
            ) from exc
        except Exception as exc:
            raise TurnGenerationError(
                "The turn could not be generated. Try again.", code="provider_failed"
            ) from exc
        tail = visible.finish()
        if tail:
            yield tail
        if not chunks:
            raise TurnGenerationError(
                "The model returned an empty reply. Try again.", code="model_empty_reply"
            )


def _build_turn(
    campaign: Campaign, player_input: str, turn_id: UUID | None, raw: str, shown: str
) -> Turn:
    """The turn from the model's whole reply; ``shown`` is what the player saw."""
    narration, proposals = parse_provider_response(raw)
    if narration != shown:
        # For example a duplicated "narration" key: never save text
        # that differs from what the player was shown.
        raise TurnGenerationError(INVALID_OUTPUT_MESSAGE, code=INVALID_OUTPUT)
    try:
        proposed = [TurnProposal.model_validate(proposal) for proposal in proposals]
    except ValueError as exc:
        raise invalid_update(exc) from exc
    return Turn(
        id=turn_id or uuid4(),
        campaign_id=campaign.id,
        player_input=player_input,
        narration=narration,
        proposed_updates=proposed,
    )
