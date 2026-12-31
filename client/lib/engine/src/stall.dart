/// A stalled scene: several turns played on the active beat without the
/// beat finishing. A stalled scene is offered a pacing suggestion.
///
/// The backend has no counterpart (ADR-009: new engine features are built
/// here), so this has no parity fixtures. The suggestion's text is the
/// ported `PacingSuggestionEngine`'s.
library;

import 'models.dart';
import 'outline_position.dart';
import 'pacing.dart';
import 'schema.dart';

/// A beat is stalled once this many turns were played on it.
const stalledTurnCount = 4;

/// A beat that needs the two to move apart is passed over after this many
/// turns (#1306): a disagreement is offered, not required.
const strainTurnLimit = 4;

/// Any beat of a relationship is passed over after this many turns (#1306).
const beatTurnLimit = 8;

/// From this turn on a relationship's beat, the story is asked to bring it to
/// its point (#1454), so it is not passed over with the question still open.
const closingTurnCount = 6;

/// Whether the story is asked to bring a relationship's beat to its point on
/// its [turns]th turn, this one included. Never for a strain, which is only
/// offered, nor for a beat with no [direction], which may be one.
bool closesBeat({required String? direction, required int turns}) =>
    turns >= closingTurnCount &&
    (direction == BeatDirection.warmer || direction == BeatDirection.either);

/// The reason recorded on a beat the engine passed over.
const passedOverReason = 'The story moved on without it.';

/// Whether the engine passes over a relationship's beat on its [turns]th
/// turn, this one included. [direction] is the beat's (see [BeatDirection]).
/// A strain that this turn made worse ([movedColder]) is being played, so
/// only [beatTurnLimit] ends it.
bool passesOver({
  required String? direction,
  required int turns,
  required bool movedColder,
}) =>
    turns >= beatTurnLimit ||
    (direction == BeatDirection.colder &&
        turns >= strainTurnLimit &&
        !movedColder);

/// When [beat] last became active, or null when it is not active or its
/// history does not say.
DateTime? beatActiveSince(Beat beat) {
  if (beat.status != BeatStatus.active) return null;
  for (final transition in beat.transitionHistory.reversed) {
    if (transition.toStatus == BeatStatus.active) {
      return DateTime.tryParse(transition.createdAt);
    }
  }
  return null;
}

/// How many turns were played on [beat] since it became active.
/// [turnTimes] holds each saved turn's `created_at`; one that is missing or
/// unreadable is not counted.
///
/// The count comes from the beat's own history and the saved turns, so it
/// follows a restore: the removed turns are gone, and the outline is back
/// as the kept turn left it. The turn that finished the beat before is
/// older than the move to this beat, so it is not counted.
int turnsOnBeat(Beat beat, Iterable<Object?> turnTimes) {
  final since = beatActiveSince(beat);
  if (since == null) return 0;
  var count = 0;
  for (final time in turnTimes) {
    final played = time is String ? DateTime.tryParse(time) : null;
    if (played != null && played.isAfter(since)) count++;
  }
  return count;
}

/// A suggestion for a campaign at [position] whose active beat has had
/// [stalledTurnCount] turns or more, or null when it is not stalled.
///
/// It only suggests: nothing in the outline changes. Its text names the
/// scene, the beat and the beat's objective, which the player may see, and
/// never the director's notes.
PacingSuggestion? stalledSuggestion(
  OutlinePosition? position,
  Iterable<Object?> turnTimes, {
  EngineEnv env = const EngineEnv(),
}) {
  if (position == null) return null;
  if (turnsOnBeat(position.beat, turnTimes) < stalledTurnCount) return null;
  return PacingSuggestionEngine(env: env)
      .suggest(position.scene, position.beat);
}
