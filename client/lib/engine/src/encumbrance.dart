/// Encumbrance (#1135), an engine rule that is off by default: what a
/// character carries against their carrying capacity (SRD 5.2.1,
/// `rules-glossary.md`, Carrying Capacity; `equipment.md`, Coins and Armor,
/// Strength).
///
/// AzeRPG's own: the SRD's Speed of 5 feet, which it gives for dragging more
/// than can be carried, is used for carrying more too. Speed is told to the
/// player and the story; no roll uses it. An item the rules do not list, such
/// as most magic items, weighs nothing.
///
/// The backend has no counterpart (ADR-009), so this has no parity fixtures.
library;

import 'character_sheet.dart';
import 'inventory.dart';
import 'models.dart';
import 'sheet_derivation.dart' show listedItem;
import 'srd_rules.dart';

const _coinsAPound = 50;

/// The weight in pounds of what [state] carries, coins included.
double carriedWeight(MechanicalState state, SrdRules rules) {
  var pounds = 0.0;
  for (final entry in itemsOf(state)) {
    final (:name, :quantity) = parseItem(entry);
    final listed = listedItem(
      SheetItem.raw({
        'item': rules.items
            .where((item) => item.name.toLowerCase() == name.toLowerCase())
            .firstOrNull
            ?.key,
        'name': name,
        'quantity': quantity,
        'equipped': false,
      }),
      rules,
    );
    if (listed != null) {
      pounds += listed.weight * quantity;
      continue;
    }
    // A piece of an opened bundle of ammunition weighs its share of it.
    final loose = ammunitionOf(name);
    if (loose == null) continue;
    final bundle = rules.items
        .where((item) => ammunitionOf(item.name)?.kind == loose.kind)
        .firstOrNull;
    if (bundle != null) {
      pounds +=
          bundle.weight /
          ammunitionOf(bundle.name)!.each *
          loose.each *
          quantity;
    }
  }
  final coins = state.inventory
      .where(isMoneyEntry)
      .fold(0, (sum, entry) => sum + int.parse(entry.trim().split(' ').first));
  return pounds + coins / _coinsAPound;
}

/// The most [state] can carry, in pounds, or null without a Strength score:
/// 15 times it, and twice that with Powerful Build.
int? carryingCapacity(
  MechanicalState state,
  CharacterSheet sheet,
  SrdRules rules,
) {
  final strength = state.abilityScores?.json['strength'] as int?;
  if (strength == null) return null;
  final powerful =
      rules.speciesNamed(sheet.species)?.traits.contains('Powerful Build') ??
      false;
  return strength * (powerful ? 30 : 15);
}

/// What encumbrance does to a character now: how much slower they are, and why
/// in words; [sheet] is as it is worn.
({int? speed, int slower, List<String> notes}) encumbrance(
  MechanicalState state,
  CharacterSheet sheet,
  SrdRules rules,
) {
  final notes = <String>[];
  int? speed;
  var slower = 0;
  final strength = state.abilityScores?.json['strength'] as int?;
  if (strength != null) {
    for (final item in sheet.equipment) {
      if (!item.equipped) continue;
      final needs = listedItem(item, rules)?.armor?.strength;
      if (needs != null && strength < needs) {
        slower = 10;
        notes.add('${item.name} needs Strength $needs: Speed 10 ft. less');
      }
    }
  }
  if (carryingCapacity(state, sheet, rules) case final most?) {
    final pounds = carriedWeight(state, rules);
    if (pounds > most) {
      speed = 5;
      notes.add('over carrying capacity: Speed 5 ft.');
    }
  }
  return (speed: speed, slower: slower, notes: notes);
}
