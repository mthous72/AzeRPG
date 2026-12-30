// Promises and plans (#1152): made, moved, kept and broken by the story, due
// by its clock, in every prompt while open, and the player's to remove.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/screens/journal_page.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/journal/journal_service.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/message_text.dart';
import 'support/sse.dart';

const _campaign = 'c';
const _env = EngineEnv();
const _noon = WorldClock(day: 3, minute: 12 * 60);

TurnProposal _proposal(Map<String, Object?> updates, String id) =>
    TurnProposal.validate({
      'id': id,
      'type': 'commitment',
      'updates': updates,
      'reason': '',
    }, _env);

Map<String, Object?> _made({
  String by = 'Mara Voss',
  String to = 'Ren',
  String what = 'meet at the pier',
  Object? days,
  Object? time,
}) => {
  'change': 'made',
  'by': by,
  'to': to,
  'what': what,
  'days': ?days,
  'time': ?time,
};

String _id(int index) => '00000000-0000-4000-8000-00000000000$index';

/// A stored turn that holds [changes].
Map<String, dynamic> _turn(CommitmentChanges changes) => {
  'outcomes': [
    {'kind': 'commitments', 'payload': changes.payload},
  ],
};

CommitmentChanges _change(
  List<Map<String, Object?>> updates, {
  List<Map<String, dynamic>> existing = const [],
  String said = 'Meet me at the pier, she says. I will write a letter.',
  WorldClock clock = _noon,
  Object? removed,
}) => commitmentChanges(
  [for (final (i, one) in updates.indexed) _proposal(one, _id(i))],
  existing: existing,
  said: said,
  player: 'Ren',
  names: const ['Mara Voss', 'Old Tam'],
  clock: clock,
  removed: removed,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('made', () {
    test('keeps who, to whom, what and when', () {
      final one = _change([
        _made(by: 'Mara', to: 'you', days: 1, time: 'evening'),
      ]).made.single;
      expect((one.by, one.to), ('Mara Voss', 'Ren'));
      expect(one.id, 'p1');
      expect((one.dueDay, one.dueTime), (4, 'evening'));
      expect(one.dueText(_noon), 'tomorrow, evening');
    });

    test('a time alone is the next one to come', () {
      expect(_change([_made(time: 'evening')]).made.single.dueDay, 3);
      expect(_change([_made(time: 'morning')]).made.single.dueDay, 4);
      expect(_change([_made()]).made.single.dueDay, isNull);
      expect(_change([_made(days: -2)]).made.single.dueDay, isNull);
    });

    test('leaves out what the story did not say, and strangers', () {
      expect(_change([_made(what: 'burn the archive')]).isEmpty, isTrue);
      expect(_change([_made(by: 'Zed', to: 'Yan')]).isEmpty, isTrue);
      expect(_change([_made(by: 'Ren')]).isEmpty, isTrue);
      expect(_change([_made(what: '')]).isEmpty, isTrue);
      // One to a walk-on is kept.
      expect(
        _change([_made(by: 'Ren', to: 'the ferryman')]).made,
        hasLength(1),
      );
    });

    test('is not made twice, nor again once the player removed it', () {
      final first = _change([_made()]);
      final turns = [_turn(first)];
      final again = _made(by: 'Ren', to: 'Mara Voss', what: 'meet by the pier');
      expect(_change([_made(), again]).made, hasLength(1));
      expect(_change([again], existing: turns).isEmpty, isTrue);
      final removed = [commitmentRemoval(first.made.single)];
      expect(savedCommitments(turns, removed: removed), isEmpty);
      expect(
        _change([again], existing: turns, removed: removed).isEmpty,
        isTrue,
      );
      final other = _change(
        [_made(what: 'write a letter')],
        existing: turns,
        removed: removed,
      );
      expect(other.made.single.number, 2);
    });
  });

  test('kept, broken and moved name an open one, once', () {
    final turns = [
      _turn(_change([_made(days: 1), _made(what: 'write a letter')])),
    ];
    final next = _change([
      {'change': 'kept', 'id': 'p1'},
      {'change': 'broken', 'id': 'p1'},
      {'change': 'moved', 'id': '2', 'days': 2, 'time': 'night'},
      {'change': 'kept', 'id': 'p9'},
    ], existing: turns);
    expect(next.appliedIds, [_id(0), _id(2)]);
    final now = savedCommitments([...turns, _turn(next)]);
    expect(now.first.status, CommitmentStatus.kept);
    expect(now.last.dueText(_noon), 'in 2 days, night');
    expect(
      _change(
        [
          {'change': 'broken', 'id': 'p1'},
        ],
        existing: [...turns, _turn(next)],
      ).isEmpty,
      isTrue,
    );
  });

  test('one named in words, without its ID, is found', () {
    final turns = [
      _turn(_change([_made()])),
    ];
    final next = _change([
      {..._made(), 'change': 'kept'},
    ], existing: turns);
    expect(next.kept.single.number, 1);
  });

  test('the prompt lists it, and the cue asks for it when its time has come or '
      'gone by', () {
    final known = _change([_made(days: 1, time: 'evening')]).made;
    String cue(int day, int hour, {List<String> recent = const []}) =>
        commitmentCue(
          known,
          WorldClock(day: day, minute: hour * 60),
          recent: recent,
          player: 'Ren',
        );
    expect(
      commitmentsText(known, _noon),
      contains('p1: Mara Voss to Ren: meet at the pier (due tomorrow, evening'),
    );
    expect(cue(3, 12), '');
    expect(cue(4, 12), '');
    expect(cue(4, 19), contains('The time for it is now.'));
    expect(cue(4, 23), contains('propose "broken" for p1'));
    // Not while the story has it in hand, and not for ever.
    expect(cue(4, 19, recent: ['The pier is dark.']), '');
    expect(cue(4, 19, recent: ['The pier.', 'a', 'b', 'c']), isNotEmpty);
    expect(cue(9, 9), '');
    expect(commitmentsText(const [], _noon), '');
  });

  test('the player is not made to keep theirs', () {
    final known = _change([
      _made(by: 'Ren', to: 'Mara Voss', what: 'write a letter', days: 0),
    ]).made;
    expect(
      commitmentCue(known, _noon, recent: const [], player: 'Ren'),
      allOf(
        contains('one of the lines Mara Voss says aloud'),
        contains('Do not decide for Ren'),
      ),
    );
  });

  test('is not settled in a turn that never names it', () {
    final turns = [
      _turn(
        _change([
          _made(what: 'bring Ren the red lantern'),
        ], said: 'I will bring you my red lantern.'),
      ),
    ];
    CommitmentChanges broken(String said) => _change(
      [
        {'change': 'broken', 'id': 'p1'},
      ],
      existing: turns,
      said: said,
    );
    expect(broken('There is no lantern.').broken, hasLength(1));
    expect(broken('Ren brings bread. Mara talks of the rain.').isEmpty, isTrue);
  });

  test('a night runs into the small hours', () {
    final one = _change([_made(days: 0, time: 'night')]).made.single;
    expect(one.due(const WorldClock(day: 4, minute: 60)), CommitmentDue.now);
    expect(
      one.due(const WorldClock(day: 4, minute: 6 * 60)),
      CommitmentDue.passed,
    );
  });

  test('a few at most are listed, those whose time has come first', () {
    final known = [
      for (var i = 1; i <= 12; i++)
        Commitment(number: i, by: 'A', to: 'B', what: 'w$i'),
      const Commitment(number: 13, by: 'A', to: 'B', what: 'due', dueDay: 3),
    ];
    final lines = commitmentsText(known, _noon).split('\n');
    expect(lines.where((line) => line.startsWith('- p')), hasLength(8));
    expect(lines[1], startsWith('- p13'));
  });

  group('a broken promise', () {
    final known = [
      const Commitment(number: 1, by: 'Ren', to: 'Mara', what: 'write'),
      const Commitment(number: 2, by: 'Mara', to: 'Ren', what: 'write'),
    ];
    List<Map<String, dynamic>> after(
      String id, [
      double? score,
      String said = 'I never did write.',
    ]) => withBrokenPromises(
      [
        if (score != null)
          {
            'type': 'npc_state',
            'updates': {
              'relationships': {'Ren': score, 'Tam': 0.5},
            },
          },
        {
          'type': 'commitment',
          'updates': {'change': 'broken', 'id': id},
        },
      ],
      known: known,
      said: said,
      playerName: 'Ren',
      npcName: 'Mara',
      relationships: const {'Ren': 0.4},
    );

    test('of the player lowers how the NPC feels', () {
      Object? score(List<Map<String, dynamic>> proposals) =>
          ((proposals.last['updates'] as Map)['relationships'] as Map)['Ren'];
      expect(score(after('p1')), closeTo(0.25, 1e-9));
      expect(score(after('p1', 0.5)), closeTo(0.25, 1e-9));
      final kept = (after('p1', 0.5).last['updates'] as Map)['relationships'];
      expect((kept as Map)['Tam'], 0.5);
      // A fall as large already said stays as it is.
      expect(after('p1', 0.1), hasLength(2));
    });

    test('of the NPC, or one nobody made, does not', () {
      expect(after('p2'), hasLength(1));
      expect(after('p7'), hasLength(1));
      expect(after('p1', null, 'It rains.'), hasLength(1));
    });
  });

  group('in play', () {
    late MemoryDatabase database;
    late LocalTurnStore store;
    late JournalService journal;
    late String next;
    late String sent;
    late DirectTurnProvider provider;
    var turn = 0;

    Future<void> start(String type) async {
      database = MemoryDatabase();
      store = LocalTurnStore(database, recapLabel: 'Recap');
      journal = JournalService(database);
      await saveCampaignRows(
        database,
        _campaign,
        campaign: {'campaign_type': type, 'play_style': 'narrative'},
      );
      provider = DirectTurnProvider(
        store: store,
        sx5: Sx5Loader(sourceUrl: ''),
        openRouter: OpenRouterClient(
          keyStore: FakeKeyStore(key: 'sk-test'),
          httpClient: MockClient.streaming((request, body) async {
            final json = jsonDecode(
              await utf8.decoder.bind(body).join(),
            ) as Map<String, dynamic>;
            sent = [
              for (final message in json['messages'] as List)
                messageText(message as Object),
            ].join('\n');
            return sseResponse([openRouterDelta(next), openRouterDone]);
          }),
        ),
      );
    }

    Future<void> play([
      List<Map<String, Object?>> updates = const [],
      String line = 'I promise to write a letter.',
    ]) {
      next = jsonEncode({
        'narration': 'The rain goes on.',
        'proposals': [
          for (final one in updates)
            {'type': 'commitment', 'updates': one, 'reason': ''},
        ],
      });
      return provider
          .stream(
            TurnTrace('r'),
            campaignId: _campaign,
            playerInput: line,
            turnId: 'turn-${++turn}',
          )
          .drain<void>();
    }

    Future<(String, String)> names() async {
      final row = (await database.get('campaigns', _campaign))!;
      Future<String> name(String key) async =>
          '${(await database.get('characters', '${row[key]}'))!['name']}';
      return (await name('user_character_id'), await name('primary_npc_id'));
    }

    test('made on turn 5, it is in the prompt on turn 60', () async {
      await start('relationship');
      final (player, npc) = await names();
      for (var i = 1; i < 5; i++) {
        await play(const [], 'I wait.');
      }
      await play([_made(by: player, to: npc, what: 'write a letter')]);
      for (var i = 6; i <= 60; i++) {
        await play(const [], 'I wait.');
      }
      expect(sent, contains('- p1: $player to $npc: write a letter'));
    });

    test('broken, it lowers the relationship and is journaled; Undo takes it '
        'back', () async {
      await start('relationship');
      final (player, npc) = await names();
      Future<double> score() async {
        final row = (await database.get('campaigns', _campaign))!;
        final state = await EngineStateStore(database)
            .npcState(_campaign, '${row['primary_npc_id']}');
        return playerScore(state?.relationships ?? const {}, player) ?? 0;
      }

      await play([_made(by: player, to: npc, what: 'write a letter')]);
      expect(sent, contains('"type": "commitment"'));
      final before = await score();
      await play([
        {'change': 'broken', 'id': 'p1'},
      ], 'There will be no letter.');
      expect(await score(), lessThan(before));
      expect((await journal.load(_campaign)).last.eventType, 'promise_broken');
      await play(const [], 'I wait.');
      expect(sent, contains('write a letter: broken'));
      await store.undoLastTurn(_campaign);
      await store.undoLastTurn(_campaign);
      expect(await score(), before);
      expect(
        (await journal.commitments(_campaign)).list.single.status,
        CommitmentStatus.open,
      );
    });

    test('an adventure is as it was', () async {
      await start('adventure');
      final (player, npc) = await names();
      await play([_made(by: player, to: npc, what: 'write a letter')]);
      expect(sent, isNot(contains('"commitment"')));
      expect((await journal.commitments(_campaign)).list, isEmpty);
    });

    testWidgets('the player sees them in the journal and can remove one', (
      tester,
    ) async {
      await start('relationship');
      final (player, npc) = await names();
      await tester.runAsync(
        () =>
            play([_made(by: player, to: npc, what: 'write a letter', days: 1)]),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: JournalPage(campaignId: _campaign, journal: journal),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Promises and plans'), findsOneWidget);
      expect(find.text('$player to $npc: write a letter'), findsOneWidget);
      expect(find.text('Due tomorrow'), findsOneWidget);
      final remove = find.byKey(const Key('journal-promise-remove-1'));
      await tester.ensureVisible(remove);
      await tester.pumpAndSettle();
      await tester.tap(remove);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('journal-promises')), findsNothing);
      await tester.runAsync(() => play(const [], 'I wait.'));
      expect(sent, isNot(contains('- p1')));
    });
  });
}
