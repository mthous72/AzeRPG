from app.domain.schemas import Beat, BeatStatus, PacingSuggestion, Scene


class PacingSuggestionEngine:
    """Suggests a next step without changing campaign, scene, or beat state."""

    def suggest(
        self,
        scene: Scene | None,
        beat: Beat | None,
    ) -> PacingSuggestion | None:
        if scene is None or beat is None:
            return None
        if beat.status not in {BeatStatus.PLANNED, BeatStatus.ACTIVE}:
            return None
        if beat.status == BeatStatus.ACTIVE:
            message = (
                f"Keep the scene moving: respond to the active beat "
                f'"{beat.title}" by pursuing its objective: {beat.objective}'
            )
        else:
            message = (
                f"When ready, advance the scene through the planned beat "
                f'"{beat.title}" and its objective: {beat.objective}'
            )
        return PacingSuggestion(
            message=message,
            scene_id=scene.id,
            beat_id=beat.id,
        )
