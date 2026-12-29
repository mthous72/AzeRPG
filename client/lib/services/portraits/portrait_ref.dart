import '../campaigns/campaign_cards.dart' show characterCopiesKey;
import '../json_coerce.dart';

/// The extension key of a character card that names its portrait (#1365,
/// ADR-028): the ID of an image in the device's `PortraitStore`. The card
/// never holds the image itself.
const portraitKey = 'azerpg_portrait';

final _portraitId = RegExp(r'^[0-9a-f]{64}$');

/// Whether [value] can name a portrait: the SHA-256 of its bytes, in hex.
/// Checked before it is used in a file name.
bool isPortraitId(Object? value) =>
    value is String && _portraitId.hasMatch(value);

/// The ID of [card]'s portrait, or null when it has none.
String? portraitIdOf(Map<String, dynamic>? card) {
  final id = jsonMap(card?['extensions'])[portraitKey];
  return isPortraitId(id) ? id as String : null;
}

/// [card] with the portrait [id], or with none when it is null.
Map<String, dynamic> withPortrait(Map<String, dynamic> card, String? id) {
  final extensions = jsonMap(card['extensions']);
  if (id == null && !extensions.containsKey(portraitKey)) return card;
  return {
    ...card,
    'extensions': {
      for (final entry in extensions.entries)
        if (entry.key != portraitKey) entry.key: entry.value,
      portraitKey: ?id,
    },
  };
}

/// The portraits named by [characters] and by the character copies
/// of [campaigns].
Set<String> portraitIdsIn({
  Iterable<Map<String, dynamic>> characters = const [],
  Iterable<Map<String, dynamic>> campaigns = const [],
}) => {
  for (final row in characters) ?portraitIdOf(row),
  for (final campaign in campaigns)
    if (campaign[characterCopiesKey] case final Map copies)
      for (final copy in copies.values)
        if (copy is Map) ?portraitIdOf(Map<String, dynamic>.from(copy)),
};
