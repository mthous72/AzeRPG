// How things stand: where people and things are and what condition they are in
// (step 2 of docs/plans/dice-and-story-lookup.md), alone and across played
// turns, with and without dice, and what the action is about looked up (step 4).
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/message_text.dart';
import 'support/sse.dart';

const _campaignId = 'c';

Map<String, dynamic> _entry(
  String name, {
  String kind = 'thing',
  String where = '',
  String state = '',
}) => {'name': name, 'kind': kind, 'where': where, 'state': state};

Standing _one(
  String name, {
  StandingKind kind = StandingKind.thing,
  String where = '',
  String state = '',
  int age = 0,
}) => Standing(name: name, kind: kind, where: where, state: state, age: age);

List<Map<String, dynamic>> _json(List<Standing> all) => [
  for (final one in all) one.json,
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('reading the check decision', () {
    List<Standing>? read(
      List<Object?> entries, {
      List<Standing> known = const [],
      String said = 'Hedda sets the strongbox down behind the oak door.',
      List<String> hidden = const [],
    }) => readStanding(
      jsonEncode({'check': null, 'standing': entries}),
      known: known,
      said: said,
      player: 'Ari',
      hidden: hidden,
    );

    test('keeps what the story told', () {
      expect(
        _json(
          read([
            _entry('Hedda', kind: 'person', state: 'left leg splinted'),
            _entry('the strongbox', where: 'behind the oak door'),
          ])!,
        ),
        [
          {'name': 'Hedda', 'kind': 'person', 'state': 'left leg splinted'},
          {
            'name': 'the strongbox',
            'kind': 'thing',
            'where': 'behind the oak door',
          },
        ],
      );
    });

    test('drops the player, the unnamed, the unread and the unchanged', () {
      expect(
        read(
          [
            _entry('Ari', kind: 'person', where: 'the hall'),
            _entry('the dragon', where: 'the hall'),
            _entry('Hedda', kind: 'person'),
            _entry('Hedda', kind: 'cart', where: 'the hall'),
            _entry('strongbox', where: 'behind the oak door'),
            'strongbox',
          ],
          known: [_one('the strongbox', where: 'behind the oak door')],
        ),
        isEmpty,
      );
    });

    test('a reply that cannot be read is not one with no changes', () {
      expect(
        readStanding('no JSON', known: const [], said: 'Hedda waits.'),
        isNull,
      );
      expect(
        readStanding('{"check": null}', known: const [], said: 'Hedda waits.'),
        isEmpty,
      );
    });

    test('never repeats what is hidden, until the story tells it', () {
      final entries = [_entry('oak door', state: 'hides the sliding panel')];
      expect(read(entries, hidden: ['Sliding Panel']), isEmpty);
      expect(
        read(
          entries,
          hidden: ['Sliding Panel'],
          said: 'The oak door swings back from a sliding panel.',
        ),
        hasLength(1),
      );
    });

    test('keeps no more than the most a turn may change', () {
      final names = [for (var n = 0; n < 20; n++) 'crate$n'];
      expect(
        read([
          for (final name in names) _entry(name, where: 'the yard'),
        ], said: names.join(' ')),
        hasLength(maxStandingChanges),
      );
    });
  });

  group('changing the records', () {
    test('a move keeps the name, and an ended condition goes', () {
      final after = withStanding(
        [
          _one('iron-bound strongbox', where: 'the barracks', state: 'locked'),
          _one('Corin Hale', kind: StandingKind.person, where: 'upstairs'),
        ],
        [
          _one('the strongbox', where: 'behind the door'),
          _one('Corin', kind: StandingKind.person, state: 'awake'),
        ],
      );
      expect(_json(after), [
        {
          'name': 'iron-bound strongbox',
          'kind': 'thing',
          'where': 'behind the door',
        },
        {
          'name': 'Corin Hale',
          'kind': 'person',
          'where': 'upstairs',
          'state': 'awake',
        },
      ]);
    });

    test('one the story names is not left behind under the old name', () {
      final known = [
        _one('hooded man', kind: StandingKind.person, where: 'the court'),
      ];
      List<Standing> read(String was) => readStanding(
        jsonEncode({
          'standing': [
            {
              ..._entry('Osmund', kind: 'person', where: 'the stair'),
              'was': was,
            },
          ],
        }),
        known: known,
        said: 'Osmund takes the stair.',
      )!;
      final change = Standing.read(read('the hooded man').single.json)!;
      expect(_json(withStanding(known, [change])), [
        {'name': 'Osmund', 'kind': 'person', 'where': 'the stair'},
      ]);
      // Nobody recorded has this name, so he is someone new.
      expect(withStanding(known, read('the guard')), hasLength(2));
    });

    test('a short name two could have is one of its own', () {
      final doors = [
        _one('cellar door', state: 'open'),
        _one('attic door', state: 'locked'),
      ];
      expect(
        withStanding(doors, [_one('door', state: 'broken')]),
        hasLength(3),
      );
    });
  });

  group('the story prompt', () {
    test('has nothing to say of nothing', () {
      expect(standingText(const []), '');
    });

    test('says how old a record is, once it is', () {
      final text = standingText([
        _one('strongbox', where: 'the barracks', age: 14),
        _one('lamp', where: 'the hall', age: 1),
      ]);
      expect(text, contains('- strongbox: the barracks (as of 14 turns ago)'));
      expect(text, contains('- lamp: the hall'));
      expect(text, isNot(contains('as of 1 ')));
    });

    test('keeps to its budget, those named and near first', () {
      final known = [
        _one('strongbox', where: 'the barracks'),
        _one('rope', where: 'with Ari'),
        for (var n = 0; n < 60; n++)
          _one('crate number $n', where: 'the far end of the long yard'),
      ];
      final text = standingText(
        known,
        action: 'I go back for the strongbox.',
        party: ['Ari'],
      );
      final lines = text.split('\n');
      expect(lines[1], '- strongbox: the barracks');
      expect(lines[2], '- rope: with Ari');
      expect(lines[3], contains('crate number 59'));
      expect(estimateTokens(text), lessThanOrEqualTo(standingTokenBudget));
    });
  });

  group('what the action is about', () {
    test('is read, without the player, twice named or unreadable', () {
      expect(
        readAbout(
          jsonEncode({
            'about': ['strongbox', 'The Strongbox', 'Ari', 3, ' ', 'Hedda'],
          }),
          player: 'Ari',
        ),
        ['strongbox', 'Hedda'],
      );
      expect(readAbout('{"about": ["a1", "b2", "c3", "d4", "e5"]}'), [
        'a1',
        'b2',
        'c3',
        'd4',
      ]);
      // The form before this one, and what cannot be read.
      expect(readAbout('{"check": null}'), isEmpty);
      expect(readAbout('{"about": "Hedda"}'), isEmpty);
      expect(readAbout('She asks'), isEmpty);
    });

    test('comes first, however old, though the action says only "he"', () {
      final known = [
        _one(
          'Corin',
          kind: StandingKind.person,
          where: 'upstairs in the barracks, on the bed by the far wall',
          age: 20,
        ),
        for (var n = 0; n < 60; n++)
          _one('crate number $n', where: 'the far end of the long yard'),
      ];
      const action = 'I ask after him.';
      expect(standingText(known, action: action), isNot(contains('Corin')));
      expect(
        standingText(
          known,
          action: action,
          about: ['Corin Hale'],
        ).split('\n')[1],
        startsWith('- Corin: upstairs in the barracks'),
      );
    });

    test('is followed to the new name the story gave this turn', () {
      const cook = Standing(
        name: 'cook',
        kind: StandingKind.person,
        where: 'the cistern',
        was: 'hooded man',
      );
      final known = withStanding(
        [_one('hooded man', kind: StandingKind.person, where: 'the stairs')],
        [cook],
      );
      expect(aboutUnrecorded(['hooded man'], known), ['hooded man']);
      expect(aboutUnrecorded(['hooded man', 'Nell'], known, changes: [cook]), [
        'Nell',
      ]);
      expect(
        aboutUnrecorded(['the door', 'Nell'], known, quoted: 'A door. Nelly.'),
        ['Nell'],
      );
    });
  });

  group('across played turns', () {
    late MemoryDatabase database;
    late List<String> checks;
    late String story;
    late String checkReply;
    late Map<String, dynamic> storyReply;
    var turn = 0;

    LocalTurnStore store() => LocalTurnStore(database, recapLabel: 'Recap');

    Future<void> play(String line, {bool dice = true}) async {
      checks = [];
      final provider = DirectTurnProvider(
        store: store(),
        sx5: Sx5Loader(sourceUrl: ''),
        narrativeChecks: dice,
        openRouter: OpenRouterClient(
          keyStore: FakeKeyStore(key: 'sk-test'),
          httpClient: MockClient.streaming((request, body) async {
            final json = jsonDecode(
              await utf8.decoder.bind(body).join(),
            ) as Map<String, dynamic>;
            final sent = [
              for (final message in json['messages'] as List)
                messageText(message as Object),
            ].join('\n');
            final check = sent.contains('What just happened');
            check ? checks.add(sent) : story = sent;
            return sseResponse([
              openRouterDelta(check ? checkReply : jsonEncode(storyReply)),
              openRouterUsage(
                promptTokens: 10,
                completionTokens: 5,
                cost: 0.001,
              ),
              openRouterDone,
            ]);
          }),
        ),
      );
      await provider
          .stream(
            TurnTrace('r'),
            campaignId: _campaignId,
            playerInput: line,
            turnId: 'turn-${++turn}',
          )
          .drain<void>();
    }

    Future<List<Map<String, dynamic>>> kept() async =>
        _json(savedStanding(await store().listTurns(_campaignId)));

    Future<void> start(String style) async {
      database = MemoryDatabase();
      await saveCampaignRows(
        database,
        _campaignId,
        campaign: {'play_style': style},
      );
      checkReply = '{"check": null}';
      storyReply = {
        'narration': 'Two grey fingers drag the strongbox behind the door.',
        'proposals': <Object?>[],
      };
    }

    test(
      'the check reads the last narration, and Undo takes it back',
      () async {
        await start('rules');
        await play('I wait.');
        checkReply = jsonEncode({
          'check': null,
          'standing': [_entry('strongbox', where: 'behind the door')],
        });
        await play('I look for the strongbox.');
        // One request, which had the narration, and the story after it knew.
        expect(checks, hasLength(1));
        expect(checks.single, contains('"standing"'));
        expect(story, contains('- strongbox: behind the door'));
        expect(story, isNot(contains(standingContract)));
        expect(await kept(), [
          {'name': 'strongbox', 'kind': 'thing', 'where': 'behind the door'},
        ]);
        checkReply = '{"check": null, "standing": []}';
        await play('I wait.');
        expect(checks.single, contains('"where":"behind the door"'));
        expect(await kept(), hasLength(1));
        await store().undoLastTurn(_campaignId);
        expect(await kept(), hasLength(1));
        await store().undoLastTurn(_campaignId);
        expect(await kept(), isEmpty);
      },
    );

    test(
      'a name it gives is looked up, turns after it was last told',
      () async {
        await start('rules');
        storyReply['narration'] =
            'Hedda, her leg splinted, stays upstairs. The strongbox is in the '
            'barracks. Old Nell Pike is a salter from Harrow.';
        await play('I look round.');
        expect(checks.single, isNot(contains('"about"')));
        checkReply = jsonEncode({
          'check': null,
          'standing': [
            _entry('strongbox', where: 'the barracks'),
            _entry(
              'Hedda',
              kind: 'person',
              where: 'upstairs',
              state: 'splinted',
            ),
            for (final (n, word) in ['oak', 'elm', 'ash', 'fir'].indexed)
              _entry('$word door', where: 'far wall number $n, by the arches'),
          ],
        });
        storyReply['narration'] =
            'The oak door, elm door, ash door and fir door are all there.';
        await play('I count the doors.');
        checkReply = '{"check": null}';
        storyReply['narration'] = 'Time passes in the yard.';
        for (var n = 0; n < 27; n++) {
          await play('I walk on.');
        }
        checkReply = jsonEncode({
          'check': null,
          'about': ['Hedda', 'strongbox', 'Nell Pike'],
        });
        await play('I ask where she put it, and who the other one was.');
        final lines = story.split('\n');
        final first = lines.indexWhere(
          (line) => line.startsWith('How things st'),
        );
        expect(
          lines[first + 1],
          startsWith('- Hedda: upstairs; splinted (as of'),
        );
        expect(
          lines[first + 2],
          startsWith('- strongbox: the barracks (as of'),
        );
        expect(checks, hasLength(1));
        expect(checks.single, contains('"about"'));
      },
    );

    for (final style in ['rules', 'narrative']) {
      test('with no check the story reply reports it ($style)', () async {
        await start(style);
        storyReply['proposals'] = [
          {
            'type': 'standing',
            'updates': _entry('strongbox', where: 'behind the door'),
            'reason': 'It is dragged there.',
          },
        ];
        await play('I wait.', dice: false);
        expect(checks, isEmpty);
        expect(story, contains(standingContract));
        final turns = await store().listTurns(_campaignId);
        expect(turns.last['applied_update_ids'], hasLength(1));
        storyReply['proposals'] = <Object?>[];
        await play('I follow it.', dice: false);
        expect(story, contains('- strongbox: behind the door'));
      });
    }
  });
}
