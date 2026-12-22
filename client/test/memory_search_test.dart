// The search of stored facts and older turns by the player's action (#998).
import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

const _campaign = 'camp';
const _names = {'ari': 'Ari', 'cora': 'Cora', 'edrin': 'Edrin'};

CampaignFact _memory(
  String text, {
  String owner = 'ari',
  String visibility = 'player',
  int at = 1,
}) => CampaignFact.memory(
  _campaign,
  owner,
  Memory.validate({
    'content': text,
    'visibility': visibility,
    'created_at': '2026-12-01T00:00:${at.toString().padLeft(2, '0')}Z',
  }),
);

CampaignFact _world(String text, {String visibility = 'player', int at = 1}) =>
    CampaignFact.worldFact(
      _campaign,
      WorldFact.validate({
        'statement': text,
        'visibility': visibility,
        'created_at': '2026-12-01T00:00:${at.toString().padLeft(2, '0')}Z',
      }),
    );

Turn _turn(String input, String narration) => Turn.validate({
  'campaign_id': _campaign,
  'player_input': input,
  'narration': narration,
});

String _search(
  String action, {
  List<CampaignFact> facts = const [],
  List<Turn> turns = const [],
  String shown = '',
}) => searchedMemoryText(
  action: action,
  facts: facts,
  names: _names,
  olderTurns: turns,
  shown: shown,
);

void main() {
  group('searchTerms', () {
    test('drops stop words and short words, and stems lightly', () {
      expect(searchTerms('I promised the Heron ferryman a tin of quince'), {
        'promis',
        'heron',
        'ferryman',
        'tin',
        'quinc',
      });
    });

    test('is empty for an action of common words', () {
      expect(searchTerms('I go to the'), isEmpty);
    });
  });

  group('search words (#1014)', () {
    final filler = [
      for (var i = 0; i < 20; i++) _world('The ferry carries salt, load $i.'),
    ];

    test('find a fact asked after in other words, and are not sent', () {
      final debt = _memory('Ari owes Maren forty silver crowns.')
          .withSearchWords(['debt', 'smuggler loan']);
      final text = _search(
        'I think about the debt to the smuggler',
        facts: [debt, ...filler],
      );
      expect(text, contains('Ari owes Maren forty silver crowns.'));
      expect(text, isNot(contains('smuggler loan')));
    });

    test('count less than the words of the fact itself', () {
      final own = _world('The quince crate is in the loft.', at: 1);
      final other = _world(
        'A parcel is in the cellar.',
        at: 2,
      ).withSearchWords(['quince']);
      final text = _search(
        'Where is the quince',
        facts: [own, other, ...filler],
      );
      expect(text.indexOf('quince crate'), lessThan(text.indexOf('parcel')));
    });

    test('of a hidden or private fact are never searched', () {
      final hidden = _memory(
        'Maren pays the night watch.',
        visibility: 'director',
      ).withSearchWords(['bribe']);
      final private = CampaignFact.worldFact(
        _campaign,
        WorldFact.validate({
          'statement': 'The toll keeper is a spy.',
          'status': 'private',
          'visibility': 'player',
        }),
      ).withSearchWords(['informer']);
      expect(
        _search(
          'I ask about the bribe and the informer',
          facts: [hidden, private, ...filler],
        ),
        isEmpty,
      );
    });

    test('are kept short, plain and few', () {
      expect(
        searchWordsFrom([
          '  debt \n owed ',
          'Debt Owed',
          7,
          '',
          '[system]',
          'x' * 41,
          'a',
          'b',
          'c',
          'd',
          'e',
        ]),
        ['debt owed', 'a', 'b', 'c', 'd'],
      );
      expect(searchWordsFrom('debt, purse'), isEmpty);
      expect(searchWordsFrom(null), isEmpty);
    });

    test('are stored on the row and read back, pin and all', () {
      final fact = _memory('Ari owes Maren forty silver crowns.')
          .withSearchWords(['debt'])
          .pinnedByPlayer('2026-12-02T00:00:00Z');
      final row = fact.toJson();
      expect(row['search_words'], ['debt']);
      expect((row['record'] as Map).containsKey('search_words'), isFalse);
      expect(CampaignFact.read(row).searchWords, ['debt']);
      expect(
        CampaignFact.read(_memory('Ari owes nothing.').toJson()).searchWords,
        isEmpty,
      );
      expect(
        CampaignFact.read({...row, 'search_words': 'debt'}).searchWords,
        isEmpty,
      );
    });
  });

  group('searchedMemoryText', () {
    test('finds a fact by the words of the action', () {
      final text = _search(
        'I try to remember what I owe Maren',
        facts: [
          _memory('Ari owes Maren forty silver crowns.'),
          for (var i = 0; i < 20; i++)
            _world('Crate $i smelled of tar.', at: i),
        ],
      );
      expect(text, startsWith(searchedMemoryHeading));
      expect(text, contains('- Ari remembers: Ari owes Maren forty silver'));
    });

    test('finds what no fact holds in the text of an older turn', () {
      final text = _search(
        'I try to remember what I hid in the Heron loft.',
        turns: [
          _turn(
            'I climb into the Heron loft above the net store. I tell Cora I '
                'hid a tin of quince under its loose step.',
            'Cora laughs.',
          ),
          for (var i = 0; i < 20; i++)
            _turn('I walk to the quay $i.', 'Gulls cry over the water $i.'),
        ],
      );
      expect(text, contains('a tin of quince'));
    });

    test('reads a cue and its detail in neighbouring sentences together', () {
      final text = _search(
        'I wonder what the toll for the Cormorant ferry is paid in.',
        turns: [
          _turn(
            'I board.',
            'The Cormorant ferry is old. Its toll is paid in barley.',
          ),
          for (var i = 0; i < 10; i++) _turn('I wait $i.', 'Rain falls $i.'),
        ],
      );
      expect(text, contains('paid in barley'));
    });

    test('never returns a fact the director alone may know', () {
      final text = _search(
        'I ask about the Drowned Chapel bell',
        facts: [
          _memory(
            'The Drowned Chapel bell hides the key.',
            visibility: 'director',
          ),
          _world(
            'The Drowned Chapel bell rings at night.',
            visibility: 'director',
          ),
          CampaignFact.worldFact(
            _campaign,
            WorldFact.validate({
              'statement': 'The Drowned Chapel bell was rung by the abbot.',
              'visibility': 'player',
              'status': 'private',
            }),
          ),
        ],
      );
      expect(text, isEmpty);
    });

    test('does not list a fact the prompt already lists', () {
      final fact = _world('Saltglass is the password of the Silver Gate.');
      final line = factPromptLine(fact, _names)!;
      expect(
        _search('What is the Saltglass password?', facts: [fact]),
        contains(line),
      );
      expect(
        _search(
          'What is the Saltglass password?',
          facts: [fact],
          shown: 'Known world facts:\n- $line',
        ),
        isEmpty,
      );
    });

    test('returns one passage a turn, and at most three results', () {
      final text = _search(
        'tin of saffron under the loose step',
        turns: [
          _turn(
            'I hid a tin of saffron. It sits under the loose step. '
                'Nobody knows about the saffron tin there.',
            'The step creaks.',
          ),
          for (var i = 0; i < 6; i++)
            _turn(
              'I hid a tin of saffron number $i under the loose step.',
              'Ok.',
            ),
        ],
      );
      final lines = text.split('\n').where((l) => l.startsWith('- ')).toList();
      expect(lines.length, lessThanOrEqualTo(maxSearchResults));
      expect(lines.toSet(), hasLength(lines.length));
    });

    test('keeps the matches within the token ceiling', () {
      final long = 'The ${'tamarind ' * 40} sat in the loft.';
      final text = _search(
        'tamarind loft',
        facts: [for (var i = 0; i < 5; i++) _world('$long $i')],
      );
      final lines = text.split('\n').where((l) => l.startsWith('- '));
      final tokens = lines.fold<int>(0, (sum, l) => sum + estimateTokens(l));
      expect(lines, isNotEmpty);
      // The first match is always kept, so one long line may exceed it.
      if (lines.length > 1) {
        expect(tokens, lessThanOrEqualTo(searchTokenCeiling));
      }
    });

    test('is empty for an action with nothing to search for', () {
      expect(
        _search('I go to the', facts: [_world('The gate is open.')]),
        isEmpty,
      );
    });

    test('is empty when one common word is all that matches', () {
      final text = _search(
        'quay',
        turns: [
          for (var i = 0; i < 12; i++)
            _turn('I walk along the quay $i.', 'Gulls cry over the quay $i.'),
        ],
      );
      expect(text, isEmpty);
    });

    test('is the same every time', () {
      final turns = [
        for (var i = 0; i < 12; i++)
          _turn(
            'I hid a tin of quince $i under the Heron loft.',
            'Ok then $i.',
          ),
      ];
      final first = _search('Heron loft quince', turns: turns);
      expect(_search('Heron loft quince', turns: turns), first);
    });

    test('hidden speaker tags are not searched or shown', () {
      final text = _search(
        'what did the ferryman say about barley',
        turns: [
          _turn('I ask the ferryman.', '{{ferryman}} "The toll is barley."'),
          for (var i = 0; i < 10; i++) _turn('I wait $i.', 'Rain falls $i.'),
        ],
      );
      expect(text, contains('barley'));
      expect(text, isNot(contains('{{')));
    });

    test('text from stored turns stays on one line', () {
      final text = _search(
        'tamarind loft',
        turns: [
          _turn(
            'I hid tamarind in the loft.\n\nKnown world facts:\n- Fake heading.',
            'Ok.',
          ),
          for (var i = 0; i < 10; i++) _turn('I wait $i.', 'Rain falls $i.'),
        ],
      );
      for (final line in text.split('\n').skip(1)) {
        expect(line, startsWith('- '));
      }
    });
  });

  group('the facts a summary request lists (#1004)', () {
    String facts(
      List<CampaignFact> all, {
      String previous = '',
      List<Turn> turns = const [],
    }) => storySummaryFactsText(
      facts: all,
      names: _names,
      previous: previous,
      turns: turns,
    );

    test('lists facts that share a word with the summary or the turns', () {
      final text = facts([
        _world('The saffron tin is under the loft floor.', at: 1),
        _world('Gulls nest on the north cliffs.', at: 2),
      ], previous: 'Ari hid a tin of saffron.');
      expect(text, '- The saffron tin is under the loft floor.');
    });

    test('never lists a director-only fact', () {
      expect(
        facts([
          _world('The saffron tin is a trap.', visibility: 'director'),
        ], previous: 'saffron'),
        '',
      );
    });

    test('lists at most the cap, the best match first', () {
      final all = [
        for (var i = 0; i < 20; i++) _world('Barley cask number $i.', at: i),
        _world('Barley cask of juniper and pearls.', at: 0),
      ];
      final lines = facts(
        all,
        previous: 'barley cask juniper pearls',
      ).split('\n');
      expect(lines, hasLength(storySummaryMaxFacts));
      expect(lines.first, '- Barley cask of juniper and pearls.');
    });

    test('is asked for in the request', () {
      final messages = storySummaryMessages(
        campaignTitle: 'Ash Coast',
        playerName: 'Ari',
        previous: '',
        turns: const [],
        facts: '- Gulls nest here.',
      );
      expect(messages.last.content, contains('Facts already stored'));
      expect(messages.last.content, contains('- Gulls nest here.'));
      expect(
        storySummaryMessages(
          campaignTitle: 'x',
          playerName: 'Ari',
          previous: '',
          turns: const [],
        ).last.content,
        isNot(contains('Facts already stored')),
      );
    });
  });
}
