import '../../engine/engine.dart' show cutText, pyPromptLine;
import '../card_import/lorebook_reader.dart';
import '../characters/card_greetings.dart';
import '../characters/relationship_suggester.dart';
import '../json_coerce.dart';

/// The most extra context, in characters, sent for one card (#735).
const campaignFillExtraPerCard = 6000;

/// The most extra context, in characters, sent for all cards together.
const campaignFillExtraTotal = 12000;

/// The longest lorebook entry sent, in characters, its name included.
const campaignFillLorebookEntryLength = 1000;

/// Less room than this left for a card is not used for a lorebook entry:
/// the entry is left out instead of cut to a few words.
const _smallestEntryRoom = 200;

/// The `cards` of a campaign fill prompt (#735): for each of [cards], in
/// order, its `role` (`player` or `npc`) and `details`, the lines the
/// relationship suggester sends ([relationshipSuggestMessage]).
///
/// `extra_context` adds what those lines leave out: `description_rest`,
/// the description past the line limit, and `lorebook`, the enabled
/// lorebook entries with text, each `name: text`. It is sent within
/// [campaignFillExtraPerCard] per card and [campaignFillExtraTotal] in all,
/// taken in card order, the description first. Card macros are filled.
/// Alternate greetings are never sent: they are other openings, not
/// details.
///
/// `card_text_cut` is true when some of the card's text was still not
/// sent: a personality, scenario or first message over the line limit, or
/// extra context cut or left out to fit.
List<Map<String, Object?>> campaignFillCards(List<Map<String, dynamic>> cards) {
  final player = cards.where((card) => card['role'] == 'user').firstOrNull;
  final playerName = player?['name'] as String?;
  var left = campaignFillExtraTotal;
  final result = <Map<String, Object?>>[];
  for (final card in cards) {
    final (entry, used) = _card(
      card,
      playerName,
      left < campaignFillExtraPerCard ? left : campaignFillExtraPerCard,
    );
    left -= used;
    result.add(entry);
  }
  return result;
}

/// The [card]'s prompt entry and how many characters of extra context it
/// used of [room].
(Map<String, Object?>, int) _card(
  Map<String, dynamic> card,
  String? playerName,
  int room,
) {
  final npcName = jsonText(card['name']);
  final userName = relationshipSuggestPlayerName(playerName);
  // One line, as the details have it, with the macros filled.
  String line(String value) => pyPromptLine(
        fillCardMacros(value, npcName: npcName, userName: userName),
        1 << 30,
      );
  const limit = maxRelationshipSuggestFieldLength;
  var cut = false;
  var used = 0;
  String take(String text) {
    final space = room - used;
    final sent = text.length > space ? cutText(text, space).trimRight() : text;
    if (sent.length < text.length) cut = true;
    used += sent.length;
    return sent;
  }

  String rest = '';
  for (final (label, value) in relationshipSuggestFields(card)) {
    final runes = line(value).runes.toList();
    if (runes.length <= limit) continue;
    if (label == 'Description') {
      // The details end at character limit - 3, before "...".
      rest = take(String.fromCharCodes(runes.sublist(limit - 3)).trim());
    } else {
      cut = true;
    }
  }

  final lorebook = <String>[];
  final read = lorebookOf(card);
  if (read != null) {
    if (read.shortened > 0 || read.overLimit > 0) cut = true;
    for (final item in read.entries) {
      final text = line(item.content);
      if (!item.enabled || text.isEmpty) continue;
      var entry = item.name.isEmpty ? text : '${line(item.name)}: $text';
      if (entry.length > campaignFillLorebookEntryLength) {
        entry = cutText(entry, campaignFillLorebookEntryLength).trimRight();
        cut = true;
      }
      if (room - used < _smallestEntryRoom && entry.length > room - used) {
        cut = true;
        continue;
      }
      lorebook.add(take(entry));
    }
  }

  return (
    {
      'role': card['role'] == 'user' ? 'player' : 'npc',
      'details': relationshipSuggestMessage(card, playerName: playerName),
      if (rest.isNotEmpty || lorebook.isNotEmpty)
        'extra_context': {
          if (rest.isNotEmpty) 'description_rest': rest,
          if (lorebook.isNotEmpty) 'lorebook': lorebook,
        },
      if (cut) 'card_text_cut': true,
    },
    used,
  );
}
