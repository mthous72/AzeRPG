from dataclasses import dataclass

from app.domain.schemas import (
    Campaign,
    Character,
    NPCState,
    PromptLayer,
    PromptLayerName,
)


@dataclass(frozen=True)
class ContextAssembly:
    layers: tuple[PromptLayer, ...]

    @property
    def text(self) -> str:
        return "\n\n".join(
            f"[{layer.name.value}]\n{layer.content}"
            for layer in self.layers
            if layer.content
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
        sx5_instructions: str,
        rules_instructions: str,
        safety_instructions: str,
        scene_context: str = "",
    ) -> ContextAssembly:
        settings = campaign.prompt_settings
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
                ),
            ),
            PromptLayer(name=PromptLayerName.SCENE, content=scene_context),
            PromptLayer(
                name=PromptLayerName.CHARACTER,
                content=(
                    ""
                    if npc_state is None
                    else "NPC public goals: "
                    + ", ".join(npc_state.goals)
                    + "\nNPC public knowledge: "
                    + ", ".join(npc_state.knowledge)
                    + "\nNPC emotions: "
                    + str(npc_state.emotions)
                    + "\nNPC memories: "
                    + "\n".join(
                        memory.content
                        for memory in npc_state.memories
                        if memory.visibility.value == "player"
                    )
                ),
                visible_to_player=True,
            ),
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
