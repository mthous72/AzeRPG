/// Reshaping an outline: splitting, replacing and reordering its beats.
///
/// Each operation gives a new outline version and records its source and
/// reason; the version it was made from is left as it was, as history.
///
/// The backend has no counterpart (ADR-009: new engine features are built
/// here), so this has no parity fixtures.
library;

import 'beat_transitions.dart';
import 'errors.dart';
import 'models.dart';
import 'outline_position.dart';
import 'schema.dart';

/// What may be done to one beat of an outline. The engine refuses the
/// operations this says are not possible.
class BeatEdits {
  const BeatEdits({
    this.split = false,
    this.replace = false,
    this.moveEarlier = false,
    this.moveLater = false,
  });

  /// A beat that is planned or active can be split or replaced. A
  /// finished beat is history.
  final bool split;
  final bool replace;

  /// A planned beat can change places with a planned neighbour in its
  /// scene. Beats that are finished or in play keep their places, so the
  /// story already told stays in order.
  final bool moveEarlier;
  final bool moveLater;
}

/// What may be done to beat [beatId] of [outline]. Nothing may be done to
/// a beat the outline does not hold.
BeatEdits beatEdits(OutlineDraft outline, String beatId) {
  final found = _find(outline, beatId);
  if (found == null) return const BeatEdits();
  final (scene, beat) = found;
  final open =
      beat.status == BeatStatus.planned || beat.status == BeatStatus.active;
  final statuses = {for (final other in outline.beats) other.id: other.status};
  final index = scene.beatIds.indexOf(beatId);
  bool swaps(int other) =>
      beat.status == BeatStatus.planned &&
      other >= 0 &&
      other < scene.beatIds.length &&
      statuses[scene.beatIds[other]] == BeatStatus.planned;
  return BeatEdits(
    split: open,
    replace: open,
    moveEarlier: swaps(index - 1),
    moveLater: swaps(index + 1),
  );
}

/// [outline] as version [version], with part of beat [beatId] split off
/// into a new planned beat that follows it in its scene. The beat itself
/// keeps its status and history; the new beat names it as its parent.
///
/// Throws a [ConflictError] when the beat is finished or not in the
/// outline, and an [EngineValueError] when the new beat's text, [source]
/// or [reason] is not acceptable.
OutlineDraft splitOutlineBeat(
  OutlineDraft outline,
  String beatId, {
  required String title,
  required String objective,
  String playerSummary = '',
  required int version,
  required String source,
  required String reason,
  EngineEnv env = const EngineEnv(),
}) {
  final (scene, beat) = _editable(outline, beatId, (edits) => edits.split);
  final added = Beat.validate({
    'title': title,
    'objective': objective,
    'player_summary': playerSummary,
    'parent_beat_id': beat.id,
    'revision_reason': reason,
  }, env);
  return _version(
    outline,
    version: version,
    source: source,
    reason: reason,
    env: env,
    beats: [
      for (final other in outline.beats) other.json,
      added.json,
    ],
    scenes: _scenes(outline, scene, _insertAfter(scene, beat.id, added.id)),
  );
}

/// [outline] as version [version], with beat [beatId] replaced by a new
/// beat that takes its place in its scene. The old beat becomes
/// `replaced` and its last transition names the new one; the new beat
/// names the old one as its parent. When the old beat was the active one,
/// the new beat is active in its place.
///
/// Throws a [ConflictError] when the beat is finished or not in the
/// outline, and an [EngineValueError] when the new beat's text, [source]
/// or [reason] is not acceptable.
OutlineDraft replaceOutlineBeat(
  OutlineDraft outline,
  String beatId, {
  required String title,
  required String objective,
  String playerSummary = '',
  required int version,
  required String source,
  required String reason,
  EngineEnv env = const EngineEnv(),
}) {
  final (scene, beat) = _editable(outline, beatId, (edits) => edits.replace);
  final transitions = BeatTransitionEngine(env: env);
  final wasActive = beat.status == BeatStatus.active;
  var added = Beat.validate({
    'title': title,
    'objective': objective,
    'player_summary': playerSummary,
    'parent_beat_id': beat.id,
    'revision_reason': reason,
  }, env);
  final replaced = transitions.transition(
    beat,
    BeatStatus.replaced,
    source: source,
    reason: reason,
    outlineVersion: version,
    relatedBeatId: added.id,
  );
  if (wasActive) {
    added = transitions.transition(
      added,
      BeatStatus.active,
      source: source,
      reason: reason,
      outlineVersion: version,
      relatedBeatId: beat.id,
    );
  }
  final beatIds = _insertAfter(scene, beat.id, added.id);
  return _version(
    outline,
    version: version,
    source: source,
    reason: reason,
    env: env,
    beats: [
      for (final other in outline.beats)
        other.id == beat.id ? replaced.json : other.json,
      added.json,
    ],
    scenes: _scenes(outline, scene, beatIds,
        activeBeatId: wasActive ? added.id : scene.activeBeatId),
  );
}

/// [outline] as version [version], with the planned beat [beatId] moved
/// one place in its scene: earlier when [earlier], or else later. It
/// changes places with its neighbour, which must be planned too.
///
/// Throws a [ConflictError] when the beat may not move that way or is not
/// in the outline, and an [EngineValueError] when [source] or [reason] is
/// not acceptable.
OutlineDraft moveOutlineBeat(
  OutlineDraft outline,
  String beatId, {
  required bool earlier,
  required int version,
  required String source,
  required String reason,
  EngineEnv env = const EngineEnv(),
}) {
  final (scene, beat) = _editable(outline, beatId,
      (edits) => earlier ? edits.moveEarlier : edits.moveLater);
  final beatIds = [...scene.beatIds];
  final from = beatIds.indexOf(beat.id);
  final to = earlier ? from - 1 : from + 1;
  beatIds[from] = beatIds[to];
  beatIds[to] = beat.id;
  return _version(
    outline,
    version: version,
    source: source,
    reason: reason,
    env: env,
    beats: [for (final other in outline.beats) other.json],
    scenes: _scenes(outline, scene, beatIds),
  );
}

(Scene, Beat)? _find(OutlineDraft outline, String beatId) {
  for (final position in outlineStoryOrder(outline)) {
    if (position.beat.id == beatId) return (position.scene, position.beat);
  }
  return null;
}

(Scene, Beat) _editable(
    OutlineDraft outline, String beatId, bool Function(BeatEdits) allowed) {
  final found = _find(outline, beatId);
  if (found == null) {
    throw const ConflictError('the outline does not hold this beat');
  }
  if (!allowed(beatEdits(outline, beatId))) {
    throw ConflictError(
        'a beat that is ${found.$2.status} cannot be changed this way');
  }
  return found;
}

List<String> _insertAfter(Scene scene, String beatId, String added) => [
      for (final id in scene.beatIds) ...[id, if (id == beatId) added],
    ];

List<Map<String, dynamic>> _scenes(
  OutlineDraft outline,
  Scene changed,
  List<String> beatIds, {
  String? activeBeatId,
}) =>
    [
      for (final scene in outline.scenes)
        scene.id == changed.id
            ? {
                ...scene.json,
                'beat_ids': beatIds,
                'active_beat_id': activeBeatId ?? scene.activeBeatId,
              }
            : scene.json,
    ];

/// The next version of [outline] with [beats] and [scenes], checked whole.
OutlineDraft _version(
  OutlineDraft outline, {
  required int version,
  required String source,
  required String reason,
  required EngineEnv env,
  required List<Map<String, dynamic>> beats,
  required List<Map<String, dynamic>> scenes,
}) {
  if (version <= outline.version) {
    throw const ConflictError('the new version must come after the outline');
  }
  final changed = outline.withChange(
    source: source,
    reason: reason,
    changes: {
      'version': version,
      'previous_version': version - 1,
      'beats': beats,
      'scenes': scenes,
    },
    env: env,
  );
  return OutlineDraft.validate(changed.json, env);
}
