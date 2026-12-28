/// Passive Perception (#1127, SRD 5.2.1 Rules Glossary): 10 plus the
/// Perception modifiers, 5 more with advantage and 5 less with disadvantage.
///
/// The engine compares it with the difficulty it already keeps for each trap
/// and secret at the place, and marks the ones it meets as found before the
/// action is decided on. The models are never told the score. A device-only
/// feature (ADR-009), so it has no parity fixtures.
library;

import 'check_decision.dart';
import 'check_stats.dart';
import 'engine_rules.dart';
import 'hazards.dart';
import 'models.dart';
import 'rules.dart';
import 'place_features.dart';
import 'schema.dart';

/// The passive Perception of a character with [stats], under [rules].
int passivePerception(
  CheckStats stats, {
  EngineRules rules = EngineRules.standard,
  EngineEnv env = const EngineEnv(),
}) {
  const looking = CheckDecision(
    kind: CheckKind.skill,
    ability: 'wisdom',
    skill: 'Perception',
    difficulty: 'moderate',
  );
  final effects = checkAdvantageOf(looking, stats: stats, rules: rules);
  // The modifiers a Perception check would add, without its die.
  final roll = NarrativeCheckEngine(env: env)
      .resolve(
        checkRequest(looking, stats: stats, rules: rules, seed: 0, env: env),
      )
      .breakdown;
  return (10 + roll.total - roll.selectedRoll).toInt() +
      switch (effects.state) {
        AdvantageState.advantage => 5,
        AdvantageState.disadvantage => -5,
        _ => 0,
      };
}

/// What one character notices at a place without searching.
class Noticed {
  const Noticed(
    this.who,
    this.passive, {
    this.hazards = const [],
    this.secrets = const [],
  });

  final String who;

  /// Their passive Perception.
  final int passive;

  /// The traps and the secrets they notice, as they were before.
  final List<Hazard> hazards;
  final List<PlaceFeature> secrets;

  Set<String> get hazardIds => {for (final one in hazards) one.id};
  Set<String> get secretIds => {for (final one in secrets) one.id};

  /// [all] with the noticed traps found.
  List<Hazard> hazardsAfter(List<Hazard> all) => [
    for (final one in all)
      hazardIds.contains(one.id) && one.state == HazardState.armed
          ? one.as(HazardState.found)
          : one,
  ];

  /// [all] with the noticed secrets found.
  List<PlaceFeature> featuresAfter(List<PlaceFeature> all) => [
    for (final one in all) secretIds.contains(one.id) ? one.finished : one,
  ];

  /// What the player is shown.
  List<String> get lines => [
    for (final name in [
      for (final one in hazards) one.name,
      for (final one in secrets) one.name,
    ])
      '$who notices the $name (passive Perception $passive).',
  ];

  /// What the narrator is told. It is final, and states no number.
  String get instruction =>
      '[rules result]\n'
      '${[for (final one in hazards) '$who notices the ${one.name} before it goes off. Show what gives it away and what would set it off. It has not gone off, and this action does not set it off.\n', for (final one in secrets) '$who notices the ${one.name}: it is found.${one.opens.isEmpty ? '' : ' It leads to or holds: ${one.opens}.'}\n'].join()}'
      'This is final. Narrate it, and never state a number.';
}

/// What the sharpest of [watchers] notices of [hazards] and [features], those
/// at the place, or null when nothing. The first of two as sharp is the one.
Noticed? noticeHidden(
  Iterable<({String name, int passive})> watchers, {
  required List<Hazard> hazards,
  required List<PlaceFeature> features,
  EngineRules rules = EngineRules.standard,
}) {
  ({String name, int passive})? best;
  for (final one in watchers) {
    if (best == null || one.passive > best.passive) best = one;
  }
  if (best == null) return null;
  final passive = best.passive;
  bool met(String difficulty) => passive >= checkDc(difficulty, rules);
  final traps = [
    for (final one in hazards)
      if (one.state == HazardState.armed && met(one.difficulty)) one,
  ];
  final secrets = [
    for (final one in features)
      if (one.kind == FeatureKind.secret && !one.done && met(one.difficulty))
        one,
  ];
  if (traps.isEmpty && secrets.isEmpty) return null;
  return Noticed(best.name, passive, hazards: traps, secrets: secrets);
}
