/// Pacing suggestions: a port of `backend/app/engine/pacing.py`.
library;

import 'models.dart';
import 'schema.dart';

/// Suggests a next step without changing campaign, scene or beat state.
class PacingSuggestionEngine {
  const PacingSuggestionEngine({this.env = const EngineEnv()});

  final EngineEnv env;

  /// A suggestion for a beat that is planned or active, or null.
  PacingSuggestion? suggest(Scene? scene, Beat? beat) {
    if (scene == null || beat == null) return null;
    final String message;
    if (beat.status == BeatStatus.active) {
      message =
          'In scene "${scene.title}", keep the scene moving: respond to '
          'the active beat "${beat.title}" by pursuing its objective: '
          '${beat.objective}';
    } else if (beat.status == BeatStatus.planned) {
      message =
          'In scene "${scene.title}", when ready, advance through the '
          'planned beat "${beat.title}" and its objective: ${beat.objective}';
    } else {
      return null;
    }
    return PacingSuggestion.validate({
      'message': message,
      'scene_id': scene.id,
      'beat_id': beat.id,
    }, env);
  }
}
