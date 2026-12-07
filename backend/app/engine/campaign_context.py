from dataclasses import dataclass

from app.config import get_settings
from app.domain.schemas import Beat, Campaign, Character, CharacterRole, Scene
from app.engine.context import ContextAssembler
from app.resources.sx5 import SX5Framework, load_sx5
from app.storage.characters import CharacterRepository


@dataclass(frozen=True)
class LoadedCampaignContext:
    prompt: str
    sx5: SX5Framework
    user_character: Character
    primary_npc: Character


class CampaignContextLoader:
    def __init__(self, characters: CharacterRepository) -> None:
        self.characters = characters

    def load(
        self, campaign: Campaign, scene: Scene | None = None, beat: Beat | None = None
    ) -> LoadedCampaignContext:
        user = self.characters.get(campaign.user_character_id)
        npc = self.characters.get(campaign.primary_npc_id)
        if user is None or user.role != CharacterRole.USER:
            raise ValueError("campaign user character is missing")
        if npc is None or npc.role != CharacterRole.NPC:
            raise ValueError("campaign primary NPC is missing")
        settings = get_settings()
        sx5 = load_sx5(settings.sx5_source_url, settings.sx5_sha256)
        scene_context = "\n".join(
            part
            for part in (
                f"Scene: {scene.title}\nObjective: {scene.objective}" if scene else "",
                f"Beat: {beat.title}\nObjective: {beat.objective}" if beat else "",
            )
            if part
        )
        assembly = ContextAssembler().assemble(
            campaign,
            user,
            npc,
            campaign.primary_npc_state,
            engine_instructions="You are the campaign director. Preserve player agency.",
            sx5_instructions=sx5.instructions,
            rules_instructions="Use authoritative rules results; do not invent mechanical state changes.",
            safety_instructions=campaign.prompt_settings.content_boundaries,
            scene_context=scene_context,
        )
        return LoadedCampaignContext(assembly.text, sx5, user, npc)
