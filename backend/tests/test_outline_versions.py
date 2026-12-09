from typing import Any
from uuid import UUID

import pytest
from factories import create_campaign
from fastapi.testclient import TestClient

from app import main
from app.api import outlines as outlines_api
from app.domain.schemas import OutlineChange, OutlineDraft
from app.storage.repositories import OutlineRepository, OutlineVersionConflict

OUTLINE_REQUEST = {
    "mode": "guided",
    "brief": "Find the hidden road.",
    "source": "campaign_setup",
    "reason": "Opening outline.",
}


def _change(source: str) -> OutlineChange:
    return OutlineChange(source=source, reason="A second request.", version=1)


def test_creating_a_taken_version_raises_and_keeps_the_first() -> None:
    app = main.create_app("sqlite://")
    client = TestClient(app)
    campaign_id = create_campaign(app, client)
    first = client.post(f"/api/v1/campaigns/{campaign_id}/outline", json=OUTLINE_REQUEST).json()

    with app.state.database.session_factory() as session:
        repository = OutlineRepository(session)
        duplicate = OutlineDraft.model_validate(first).model_copy(
            update={"change_history": [_change("other")]}
        )
        with pytest.raises(OutlineVersionConflict):
            repository.create(duplicate)
        stored = repository.get(UUID(campaign_id), 1)

    assert stored is not None
    assert stored.change_history[0].source == "campaign_setup"


def test_concurrent_generation_does_not_overwrite_a_draft(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    app = main.create_app("sqlite://")
    client = TestClient(app)
    campaign_id = create_campaign(app, client)
    original_generate = outlines_api.OutlineGenerator.generate

    async def racing_generate(self: Any, campaign: Any, request: Any) -> OutlineDraft:
        draft = await original_generate(self, campaign, request)
        # Another request for the same campaign finishes while this one is
        # still generating, and saves version 1 first.
        with app.state.database.session_factory() as session:
            OutlineRepository(session).create(
                draft.model_copy(update={"change_history": [_change("other_request")]})
            )
        return draft

    monkeypatch.setattr(outlines_api.OutlineGenerator, "generate", racing_generate)
    response = client.post(f"/api/v1/campaigns/{campaign_id}/outline", json=OUTLINE_REQUEST)

    assert response.status_code == 409
    assert "outline version 1 already exists" in response.json()["detail"]
    outlines = client.get(f"/api/v1/campaigns/{campaign_id}/outlines").json()
    assert [outline["version"] for outline in outlines] == [1]
    assert outlines[0]["change_history"][0]["source"] == "other_request"

    monkeypatch.setattr(outlines_api.OutlineGenerator, "generate", original_generate)
    retried = client.post(f"/api/v1/campaigns/{campaign_id}/outline", json=OUTLINE_REQUEST)
    assert retried.status_code == 200
    assert retried.json()["version"] == 2
    assert retried.json()["previous_version"] == 1


def test_updating_a_missing_version_is_refused() -> None:
    app = main.create_app("sqlite://")
    client = TestClient(app)
    campaign_id = create_campaign(app, client)
    draft = OutlineDraft.model_validate(
        client.post(f"/api/v1/campaigns/{campaign_id}/outline", json=OUTLINE_REQUEST).json()
    )

    with app.state.database.session_factory() as session:
        missing = draft.model_copy(update={"version": 5})
        assert OutlineRepository(session).update(missing) is None
        assert OutlineRepository(session).get(draft.campaign_id, 5) is None
