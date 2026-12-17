/// Items and gold that change during play (#570).
///
/// A character's `inventory` is a list of text entries, as the sheet derives
/// it: an item is its name, with ` (x3)` after it when there are several,
/// and the gold is one `12 GP` entry. The story keeps the list as it leaves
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

/// The `change` that adds to or takes from a character's gold: its `amount`
/// is positive to gain and negative to spend or lose.
const goldChangedChange = 'gold_changed';

/// The changes this file applies, beside `MechanicalChangeType.values`.
const inventoryChangeTypes = [
  itemGainedChange,
  itemUsedChange,
  itemLostChange,
  goldChangedChange,
];

/// The most of one item a proposal may give or take.
const maxItemChange = 99;

/// The most gold a proposal may give or take.
const maxGoldChange = 100000;

/// The most entries (items and gold) a character carries.
const maxInventoryEntries = 100;

/// The longest item name a proposal may give.
const maxItemNameLength = 100;

/// An item or gold change the engine refuses; [problem] never holds the
/// model's own text.
class InventoryRejection extends ProposalRejection {
  const InventoryRejection(super.problem);
}

final _gold = RegExp(r'^(\d+) GP$');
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

/// Whether [entry] is the gold entry.
bool isGoldEntry(String entry) => _gold.hasMatch(pyStrip(entry));

/// The gold [state] carries, adding up its gold entries.
int goldOf(MechanicalState state) => state.inventory.fold(0, (sum, entry) {
      final match = _gold.firstMatch(pyStrip(entry));
      return match == null ? sum : sum + int.parse(match.group(1)!);
    });

/// [state]'s inventory entries that are items, in order.
List<String> itemsOf(MechanicalState state) => [
      for (final entry in state.inventory)
        if (pyStrip(entry).isNotEmpty && !isGoldEntry(entry)) entry,
    ];

/// [state] with [items] and then [gold] as its inventory: one gold entry,
/// left out at 0, as the sheet derives it.
MechanicalState _withInventory(
        MechanicalState state, List<String> items, int gold) =>
    state.copyWith({
      'inventory': [...items, if (gold > 0) '$gold GP'],
    });

String _plain(String text) =>
    pyStrip(text).toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

/// Whether [name] is fit to be an item: not empty, not too long, and not
/// gold.
bool isItemName(String name) {
  final text = pyStrip(name);
  return text.isNotEmpty &&
      text.length <= maxItemNameLength &&
      !isGoldEntry(text) &&
      !_quantity.hasMatch(text);
}

/// [state] with [amount] of [name] more. An item already carried, by the
/// same name without regard to case, has its quantity raised. Throws an
/// [InventoryRejection] when the character carries too many things.
MechanicalState addItem(MechanicalState state, String name, int amount) {
  final items = itemsOf(state);
  final wanted = _plain(name);
  final index =
      items.indexWhere((entry) => _plain(parseItem(entry).name) == wanted);
  if (index >= 0) {
    final held = parseItem(items[index]);
    items[index] = itemEntry(held.name, held.quantity + amount);
  } else {
    if (state.inventory.length >= maxInventoryEntries) {
      throw const InventoryRejection('the character carries too many things');
    }
    items.add(itemEntry(pyStrip(name), amount));
  }
  return _withInventory(state, items, goldOf(state));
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
  return _withInventory(state, items, goldOf(state));
}

/// [state] with its gold raised by [change], or lowered when it is
/// negative. Throws an [InventoryRejection] when the character has less than
/// that to spend.
MechanicalState changeGold(MechanicalState state, int change) {
  final gold = goldOf(state) + change;
  if (gold < 0) {
    throw const InventoryRejection('the character has too little gold');
  }
  return _withInventory(state, itemsOf(state), gold);
}
