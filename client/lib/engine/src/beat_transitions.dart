/// Moving a beat from one status to another: a port of
/// `backend/app/engine/beat_transitions.py`.
library;

import 'errors.dart';
import 'models.dart';
import 'py_text.dart';
import 'schema.dart';

const _open = {
  BeatStatus.skipped,
  BeatStatus.invalidated,
  BeatStatus.replaced,
};

/// The statuses a beat may move to from each status. A finished beat does
/// not move again.
const allowedBeatTransitions = <String, Set<String>>{
  BeatStatus.planned: {BeatStatus.active, ..._open},
  BeatStatus.active: {BeatStatus.completed, ..._open},
  BeatStatus.completed: {},
  BeatStatus.skipped: {},
  BeatStatus.invalidated: {},
  BeatStatus.replaced: {},
};

class BeatTransitionEngine {
  const BeatTransitionEngine({this.env = const EngineEnv()});

  final EngineEnv env;

  /// [beat] moved to [targetStatus], with the move added to its history.
  ///
  /// Throws an [InvalidInputError] when [source] or [reason] is blank, and
  /// a [ConflictError] when the beat may not move to [targetStatus].
  Beat transition(
    Beat beat,
    String targetStatus, {
    required String source,
    required String reason,
    int outlineVersion = 1,
    String? relatedBeatId,
  }) {
    if (pyStrip(source).isEmpty) {
      throw const InvalidInputError('transition source is required');
    }
    if (pyStrip(reason).isEmpty) {
      throw const InvalidInputError('transition reason is required');
    }
    if (!allowedBeatTransitions[beat.status]!.contains(targetStatus)) {
      throw ConflictError(
          'invalid beat transition: ${beat.status} -> $targetStatus');
    }
    final event = BeatTransition.validate({
      'from_status': beat.status,
      'to_status': targetStatus,
      'source': source,
      'reason': reason,
      'outline_version': outlineVersion,
      'created_at': env.now(),
      'related_beat_id': relatedBeatId,
    }, env);
    return beat.copyWith({
      'status': targetStatus,
      'transition_history': [
        ...beat.json['transition_history'] as List,
        event.json,
      ],
      'revision_reason': reason,
    });
  }
}
