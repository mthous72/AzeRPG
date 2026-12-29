/// Buying and selling listed items without asking the story (#1344), at the
/// prices of the SRD 5.2.1 (`equipment.md`): an item sells for half what it
/// costs. When the shop is open, anywhere outside a fight, is AzeRPG's own.
library;

import 'award_limits.dart';
import 'inventory.dart';
import 'models.dart';
import 'py_text.dart';
import 'srd_rules.dart';

/// One thing the character carries that the shop buys, and what it pays for
/// one, in copper pieces.
typedef ShopSale = ({String name, int quantity, int copper});

/// The shop as one character finds it: their money, what is for sale and
/// what of theirs can be sold.
typedef ShopView = ({int purse, List<SrdItem> stock, List<ShopSale> sales});

/// The listed items that have a price.
List<SrdItem> shopStock(List<SrdItem> items) => [
  for (final item in items)
    if (item.costGp > 0) item,
];

/// What [item] costs, in copper pieces.
int buyPrice(SrdItem item) => (item.costGp * 100).round();

/// What the shop pays for one [name], in copper pieces, or null when it is
/// no listed item or is worth nothing.
int? salePrice(List<SrdItem> items, String name) {
  final wanted = pyStrip(name).toLowerCase();
  final listed = items
      .where((item) => item.name.toLowerCase() == wanted)
      .firstOrNull;
  final cost = listed == null
      ? listPriceCopper(items, name, 1)
      : buyPrice(listed);
  return cost == null || cost < 2 ? null : cost ~/ 2;
}

/// The shop for a character with [state].
ShopView shopView(MechanicalState state, List<SrdItem> items) => (
  purse: copperOf(state),
  stock: shopStock(items),
  sales: [
    for (final entry in itemsOf(state))
      if (parseItem(entry) case final held)
        if (salePrice(items, held.name) case final copper?)
          (name: held.name, quantity: held.quantity, copper: copper),
  ],
);

/// [state] with one [item] bought. Throws an [InventoryRejection] when the
/// money or the room is not there.
MechanicalState buyItem(MechanicalState state, SrdItem item) =>
    addItem(changeMoney(state, -buyPrice(item)), item.name, 1);

/// [state] with one of the carried [name] sold. Throws an
/// [InventoryRejection] when it is not carried or has no listed price.
MechanicalState sellItem(
  MechanicalState state,
  List<SrdItem> items,
  String name,
) {
  final copper = salePrice(items, name);
  if (copper == null) {
    throw const InventoryRejection('it has no listed price');
  }
  return changeMoney(removeItem(state, name, 1), copper);
}
