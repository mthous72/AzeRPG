/// A stalled relationship scene gives the NPC a move (#1157): the player's
/// pacing suggestion (see `stall.dart`) is never seen by the narrator, so
/// the engine draws something for the NPC to do.
///
/// The backend has no counterpart (ADR-009), so this has no parity fixtures.
library;

import 'check_decision.dart' show checkSeed;
import 'py_random.dart';
import 'relationship_status.dart';
import 'stall.dart';

/// Toward the beat or each other, and away. Every move is one any campaign's
/// content limits allow: talk and going somewhere, nothing physical.
const _toward = [
  'asks a direct question they have been holding back',
  'confides something they have not said before',
  'invites the other to come somewhere or do something with them',
  'offers help without being asked',
];
const _away = [
  'says they have to go, and starts to leave',
  'turns down or puts off something',
  'brings up something they disagree about',
];

/// How many of ten draws go toward, by how the NPC feels.
const _towardOfTen = {
  RelationshipBand.hostile: 2,
  RelationshipBand.wary: 4,
  RelationshipBand.uncertain: 6,
  RelationshipBand.warming: 8,
  RelationshipBand.close: 9,
};

/// Whether a turn played after [turnsPlayed] turns on the active beat gets a
/// move: the fifth on the beat, and every third after it.
bool stallMoveDue(int turnsPlayed) =>
    turnsPlayed >= stalledTurnCount &&
    (turnsPlayed - stalledTurnCount) % 3 == 0;

/// The move drawn for turn [turnId] by how the NPC feels, [band].
String stallMove(String turnId, String band) {
  final random = PyRandom(checkSeed('$turnId:stall-move'));
  final moves = random.randint(1, 10) <= (_towardOfTen[band] ?? 6)
      ? _toward
      : _away;
  return moves[random.randint(0, moves.length - 1)];
}

/// Added to such a turn's instructions.
String stallMoveInstructions(String npcName, String move) =>
    'The scene has stayed in one place for a while. On this turn, after '
    'answering the action, $npcName $move. Make it fit what is happening and '
    'how $npcName feels, and leave the answer to the player.';
