/// The traps and hazards the story sets (#1128): what sets each off, its
/// saving throw, how bad it is, and whether it was found, disarmed or sprung.
///
/// The story model proposes one with a `hazard` proposal; the engine checks
/// it and gives it an ID. `hazard_play.dart` has what the models are told and
/// what is rolled.
///
/// They live only on the turns, as a fight does. Each turn keeps only what it
/// changed, and [savedHazards] reads them all, so Undo and restore bring back
/// the ones before. They are not on the `Location`: only places from play
/// roll back, and a trap sprung in any other would stay sprung. A hazard is
/// at the place its turn ended at, read from that turn, so it follows when
/// two places are merged. A device-only feature (ADR-009), so it has no
/// parity fixtures.
library;

import 'check_decision.dart' show checkAbilities, checkDifficulties;
import 'check_stats.dart' show abilityKey;
import 'models.dart';
import 'proposal_applier.dart';
import 'py_text.dart';
import 'turn_mechanics.dart' show harmSeverities;

/// The proposal type that sets a hazard, and the kind of the turn outcome
/// that keeps what a turn changed.
const hazardProposal = 'hazard';
const hazardOutcomeKind = 'hazard';

/// The most hazards one turn sets, and the most live in one place.
const maxHazardsSet = 2;
const maxHazardsHere = 4;

/// The longest name and trigger kept.
const maxHazardName = 60;
const maxHazardTrigger = 160;

/// What has become of a hazard.
enum HazardState {
  /// Ready to go off, and not known to the characters.
  armed,

  /// Ready to go off, and known.
  found,
  disarmed,
  sprung;

  /// Whether it can still go off.
  bool get live => this == armed || this == found;

  /// Whether a hazard can go from this to [next]. Only a found one can be
  /// disarmed, and one that is over stays over.
  bool canBecome(HazardState next) => switch (this) {
    armed => next == found || next == sprung,
    found => next == disarmed || next == sprung,
    disarmed || sprung => false,
  };
}

/// One trap or hazard.
class Hazard {
  const Hazard({
    required this.id,
    required this.name,
    required this.trigger,
    required this.ability,
    required this.difficulty,
    required this.severity,
    this.state = HazardState.armed,
    this.placeId,
  });

  /// `H1`, `H2` and so on, given by the engine.
  final String id;
  final String name;

  /// What sets it off, such as `stepping on the loose flagstone`.
  final String trigger;

  /// The ability of its saving throw, one of [checkAbilities].
  final String ability;

  /// How hard it is, one of [checkDifficulties].
  final String difficulty;

  /// How bad it is, one of [harmSeverities].
  final String severity;
  final HazardState state;

  /// The ID of its place, or null when the campaign had none.
  final String? placeId;

  /// It as its turn keeps it. Its place is that turn's and its state that of
  /// a hazard just set, so neither is here.
  Map<String, dynamic> get json => {
    'id': id,
    'name': name,
    'trigger': trigger,
    'ability': ability,
    'difficulty': difficulty,
    'severity': severity,
  };

  /// It in [state].
  Hazard as(HazardState state) => Hazard(
    id: id,
    name: name,
    trigger: trigger,
    ability: ability,
    difficulty: difficulty,
    severity: severity,
    state: state,
    placeId: placeId,
  );

  /// The hazard saved as [json] by a turn that ended at [placeId], or null
  /// when it cannot be read.
  static Hazard? read(Object? json, {String? placeId}) {
    if (json is! Map) return null;
    final id = json['id'];
    if (id is! String || _number(id) == null) return null;
    try {
      return _checked(json, id: id, placeId: placeId);
    } on ProposalRejection {
      return null;
    }
  }
}

final _id = RegExp(r'^H([1-9]\d{0,8})$');

int? _number(String id) => switch (_id.firstMatch(id)?[1]) {
  final digits? => int.parse(digits),
  null => null,
};

/// The hazard [fields] describe, as [id] at [placeId]. Throws a
/// [ProposalRejection] when one cannot be used. Fields a hazard does not have
/// are ignored.
Hazard _checked(
  Map<Object?, Object?> fields, {
  required String id,
  String? placeId,
}) {
  String line(String key, int most) {
    final value = fields[key];
    return value is String ? pyPromptLine(value, most) : '';
  }

  String word(String key) =>
      line(key, 40).toLowerCase().replaceAll(RegExp(r'[\s-]+'), '_');

  final name = line('name', maxHazardName);
  final trigger = line('trigger', maxHazardTrigger);
  final ability = abilityKey(line('ability', 40));
  final difficulty = word('difficulty');
  final severity = word('severity');
  if (name.isEmpty) throw const ProposalRejection('a hazard has no name');
  if (trigger.isEmpty) {
    throw const ProposalRejection('a hazard says nothing of what sets it off');
  }
  if (!checkAbilities.contains(ability)) {
    throw const ProposalRejection('a hazard\'s save is not an ability');
  }
  if (!checkDifficulties.containsKey(difficulty)) {
    throw const ProposalRejection(
      'a hazard\'s difficulty is not one the engine knows',
    );
  }
  if (!harmSeverities.contains(severity)) {
    throw const ProposalRejection(
      'a hazard\'s severity is not one the engine knows',
    );
  }
  return Hazard(
    id: id,
    name: name,
    trigger: trigger,
    ability: ability,
    difficulty: difficulty,
    severity: severity,
    placeId: placeId,
  );
}

/// The hazard a check decision describes in [fields], one nobody set (#1128),
/// or null when it cannot be used. It goes off at once and is not kept, so it
/// has no ID.
Hazard? describedHazard(Map<Object?, Object?> fields) {
  try {
    return _checked({...fields, 'trigger': 'the action'}, id: '');
  } on ProposalRejection {
    return null;
  }
}

/// Every hazard the turns [existing], oldest first, have set, as they are
/// now, in the order they were set. [placeKey] is the key a turn keeps the
/// place it ended at under.
///
/// Anything that cannot be read, a second hazard with the same ID, and a
/// change no hazard can make are passed over.
List<Hazard> savedHazards(
  List<Map<String, dynamic>> existing, {
  required String placeKey,
}) {
  final hazards = <String, Hazard>{};
  for (final turn in existing) {
    final payload = _payload(turn['outcomes']);
    if (payload == null) continue;
    // Noticed before the turn's action (#1127), so before what it changed.
    if (payload['noticed'] case final List noticed) {
      for (final id in noticed) {
        final hazard = hazards[id];
        if (hazard != null && hazard.state.canBecome(HazardState.found)) {
          hazards[hazard.id] = hazard.as(HazardState.found);
        }
      }
    }
    if (payload['changed'] case final Map changed) {
      for (final MapEntry(:key, :value) in changed.entries) {
        final next = HazardState.values
            .where((state) => state.name == value)
            .firstOrNull;
        final hazard = hazards[key];
        if (hazard != null && next != null && hazard.state.canBecome(next)) {
          hazards[hazard.id] = hazard.as(next);
        }
      }
    }
    if (payload['set'] case final List set) {
      final placeId = switch (turn[placeKey]) {
        final String id when id.isNotEmpty => id,
        _ => null,
      };
      for (final one in set) {
        final hazard = Hazard.read(one, placeId: placeId);
        if (hazard != null) hazards.putIfAbsent(hazard.id, () => hazard);
      }
    }
  }
  return hazards.values.toList();
}

Map<Object?, Object?>? _payload(Object? outcomes) {
  if (outcomes is! List) return null;
  for (final outcome in outcomes) {
    if (outcome is Map &&
        outcome['kind'] == hazardOutcomeKind &&
        outcome['payload'] is Map) {
      return outcome['payload'] as Map;
    }
  }
  return null;
}

/// Those of [hazards] that can still go off at the place [placeId]. With no
/// place, those set while the campaign had none.
List<Hazard> hazardsAt(Iterable<Hazard> hazards, String? placeId) => [
  for (final hazard in hazards)
    if (hazard.state.live && hazard.placeId == placeId) hazard,
];

/// What a turn did to the hazards.
class HazardChanges {
  const HazardChanges({
    this.set = const [],
    this.changed = const {},
    this.noticed = const {},
    this.rolls = const [],
    this.appliedIds = const [],
    this.rejected = const [],
  });

  /// Those the turn set.
  final List<Hazard> set;

  /// What became of those set before, by their ID.
  final Map<String, HazardState> changed;

  /// Those noticed by passive Perception (#1127), by their ID.
  final Set<String> noticed;

  /// What one that went off did, or one an encounter brought, as the player
  /// was shown it.
  final List<String> rolls;
  final List<String> appliedIds;

  /// Why proposals were refused, for logs: fixed words.
  final List<String> rejected;

  bool get isEmpty =>
      set.isEmpty && changed.isEmpty && noticed.isEmpty && rolls.isEmpty;

  /// What the turn keeps.
  Map<String, dynamic> get payload => {
    if (set.isNotEmpty) 'set': [for (final hazard in set) hazard.json],
    if (changed.isNotEmpty)
      'changed': {
        for (final MapEntry(:key, :value) in changed.entries) key: value.name,
      },
    if (noticed.isNotEmpty) 'noticed': noticed.toList(),
    if (rolls.isNotEmpty) 'rolls': rolls,
  };
}

/// The turns after a trap on which the story is told its harm is counted.
const countedHarmTurns = 2;

/// Tells the story model which of [names] a trap or hazard hurt on the last
/// [countedHarmTurns] of [turns], so that it does not propose the same wound
/// again (#1251); empty when none did.
String countedHarmText(
  List<Map<String, dynamic>> turns,
  Iterable<String> names,
) {
  final lines = [
    for (final turn in turns.reversed.take(countedHarmTurns))
      ...savedHazardRolls(turn['outcomes']),
  ];
  final hurt = [
    for (final name in names.toSet())
      if (lines.any((line) => line.contains('$name takes '))) name,
  ];
  if (hurt.isEmpty) return '';
  final who = hurt.length == 1
      ? '${hurt.single} was'
      : '${hurt.sublist(0, hurt.length - 1).join(', ')} and ${hurt.last} were';
  return 'Already counted: $who hurt by a trap or hazard on an earlier turn. '
      'Describing or treating that wound is not new damage. Propose damage '
      'only for a new hurt.';
}

/// What a hazard that went off did in a saved turn's [outcomes], as the
/// player was shown it.
List<String> savedHazardRolls(Object? outcomes) =>
    switch (_payload(outcomes)?['rolls']) {
      final List rolls => rolls.whereType<String>().toList(),
      _ => const [],
    };

/// The hazards [turn] proposes, checked against [known], every one set
/// before. [placeId] is the place the turn ended at.
///
/// [changed] is what became of those in [known] this turn, with [rolls], what
/// the player was shown of it.
///
/// With [met], the turn's action met a hazard, and none is set: in a
/// playtest the story then set the one just met again, under another name, and
/// it went off a second time.
///
/// One live there when the turn began, under the same name, is passed over:
/// the model only said it again. This never throws for a bad proposal, so the turn can
/// still be saved.
HazardChanges setHazards(
  Turn turn, {
  required List<Hazard> known,
  String? placeId,
  Map<String, HazardState> changed = const {},
  Set<String> noticed = const {},
  List<String> rolls = const [],
  bool met = false,
}) {
  final set = <Hazard>[];
  final rejected = <String>[];
  final here = hazardsAt(known, placeId);
  // Never an ID used before, so an old change cannot mean a new hazard.
  var number = 0;
  for (final hazard in known) {
    final used = _number(hazard.id) ?? 0;
    if (used > number) number = used;
  }
  final applied = applyProposals(
    turn.proposedUpdates,
    accepts: (proposal) => proposal.type == hazardProposal,
    cap: maxHazardsSet,
    onRejected: (_, rejection) => rejected.add(rejection.problem),
    apply: (proposal, _) {
      if (met) throw const ProposalRejection('a hazard was met this turn');
      final hazard = _checked(
        proposal.payload,
        id: 'H${number + 1}',
        placeId: placeId,
      );
      final live = [...here, ...set];
      if (live.any(
        (other) => other.name.toLowerCase() == hazard.name.toLowerCase(),
      )) {
        return false;
      }
      final over = live.where((other) => !(changed[other.id]?.live ?? true));
      if (live.length - over.length >= maxHazardsHere) {
        throw const ProposalRejection('too many hazards in one place');
      }
      number++;
      set.add(hazard);
      return true;
    },
  );
  return HazardChanges(
    set: set,
    changed: changed,
    noticed: noticed,
    rolls: rolls,
    appliedIds: applied,
    rejected: rejected,
  );
}
