/// Attunement, the protection items and charges (#1135), per the SRD 5.2.1
/// (`equipment.md`, Attunement; `magic-items.md`, Charges and each item).
///
/// AzeRPG's own: an attuned item counts as worn until the story takes it off,
/// the protection items are not told apart by where they are worn, and charges
/// come back at a long rest, where the SRD has dawn. The other magic items of
/// the SRD are not listed here.
///
/// The backend has no counterpart (ADR-009), so this has no parity fixtures.
library;

import 'character_sheet.dart';
import 'check_decision.dart' show checkSeed;
import 'inventory.dart';
import 'models.dart';
import 'py_random.dart';
import 'sheet_derivation.dart' show listedItem;
import 'srd_rules.dart';
import 'turn_mechanics.dart' show MechanicalCharacter;
import 'worn_gear.dart' show gearKey;

/// The most magic items anyone is attuned to at once.
const maxAttuned = 3;

/// One magic item the engine knows: what attuning takes, what it adds and the
/// [charges] it holds.
class MagicItem {
  const MagicItem(
    this.name, {
    this.attunement = false,
    this.classes = const {},
    this.armorClass = 0,
    this.saves = 0,
    this.unarmoredOnly = false,
    this.charges,
    this.regains = 0,
    this.crumbles = true,
  });

  final String name;
  final bool attunement;

  /// The classes that can attune to it; empty for anyone.
  final Set<String> classes;
  final int armorClass;
  final int saves;

  /// Whether its armor class needs no armor and no Shield.
  final bool unarmoredOnly;
  final int? charges;

  /// It gets back 1d6 and this many charges.
  final int regains;

  /// Whether it may be destroyed with its last charge.
  final bool crumbles;
}

const wandOfMagicMissiles = MagicItem(
  'Wand of Magic Missiles',
  charges: 7,
  regains: 1,
);

const staffOfHealing = MagicItem(
  'Staff of Healing',
  attunement: true,
  classes: {'bard', 'cleric', 'druid'},
  charges: 10,
  regains: 4,
);

/// Its one charge is its use until the next dawn (#1376).
const pearlOfPower = MagicItem(
  'Pearl of Power',
  attunement: true,
  classes: {
    'bard',
    'cleric',
    'druid',
    'paladin',
    'ranger',
    'sorcerer',
    'warlock',
    'wizard',
  },
  charges: 1,
  crumbles: false,
);

const magicItems = [
  MagicItem('Cloak of Protection', attunement: true, armorClass: 1, saves: 1),
  MagicItem('Ring of Protection', attunement: true, armorClass: 1, saves: 1),
  MagicItem(
    'Bracers of Defense',
    attunement: true,
    armorClass: 2,
    unarmoredOnly: true,
  ),
  wandOfMagicMissiles,
  staffOfHealing,
  pearlOfPower,
];

MagicItem? magicItem(String name) =>
    magicItems.where((one) => gearKey(one.name) == gearKey(name)).firstOrNull;

/// The names of what [state] carries, by [gearKey].
Map<String, String> _carried(MechanicalState state) => {
  for (final entry in itemsOf(state))
    gearKey(parseItem(entry).name): parseItem(entry).name,
};

/// Whether [state] carries [item].
bool carries(MechanicalState state, MagicItem item) =>
    _carried(state).containsKey(gearKey(item.name));

/// What [state] is attuned to and still carries, by the names it carries.
List<String> attunedItems(MechanicalState state) {
  if (state.attuned.isEmpty) return const [];
  final carried = _carried(state);
  return [for (final key in state.attuned) ?carried[key]];
}

/// The attuned items of [state] that are worn.
List<MagicItem> _worn(MechanicalState state) => [
  for (final name in attunedItems(state))
    if (state.gearWorn[gearKey(name)] != false) ?magicItem(name),
];

/// What the attuned items of [state] add to each saving throw.
int itemSaveBonus(MechanicalState state) =>
    _worn(state).fold(0, (sum, one) => sum + one.saves);

/// What the attuned items of [state] add to its armor class, when it wears
/// what [sheet] says.
int itemArmorBonus(
  MechanicalState state,
  CharacterSheet? sheet,
  SrdRules? rules,
) {
  final armored =
      rules != null &&
      (sheet?.equipment.any(
            (item) => item.equipped && listedItem(item, rules)?.armor != null,
          ) ??
          false);
  return _worn(state).fold(
    0,
    (sum, one) => one.unarmoredOnly && armored ? sum : sum + one.armorClass,
  );
}

/// The charges [item] has left as [state] carries it.
int chargesLeft(MechanicalState state, MagicItem item) =>
    (item.charges ?? 0) - (state.chargesSpent[gearKey(item.name)] ?? 0);

/// [state] with one charge of [item] spent. The last one is followed by a d20:
/// on a 1 the item is destroyed.
({MechanicalState state, bool destroyed}) spendCharge(
  MechanicalState state,
  MagicItem item, {
  required String seed,
}) {
  final key = gearKey(item.name);
  final left = chargesLeft(state, item);
  if (left < 1) return (state: state, destroyed: false);
  var after = state.copyWith({
    'charges_spent': {
      ...state.chargesSpent,
      key: (item.charges ?? 0) - left + 1,
    },
  });
  if (!item.crumbles ||
      left > 1 ||
      PyRandom(checkSeed('$seed:charge:$key')).randint(1, 20) != 1) {
    return (state: after, destroyed: false);
  }
  final name = _carried(after)[key];
  if (name != null) after = removeItem(after, name, 1);
  return (state: after, destroyed: true);
}

/// [state] with the charges a day gives back.
MechanicalState rechargeItems(MechanicalState state, {required String seed}) {
  if (state.chargesSpent.isEmpty) return state;
  final left = <String, int>{};
  for (final MapEntry(:key, :value) in state.chargesSpent.entries) {
    final item = magicItem(key);
    if (item == null) continue;
    final back = PyRandom(checkSeed('$seed:$key')).randint(1, 6) + item.regains;
    if (value > back) left[key] = value - back;
  }
  return state.copyWith({'charges_spent': left.isEmpty ? null : left});
}

/// Someone attuning to an item, or ending it, as a model said before the
/// narration.
typedef PlannedAttunement = ({String name, String item, bool on});

/// What [who] could attune to and what they are attuned to, or null when
/// there is nothing to ask about.
({String name, List<String> can, List<String> attuned})? attunementChoices(
  MechanicalCharacter who,
) {
  final attuned = attunedItems(who.state);
  final can = [
    for (final name in _carried(who.state).values)
      if (magicItem(name)?.attunement == true &&
          !who.state.attuned.contains(gearKey(name)))
        name,
  ];
  return can.isEmpty && attuned.isEmpty
      ? null
      : (name: who.name, can: can, attuned: attuned);
}

final _attuningWords = RegExp(
  r'\b(attun\w*|bond(s|ed|ing)?|meditat\w*|(short )?rest(s|ed|ing)?(?! of\b))\b',
  caseSensitive: false,
);

/// Whether [action] says enough to attune to something: it speaks of
/// attuning, bonding, meditating or resting. A model's word alone is not
/// taken, as some read putting an item on as attuning to it. AzeRPG's own, and
/// English only.
bool saysAttuning(String action) => _attuningWords.hasMatch(action);

/// Added to a check decision's request: how to say that the action attunes.
String attunementRequest(
  List<({String name, List<String> can, List<String> attuned})> characters,
) {
  String list(List<String> items) =>
      items.isEmpty ? 'nothing' : items.join(', ');
  return 'Magic items: also add "attune": [{"who": "<name>", "item": "<item, as listed>", "on": true or false}], one for each item the action says its owner spends a short rest attuning to (true) or ends the attunement of (false). Finding, wearing, using or talking about an item is not attuning. Putting an item on, or slipping it on to admire it, is not attuning. Use [] otherwise. '
      '${[for (final one in characters) '${one.name} can attune to: ${list(one.can)}. Is attuned to: ${list(one.attuned)}.'].join(' ')}';
}

/// What attuning [who] to [item], or ending it, does: the state after, or null
/// when nothing changes, and the line the player and the story are told.
/// [classes] are the keys of their classes, and [fighting] whether a fight is
/// on, which leaves no time for a short rest.
({MechanicalState? state, String? line}) attune(
  MechanicalCharacter who,
  String item, {
  required bool on,
  required Set<String> classes,
  required bool fighting,
}) {
  final carried = _carried(who.state)[gearKey(item)];
  if (carried == null) return (state: null, line: null);
  final key = gearKey(carried);
  // Those no longer carried are not counted.
  final held = attunedItems(who.state).map(gearKey).toList();
  if (on == held.contains(key)) return (state: null, line: null);
  String? refusal;
  if (on) {
    final known = magicItem(carried);
    if (fighting) {
      refusal = 'there is no time for it in a fight';
    } else if (known != null && !known.attunement) {
      return (state: null, line: null);
    } else if (held.length >= maxAttuned) {
      refusal = 'they are already attuned to $maxAttuned items';
    } else if (known != null &&
        known.classes.isNotEmpty &&
        known.classes.intersection(classes).isEmpty) {
      refusal = 'only a ${known.classes.join(', ')} can';
    }
  }
  if (refusal != null) {
    return (
      state: null,
      line: '${who.name} does not attune to the $carried: $refusal.',
    );
  }
  final after = [
    for (final one in held)
      if (one != key) one,
    if (on) key,
  ];
  var state = who.state.copyWith({'attuned': after.isEmpty ? null : after});
  // Attuning is done with the item on.
  if (on && state.gearWorn[key] == false) {
    state = state.copyWith({
      'gear_worn': {...state.gearWorn, key: true},
    });
  }
  return (
    state: state,
    line: on
        ? '${who.name} spends a short rest with the $carried and is attuned to it.'
        : '${who.name} ends their attunement to the $carried.',
  );
}
