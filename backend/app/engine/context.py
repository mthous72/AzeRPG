from collections.abc import Iterable
from dataclasses import dataclass

from app.domain.schemas import (
    Campaign,
    Character,
    NPCState,
    PromptLayer,
    PromptLayerName,
    Visibility,
)


@dataclass(frozen=True)
class ContextAssembly:
    layers: tuple[PromptLayer, ...]

    @property
    def text(self) -> str:
        return self._join(self.layers)

    @property
    def protected_text(self) -> str:
        """Engine, SX-5, rules and safety layers: sent as the system message."""
        return self._join(layer for layer in self.layers if layer.protected)

    @property
    def context_text(self) -> str:
        """Campaign, character and scene layers: user-authored, sent as user content."""
        return self._join(layer for layer in self.layers if not layer.protected)

    @staticmethod
    def _join(layers: Iterable[PromptLayer]) -> str:
        return "\n\n".join(
            f"[{layer.name.value}]\n{layer.content}" for layer in layers if layer.content
        )


@dataclass(frozen=True)
class ProtectedInstructions:
    """The protected layers' text: sent as the system message, never edited by players."""

    engine: str
    sx5: str
    rules: str
    safety: str


class ContextAssembler:
    def __init__(self, instructions: ProtectedInstructions) -> None:
        self.instructions = instructions

    def assemble(
        self,
        campaign: Campaign,
        user_character: Character,
        primary_npc: Character,
        *,
        scene_context: str = "",
    ) -> ContextAssembly:
        """The prompt layers for a turn; the NPC state comes from the campaign."""
        settings = campaign.prompt_settings
        instructions = self.instructions
        layers = (
            PromptLayer(
                name=PromptLayerName.ENGINE,
                content=instructions.engine,
                protected=True,
            ),
            PromptLayer(
                name=PromptLayerName.SX5,
                content=instructions.sx5,
                protected=True,
            ),
            PromptLayer(
                name=PromptLayerName.CAMPAIGN,
                content="\n".join(
                    part
                    for part in (
                        campaign.title,
                        campaign.premise,
                        settings.story_tone,
                        settings.world_rules,
                        settings.custom_instructions,
                    )
                    if part
                ),
            ),
            PromptLayer(
                name=PromptLayerName.CHARACTER,
                content=self._character_layer(
                    user_character, primary_npc, campaign.primary_npc_state
                ),
            ),
            PromptLayer(name=PromptLayerName.SCENE, content=scene_context),
            PromptLayer(
                name=PromptLayerName.RULES,
                content=instructions.rules,
                protected=True,
            ),
            PromptLayer(
                name=PromptLayerName.SAFETY,
                content=instructions.safety,
                protected=True,
            ),
        )
        return ContextAssembly(layers=layers)

    @staticmethod
    def _character_layer(
        user_character: Character, primary_npc: Character, npc_state: NPCState | None
    ) -> str:
        """The two characters, plus only what the player may know of the NPC's state."""
        text = (
            f"User character: {user_character.name}\n"
            f"{user_character.description}\n"
            f"Primary NPC: {primary_npc.name}\n"
            f"{primary_npc.description}"
        )
        if npc_state is None:
            return text
        memories = "\n".join(
            memory.content
            for memory in npc_state.memories
            if memory.visibility == Visibility.PLAYER
        )
        relationships = "\n".join(
            f"{item.label}: {item.value}"
            for item in npc_state.relationship_records
            if item.visibility == Visibility.PLAYER
        )
        facts = "\n".join(
            fact.statement
            for fact in npc_state.world_facts
            if fact.visibility == Visibility.PLAYER
        )
        return (
            f"{text}\n"
            f"NPC public goals: {', '.join(npc_state.goals)}\n"
            f"NPC public knowledge: {', '.join(npc_state.knowledge)}\n"
            f"NPC emotions: {npc_state.emotions}\n"
            f"NPC memories: {memories}\n"
            f"Public relationships: {relationships}\n"
            f"Public world facts: {facts}"
        )
