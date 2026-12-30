/// What Shield of Faith, Mage Armor and Barkskin do to an armor class (#1134,
/// SRD 5.2.1 `spells.md`). As with Bless, the engine knows of one from the
/// timer it put on with the spell's mark, so a spell the story only speaks of
/// changes nothing.
library;

import 'dart:math' as math;

import 'concentration.dart' show comesFrom;
import 'condition_timers.dart' show timesCondition, withTimers;
import 'models.dart';
import 'sheet_derivation.dart' show SheetStats;

const shieldedCondition = 'shielded by faith';
const mageArmoredCondition = 'mage armored';
const barkSkinnedCondition = 'bark-skinned';

/// The Shield spell, up until the start of its caster's next turn.
const shieldRaisedCondition = 'behind a shield spell';
const shieldSpellBonus = 5;

/// The least Barkskin leaves an armor class at.
const _barkskinArmorClass = 17;

Iterable<ConditionTimer> _under(
  MechanicalState state,
  String condition,
  String spell,
) => state.conditionTimers.where(
  (timer) =>
      timer.condition == condition &&
      comesFrom(timer.from ?? '', spell) &&
      state.conditions.any((text) => timesCondition(timer, text)),
);

/// The armor class [base] is under the spells on [state].
int armorClassWith(MechanicalState state, int base) {
  var armor = state.conditions.contains(shieldRaisedCondition)
      ? base + shieldSpellBonus
      : base;
  if (state.conditionTimers.isEmpty) return armor;
  final mage = _under(state, mageArmoredCondition, 'Mage Armor').firstOrNull;
  armor += mage?.armorBonus ?? 0;
  if (_under(state, shieldedCondition, 'Shield of Faith').isNotEmpty) {
    armor += 2;
  }
  return _under(state, barkSkinnedCondition, 'Barkskin').isEmpty
      ? armor
      : math.max(armor, _barkskinArmorClass);
}

/// What Mage Armor adds to the armor class of [stats]: its 13 plus Dexterity
/// takes the place of another way of going unarmored, where it is the better.
/// Null for one wearing armor, on whom it cannot be cast.
int? mageArmorBonus(SheetStats stats) {
  int above(String ability) => math.max(0, 3 - (stats.modifiers[ability] ?? 0));
  return switch (stats.armorClassSource) {
    'armor' => null,
    'barbarian-unarmored-defense' => above('constitution'),
    'monk-unarmored-defense' => above('wisdom'),
    'draconic-sorcery' => above('charisma'),
    _ => 3,
  };
}

/// [state] without Mage Armor, which putting on armor ends.
MechanicalState withoutMageArmor(MechanicalState state) {
  final ending = _under(state, mageArmoredCondition, 'Mage Armor').toList();
  if (ending.isEmpty) return state;
  return withTimers(
    state.copyWith({
      'conditions': [
        for (final text in state.conditions)
          if (text.toLowerCase() != mageArmoredCondition) text,
      ],
    }),
    [
      for (final timer in state.conditionTimers)
        if (timer.condition != mageArmoredCondition) timer,
    ],
  );
}
