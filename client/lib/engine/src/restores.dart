/// What may give a spell slot or a feature use back outside a rest (#1327,
/// SRD 5.2.1 `classes.md`): a `resource_restored` proposal needs one of
/// these.
///
/// The backend has no counterpart (ADR-009), so this has no parity fixtures.
library;

import 'dart:math' as math;

import 'character_sheet.dart';
import 'class_resources.dart';
import 'held_bonuses.dart' show bardLevelOf, bardicInspirationResource;
import 'death_saves.dart' show isDead;
import 'models.dart';
import 'rests.dart';
import 'sheet_derivation.dart'
    show pactSlotResourcePrefix, spellSlotResourcePrefix;
import 'turn_mechanics.dart' show MechanicalCharacter;

/// Whether the rules count [key], so that the story may not give it back at
/// will. A resource of the player's own making is not counted.
bool ruledResource(String key) =>
    key.startsWith(spellSlotResourcePrefix) ||
    key.startsWith(pactSlotResourcePrefix) ||
    classResourceKeys.contains(key) ||
    key.startsWith(initiateResourcePrefix) ||
    key == bardicInspirationResource;

/// A feature that gives [key] back to one with [sheet].
typedef _Feature = ({
  /// The counter of its use, one a long rest, and the words that name it.
  String counter,

  /// The most it gives back, in slot levels, slots or points.
  int budget,

  /// What one of [key] takes from the budget.
  int cost,

  /// Whether a short rest brings it, with nothing more said.
  bool onShortRest,
});

/// The level a bard's uses are topped up at on initiative.
const _superiorInspirationLevel = 18;

/// [who] as rolling initiative leaves them (#1376, SRD 5.2.1
/// `classes.md`), and what to tell of it. Superior Inspiration tops Bardic
/// Inspiration up to two uses. Persistent Rage gives every Rage back, once
/// until a long rest; it may be passed up, so it waits until none is left.
({MechanicalState state, List<String> lines}) restoredOnInitiative(
  MechanicalCharacter who,
  CharacterSheet? sheet,
) {
  var state = who.state;
  final lines = <String>[];
  if (sheet == null || isDead(state)) return (state: state, lines: lines);
  if (bardLevelOf(sheet) >= _superiorInspirationLevel) {
    final most = state.resources[bardicInspirationResource] ?? 0;
    final left = state.remainingResources[bardicInspirationResource] ?? 0;
    final short = math.min(2, most) - left;
    if (short > 0) {
      state = restoreResource(state, bardicInspirationResource, short);
      lines.add(
        '${who.name} regains '
        '${resourceWords(bardicInspirationResource, short)} '
        '(Superior Inspiration).',
      );
    }
  }
  // The counter is only there for a barbarian of level 15.
  final rages = state.resourcesSpent[rageResource] ?? 0;
  if (rages > 0 &&
      (state.remainingResources[rageResource] ?? 0) == 0 &&
      (state.remainingResources[persistentRageResource] ?? 0) > 0) {
    state = spendResource(
      restoreResource(state, rageResource, rages),
      persistentRageResource,
      1,
    );
    lines.add('${who.name} regains every use of Rage (Persistent Rage).');
  }
  return (state: state, lines: lines);
}

/// The features of [sheet] that give [key] back.
List<_Feature> _features(
  String key,
  CharacterSheet sheet,
  MechanicalState state,
) {
  final levels = {for (final one in sheet.classes) one.classKey: one.level};
  int level(String cls) => levels[cls] ?? 0;
  final slot = key.startsWith(spellSlotResourcePrefix)
      ? int.tryParse(key.substring(spellSlotResourcePrefix.length))
      : null;
  final pact =
      key.startsWith(pactSlotResourcePrefix) ||
      slot != null && sheet.classes.length == 1 && level('warlock') > 0;
  final wizard = level('wizard');
  final druid = level('druid');
  final land = sheet.classes.any((c) => c.subclass == 'circle-of-the-land');
  return [
    if (slot != null && slot <= 5 && wizard > 0)
      (
        counter: arcaneRecoveryResource,
        budget: (wizard + 1) ~/ 2,
        cost: slot,
        onShortRest: true,
      ),
    if (slot != null && slot <= 5 && druid >= 6 && land)
      (
        counter: naturalRecoveryResource,
        budget: (druid + 1) ~/ 2,
        cost: slot,
        onShortRest: true,
      ),
    if (pact && level('warlock') >= 2)
      (
        counter: magicalCunningResource,
        // Half the Pact slots they have, rounded up.
        budget: ((state.resources[key] ?? 0) + 1) ~/ 2,
        cost: 1,
        onShortRest: false,
      ),
    if (key == sorceryPointsResource && level('sorcerer') >= 5)
      (
        counter: sorcerousRestorationResource,
        budget: level('sorcerer') ~/ 2,
        cost: 1,
        onShortRest: true,
      ),
    if (key == focusPointsResource && level('monk') >= 2)
      (
        counter: uncannyMetabolismResource,
        budget: level('monk'),
        cost: 1,
        onShortRest: false,
      ),
  ];
}

/// [before] after a restore of [amount] of [key], by a feature of [sheet]
/// that the [action] names or that a short rest taken this turn
/// ([shortRest]) brings. [used] keeps what each feature has given this turn.
/// Null when none of it was spent. Throws a [RestRejection] when nothing
/// may give it back.
({MechanicalState state, int regained})? featureRestore(
  MechanicalCharacter before,
  String key,
  int amount, {
  required CharacterSheet? sheet,
  required String action,
  required bool shortRest,
  required Map<String, int> used,
}) {
  final state = before.state;
  final spent = state.resourcesSpent[key] ?? 0;
  if (spent == 0) return null;
  final said = action.toLowerCase().replaceAll(RegExp(r'[\s_-]+'), ' ');
  if (sheet != null) {
    for (final feature in _features(key, sheet, state)) {
      if (!(feature.onShortRest && shortRest) &&
          !said.contains(feature.counter.replaceAll('_', ' '))) {
        continue;
      }
      final turn = '${before.characterId}:${feature.counter}';
      final counted = state.resources.containsKey(feature.counter);
      // Once a long rest; a card saved before this was counted has no
      // count to hold it to.
      if (counted &&
          !used.containsKey(turn) &&
          (state.remainingResources[feature.counter] ?? 0) < 1) {
        continue;
      }
      final left = feature.budget - (used[turn] ?? 0);
      final regained = math.min(math.min(amount, spent), left ~/ feature.cost);
      if (regained < 1) continue;
      var after = restoreResource(state, key, regained);
      if (counted && !used.containsKey(turn)) {
        after = spendResource(after, feature.counter, 1);
      }
      used[turn] = (used[turn] ?? 0) + regained * feature.cost;
      return (state: after, regained: regained);
    }
  }
  throw const RestRejection('nothing the character has gives it back');
}
