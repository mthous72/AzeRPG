import json
from collections.abc import AsyncIterator, Callable
from uuid import uuid4

from app.domain.schemas import Campaign, Turn
from app.providers.protocol import LLMProvider


class TurnGenerationError(RuntimeError):
    """Raised when a turn cannot be completed."""


class TurnGenerator:
    def __init__(
        self,
        provider: LLMProvider,
        save_turn: Callable[[Turn], Turn],
        prompt_builder: Callable[[Campaign, str], str] | None = None,
    ) -> None:
        self.provider = provider
        self.save_turn = save_turn
        self.prompt_builder = prompt_builder or self.build_prompt

    @staticmethod
    def build_prompt(campaign: Campaign, player_input: str) -> str:
        return (
            f"Campaign: {campaign.title}\n"
            f"Premise: {campaign.premise}\n"
            f"Player action: {player_input}\n"
            "Continue the scene as the director. Do not decide the player's actions."
        )

    async def stream(self, campaign: Campaign, player_input: str) -> AsyncIterator[str]:
        chunks: list[str] = []
        try:
            async for chunk in self.provider.stream(self.prompt_builder(campaign, player_input)):
                chunks.append(chunk)
                yield chunk
        except Exception as exc:
            raise TurnGenerationError("turn generation failed") from exc
        if not chunks:
            raise TurnGenerationError("turn generation returned no narration")
        self.save_turn(
            Turn(
                id=uuid4(),
                campaign_id=campaign.id,
                player_input=player_input,
                narration="".join(chunks),
            )
        )

    @staticmethod
    def error_event(message: str) -> str:
        return f"event: error\ndata: {json.dumps({'error': message})}\n\n"
