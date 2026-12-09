import json
import logging
from collections.abc import AsyncIterator, Callable
from typing import Any
from uuid import UUID, uuid4

from app.domain.schemas import Campaign, Turn, TurnProposal
from app.providers.protocol import LLMProvider

logger = logging.getLogger("azerpg.turns")


class TurnGenerationError(RuntimeError):
    """Raised when a turn cannot be completed."""


def parse_provider_response(raw: str) -> tuple[str, list[dict[str, Any]]]:
    """Extract narration and structured proposals from a provider response.

    Plain text remains a valid provider response for compatibility with existing
    providers. Structured responses use an object with a required ``narration``
    string and an optional ``proposals`` list.
    """
    try:
        payload = json.loads(raw)
    except json.JSONDecodeError:
        return raw, []
    if not isinstance(payload, dict):
        raise TurnGenerationError("structured provider response must be an object")
    narration = payload.get("narration")
    proposals = payload.get("proposals", [])
    if not isinstance(narration, str) or not narration.strip():
        raise TurnGenerationError("structured provider response needs narration")
    if not isinstance(proposals, list) or not all(isinstance(item, dict) for item in proposals):
        raise TurnGenerationError("structured provider proposals must be objects")
    return narration, proposals


class TurnGenerator:
    def __init__(
        self,
        provider: LLMProvider,
        save_turn: Callable[[Turn], Turn],
        apply_turn: Callable[[Turn], Turn] | None = None,
        prompt_builder: Callable[[Campaign, str], str] | None = None,
    ) -> None:
        self.provider = provider
        self.save_turn = save_turn
        self.apply_turn = apply_turn or save_turn
        self.prompt_builder = prompt_builder or self.build_prompt

    @staticmethod
    def build_prompt(campaign: Campaign, player_input: str) -> str:
        return (
            f"Campaign: {campaign.title}\n"
            f"Premise: {campaign.premise}\n"
            f"Player action: {player_input}\n"
            "Continue the scene as the director. Do not decide the player's actions."
        )

    async def stream(
        self, campaign: Campaign, player_input: str, turn_id: UUID | None = None
    ) -> AsyncIterator[str]:
        chunks: list[str] = []
        try:
            async for chunk in self.provider.stream(self.prompt_builder(campaign, player_input)):
                chunks.append(chunk)
                yield chunk
        except Exception as exc:
            raise TurnGenerationError("turn generation failed") from exc
        if not chunks:
            raise TurnGenerationError("turn generation returned no narration")
        try:
            narration, proposals = parse_provider_response("".join(chunks))
            self.apply_turn(
                Turn(
                    id=turn_id or uuid4(),
                    campaign_id=campaign.id,
                    player_input=player_input,
                    narration=narration,
                    proposed_updates=[
                        TurnProposal.model_validate(proposal) for proposal in proposals
                    ],
                )
            )
        except TurnGenerationError:
            raise
        except ValueError as exc:
            # Includes pydantic ValidationError. The message can quote model
            # output, so it is logged by type only and never sent to the client.
            logger.warning("turn rejected: invalid model proposal (%s)", type(exc).__name__)
            raise TurnGenerationError("The model returned an invalid turn update") from exc

    @staticmethod
    def error_event(message: str) -> str:
        return f"event: error\ndata: {json.dumps({'error': message})}\n\n"
