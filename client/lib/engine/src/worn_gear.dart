/// What a character wears and holds now. The sheet says what they start
/// with; a story in which they take their mail off keeps that with their state
/// in the campaign ([MechanicalState.gearWorn]), so the sheet is not edited and
/// Undo puts it back on.
///
/// Every reader of `equipped` in play goes through [wornSheet]: armor class,
/// disadvantage on Stealth, the weapon an attack is made with, the prompt's
/// Sheet line and the Characters view. The SRD 5.2.1 says how long armor takes
/// to put on or take off (`equipment.md`, Armor); whether there was time is the
/// story's to say.
library;

import 'dart:math' show max;

import 'character_sheet.dart';
import 'errors.dart' show InvalidInputError;
import 'inventory.dart' show parseItem;
import 'models.dart';
import 'py_text.dart';
import 'sheet_derivation.dart' show deriveSheet, enchantedBase, listedItem;
import 'srd_rules.dart';

/// An item the player's action has a character put on or take in hand ([on]), or
/// take off, put away or set down, as a model said before the narration.
typedef PlannedGear = ({String name, String item, bool on});

/// The most gear changes one action may have.
const maxPlannedGear = 8;

/// The most items [gearRequest] lists as carried for one character.
const _listedItems = 15;

/// Added to a check decision's request when a character has a sheet: how to say
/// that the action changes what someone wears or holds. The story's own reply is
/// mostly silent about it, and this request already reads the action. Each of
/// [characters] has what they have equipped, and what else they carry.
String gearRequest(
  List<({String name, List<String> equipped, List<String> carried})> characters,
) {
  String list(List<String> items) => items.isEmpty
      ? 'nothing'
      : [
          ...items.take(_listedItems),
          if (items.length > _listedItems)
            'and ${items.length - _listedItems} more',
        ].join(', ');
  return 'Also add to the same JSON object "gear": [{"name": "<character>", "item": "<item, as listed>", "on": true or false}], one for each item the action has a character put on or take in hand (true), or take off, put away, set down or hand over (false), and [] otherwise. '
      'Using, showing, mending or talking about an item changes nothing.\n'
      '${[for (final one in characters) '${one.name} has equipped: ${list(one.equipped)}. Also carries: ${list(one.carried)}.'].join('\n')}';
}

/// What the player and the narration are told of [name] putting [item] on or
/// taking it off.
String gearLine(String name, String item, {required bool on}) => on
    ? '$name now has $item equipped.'
    : '$name no longer has $item equipped.';

/// What the narration is told of the gear changes in [lines].
String gearInstruction(List<String> lines) =>
    '[gear]\n${lines.join('\n')}\n'
    'The engine has recorded this: narrate it as done, and add no "item_equipped" or "item_unequipped" for it.';

/// The name [MechanicalState.gearWorn] keeps an item under.
String gearKey(String name) =>
    pyStrip(name).toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

/// [state] with [item] worn or held, or not. The latest change is last.
MechanicalState withGear(
  MechanicalState state,
  String item, {
  required bool worn,
}) => state.copyWith({
  'gear_worn': {...state.gearWorn}
    ..remove(gearKey(item))
    ..[gearKey(item)] = worn,
});

/// [state] without what the story said of [items], by [gearKey]: the sheet
/// decides again.
MechanicalState withoutGear(MechanicalState state, Set<String> items) {
  final left = {
    for (final MapEntry(:key, :value) in state.gearWorn.entries)
      if (!items.contains(key)) key: value,
  };
  return state.copyWith({'gear_worn': left.isEmpty ? null : left});
}

/// The items [sheet] has equipped, by [gearKey].
Set<String> equippedIn(CharacterSheet? sheet) => {
  for (final item in sheet?.equipment ?? const <SheetItem>[])
    if (item.equipped) gearKey(item.name),
};

/// The items whose `equipped` differs between [before] and [after], by
/// [gearKey]: those the player changed by hand.
Set<String> changedGear(CharacterSheet? before, CharacterSheet? after) {
  final was = equippedIn(before);
  final now = equippedIn(after);
  return {...was.difference(now), ...now.difference(was)};
}

/// [sheet] with `equipped` as the story left it in [state]; [sheet] itself when
/// the story has changed none.
///
/// Something the story gave the character and they put on is added, as the
/// item of [rules] with that name. With [rules], armor or a shield put on
/// takes the place of the one worn before, and an armor class the player set
/// by hand moves by what the change is worth.
CharacterSheet wornSheet(
  CharacterSheet sheet,
  MechanicalState? state, {
  SrdRules? rules,
}) {
  final changes = state?.gearWorn ?? const <String, bool>{};
  if (changes.isEmpty) return sheet;
  final carried = {
    for (final entry in state!.inventory)
      gearKey(parseItem(entry).name): parseItem(entry).name,
  };
  final listed = {for (final item in sheet.equipment) gearKey(item.name)};
  final items = [
    // The latest first, so it is the one kept below.
    for (final MapEntry(:key, :value) in changes.entries.toList().reversed)
      if (value)
        if (listed.contains(key))
          ...sheet.equipment.where((item) => gearKey(item.name) == key)
        else if (carried[key] case final name?)
          SheetItem.raw({
            'item':
                rules?.items
                    .where((item) => gearKey(item.name) == key)
                    .firstOrNull
                    ?.key ??
                (rules == null ? null : enchantedBase(name, rules)?.key),
            'name': name,
            'quantity': 1,
            'equipped': true,
          }),
    for (final item in sheet.equipment)
      if (changes[gearKey(item.name)] != true) item,
  ];
  var armored = false;
  var shielded = false;
  bool worn(SheetItem item) {
    if (!(changes[gearKey(item.name)] ?? item.equipped)) return false;
    final armor = rules == null ? null : listedItem(item, rules)?.armor;
    if (armor == null) return true;
    if (armor.isShield ? shielded : armored) return false;
    armor.isShield ? shielded = true : armored = true;
    return true;
  }

  final now = CharacterSheet.raw({
    ...sheet.json,
    'equipment': [
      for (final item in items) {...item.json, 'equipped': worn(item)},
    ],
  });
  final byHand = sheet.overrides['armor_class'];
  if (byHand == null || rules == null) return now;
  final change = armorClassChange(sheet, now, rules);
  return CharacterSheet.raw({
    ...now.json,
    'overrides': {...sheet.overrides, 'armor_class': max(0, byHand + change)},
  });
}

/// How much higher the armor class is with what is worn in [now] than in
/// [sheet]. A number the player set by hand moves by the same amount. 0 when
/// the rules cannot work either out.
int armorClassChange(CharacterSheet sheet, CharacterSheet now, SrdRules rules) {
  if (identical(sheet, now)) return 0;
  try {
    return deriveSheet(now, rules).derived['armor_class']! -
        deriveSheet(sheet, rules).derived['armor_class']!;
  } on InvalidInputError {
    return 0;
  }
}
