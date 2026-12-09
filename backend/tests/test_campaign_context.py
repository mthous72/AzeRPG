from uuid import uuid4

from app.domain.schemas import Campaign, Character, CharacterRole, NPCMemory, NPCState, Visibility
from app.engine.campaign_context import CampaignContextLoader
from app.storage.characters import CharacterRepository
from app.storage.database import Database


def test_first_turn_context_contains_sx5_characters_and_filters_private_memory() -> None:
    database = Database("sqlite://")
    database.create_schema()
    user_id, npc_id = uuid4(), uuid4()
    campaign = Campaign(
        title="Ash Coast",
        premise="A storm is coming.",
        user_character_id=user_id,
        primary_npc_id=npc_id,
        primary_npc_state=NPCState(
            character_id=npc_id,
            memories=[
                NPCMemory(content="Private secret", visibility=Visibility.DIRECTOR),
                NPCMemory(content="Public greeting", visibility=Visibility.PLAYER),
            ],
        ),
    )
    with database.session_factory() as session:
        repository = CharacterRepository(session)
        repository.save(Character(id=user_id, name="Ari", role=CharacterRole.USER))
        repository.save(Character(id=npc_id, name="Mara", role=CharacterRole.NPC))
        context = CampaignContextLoader(repository).load(campaign)

    assert "SX-5 roleplay framework v1." in context.assembly.text
    assert "User character: Ari" in context.assembly.text
    assert "Primary NPC: Mara" in context.assembly.text
    assert "Public greeting" in context.assembly.text
    assert "Private secret" not in context.assembly.text


def test_missing_campaign_character_is_rejected() -> None:
    database = Database("sqlite://")
    database.create_schema()
    campaign = Campaign(title="Ash Coast", user_character_id=uuid4(), primary_npc_id=uuid4())
    with database.session_factory() as session:
        try:
            CampaignContextLoader(CharacterRepository(session)).load(campaign)
        except ValueError as error:
            assert "user character" in str(error)
        else:
            raise AssertionError("missing character should be rejected")
