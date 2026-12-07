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
                f'In scene "{scene.title}", keep the scene moving: respond to '
                f'the active beat "{beat.title}" by pursuing its objective: '
                f"{beat.objective}"
            )
        else:
            message = (
                f'In scene "{scene.title}", when ready, advance through the '
                f'planned beat "{beat.title}" and its objective: {beat.objective}'
            )
        return PacingSuggestion(
            message=message,
            scene_id=scene.id,
            beat_id=beat.id,
        )
