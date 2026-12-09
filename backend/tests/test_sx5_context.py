from pathlib import Path
from uuid import uuid4

from app.domain.schemas import Campaign, Character, CharacterRole, Memory, NPCState, Visibility
from app.engine.context import ContextAssembler, ProtectedInstructions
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

    first = ContextAssembler(
        ProtectedInstructions(
            engine="engine",
            sx5=load_sx5().instructions,
            rules="rules",
            safety="safety",
        )
    ).assemble(
        campaign,
        user,
        npc,
    )
    second = ContextAssembler(
        ProtectedInstructions(
            engine="engine",
            sx5=load_sx5().instructions,
            rules="rules",
            safety="safety",
        )
    ).assemble(
        campaign,
        user,
        npc,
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
            Memory(content="The NPC remembers the secret.", visibility=Visibility.DIRECTOR),
            Memory(content="The NPC remembers the greeting.", visibility=Visibility.PLAYER),
        ],
    )
    campaign.primary_npc_state = state
    assembly = ContextAssembler(
        ProtectedInstructions(
            engine="engine",
            sx5=load_sx5().instructions,
            rules="rules",
            safety="safety",
        )
    ).assemble(
        campaign,
        Character(name="Ari", role=CharacterRole.USER),
        Character(name="Mara", role=CharacterRole.NPC),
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
