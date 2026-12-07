from uuid import uuid4

import pytest
from pydantic import ValidationError

from app.domain.schemas import (
    Act,
    Beat,
    Campaign,
    OutlineChange,
    OutlineDraft,
    OutlineMode,
    OutlineReviewStatus,
    Scene,
)


def _draft(*, version: int = 1, previous_version: int | None = None) -> OutlineDraft:
    beat = Beat(title="Decision", objective="Choose a path")
    scene = Scene(title="Arrival", beat_ids=[beat.id], active_beat_id=beat.id)
    act = Act(title="Opening", scene_ids=[scene.id])
    return OutlineDraft(
        campaign_id=uuid4(),
        version=version,
        previous_version=previous_version,
        mode=OutlineMode.GUIDED,
        brief="Reach the harbor.",
        acts=[act],
        scenes=[scene],
        beats=[beat],
    )


def test_outline_validates_references_and_version_lineage() -> None:
    draft = _draft()
    assert draft.schema_version == 1
    assert _draft(version=2, previous_version=1).previous_version == 1

    draft = _draft()
    assert draft.review_status is OutlineReviewStatus.DRAFT
    assert OutlineChange(source="test", reason="Initial draft.", version=1)

    with pytest.raises(ValidationError, match="immediately previous"):
        _draft(version=3, previous_version=1)


def test_outline_rejects_missing_hierarchy_references() -> None:
    beat = Beat(title="Decision", objective="Choose a path")
    scene = Scene(title="Arrival", beat_ids=[uuid4()])
    act = Act(title="Opening", scene_ids=[scene.id])
    with pytest.raises(ValidationError, match="missing beat"):
        OutlineDraft(
            campaign_id=uuid4(),
            mode=OutlineMode.GUIDED,
            brief="Reach the harbor.",
            acts=[act],
            scenes=[scene],
            beats=[beat],
        )


def test_campaign_rejects_active_act_outside_campaign() -> None:
    with pytest.raises(ValidationError, match="active_act_id"):
        Campaign(
            title="Ash Coast",
            user_character_id=uuid4(),
            primary_npc_id=uuid4(),
            active_act_id=uuid4(),
        )
