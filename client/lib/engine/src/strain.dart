/// A strain is played only once somebody opens one (#1453). A beat that needs
/// the two of a relationship to move apart is held: the story is not told of
/// it until the player, or the NPC in a reply, brings something between them.
///
/// The backend has no counterpart (ADR-009), so this has no parity fixtures.
library;

import 'models.dart' show BeatDirection;
import 'outline_judge.dart';
import 'relationship_status.dart' show RelationshipBand;

/// The outcome kept on the turn that opened a strain, with its beat's ID. An
/// undone turn takes it away, so the beat is held again.
const strainOpenedOutcomeKind = 'strain_opened';

/// The record that a turn opened the strain of the beat [beatId].
Map<String, Object?> strainOpenedOutcome(String beatId) => {
  'kind': strainOpenedOutcomeKind,
  'payload': {'beat_id': beatId},
};

/// Whether one of the saved turns [existing] opened the strain of [beatId].
bool strainOpened(List<Map<String, dynamic>> existing, String beatId) {
  for (final turn in existing.reversed) {
    final outcomes = turn['outcomes'];
    if (outcomes is! List) continue;
    for (final outcome in outcomes) {
      if (outcome is! Map || outcome['kind'] != strainOpenedOutcomeKind) {
        continue;
      }
      final payload = outcome['payload'];
      if (payload is Map && payload['beat_id'] == beatId) return true;
    }
  }
  return false;
}

/// Whether a relationship's beat is held. [direction] is the beat's (see
/// [BeatDirection]) and [score] how the NPC feels about the player: between
/// two who are wary or hostile the strain is already there.
bool holdsStrain({
  required String? direction,
  required double? score,
  required bool opened,
}) =>
    direction == BeatDirection.colder &&
    !opened &&
    RelationshipBand.rank(RelationshipBand.of(score)) >=
        RelationshipBand.rank(RelationshipBand.uncertain);

/// Whether a turn on a held beat opened its strain: by what the [judge] said,
/// or, when it was not asked or did not say, by whether the turn
/// [movedColder].
bool opensStrain(JudgeReply? judge, {required bool movedColder}) =>
    switch (judge?.strain) {
      strainByPlayer || strainByCharacter => true,
      strainByNobody => false,
      _ => movedColder,
    };
