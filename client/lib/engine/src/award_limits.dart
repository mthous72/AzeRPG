/// How much the story may award, and what a listed item costs (#1122).
///
/// The SRD 5.2.1 has no limit on what a turn gives, so the limits are
/// AzeRPG's own. The prices are its own: `equipment.md`, the price lists, and
/// Selling Equipment (half the cost).
library;

import 'experience.dart';
import 'py_text.dart';
import 'srd_rules.dart';

/// The most money the story may give in one turn to a party whose player
/// character is of [level], in copper pieces.
int goldLimitCopper(int level) =>
    100 *
    (level < 5
        ? 100
        : level < 11
        ? 1000
        : level < 17
        ? 10000
        : 100000);

/// The most XP the story may award in one turn at [level]: half of what the
/// level takes to pass, and at level 20 half of what level 19 takes.
int experienceLimit(int level) {
  final at = level.clamp(1, experienceThresholds.length - 1);
  return (experienceForLevel(at + 1) - experienceForLevel(at)) ~/ 2;
}

final _bundle = RegExp(r'^(.*?) \((\d+)\)$');

/// The list price of [quantity] of the SRD item [name] names, in copper
/// pieces, or null when [items] lists no such item. The name is the listed
/// one, or its plural; `Arrows (20)` prices arrows by the score.
int? listPriceCopper(List<SrdItem> items, String name, int quantity) {
  final wanted = pyStrip(name).toLowerCase();
  final names = {
    wanted,
    wanted.replaceFirst(RegExp(r's$'), ''),
    wanted.replaceFirst(RegExp(r'es$'), ''),
  };
  for (final item in items) {
    var listed = item.name.toLowerCase();
    var each = 1;
    final bundle = _bundle.firstMatch(listed);
    if (bundle != null) {
      listed = bundle.group(1)!;
      each = int.parse(bundle.group(2)!);
    }
    if (names.contains(listed)) {
      return (item.costGp * 100 * quantity / each).round();
    }
  }
  return null;
}
