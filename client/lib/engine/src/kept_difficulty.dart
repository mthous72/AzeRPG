/// The difficulty an obstacle keeps: that of its first roll, until something
/// about it changes (step 5 of `docs/plans/dice-and-story-lookup.md`).
///
/// The check decision names what a check tries to overcome, and the engine
/// keeps that name and its difficulty with the roll. When a later check is
/// against the same obstacle, the engine uses the kept difficulty, whatever
/// the model says, unless it says what has changed. This is AzeRPG's own rule:
/// in the SRD the game master sets the number each time.
///
/// The records live only on the turns, with the roll itself, so Undo, restore
/// and export need nothing of their own. The locks, secrets, traps and hazards
/// the engine keeps have a difficulty already. A device-only feature
/// (ADR-009), so it has no parity fixtures.
library;

import 'check_decision.dart';
import 'fight_round.dart' show decisionReply;
import 'py_text.dart';
import 'turn_resolution.dart' show ruleCheckOutcomeKind;

/// The key of a saved roll's payload that keeps what it was against.
const obstacleKey = 'obstacle';

/// The keys of the `check` in a check decision's reply.
const againstKey = 'against';
const changedKey = 'changed';

/// The most obstacles a check decision's request lists.
const maxObstaclesListed = 8;

const _maxName = 80;
const _maxChanged = 120;

/// Something a check was rolled against.
class Obstacle {
  const Obstacle(this.name, this.difficulty, {this.changed = ''});

  /// What was to be done, such as "get past the stone man".
  final String name;

  /// One of [checkDifficulties].
  final String difficulty;

  /// Why its difficulty is another than before; '' when it is the first.
  final String changed;

  /// It as the turn that rolled against it keeps it.
  Map<String, dynamic> get json => {
    'name': name,
    'difficulty': difficulty,
    if (changed.isNotEmpty) 'changed': changed,
  };

  /// The one [json] describes, or null when it cannot be read.
  static Obstacle? read(Object? json) {
    if (json is! Map) return null;
    final name = json['name'];
    final difficulty = json['difficulty'];
    if (name is! String || !checkDifficulties.containsKey(difficulty)) {
      return null;
    }
    final line = pyPromptLine(name, _maxName);
    return line.isEmpty ? null : Obstacle(line, difficulty as String);
  }
}

final _notWord = RegExp(r"[^\p{L}\p{N}']+", unicode: true);

String _nameKey(String name) => name
    .toLowerCase()
    .split(_notWord)
    .where(
      (word) => word.isNotEmpty && !const {'the', 'a', 'an'}.contains(word),
    )
    .join(' ');

/// Every obstacle the turns [existing], oldest first, rolled against, as it is
/// now, the one rolled against last at the end.
List<Obstacle> savedObstacles(List<Map<String, dynamic>> existing) {
  final known = <String, Obstacle>{};
  for (final turn in existing) {
    final outcomes = turn['outcomes'];
    if (outcomes is! List) continue;
    for (final outcome in outcomes) {
      if (outcome is! Map || outcome['kind'] != ruleCheckOutcomeKind) continue;
      final payload = outcome['payload'];
      if (payload is! Map) continue;
      final one = Obstacle.read(payload[obstacleKey]);
      if (one == null) continue;
      final key = _nameKey(one.name);
      known.remove(key);
      known[key] = one;
    }
  }
  return known.values.toList();
}

List<Obstacle> _listed(List<Obstacle> known) =>
    known.length > maxObstaclesListed
    ? known.sublist(known.length - maxObstaclesListed)
    : known;

/// Asks the check decision what a check is against, with the obstacles
/// [known] already.
String obstacleRequest(List<Obstacle> known) {
  final listed = _listed(known);
  const asked =
      'A "check" that is not null always has one more key, after "reason": "$againstKey": "<what they must overcome>", a short name for the goal and what stands in the way, such as "get past the stone man" or "climb the wet cliff". Never leave it out.';
  if (listed.isEmpty) return asked;
  return '$asked\n'
      'Obstacles rolled against before, with the difficulty each keeps:\n'
      '${[for (final (n, one) in listed.indexed) 'O${n + 1}: ${one.name}; ${one.difficulty}\n'].join()}'
      '"$againstKey" is one of these IDs only when that very thing is in the way again, also when they try it another way. Anything else in the way, such as another wall, person or danger, is new: give it its own name.\n'
      'With an ID, always add "$changedKey" to "check" too. Read "What just happened" for anything that has made that obstacle itself harder or easier since its roll, such as a sentry who has fallen asleep, a lock now rusted by the flood or a wall now iced over, and say it in a few words. Write null when it is as it was, and the difficulty stays. A new approach is not a change to the obstacle: a good plan or a bad spot is "advantage".';
}

/// What a model writes for nothing.
const _nothing = {'', 'null', 'none', 'no', 'nothing'};

final _id = RegExp(r'^[o0](\d{1,2})\b', caseSensitive: false);

/// What the check in the reply [raw], decided as [decision], is against, with
/// the difficulty to roll it at, or null when the reply does not say.
/// [known] are the obstacles the request was given.
Obstacle? readObstacle(
  String raw, {
  required CheckDecision decision,
  required List<Obstacle> known,
}) {
  final check = decisionReply(raw)?['check'];
  if (check is! Map) return null;
  String line(String key, int most) => switch (check[key]) {
    final String value => pyPromptLine(value, most),
    _ => '',
  };
  final name = line(againstKey, _maxName);
  if (_nothing.contains(_nameKey(name))) return null;
  final listed = _listed(known);
  Obstacle? before;
  if (_id.firstMatch(name)?[1] case final digits?) {
    final index = int.parse(digits) - 1;
    // An ID that is not listed names nothing.
    if (index < 0 || index >= listed.length) return null;
    before = listed[index];
  } else {
    before = known
        .where((one) => _nameKey(one.name) == _nameKey(name))
        .firstOrNull;
  }
  if (before == null) return Obstacle(name, decision.difficulty);
  final changed = line(changedKey, _maxChanged);
  final same = _nothing.contains(_nameKey(changed));
  return same || decision.difficulty == before.difficulty
      ? Obstacle(before.name, before.difficulty)
      : Obstacle(before.name, decision.difficulty, changed: changed);
}
