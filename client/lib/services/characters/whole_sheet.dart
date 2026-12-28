/// Filling every choice of a character sheet from a card (#1336), for the
/// sheet builder and the card page's one-press button (#1350).
library;

import 'card_sheet_hints.dart';
import 'character_sheet_builder.dart';

/// Makes every choice on [builder]'s sheet: from [model]'s reading of the
/// card first, then what the card's fields state ([cardHints]), then a guess
/// from the words of [card] for whatever is still the builder's own default.
CardSheetImport fillWholeSheet(
  CharacterSheetBuilder builder, {
  Map<String, dynamic>? card,
  CardSheetHints? cardHints,
  CardSheetHints model = const CardSheetHints(),
}) {
  final rules = builder.rules;
  final sheet = builder.sheet;
  final read = model.orElse(cardHints ?? const CardSheetHints());
  final guess = guessSheetHints(
    card ?? const <String, dynamic>{},
    knownClass: read.classes.firstOrNull?.name,
  );
  final hints = read.orElse(
    CardSheetHints(
      classes: sheet.classKey == rules.classes.first.key
          ? guess.classes
          : const [],
      species: sheet.species == rules.species.first.key ? guess.species : null,
      background: sheet.background == rules.backgrounds.first.key
          ? guess.background
          : null,
    ),
  );
  final imported = builder.importCardHints(hints);
  final done = builder.completeSheet(hints);
  return CardSheetImport(
    applied: [
      ...imported.applied.where(
        (a) => !done.applied.any((b) => _sameKind(a, b)),
      ),
      ...done.applied,
    ],
    notes: imported.notes,
  );
}

bool _sameKind(String a, String b) =>
    a.split(' (').first == b.split(' (').first;
