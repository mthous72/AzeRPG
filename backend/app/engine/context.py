from collections.abc import Iterable
from dataclasses import dataclass

from app.domain.schemas import (
    Campaign,
    Character,
    NPCState,
    PromptLayer,
    PromptLayerName,
)
from app.resources.sx5 import load_sx5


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


class ContextAssembler:
    def assemble(
        self,
        campaign: Campaign,
        user_character: Character,
        primary_npc: Character,
        npc_state: NPCState | None = None,
        *,
        engine_instructions: str,
        sx5_instructions: str | None = None,
        rules_instructions: str,
        safety_instructions: str,
        scene_context: str = "",
    ) -> ContextAssembly:
        settings = campaign.prompt_settings
        sx5_instructions = sx5_instructions or load_sx5().instructions
        layers = (
            PromptLayer(
                name=PromptLayerName.ENGINE,
                content=engine_instructions,
                protected=True,
            ),
            PromptLayer(
                name=PromptLayerName.SX5,
                content=sx5_instructions,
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
                content=(
                    f"User character: {user_character.name}\n"
                    f"{user_character.description}\n"
                    f"Primary NPC: {primary_npc.name}\n"
                    f"{primary_npc.description}"
                    if npc_state is None
                    else (
                        f"User character: {user_character.name}\n"
                        f"{user_character.description}\n"
                        f"Primary NPC: {primary_npc.name}\n"
                        f"{primary_npc.description}\n"
                        f"NPC public goals: {', '.join(npc_state.goals)}\n"
                        f"NPC public knowledge: {', '.join(npc_state.knowledge)}\n"
                        f"NPC emotions: {npc_state.emotions}\n"
                        f"NPC memories: {chr(10).join(memory.content for memory in npc_state.memories if memory.visibility.value == 'player')}\n"
                        f"Public relationships: {chr(10).join(f'{item.label}: {item.value}' for item in npc_state.relationship_records if item.visibility.value == 'player')}\n"
                        f"Public world facts: {chr(10).join(fact.statement for fact in npc_state.world_facts if fact.visibility.value == 'player')}"
                    )
                ),
            ),
            PromptLayer(name=PromptLayerName.SCENE, content=scene_context),
            PromptLayer(
                name=PromptLayerName.RULES,
                content=rules_instructions,
                protected=True,
            ),
            PromptLayer(
                name=PromptLayerName.SAFETY,
                content=safety_instructions,
                protected=True,
            ),
        )
        return ContextAssembly(layers=layers)
