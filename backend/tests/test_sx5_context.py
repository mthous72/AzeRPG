from pathlib import Path
from uuid import uuid4

from app.domain.schemas import Campaign, Character, CharacterRole, NPCMemory, NPCState, Visibility
from app.engine.context import ContextAssembler
from app.resources.sx5 import load_sx5


def test_sx5_layer_is_protected_and_deterministic() -> None:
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
        sx5_instructions=load_sx5().instructions,
        rules_instructions="rules",
        safety_instructions="safety",
    )
    second = ContextAssembler().assemble(
        campaign,
        user,
        npc,
        engine_instructions="engine",
        sx5_instructions=load_sx5().instructions,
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
        sx5_instructions=load_sx5().instructions,
        rules_instructions="rules",
        safety_instructions="safety",
    )

    assert "The NPC remembers the greeting." in assembly.text
    assert "The NPC remembers the secret." not in assembly.text


def test_sx5_source_is_loaded_and_hash_verified(tmp_path: Path) -> None:
    source = tmp_path / "sx5.txt"
    source.write_text("SX-5 fixture from source", encoding="utf-8")
    loaded = load_sx5(source.as_uri())

    assert loaded.source_url == source.as_uri()
    assert loaded.content_sha256
    assert loaded.instructions == "SX-5 fixture from source"


def test_sx5_rejects_hash_mismatch(tmp_path: Path) -> None:
    source = tmp_path / "sx5.txt"
    source.write_text("SX-5 fixture from source", encoding="utf-8")

    try:
        load_sx5(source.as_uri(), "0" * 64)
    except ValueError as error:
        assert str(error) == "SX-5 content hash does not match configured hash"
    else:
        raise AssertionError("expected SX-5 hash validation to fail")
