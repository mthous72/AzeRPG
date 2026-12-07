from fastapi.testclient import TestClient

from app.domain.schemas import Character, CharacterRole, CheckKind
from app.main import create_app
from app.storage.characters import CharacterRepository
from app.storage.turns import TurnRepository


class Provider:
    async def stream(self, prompt: str):
        assert "Player action: inspect the shrine." in prompt
        yield "The shrine glows."
        yield " A door opens."


class StructuredProvider:
    async def stream(self, prompt: str):
        del prompt
        yield (
            '{"narration":"The envoy bows.","proposals":[{"type":"npc_state",'
            '"updates":{"emotions":{"trust":0.5}},"source":"scene",'
            '"reason":"The envoy accepts the parley."}]}'
        )


class ContinuityProvider:
    def __init__(self) -> None:
        self.calls = 0

    async def stream(self, prompt: str):
        del prompt
        self.calls += 1
        if self.calls == 1:
            yield (
                '{"narration":"The envoy remembers your mercy.",'
                '"proposals":[{"type":"npc_state","updates":'
                '{"memory":{"content":"The player showed mercy.",'
                '"visibility":"player"},"relationships":{"player":0.7}},'
                '"source":"scene","reason":"A durable relationship event occurred."}]}'
            )
        else:
            yield '{"narration":"The envoy acts on the remembered mercy."}'


def test_streamed_turn_persists_after_success() -> None:
    app = create_app("sqlite://")
    app.state.llm_provider = Provider()
    client = TestClient(app)
    user_character = Character(name="Mara", role=CharacterRole.USER)
    primary_npc = Character(name="Edrin", role=CharacterRole.NPC)
    with app.state.database.session_factory() as session:
        characters = CharacterRepository(session)
        characters.save(user_character)
        characters.save(primary_npc)

    campaign_response = client.post(
        "/api/v1/campaigns",
        json={
            "title": "Ash Coast",
            "user_character_id": str(user_character.id),
            "primary_npc_id": str(primary_npc.id),
        },
    )
    assert campaign_response.status_code == 201
    campaign_id = campaign_response.json()["id"]

    response = client.post(
        f"/api/v1/campaigns/{campaign_id}/turns/stream",
        json={"player_input": "inspect the shrine."},
    )

    assert response.status_code == 200
    assert "The shrine glows." in response.text
    assert "A door opens." in response.text
    with app.state.database.session_factory() as session:
        from uuid import UUID

        turns = TurnRepository(session).list_for_campaign(UUID(campaign_id))
        assert len(turns) == 1
        assert turns[0].narration == "The shrine glows. A door opens."


def test_streamed_turn_requires_configured_provider() -> None:
    app = create_app("sqlite://")
    client = TestClient(app)
    user_character = Character(name="Mara", role=CharacterRole.USER)
    primary_npc = Character(name="Edrin", role=CharacterRole.NPC)
    with app.state.database.session_factory() as session:
        characters = CharacterRepository(session)
        characters.save(user_character)
        characters.save(primary_npc)
    campaign_response = client.post(
        "/api/v1/campaigns",
        json={
            "title": "Ash Coast",
            "user_character_id": str(user_character.id),
            "primary_npc_id": str(primary_npc.id),
        },
    )
    campaign_id = campaign_response.json()["id"]

    response = client.post(
        f"/api/v1/campaigns/{campaign_id}/turns/stream",
        json={"player_input": "wait."},
    )

    assert response.status_code == 503


def test_structured_turn_applies_and_persists_npc_proposal() -> None:
    app = create_app("sqlite://")
    app.state.llm_provider = StructuredProvider()
    client = TestClient(app)
    user_character = Character(name="Mara", role=CharacterRole.USER)
    primary_npc = Character(name="Edrin", role=CharacterRole.NPC)
    with app.state.database.session_factory() as session:
        characters = CharacterRepository(session)
        characters.save(user_character)
        characters.save(primary_npc)
    campaign_response = client.post(
        "/api/v1/campaigns",
        json={
            "title": "Ash Coast",
            "user_character_id": str(user_character.id),
            "primary_npc_id": str(primary_npc.id),
        },
    )
    campaign_id = campaign_response.json()["id"]

    response = client.post(
        f"/api/v1/campaigns/{campaign_id}/turns/stream",
        json={"player_input": "parley."},
    )

    assert response.status_code == 200
    assert "The envoy bows." in response.text
    with app.state.database.session_factory() as session:
        from uuid import UUID

        campaign = client.get(f"/api/v1/campaigns/{campaign_id}").json()
        turns = TurnRepository(session).list_for_campaign(UUID(campaign_id))
        assert campaign["primary_npc_state"]["emotions"] == {"trust": 0.5}
        assert len(turns[0].applied_update_ids) == 1
        assert turns[0].proposed_updates[0]["type"] == "npc_state"


def test_npc_state_survives_multiple_turns_and_fresh_sessions() -> None:
    app = create_app("sqlite://")
    provider = ContinuityProvider()
    app.state.llm_provider = provider
    client = TestClient(app)
    user_character = Character(name="Mara", role=CharacterRole.USER)
    primary_npc = Character(name="Edrin", role=CharacterRole.NPC)
    with app.state.database.session_factory() as session:
        characters = CharacterRepository(session)
        characters.save(user_character)
        characters.save(primary_npc)

    campaign_id = client.post(
        "/api/v1/campaigns",
        json={
            "title": "Ash Coast",
            "user_character_id": str(user_character.id),
            "primary_npc_id": str(primary_npc.id),
        },
    ).json()["id"]

    first = client.post(
        f"/api/v1/campaigns/{campaign_id}/turns/stream",
        json={"player_input": "spare the guard."},
    )
    assert first.status_code == 200

    # A second request loads the campaign from storage rather than relying on
    # the in-memory object from the first request.
    second = client.post(
        f"/api/v1/campaigns/{campaign_id}/turns/stream",
        json={"player_input": "ask what the envoy remembers."},
    )
    assert second.status_code == 200
    assert "remembered mercy" in second.text

    campaign = client.get(f"/api/v1/campaigns/{campaign_id}").json()
    state = campaign["primary_npc_state"]
    assert state["relationships"] == {"player": 0.7}
    assert state["memories"][0]["content"] == "The player showed mercy."
    assert len(state["update_history"]) == 1



def test_turn_persists_rule_results_separately_from_narration() -> None:
    app = create_app("sqlite://")
    app.state.llm_provider = Provider()
    client = TestClient(app)
    user_character = Character(name="Mara", role=CharacterRole.USER)
    primary_npc = Character(name="Edrin", role=CharacterRole.NPC)
    with app.state.database.session_factory() as session:
        characters = CharacterRepository(session)
        characters.save(user_character)
        characters.save(primary_npc)
    campaign_id = client.post(
        "/api/v1/campaigns",
        json={
            "title": "Ash Coast",
            "user_character_id": str(user_character.id),
            "primary_npc_id": str(primary_npc.id),
        },
    ).json()["id"]

    response = client.post(
        f"/api/v1/campaigns/{campaign_id}/turns/stream",
        json={
            "player_input": "sneak past the guard.",
            "rule_checks": [{
                "check_kind": CheckKind.SKILL.value,
                "ability": "dexterity",
                "skill_or_save": "stealth",
                "ability_score": 16,
                "dc": 15,
                "proficiency_bonus": 3,
                "proficient": True,
                "seed": 7,
            }],
        },
    )

    assert response.status_code == 200
    from uuid import UUID

    with app.state.database.session_factory() as session:
        turn = TurnRepository(session).list_for_campaign(UUID(campaign_id))[0]
        assert turn.narration == "The shrine glows. A door opens."
        assert turn.rules_results[0].breakdown.total == 17
