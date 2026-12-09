from dataclasses import dataclass

from app.config import Settings, get_settings
from app.domain.schemas import Beat, Campaign, CharacterRole, Scene
from app.engine.context import ContextAssembler, ContextAssembly, ProtectedInstructions
from app.engine.turn_errors import TurnContextError
from app.engine.turn_history import TurnHistory
from app.engine.turn_output import STRUCTURED_OUTPUT_CONTRACT
from app.providers.protocol import ChatMessage, ModelOverrides, TurnPrompt
from app.resources.sx5 import load_sx5
from app.storage.characters import CharacterRepository

ENGINE_INSTRUCTIONS = (
    "You are the campaign director. Preserve player agency: continue the scene "
    "without deciding the player's actions.\n\n" + STRUCTURED_OUTPUT_CONTRACT
)
RULES_INSTRUCTIONS = "Use authoritative rules results; do not invent mechanical state changes."


@dataclass(frozen=True)
class LoadedCampaignContext:
    assembly: ContextAssembly

    def turn_prompt(
        self,
        player_input: str,
        model: ModelOverrides | None = None,
        history: TurnHistory | None = None,
    ) -> TurnPrompt:
        """The exact prompt sent for a turn, and shown by the prompt preview.

        ``history`` holds the earlier turns, as player content: a separate
        user message between the campaign context and the player's action.
        """
        messages = [ChatMessage("system", self.assembly.protected_text)]
        if self.assembly.context_text:
            messages.append(ChatMessage("user", self.assembly.context_text))
        if history is not None and history.text:
            messages.append(ChatMessage("user", history.text))
        messages.append(ChatMessage("user", f"Player action: {player_input}"))
        return TurnPrompt(tuple(messages), model)


def effective_model_settings(campaign: Campaign, settings: Settings) -> ModelOverrides:
    """Use the campaign's model settings; a field the campaign leaves unset uses the server's."""
    chosen = campaign.prompt_settings.model_settings
    return ModelOverrides(
        model=chosen.model if chosen.model is not None else settings.openrouter_model,
        temperature=(
            chosen.temperature
            if chosen.temperature is not None
            else settings.openrouter_temperature
        ),
        max_output_tokens=(
            chosen.max_output_tokens
            if chosen.max_output_tokens is not None
            else settings.openrouter_max_output_tokens
        ),
    )


class CampaignContextLoader:
    def __init__(self, characters: CharacterRepository) -> None:
        self.characters = characters

    def load(
        self, campaign: Campaign, scene: Scene | None = None, beat: Beat | None = None
    ) -> LoadedCampaignContext:
        user = self.characters.get(campaign.user_character_id)
        npc = self.characters.get(campaign.primary_npc_id)
        if user is None or user.role != CharacterRole.USER:
            raise TurnContextError(
                "The campaign's player character is missing.", code=TurnContextError.CHARACTER_MISSING
            )
        if npc is None or npc.role != CharacterRole.NPC:
            raise TurnContextError(
                "The campaign's primary NPC is missing.", code=TurnContextError.CHARACTER_MISSING
            )
        settings = get_settings()
        try:
            sx5 = load_sx5(settings.sx5_source_url, settings.sx5_sha256)
        except (OSError, ValueError) as exc:
            raise TurnContextError(
                "The SX-5 framework is unavailable. Try again later.",
                code=TurnContextError.SX5_UNAVAILABLE,
            ) from exc
        scene_context = "\n".join(
            part
            for part in (
                f"Scene: {scene.title}\nObjective: {scene.objective}" if scene else "",
                f"Beat: {beat.title}\nObjective: {beat.objective}" if beat else "",
            )
            if part
        )
        instructions = ProtectedInstructions(
            engine=ENGINE_INSTRUCTIONS,
            sx5=sx5.instructions,
            rules=RULES_INSTRUCTIONS,
            safety=campaign.prompt_settings.content_boundaries,
        )
        assembly = ContextAssembler(instructions).assemble(
            campaign, user, npc, scene_context=scene_context
        )
        return LoadedCampaignContext(assembly)
