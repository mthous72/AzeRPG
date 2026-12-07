from uuid import uuid4

from app.domain.schemas import Campaign, Character, CharacterRole, NPCMemory, NPCState, Visibility
from app.engine.context import ContextAssembler
from app.resources.sx5 import load_sx5


def test_sx5_is_loaded_automatically_and_deterministically() -> None:
    campaign = Campaign(
        title="Ash Coast",
        premise="A storm is coming.",
        user_character_id=uuid4(),
        primary_npc_id=uuid4(),
    )
    user = Character(name="Ari", role=CharacterRole.USER, description="A traveler")
    npc = Character(name="Mara", role=CharacterRole.NPC, description="A guarded guide")

    first = ContextAssembler().assemble(
        campaign,
        user,
        npc,
        engine_instructions="engine",
        rules_instructions="rules",
        safety_instructions="safety",
    )
    second = ContextAssembler().assemble(
        campaign,
        user,
        npc,
        engine_instructions="engine",
        rules_instructions="rules",
        safety_instructions="safety",
    )

    assert first.text == second.text
    assert load_sx5().version == 1
    sx5 = next(layer for layer in first.layers if layer.name.value == "sx5")
    assert sx5.content == load_sx5().instructions
    assert sx5.protected is True


def test_context_excludes_director_private_npc_memories() -> None:
    campaign = Campaign(
        title="Ash Coast",
        user_character_id=uuid4(),
        primary_npc_id=uuid4(),
    )
    state = NPCState(
        character_id=campaign.primary_npc_id,
        memories=[
            NPCMemory(content="The NPC remembers the secret.", visibility=Visibility.DIRECTOR),
            NPCMemory(content="The NPC remembers the greeting.", visibility=Visibility.PLAYER),
        ],
    )
    assembly = ContextAssembler().assemble(
        campaign,
        Character(name="Ari", role=CharacterRole.USER),
        Character(name="Mara", role=CharacterRole.NPC),
        npc_state=state,
        engine_instructions="engine",
        rules_instructions="rules",
        safety_instructions="safety",
    )

    assert "The NPC remembers the greeting." in assembly.text
    assert "The NPC remembers the secret." not in assembly.text
