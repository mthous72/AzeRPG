/// What a character gained in play, read from an imported card (#1463):
/// experience, what is carried, attunement and the sheet's numbers. The file
/// is untrusted, so every number and list is bounded here.
library;

import '../../engine/engine.dart'
    show
        characterSheetKey,
        maxAttuned,
        maxExperience,
        maxInventoryEntries,
        maxItemNameLength;

/// The most of any coin, or other sheet number, an import keeps.
const maxImportedNumber = 10000000;

/// The most of one item an import keeps.
const maxImportedQuantity = 9999;

final _money = RegExp(r'^(\d+) (GP|SP|CP)$');
final _quantity = RegExp(r'^(.*?)\s*\(x(\d+)\)$');

/// The room a quantity, such as ` (x9999)`, adds to an item's name.
const _quantityLength = 8;

int _bounded(int value) =>
    value.clamp(-maxImportedNumber, maxImportedNumber).toInt();

/// [digits] as a number of at most [most], however long it is.
int _atMost(String digits, int most) {
  final number = int.tryParse(digits);
  return number == null || number > most ? most : number;
}

/// An inventory entry with its number bounded, or null when it is no item.
String? _entry(Object? value) {
  if (value is! String) return null;
  final text = value.trim();
  if (text.isEmpty) return null;
  if (_money.firstMatch(text) case final money?) {
    return '${_atMost(money.group(1)!, maxImportedNumber)} ${money.group(2)}';
  }
  final several = _quantity.firstMatch(text);
  final name = several == null ? text : several.group(1)!;
  if (name.isEmpty || name.length > maxItemNameLength + _quantityLength) {
    return null;
  }
  if (several == null) return name;
  return '$name (x${_atMost(several.group(2)!, maxImportedQuantity)})';
}

/// The experience, inventory and attunement in [raw], a card's mechanics,
/// within bounds. A value of the wrong kind is left out; [dropped] is told
/// when anything was left out or changed.
Map<String, dynamic> playValuesOf(
  Map<String, dynamic> raw, {
  required void Function(String key) dropped,
}) {
  final values = <String, dynamic>{};
  if (raw['experience_points'] case final Object value) {
    if (value is int && value >= 0) {
      values['experience_points'] = value > maxExperience
          ? maxExperience
          : value;
      if (value > maxExperience) dropped('experience_points');
    } else {
      dropped('experience_points');
    }
  }
  for (final (key, most) in const [
    ('inventory', maxInventoryEntries),
    ('attuned', maxAttuned),
  ]) {
    final value = raw[key];
    if (value == null) continue;
    if (value is! List) {
      dropped(key);
      continue;
    }
    final entries = [for (final item in value.take(most)) ?_entry(item)];
    final same =
        entries.length == value.length &&
        [for (var i = 0; i < entries.length; i++) entries[i] == value[i]]
            .every((one) => one);
    if (!same) dropped(key);
    values[key] = entries;
  }
  return values;
}

/// Bounds the coins, equipment and overrides of the character sheet in
/// [extensions], in place of the card's own. Returns whether it changed
/// anything. A sheet that is not one is left for the sheet's validation.
bool boundSheet(Map<String, dynamic> extensions) {
  final raw = extensions[characterSheetKey];
  if (raw is! Map<String, dynamic>) return false;
  var changed = false;
  int bounded(int value, [int? most]) {
    final result = most != null && value > most ? most : _bounded(value);
    if (result != value) changed = true;
    return result;
  }

  final sheet = <String, dynamic>{...raw};
  for (final coin in const ['gold', 'silver', 'copper']) {
    if (sheet[coin] case final int value) sheet[coin] = bounded(value);
  }
  if (sheet['overrides'] case final Map<String, dynamic> overrides) {
    sheet['overrides'] = <String, dynamic>{
      for (final MapEntry(:key, :value) in overrides.entries)
        key: value is int ? bounded(value) : value,
    };
  }
  if (sheet['equipment'] case final List equipment) {
    if (equipment.length > maxInventoryEntries) changed = true;
    sheet['equipment'] = [
      for (final line in equipment.take(maxInventoryEntries))
        if (line case {'quantity': final int quantity})
          <String, dynamic>{
            ...line as Map<String, dynamic>,
            'quantity': bounded(quantity, maxImportedQuantity),
          }
        else
          line,
    ];
  }
  extensions[characterSheetKey] = sheet;
  return changed;
}
