from fastapi.testclient import TestClient

from app.domain.schemas import Character, CharacterRole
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


def test_retry_replays_completed_turn_without_applying_twice() -> None:
    from uuid import uuid4

    app = create_app("sqlite://")
    app.state.llm_provider = StructuredProvider()
    client = TestClient(app)
    user = Character(name="Mara", role=CharacterRole.USER)
    npc = Character(name="Edrin", role=CharacterRole.NPC)
    with app.state.database.session_factory() as session:
        CharacterRepository(session).save(user)
        CharacterRepository(session).save(npc)
    campaign_id = client.post('/api/v1/campaigns', json={
        'title': 'Ash Coast', 'user_character_id': str(user.id), 'primary_npc_id': str(npc.id),
    }).json()['id']
    turn_id = str(uuid4())
    payload = {'player_input': 'parley.', 'turn_id': turn_id}
    first = client.post(f'/api/v1/campaigns/{campaign_id}/turns/stream', json=payload)
    second = client.post(f'/api/v1/campaigns/{campaign_id}/turns/stream', json=payload)
    assert first.status_code == second.status_code == 200
    assert 'event: complete' in first.text and 'event: complete' in second.text
    assert 'The envoy bows.' in second.text
    turns = client.get(f'/api/v1/campaigns/{campaign_id}/turns').json()
    assert len(turns) == 1
    assert turns[0]['id'] == turn_id
    assert set(turns[0]) == {'id', 'player_input', 'narration'}
    conflict = client.post(f'/api/v1/campaigns/{campaign_id}/turns/stream', json={
        'player_input': 'another action', 'turn_id': turn_id,
    })
    assert conflict.status_code == 409
    changed_context = client.post(f'/api/v1/campaigns/{campaign_id}/turns/stream', json={
        **payload, 'rule_checks': [{'check_kind': 'ability', 'ability': 'strength', 'ability_score': 10, 'dc': 10}],
    })
    assert changed_context.status_code == 409
    assert len(client.get(f'/api/v1/campaigns/{campaign_id}/turns').json()) == 1


def test_interrupted_stream_never_commits_partial_turn() -> None:
    class InterruptedProvider:
        async def stream(self, prompt: str):
            del prompt
            yield 'Incomplete narration'
            raise RuntimeError('connection lost')

    app = create_app('sqlite://')
    app.state.llm_provider = InterruptedProvider()
    client = TestClient(app)
    user = Character(name='Mara', role=CharacterRole.USER)
    npc = Character(name='Edrin', role=CharacterRole.NPC)
    with app.state.database.session_factory() as session:
        CharacterRepository(session).save(user)
        CharacterRepository(session).save(npc)
    campaign_id = client.post('/api/v1/campaigns', json={
        'title': 'Ash Coast', 'user_character_id': str(user.id), 'primary_npc_id': str(npc.id),
    }).json()['id']
    response = client.post(f'/api/v1/campaigns/{campaign_id}/turns/stream', json={'player_input': 'look'})
    assert 'Incomplete narration' in response.text
    assert 'event: error' in response.text
    assert 'event: complete' not in response.text
    assert client.get(f'/api/v1/campaigns/{campaign_id}/turns').json() == []


def test_retry_replays_even_when_provider_is_unavailable() -> None:
    from uuid import uuid4

    app = create_app('sqlite://')
    app.state.llm_provider = StructuredProvider()
    client = TestClient(app)
    user = Character(name='Mara', role=CharacterRole.USER)
    npc = Character(name='Edrin', role=CharacterRole.NPC)
    with app.state.database.session_factory() as session:
        CharacterRepository(session).save(user)
        CharacterRepository(session).save(npc)
    campaign_id = client.post('/api/v1/campaigns', json={
        'title': 'Ash Coast', 'user_character_id': str(user.id), 'primary_npc_id': str(npc.id),
    }).json()['id']
    payload = {'player_input': 'parley.', 'turn_id': str(uuid4())}
    assert 'event: complete' in client.post(
        f'/api/v1/campaigns/{campaign_id}/turns/stream', json=payload,
    ).text
    app.state.llm_provider = None
    replay = client.post(f'/api/v1/campaigns/{campaign_id}/turns/stream', json=payload)
    assert replay.status_code == 200
    assert 'event: complete' in replay.text
    assert 'The envoy bows.' in replay.text


def test_concurrent_retries_apply_one_turn(tmp_path) -> None:
    import asyncio
    import threading
    from concurrent.futures import ThreadPoolExecutor
    from uuid import uuid4

    barrier = threading.Barrier(2)

    class ConcurrentProvider:
        async def stream(self, prompt: str):
            del prompt
            await asyncio.to_thread(barrier.wait, 5)
            yield '{"narration":"Hello.","proposals":[{"type":"npc_state","updates":{"emotions":{"trust":0.5}},"source":"scene","reason":"parley"}]}'

    app = create_app(f'sqlite:///{tmp_path / "concurrent.db"}')
    app.state.llm_provider = ConcurrentProvider()
    client = TestClient(app, raise_server_exceptions=False)
    user = Character(name='Mara', role=CharacterRole.USER)
    npc = Character(name='Edrin', role=CharacterRole.NPC)
    with app.state.database.session_factory() as session:
        CharacterRepository(session).save(user)
        CharacterRepository(session).save(npc)
    campaign_id = client.post('/api/v1/campaigns', json={
        'title': 'Ash Coast', 'user_character_id': str(user.id), 'primary_npc_id': str(npc.id),
    }).json()['id']
    payload = {'player_input': 'parley.', 'turn_id': str(uuid4())}
    with ThreadPoolExecutor(max_workers=2) as executor:
        results = list(executor.map(
            lambda _: client.post(f'/api/v1/campaigns/{campaign_id}/turns/stream', json=payload),
            range(2),
        ))
    assert any('event: complete' in response.text for response in results)
    turns = client.get(f'/api/v1/campaigns/{campaign_id}/turns').json()
    assert len(turns) == 1
    assert set(turns[0]) == {'id', 'player_input', 'narration'}
    campaign = client.get(f'/api/v1/campaigns/{campaign_id}').json()
    assert len(campaign['primary_npc_state']['update_history']) == 1


def test_failed_stream_can_retry_same_id() -> None:
    from uuid import uuid4

    from app.providers.mock import MockLLMProvider

    app = create_app('sqlite://')
    app.state.llm_provider = MockLLMProvider('incomplete reply', chunk_size=4, fail_after_chunks=1)
    client = TestClient(app)
    user = Character(name='Mara', role=CharacterRole.USER)
    npc = Character(name='Edrin', role=CharacterRole.NPC)
    with app.state.database.session_factory() as session:
        CharacterRepository(session).save(user)
        CharacterRepository(session).save(npc)
    campaign_id = client.post('/api/v1/campaigns', json={
        'title': 'Ash Coast', 'user_character_id': str(user.id), 'primary_npc_id': str(npc.id),
    }).json()['id']
    payload = {'player_input': 'look', 'turn_id': str(uuid4())}
    first = client.post(f'/api/v1/campaigns/{campaign_id}/turns/stream', json=payload)
    assert 'event: error' in first.text
    assert client.get(f'/api/v1/campaigns/{campaign_id}/turns').json() == []
    app.state.llm_provider = MockLLMProvider('The shrine glows.')
    retry = client.post(f'/api/v1/campaigns/{campaign_id}/turns/stream', json=payload)
    assert 'event: complete' in retry.text
    turns = client.get(f'/api/v1/campaigns/{campaign_id}/turns').json()
    assert len(turns) == 1
    assert turns[0]['id'] == payload['turn_id']


def test_concurrent_distinct_turns_preserve_both_updates(tmp_path) -> None:
    import asyncio
    import threading
    from concurrent.futures import ThreadPoolExecutor
    from uuid import uuid4

    barrier = threading.Barrier(2)

    class ConcurrentProvider:
        async def stream(self, prompt: str):
            del prompt
            await asyncio.to_thread(barrier.wait, 5)
            yield '{"narration":"Hello.","proposals":[{"type":"npc_state","updates":{"emotions":{"trust":0.5}},"source":"scene","reason":"parley"}]}'

    app = create_app(f'sqlite:///{tmp_path / "distinct.db"}')
    app.state.llm_provider = ConcurrentProvider()
    client = TestClient(app, raise_server_exceptions=False)
    user = Character(name='Mara', role=CharacterRole.USER)
    npc = Character(name='Edrin', role=CharacterRole.NPC)
    with app.state.database.session_factory() as session:
        CharacterRepository(session).save(user)
        CharacterRepository(session).save(npc)
    campaign_id = client.post('/api/v1/campaigns', json={
        'title': 'Ash Coast', 'user_character_id': str(user.id), 'primary_npc_id': str(npc.id),
    }).json()['id']
    payloads = [{'player_input': f'action {i}', 'turn_id': str(uuid4())} for i in range(2)]
    with ThreadPoolExecutor(max_workers=2) as executor:
        results = list(executor.map(
            lambda payload: client.post(f'/api/v1/campaigns/{campaign_id}/turns/stream', json=payload),
            payloads,
        ))
    assert all('event: complete' in response.text for response in results)
    turns = client.get(f'/api/v1/campaigns/{campaign_id}/turns').json()
    assert len(turns) == 2
    campaign = client.get(f'/api/v1/campaigns/{campaign_id}').json()
    assert len(campaign['primary_npc_state']['update_history']) == 2
