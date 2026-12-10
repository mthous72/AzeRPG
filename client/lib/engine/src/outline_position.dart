/// Where a campaign is in its outline: the active act, scene and beat.
///
/// The outline itself records the position: the active beat is the beat
/// whose status is `active`, and its scene's `active_beat_id` names it. So
/// the position is saved, restored and exported with the outline, and no
/// second record can disagree with it.
///
/// The backend has no counterpart (ADR-009: new engine features are built
/// here), so this has no parity fixtures.
library;

import 'beat_transitions.dart';
import 'models.dart';
import 'schema.dart';

/// The act, scene and beat a campaign is at.
class OutlinePosition {
  const OutlinePosition(this.act, this.scene, this.beat);

  final Act act;
  final Scene scene;
  final Beat beat;
}

/// Each beat of [outline] with its act and scene, in story order: the
/// acts, then each act's scenes, then each scene's beats.
List<OutlinePosition> outlineStoryOrder(OutlineDraft outline) {
  final scenes = {for (final scene in outline.scenes) scene.id: scene};
  final beats = {for (final beat in outline.beats) beat.id: beat};
  return [
    for (final act in outline.acts)
      for (final sceneId in act.sceneIds)
        if (scenes[sceneId] case final scene?)
          for (final beatId in scene.beatIds)
            if (beats[beatId] case final beat?)
              OutlinePosition(act, scene, beat),
  ];
}

/// Where [outline] is: its first active beat in story order, or else its
/// first planned one, which is where play goes next. Null when there is no
/// outline or every beat is finished.
OutlinePosition? outlinePosition(OutlineDraft? outline) {
  if (outline == null) return null;
  final ordered = outlineStoryOrder(outline);
  for (final status in [BeatStatus.active, BeatStatus.planned]) {
    for (final position in ordered) {
      if (position.beat.status == status) return position;
    }
  }
  return null;
}

/// [outline] with play started: when no beat is active, its first planned
/// beat in story order becomes active, with the move recorded on the beat
/// ([source], [reason]), and that beat's scene names it as its active beat.
///
/// An outline that already has an active beat, or has no planned beat
/// left, is returned as it is.
OutlineDraft startOutline(
  OutlineDraft outline, {
  required String source,
  required String reason,
  EngineEnv env = const EngineEnv(),
}) {
  final position = outlinePosition(outline);
  if (position == null || position.beat.status == BeatStatus.active) {
    return outline;
  }
  final started = BeatTransitionEngine(env: env).transition(
    position.beat,
    BeatStatus.active,
    source: source,
    reason: reason,
    outlineVersion: outline.version,
  );
  return outline.copyWith({
    'beats': [
      for (final beat in outline.beats)
        beat.id == started.id ? started.json : beat.json,
    ],
    'scenes': [
      for (final scene in outline.scenes)
        scene.id == position.scene.id
            ? {...scene.json, 'active_beat_id': started.id}
            : scene.json,
    ],
  });
}
