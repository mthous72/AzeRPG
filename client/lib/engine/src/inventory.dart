/// Items and money that change during play (#570, #1275).
///
/// A character's `inventory` is a list of text entries, as the sheet derives
/// it: an item is its name, with ` (x3)` after it when there are several,
/// and money is one entry a coin, such as `12 GP`, `6 SP` and `5 CP`. The
/// story keeps the list as it leaves
/// it (see `storyTrackedMechanicalKeys`), so no new field is stored.
library;

import 'models.dart';
import 'proposal_applier.dart';
import 'py_text.dart';

/// The `change` of a `mechanical_change` proposal that gives a character an
/// item.
const itemGainedChange = 'item_gained';

/// The `change` that uses an item up, such as a potion or ammunition.
const itemUsedChange = 'item_used';

/// The `change` that takes an item away: given, sold, dropped or stolen.
const itemLostChange = 'item_lost';

/// The `change` that puts an item on or takes it in hand.
const itemEquippedChange = 'item_equipped';

/// The `change` that takes an item off, puts it away or sets it down. The
/// character still has it.
const itemUnequippedChange = 'item_unequipped';

/// The `change` that adds to or takes from a character's money: its `amount`
/// is positive to gain and negative to spend or lose, in its `coin`, or in
/// gold when it names none.
const goldChangedChange = 'gold_changed';

/// The changes this file applies, beside `MechanicalChangeType.values`.
const inventoryChangeTypes = [
  itemGainedChange,
  itemUsedChange,
  itemLostChange,
  itemEquippedChange,
  itemUnequippedChange,
  goldChangedChange,
];

/// The most of one item a proposal may give or take.
const maxItemChange = 99;

/// The most coins a proposal may give or take.
const maxCoinChange = 100000;

/// A coin a change is counted in: how it is written and what it is worth.
typedef Coin = ({String short, int copper});

/// The coins of the SRD 5.2.1 Coin Values table (`equipment.md`), by the
/// words a proposal may name one with.
const _coins = <String, Coin>{
  'copper': (short: 'CP', copper: 1),
  'cp': (short: 'CP', copper: 1),
  'silver': (short: 'SP', copper: 10),
  'sp': (short: 'SP', copper: 10),
  'electrum': (short: 'EP', copper: 50),
  'ep': (short: 'EP', copper: 50),
  'gold': (short: 'GP', copper: 100),
  'gp': (short: 'GP', copper: 100),
  'platinum': (short: 'PP', copper: 1000),
  'pp': (short: 'PP', copper: 1000),
};

/// The coin [named] names, gold when it is null, or null when it names none.
/// `Silver`, `silvers` and `silver pieces` all name silver.
Coin? coinNamed(Object? named) {
  if (named == null) return _coins['gold'];
  if (named is! String) return null;
  final word = pyStrip(named)
      .toLowerCase()
      .replaceFirst(RegExp(r'\s+pieces?$'), '')
      .replaceFirst(RegExp(r'(?<=\w{3})s$'), '');
  return _coins[word];
}

/// The most entries (items and money) a character carries.
const maxInventoryEntries = 100;

/// The longest item name a proposal may give.
const maxItemNameLength = 100;

/// An item or money change the engine refuses; [problem] never holds the
/// model's own text.
class InventoryRejection extends ProposalRejection {
  const InventoryRejection(super.problem);
}

final _money = RegExp(r'^(\d+) (GP|SP|CP)$');
final _quantity = RegExp(r'^(.*?)\s*\(x(\d+)\)$');

/// An item entry's name and how many there are: `Arrows (x20)` is `Arrows`
/// and 20.
({String name, int quantity}) parseItem(String entry) {
  final text = pyStrip(entry);
  final match = _quantity.firstMatch(text);
  if (match == null) return (name: text, quantity: 1);
  return (name: pyStrip(match.group(1)!), quantity: int.parse(match.group(2)!));
}

/// An item's entry: its name, with the quantity when there are several.
String itemEntry(String name, int quantity) =>
    quantity > 1 ? '$name (x$quantity)' : name;

/// Whether [entry] is money: one coin's entry.
bool isMoneyEntry(String entry) => _money.hasMatch(pyStrip(entry));

/// The money [state] carries, in copper pieces, adding up its entries.
int copperOf(MechanicalState state) => state.inventory.fold(0, (sum, entry) {
  final match = _money.firstMatch(pyStrip(entry));
  return match == null
      ? sum
      : sum + int.parse(match.group(1)!) * coinNamed(match.group(2))!.copper;
});

/// [copper] as the fewest gold, silver and copper pieces, one entry a coin,
/// leaving out a coin there is none of. The SRD has no rule for making change:
/// AzeRPG's own is that it is made freely.
List<String> moneyEntries(int copper) => [
  if (copper >= 100) '${copper ~/ 100} GP',
  if (copper % 100 >= 10) '${copper % 100 ~/ 10} SP',
  if (copper % 10 > 0) '${copper % 10} CP',
];

/// [copper] pieces' worth of money as a player reads it, such as
/// `7 GP 6 SP 5 CP`; empty with none.
String moneyText(int copper) => moneyEntries(copper).join(' ');

/// [copper] pieces' worth of money as a sheet's coin fields, exchanged to the
/// fewest coins. A silver or copper of none is left out.
Map<String, int?> sheetCoins(int copper) => {
  'gold': copper ~/ 100,
  'silver': copper % 100 >= 10 ? copper % 100 ~/ 10 : null,
  'copper': copper % 10 > 0 ? copper % 10 : null,
};

/// [state]'s inventory entries that are items, in order.
List<String> itemsOf(MechanicalState state) => [
  for (final entry in state.inventory)
    if (pyStrip(entry).isNotEmpty && !isMoneyEntry(entry)) entry,
];

/// [state] with [items] and then [copper] pieces' worth of money as its
/// inventory.
MechanicalState _withInventory(
  MechanicalState state,
  List<String> items,
  int copper,
) => state.copyWith({
  'inventory': [...items, ...moneyEntries(copper)],
});

String _plain(String text) =>
    pyStrip(text).toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

/// Whether [name] is fit to be an item: not empty, not too long, and not
/// money.
bool isItemName(String name) {
  final text = pyStrip(name);
  return text.isNotEmpty &&
      text.length <= maxItemNameLength &&
      !isMoneyEntry(text) &&
      !_quantity.hasMatch(text);
}

/// [state] with [amount] of [name] more. An item already carried, by the
/// same name without regard to case, has its quantity raised. Throws an
/// [InventoryRejection] when the character carries too many things.
MechanicalState addItem(MechanicalState state, String name, int amount) {
  final items = itemsOf(state);
  final wanted = _plain(name);
  final index = items.indexWhere(
    (entry) => _plain(parseItem(entry).name) == wanted,
  );
  if (index >= 0) {
    final held = parseItem(items[index]);
    items[index] = itemEntry(held.name, held.quantity + amount);
  } else {
    if (state.inventory.length >= maxInventoryEntries) {
      throw const InventoryRejection('the character carries too many things');
    }
    items.add(itemEntry(pyStrip(name), amount));
  }
  return _withInventory(state, items, copperOf(state));
}

final _bundle = RegExp(r'\s*\((\d+)\)');
final _enchanted = RegExp(r'^\+[1-3]\s+|,?\s*\+[1-3](?=\s*(\(|$))');
final _projectile = RegExp(
  r'(?:^|\s)(arrow|bolt|needle|bullet)s?(?:, (?:sling|firearm))?$',
);
final _bundled = RegExp(r'^(quiver|bundle|sheaf|pouch|bag|case) of ');
final _notAmmunition = RegExp(r'^case,|\b(scroll|wand|spell)\b|bolt of ');

/// What a piece of the item [name] is ammunition as (`arrow`, `bolt`,
/// `bullet` or `needle`) and how many pieces one of it is, or null: the SRD
/// sells `Arrows (20)`, and a quiver or bundle of them counts as 20 too.
({String kind, int each})? ammunitionOf(String name) {
  var text = _plain(name);
  if (_notAmmunition.hasMatch(text)) return null;
  final counted = _bundle.firstMatch(text);
  text = text.replaceFirst(_bundle, '').replaceAll(_enchanted, '').trim();
  final kind = _projectile.firstMatch(text)?.group(1);
  if (kind == null) return null;
  return (
    kind: kind,
    each: counted != null
        ? int.parse(counted.group(1)!)
        : _bundled.hasMatch(text)
        ? 20
        : 1,
  );
}

/// The pieces of ammunition of [kind] [state] carries.
int ammunitionLeft(MechanicalState state, String kind) {
  var left = 0;
  for (final entry in itemsOf(state)) {
    final item = parseItem(entry);
    final found = ammunitionOf(item.name);
    if (found?.kind == kind) left += found!.each * item.quantity;
  }
  return left;
}

/// [state] with one piece of ammunition of [kind] fired, and the name one
/// such piece has; null when there is none. Magic pieces are kept to last.
({MechanicalState state, String name})? fireAmmunition(
  MechanicalState state,
  String kind,
) {
  final items = itemsOf(state);
  bool magic(int at) => _enchanted.hasMatch(_plain(parseItem(items[at]).name));
  final held = [
    for (var at = 0; at < items.length; at++)
      if (ammunitionOf(parseItem(items[at]).name)?.kind == kind) at,
  ];
  if (held.isEmpty) return null;
  final at = held.where((at) => !magic(at)).firstOrNull ?? held.first;
  final item = parseItem(items[at]);
  final each = ammunitionOf(item.name)!.each;
  // A bundle is opened: what is left of it is counted by the piece.
  final name = each > 1
      ? pyStrip(item.name.replaceFirst(_bundle, ''))
      : item.name;
  final left = each * item.quantity - 1;
  if (left > 0) {
    items[at] = itemEntry(name, left);
  } else {
    items.removeAt(at);
  }
  return (state: _withInventory(state, items, copperOf(state)), name: name);
}

/// The index in [items] of the one [named] names: the same name without
/// regard to case, else the only one whose name holds it or is held by it.
/// Throws an [InventoryRejection] when it names none, or more than one.
int _find(List<String> items, String named) {
  final wanted = _plain(named);
  final names = [for (final entry in items) _plain(parseItem(entry).name)];
  final exact = names.indexOf(wanted);
  if (exact >= 0) return exact;
  final near = [
    for (final (i, name) in names.indexed)
      if (name.contains(wanted) || wanted.contains(name)) i,
  ];
  if (near.isEmpty) {
    throw const InventoryRejection('the character does not have it');
  }
  if (near.length > 1) {
    throw const InventoryRejection('it names more than one item');
  }
  return near.single;
}

/// The name of the item [named] names in [state], as the character carries
/// it. Throws an [InventoryRejection] like [removeItem].
String carriedName(MechanicalState state, String named) {
  final items = itemsOf(state);
  return parseItem(items[_find(items, named)]).name;
}

/// [state] with [amount] of the item [named] names taken away; the entry
/// goes when none is left. Throws an [InventoryRejection] when the character
/// has no such item, or fewer than [amount].
MechanicalState removeItem(MechanicalState state, String named, int amount) {
  final items = itemsOf(state);
  final index = _find(items, named);
  final held = parseItem(items[index]);
  if (held.quantity < amount) {
    throw const InventoryRejection('the character has too few of it');
  }
  if (held.quantity == amount) {
    items.removeAt(index);
  } else {
    items[index] = itemEntry(held.name, held.quantity - amount);
  }
  return _withInventory(state, items, copperOf(state));
}

/// [state] with [copper] pieces' worth of money more, or less when it is
/// negative. Throws an [InventoryRejection] when the character has less than
/// that to spend.
MechanicalState changeMoney(MechanicalState state, int copper) {
  final total = copperOf(state) + copper;
  if (total < 0) {
    throw const InventoryRejection('the character has too little money');
  }
  return _withInventory(state, itemsOf(state), total);
}
