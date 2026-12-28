/// Rage, Action Surge and Divine Smite, the class features a character
/// chooses to use in a fight (#1132), per SRD 5.2.1 (`classes.md`; the
/// spell Divine Smite in `spells.md`). `rollRound` rolls them.
///
/// AzeRPG's own: a Rage lasts until the fight ends or the character goes
/// down, where the SRD has it kept up turn by turn for up to 10 minutes.
///
/// The backend has no counterpart (ADR-009), so this has no parity fixtures.
library;

import 'character_sheet.dart';
import 'class_resources.dart';
import 'models.dart';
import 'sheet_derivation.dart'
    show pactSlotResourcePrefix, spellSlotResourcePrefix;
import 'srd_rules.dart';
import 'rests.dart' show resourceKey;
import 'turn_mechanics.dart' show MechanicalCharacter;

/// The powers, by the names the models and the use menu give them.
const ragePower = 'rage';
const actionSurgePower = 'action surge';
const divineSmitePower = 'divine smite';
const classPowers = [ragePower, actionSurgePower, divineSmitePower];

/// The condition of one who rages. The engine alone gives it.
const ragingCondition = 'raging';

/// Someone using a power this turn; [picked] is set when the player chose it
/// from the use menu.
typedef PlannedPower = ({String name, String power});

/// Whether [state] is raging.
bool isRaging(MechanicalState state) =>
    state.conditions.any((one) => one.trim().toLowerCase() == ragingCondition);

/// The damage a Rage adds at barbarian [level].
int rageDamage(int level) => level >= 16
    ? 4
    : level >= 9
    ? 3
    : 2;

/// [sheet]'s levels in the class [key].
int classLevel(CharacterSheet? sheet, String key) {
  for (final one in sheet?.classes ?? const []) {
    if (one.classKey == key) return one.level;
  }
  return 0;
}

/// The lowest slot of [level] or higher [state] has left, or null.
String? spellSlotFor(MechanicalState state, int level) {
  final left = state.remainingResources;
  for (var at = level; at <= 9; at++) {
    for (final prefix in [spellSlotResourcePrefix, pactSlotResourcePrefix]) {
      if ((left['$prefix$at'] ?? 0) > 0) return '$prefix$at';
    }
  }
  return null;
}

/// Whether [state] has a use of [resource] left. A card saved before uses
/// were counted has none to spend, so it is never out (#1133).
bool _has(MechanicalState state, String resource) {
  final key = resourceKey(state, resource);
  return key == null || (state.remainingResources[key] ?? 0) > 0;
}

/// What a Divine Smite of [state] is paid with: the free daily one, or else
/// the lowest spell slot; null with neither.
String? smiteCost(MechanicalState state) {
  final free = resourceKey(state, divineSmiteResource);
  if (free != null && (state.remainingResources[free] ?? 0) > 0) return free;
  return spellSlotFor(state, 1);
}

bool _heavilyArmored(CharacterSheet sheet, SrdRules? rules) =>
    sheet.equipment.any(
      (item) =>
          item.equipped &&
          item.item != null &&
          rules?.item(item.item!)?.armor?.category == 'heavy',
    );

/// The powers [who], with [sheet], could use now.
List<String> powersOf(
  MechanicalCharacter who,
  CharacterSheet? sheet,
  SrdRules? rules,
) {
  if (sheet == null || who.creature) return const [];
  final state = who.state;
  final raging = isRaging(state);
  return [
    if (classLevel(sheet, 'barbarian') > 0 &&
        !raging &&
        !_heavilyArmored(sheet, rules) &&
        _has(state, rageResource))
      ragePower,
    if (classLevel(sheet, 'fighter') >= 2 && _has(state, actionSurgeResource))
      actionSurgePower,
    // A spell, which one who rages cannot cast.
    if (classLevel(sheet, 'paladin') >= 2 &&
        !raging &&
        smiteCost(state) != null)
      divineSmitePower,
  ];
}

/// Asks the check decision who uses which of the powers in [held], by name.
String powerRequest(Map<String, List<String>> held) =>
    'Class powers: also add "powers": [{"who": "<name>", "power": "<power>"}] for each power below the action says its owner uses now, such as flying into a rage or striking with holy light. Never add one the action does not say, even when it would help. Attacking, attacking twice, anger or a prayer alone is not a use. Use [] for none. '
    '${[for (final MapEntry(:key, :value) in held.entries) '$key can use: ${value.join(', ')}.'].join(' ')}';
