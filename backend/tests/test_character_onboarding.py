import base64
import json
import struct
import zlib

from fastapi.testclient import TestClient

from app.main import create_app


def png_card(payload: str) -> bytes:
    data = b'chara\0' + payload.encode()
    chunk = b'tEXt' + data
    return b'\x89PNG\r\n\x1a\n' + struct.pack('>I', len(data)) + chunk + struct.pack('>I', zlib.crc32(chunk))


def test_character_onboarding_imports_and_saves_roles() -> None:
    client = TestClient(create_app('sqlite://'))
    for fmt, content in [
        ('json', json.dumps({'name': 'Ari', 'role': 'user', 'description': 'A hero'})),
        ('markdown', '# Name\nAri\n# Role\nuser\n# Description\nA hero'),
        ('png', base64.b64encode(png_card(json.dumps({'name': 'Ari', 'role': 'user'}))).decode()),
    ]:
        response = client.post('/api/v1/characters/preview', json={'format': fmt, 'content': content, 'source_name': 'card'})
        assert response.status_code == 200
        card = response.json()
        assert card['character']['name'] == 'Ari'
        assert card['character']['provenance']['source_format'] == fmt
        assert card['raw_content'] == ''
        saved = client.post('/api/v1/characters', json={'character': card['character'], 'expected_role': 'user'})
        assert saved.status_code == 201
        assert client.post('/api/v1/characters', json={'character': card['character'], 'expected_role': 'npc'}).status_code == 422


def test_invalid_card_has_error_and_invalid_png_is_rejected() -> None:
    client = TestClient(create_app('sqlite://'))
    response = client.post('/api/v1/characters/preview', json={'format': 'json', 'content': '{'})
    assert response.status_code == 200
    assert any(d['severity'] == 'error' for d in response.json()['diagnostics'])
    response = client.post('/api/v1/characters/preview', json={'format': 'png', 'content': '%%%'} )
    assert response.status_code == 422


def test_local_web_client_can_send_character_requests() -> None:
    client = TestClient(create_app('sqlite://'))
    response = client.options('/api/v1/characters/preview', headers={
        'Origin': 'http://localhost:3000',
        'Access-Control-Request-Method': 'POST',
        'Access-Control-Request-Headers': 'content-type',
    })
    assert response.status_code == 200
    assert response.headers['access-control-allow-origin'] == 'http://localhost:3000'


def test_approved_review_repairs_name_and_revalidates() -> None:
    client = TestClient(create_app('sqlite://'))
    preview = client.post('/api/v1/characters/preview', json={
        'format': 'json', 'content': '{"role":"user"}',
    }).json()
    assert any(d['severity'] == 'error' for d in preview['diagnostics'])
    response = client.post('/api/v1/characters/repair', json={
        'card': preview, 'name': 'Ari', 'description': 'A traveler',
    })
    assert response.status_code == 200
    repaired = response.json()
    assert repaired['character']['name'] == 'Ari'
    assert repaired['character']['provenance']['repair_status'] == 'repaired'
    assert all(d['severity'] != 'error' for d in repaired['diagnostics'])
    assert len(repaired['repair_proposals']) == 2
    assert all(p['status'] == 'approved' for p in repaired['repair_proposals'])
    assert client.post('/api/v1/characters', json={
        'character': repaired['character'], 'expected_role': 'user',
    }).status_code == 201


def test_repair_with_no_changes_returns_the_card_unchanged() -> None:
    client = TestClient(create_app('sqlite://'))
    preview = client.post('/api/v1/characters/preview', json={
        'format': 'json', 'content': json.dumps({'name': 'Ari', 'role': 'user', 'description': 'A hero'}),
    }).json()
    response = client.post('/api/v1/characters/repair', json={
        'card': preview, 'name': ' Ari ', 'description': 'A hero',
    })
    assert response.status_code == 200
    assert response.json() == preview


def test_repair_rejects_an_unnamed_character_and_an_overlong_description() -> None:
    client = TestClient(create_app('sqlite://'))
    preview = client.post('/api/v1/characters/preview', json={
        'format': 'json', 'content': '{"role":"user"}',
    }).json()
    unnamed = client.post('/api/v1/characters/repair', json={
        'card': preview, 'name': '   ', 'description': '',
    })
    assert unnamed.status_code == 422
    assert unnamed.json()['detail'] == 'Character name is required'
    too_long = client.post('/api/v1/characters/repair', json={
        'card': preview, 'name': 'Ari', 'description': 'x' * 20_001,
    })
    assert too_long.status_code == 422
