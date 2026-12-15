import 'dart:convert';

import 'package:azerpg_client/services/campaigns/campaign_fill_cards.dart';
import 'package:azerpg_client/services/characters/relationship_suggester.dart';
import 'package:flutter_test/flutter_test.dart';

/// Words numbered from [from], joined with spaces, at least [length]
/// characters long, so a cut at any point is easy to find.
String _words(int length, {int from = 0, String word = 'w'}) {
  final buffer = StringBuffer();
  var i = from;
  while (buffer.length < length) {
    buffer.write('$word${i++} ');
  }
  return buffer.toString().trim();
}

Map<String, dynamic> _npc({
  String? description,
  String? personality,
  List<Map<String, dynamic>>? lorebook,
  List<String>? greetings,
}) =>
    {
      'role': 'npc',
      'name': 'Edrin',
      'description': description ?? 'A net-mender.',
      if (personality != null) 'personality': personality,
      'extensions': {
        if (greetings != null) 'alternate_greetings': greetings,
        if (lorebook != null) 'character_book': {'entries': lorebook},
      },
    };

const _player = {'role': 'user', 'name': 'Ari', 'description': 'A courier.'};

void main() {
  test('a short card is sent as before, with no extra context or cut note', () {
    final [player, npc] = campaignFillCards([_player, _npc()]);
    expect(player, {
      'role': 'player',
      'details': relationshipSuggestMessage(_player, playerName: 'Ari'),
    });
    expect(npc, {
      'role': 'npc',
      'details': relationshipSuggestMessage(_npc(), playerName: 'Ari'),
    });
  });

  test('the description past the line limit is sent as description_rest', () {
    final description = _words(3500);
    final [npc] = campaignFillCards([_npc(description: description)]);
    final details = npc['details'] as String;
    final rest = (npc['extra_context'] as Map)['description_rest'] as String;
    expect(details, endsWith('...'));
    // The details and the rest together are the whole description.
    final line = details
        .split('\n')
        .firstWhere((line) => line.startsWith('Description: '));
    final head = line.substring(
      'Description: '.length,
      line.length - '...'.length,
    );
    String squeeze(String text) => text.replaceAll(' ', '');
    expect(squeeze(head + rest), squeeze(description));
    expect(rest.length, lessThanOrEqualTo(campaignFillExtraPerCard));
    expect(npc.containsKey('card_text_cut'), isFalse);
  });

  test('enabled lorebook entries with text are sent; macros are filled', () {
    final [_, npc] = campaignFillCards([
      _player,
      _npc(
        lorebook: [
          {
            'keys': ['tide-bell'],
            'content': 'The tide-bell rings only at neap tide for {{user}}.',
            'enabled': true,
          },
          {'name': 'Chapel', 'content': 'A sunken chapel under the pier.'},
          {'name': 'Off', 'content': 'Not sent.', 'enabled': false},
          {'name': 'Blank', 'content': '   '},
        ],
      ),
    ]);
    expect((npc['extra_context'] as Map)['lorebook'], [
      'tide-bell: The tide-bell rings only at neap tide for Ari.',
      'Chapel: A sunken chapel under the pier.',
    ]);
    expect(npc.containsKey('card_text_cut'), isFalse);
  });

  test('alternate greetings are never sent', () {
    final cards = campaignFillCards([
      _npc(greetings: ['A lighthouse keeper, Maren.']),
    ]);
    expect(jsonEncode(cards), isNot(contains('Maren')));
  });

  test('a long lorebook entry is cut and the card is marked', () {
    final [npc] = campaignFillCards([
      _npc(
        lorebook: [
          {'name': 'Long', 'content': _words(1500)},
        ],
      ),
    ]);
    final entry = ((npc['extra_context'] as Map)['lorebook'] as List).single;
    expect(
      (entry as String).length,
      lessThanOrEqualTo(campaignFillLorebookEntryLength),
    );
    expect(npc['card_text_cut'], isTrue);
  });

  test('one card stays within its limit, and is marked when cut', () {
    final [npc] = campaignFillCards([
      _npc(
        description: _words(5000),
        lorebook: [
          for (var i = 0; i < 8; i++)
            {'name': 'Entry $i', 'content': _words(900, word: 'e$i-')},
        ],
      ),
    ]);
    final extra = npc['extra_context'] as Map;
    final used = (extra['description_rest'] as String).length +
        [for (final e in extra['lorebook'] as List) (e as String).length]
            .fold(0, (a, b) => a + b);
    expect(used, lessThanOrEqualTo(campaignFillExtraPerCard));
    expect(npc['card_text_cut'], isTrue);
  });

  test('all cards together stay within the total limit, in card order', () {
    final cards = campaignFillCards([
      for (var i = 0; i < 4; i++) _npc(description: _words(8000)),
    ]);
    int used(Map<String, Object?> card) =>
        ((card['extra_context'] as Map?)?['description_rest'] as String?)
            ?.length ??
        0;
    expect(
      cards.map(used).fold(0, (a, b) => a + b),
      lessThanOrEqualTo(campaignFillExtraTotal),
    );
    expect(used(cards[0]), greaterThan(used(cards[3])));
    expect(cards.every((card) => card['card_text_cut'] == true), isTrue);
  });

  test('a personality over the line limit marks the card as cut', () {
    final [npc] = campaignFillCards([_npc(personality: _words(2000))]);
    expect(npc['card_text_cut'], isTrue);
    expect(npc.containsKey('extra_context'), isFalse);
  });
}
