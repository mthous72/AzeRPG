import pytest

from app.domain.schemas import Beat, BeatStatus
from app.engine.beat_transitions import BeatTransitionEngine


def test_valid_transitions_record_source_reason_and_history() -> None:
    engine = BeatTransitionEngine()
    beat = Beat(title="Confrontation", objective="Face the rival.")
    active = engine.transition(
        beat,
        BeatStatus.ACTIVE,
        source="player_action",
        reason="The player approaches openly.",
        outline_version=3,
    )
    completed = engine.transition(
        active,
        BeatStatus.COMPLETED,
        source="system",
        reason="The confrontation resolves.",
    )

    assert completed.status == BeatStatus.COMPLETED
    assert len(completed.transition_history) == 2
    assert completed.transition_history[0].source == "player_action"
    assert completed.transition_history[0].outline_version == 3
    assert completed.transition_history[1].reason == "The confrontation resolves."


@pytest.mark.parametrize(
    ("start", "target"),
    [
        (BeatStatus.PLANNED, BeatStatus.COMPLETED),
        (BeatStatus.ACTIVE, BeatStatus.PLANNED),
        (BeatStatus.COMPLETED, BeatStatus.ACTIVE),
        (BeatStatus.SKIPPED, BeatStatus.ACTIVE),
        (BeatStatus.INVALIDATED, BeatStatus.REPLACED),
        (BeatStatus.REPLACED, BeatStatus.COMPLETED),
    ],
)
def test_invalid_transitions_are_rejected(
    start: BeatStatus, target: BeatStatus
) -> None:
    engine = BeatTransitionEngine()
    beat = Beat(
        title="Beat",
        objective="Objective",
        status=start,
    )
    with pytest.raises(ValueError, match="invalid beat transition"):
        engine.transition(
            beat,
            target,
            source="system",
            reason="Not allowed.",
        )


@pytest.mark.parametrize("field", ["source", "reason"])
def test_transition_metadata_is_required(field: str) -> None:
    engine = BeatTransitionEngine()
    kwargs = {"source": "system", "reason": "A reason."}
    kwargs[field] = "   "
    with pytest.raises(ValueError, match="transition"):
        engine.transition(
            Beat(title="Beat", objective="Objective"),
            BeatStatus.ACTIVE,
            **kwargs,
        )


def test_unexpected_action_creates_linked_consequence_beat() -> None:
    parent = Beat(title="Crossroads", objective="Choose a path.")
    consequence = BeatTransitionEngine().create_consequence_beat(
        parent,
        title="Alarm raised",
        objective="Respond to the alarm.",
        source="player_action",
        reason="The player takes an unexpected route.",
        outline_version=4,
    )

    assert consequence.status == BeatStatus.PLANNED
    assert consequence.parent_beat_id == parent.id
    assert consequence.transition_history[0].related_beat_id == parent.id
    assert consequence.transition_history[0].reason == (
        "The player takes an unexpected route."
    )
    assert consequence.transition_history[0].outline_version == 4


def test_transition_does_not_mutate_original_beat() -> None:
    beat = Beat(title="Beat", objective="Objective")
    updated = BeatTransitionEngine().transition(
        beat,
        BeatStatus.SKIPPED,
        source="director",
        reason="The scene was bypassed.",
    )

    assert beat.status == BeatStatus.PLANNED
    assert not beat.transition_history
    assert updated.revision_reason == "The scene was bypassed."
