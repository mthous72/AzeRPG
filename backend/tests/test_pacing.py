from app.domain.schemas import Beat, BeatStatus, Scene
from app.engine.pacing import PacingSuggestionEngine


def test_stalled_planned_beat_gets_dismissible_suggestion() -> None:
    scene = Scene(title="The Crossroads")
    beat = Beat(title="Choose a road", objective="Decide where to go.")
    suggestion = PacingSuggestionEngine().suggest(scene, beat)
    assert suggestion is not None
    assert suggestion.dismissible is True
    assert suggestion.scene_id == scene.id
    assert suggestion.beat_id == beat.id
    assert "The Crossroads" in suggestion.message
    assert "Choose a road" in suggestion.message


def test_active_beat_gets_contextual_suggestion() -> None:
    scene = Scene(title="The Crossroads")
    beat = Beat(
        title="Confront the guard",
        objective="Find a way past the gate.",
        status=BeatStatus.ACTIVE,
    )
    suggestion = PacingSuggestionEngine().suggest(scene, beat)
    assert suggestion is not None
    assert "The Crossroads" in suggestion.message
    assert "active beat" in suggestion.message


def test_completed_or_missing_state_gets_no_suggestion() -> None:
    scene = Scene(title="The Crossroads")
    completed = Beat(
        title="Resolved",
        objective="Move on.",
        status=BeatStatus.COMPLETED,
    )
    engine = PacingSuggestionEngine()
    assert engine.suggest(scene, completed) is None
    assert engine.suggest(None, completed) is None
