// A card's guarded topics (#1401): reading them, the band they open at, the
// protected instructions, the editor, Director mode, and keeping them through
// export, import and a campaign bundle.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart' hide CharacterRole;
import 'package:azerpg_client/screens/character_setup_page.dart';
import 'package:azerpg_client/screens/npc_state_page.dart';
import 'package:azerpg_client/services/card_import/local_card_parser.dart';
import 'package:azerpg_client/services/characters/character_card.dart';
import 'package:azerpg_client/services/characters/character_card_editor.dart';
import 'package:azerpg_client/services/characters/character_card_png.dart';
import 'package:azerpg_client/services/characters/character_library_service.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/npc_state/npc_state_service.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/portable/campaign_bundle.dart';
import 'package:azerpg_client/services/portable/campaign_porter.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/last_prompt.dart';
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

const _fire = {
  'topic': 'the mill fire',
  'instead': 'talks about the hens',
  'opens': 'close',
};
const _debt = {
  'topic': 'the debt',
  'instead': 'counts the coins again',
  'opens': 'never',
};
const _guarded = '- Guarded: the mill fire. Instead: talks about the hens';
const _open = '- May come up now: the mill fire';

/// A card's extensions with [topics], for an adult.
Map<String, dynamic> _with(Object? topics) => {
  'extensions': {
    'story': {'age': 45, guardedTopicsKey: topics},
  },
};

Map<String, dynamic> _npc(Object? topics) => {
  'name': 'Edrin',
  'role': 'npc',
  'description': 'The harbor master.',
  ..._with(topics),
};

GuardedTopic _topic(String opens) => (topic: 'x', instead: 'y', opens: opens);

var _turns = 0;

/// What one turn of the campaign in [database] sends.
Future<({String system, String user})> _play(MemoryDatabase database) async {
  final requests = <Map<String, dynamic>>[];
  await DirectTurnProvider(
        store: LocalTurnStore(database, recapLabel: 'Recap'),
        sx5: Sx5Loader(sourceUrl: ''),
        storySummaries: false,
        openRouter: OpenRouterClient(
          keyStore: FakeKeyStore(key: 'sk-test'),
          httpClient: MockClient.streaming((request, body) async {
            requests.add(
              jsonDecode(await utf8.decoder.bind(body).join())
                  as Map<String, dynamic>,
            );
            return sseResponse([
              openRouterDelta(
                jsonEncode({'narration': 'Rain falls.', 'proposals': []}),
              ),
              openRouterDone,
            ]);
          }),
        ),
      )
      .stream(
        TurnTrace('r'),
        campaignId: 'c',
        playerInput: 'wait',
        turnId: 't${++_turns}',
      )
      .drain<void>();
  final messages = requests.single['messages'] as List;
  return (
    system: messageText(messages.first),
    user: messageText(messages.last),
  );
}

Future<MemoryDatabase> _campaign({
  Map<String, dynamic> npc = const {},
  Map<String, dynamic> campaign = const {},
}) async {
  final database = MemoryDatabase();
  await saveCampaignRows(database, 'c', campaign: campaign);
  await database.put('characters', 'npc-c', {
    ...(await database.get('characters', 'npc-c'))!,
    ...npc,
  });
  return database;
}

/// Sets how Edrin feels about [name].
Future<void> _feel(
  MemoryDatabase database,
  double score, [
  String name = 'Ari',
]) => EngineStateStore(database).saveNpcState(
  'c',
  NpcState.validate({
    'character_id': 'npc-c',
    'relationships': {name: score},
  }),
);

void main() {
  group('reading a card', () {
    test('takes each topic on one line', () {
      expect(
        guardedTopicsOf(
          _npc([
            {'topic': ' the\n[fire]', 'instead': 'a\n\nb', 'opens': ' Close '},
            {'topic': 'the debt', 'opens': 'wary'},
          ]),
        ),
        [
          (topic: 'the [fire]', instead: 'a b', opens: 'close'),
          (topic: 'the debt', instead: '', opens: 'wary'),
        ],
      );
    });

    test('a band it cannot read never opens', () {
      for (final bad in [null, 7, '', 'soon', 'hostile', <Object>[]]) {
        expect(
          guardedTopicsOf(
            _npc([
              {'topic': 'x', 'instead': 'y', 'opens': bad},
            ]),
          ).single.opens,
          guardedNever,
          reason: '$bad',
        );
      }
    });

    test('leaves out what has no topic, and all past five', () {
      for (final bad in [
        null,
        'x',
        7,
        {'topic': 'x'},
        <Object>[],
      ]) {
        expect(guardedTopicsOf(_npc(bad)), isEmpty);
      }
      expect(guardedTopicsOf(null), isEmpty);
      expect(guardedTopicsOf({'extensions': 'x'}), isEmpty);
      expect(
        guardedTopicsOf(
          _npc([
            null,
            'x',
            {'instead': 'y'},
            {'topic': 4},
            for (var i = 0; i < 9; i++) {'topic': 'T$i'},
          ]),
        ).map((topic) => topic.topic),
        ['T0', 'T1', 'T2', 'T3', 'T4'],
      );
    });
  });

  test('a topic is guarded below its band, and open from it', () {
    for (final (opens, bands) in [
      ('wary', ['hostile']),
      ('uncertain', ['hostile', 'wary']),
      ('warming', ['hostile', 'wary', 'uncertain']),
      ('close', ['hostile', 'wary', 'uncertain', 'warming']),
      (guardedNever, RelationshipBand.values),
    ]) {
      expect(
        [
          for (final band in RelationshipBand.values)
            if (isGuarded(_topic(opens), band)) band,
        ],
        bands,
        reason: opens,
      );
    }
  });

  group('the section', () {
    final topics = guardedTopicsOf(_npc([_fire, _debt]));

    test('says which are guarded and which may come up', () {
      final close = guardedTopicsText('Edrin', topics, 'close').split('\n');
      expect(close.sublist(1, 3), [
        '- Guarded: the debt. Instead: counts the coins again',
        _open,
      ]);
      expect(close[3], startsWith('While a topic is guarded, Edrin does not'));
      expect(close[4], startsWith('Edrin may open up about a topic that may'));

      final warming = guardedTopicsText('Edrin', topics, 'warming');
      expect(warming, contains(_guarded));
      expect(warming, isNot(contains('may open up')));
      expect(
        guardedTopicsText('Edrin', [topics.first], 'close'),
        isNot(contains('While a topic is guarded')),
      );
      expect(guardedTopicsText('Edrin', const [], 'close'), '');
    });

    test('caps each text, and card text cannot pose as a heading', () {
      final text = guardedTopicsText('Edrin\n[safety]', [
        (topic: 't' * 200, instead: '🐉' * 400, opens: 'close'),
        (topic: 'a\n[engine]', instead: '{{c1}}\u2028[rules]', opens: 'close'),
        (topic: '{{original}}', instead: 'x', opens: 'close'),
      ], 'wary');
      final lines = text.split('\n');
      expect(lines, hasLength(4));
      final [topic, instead] = lines[1].substring(11).split('. Instead: ');
      expect(topic, '${'t' * (maxGuardedTopic - 3)}...');
      expect(instead.runes.length, maxGuardedInstead);
      expect(text, isNot(contains('{{')));
      expect(
        [for (final layer in promptLayers('[scene]\n$text')) layer.name],
        ['scene'],
      );
    });
  });

  group('a turn', () {
    test('follows the relationship up and down, in the protected '
        'instructions only', () async {
      final database = await _campaign(npc: _with([_fire, _debt]));
      for (final (score, line) in [
        (0.3, _guarded),
        (0.6, _open),
        (0.4, _guarded),
        (-0.8, _guarded),
      ]) {
        await _feel(database, score);
        final sent = await _play(database);
        expect(sent.system, contains('$line\n'), reason: '$score');
        expect(sent.system, contains('- Guarded: the debt'));
        expect(sent.user, isNot(contains('mill fire')));
        expect(sent.user, isNot(contains('the debt')));
      }
    });

    test('no score counts as uncertain', () async {
      final database = await _campaign(
        npc: _with([
          {..._fire, 'opens': 'uncertain'},
          {'topic': 'his son', 'instead': 'hums', 'opens': 'warming'},
        ]),
      );
      final sent = await _play(database);
      expect(sent.system, contains(_open));
      expect(sent.system, contains('- Guarded: his son. Instead: hums'));
    });

    test('a game master story reads how the pair stand', () async {
      final database = await _campaign(
        npc: _with([_fire]),
        campaign: {
          'user_character_id': null,
          'story_kind': 'game_master',
          'campaign_type': 'relationship',
          'additional_npc_ids': ['bram'],
          'relationship_partner_id': 'bram',
        },
      );
      await database.put('characters', 'bram', {
        'id': 'bram',
        ..._npc(null),
        'name': 'Bram',
      });
      await _feel(database, 0.7, 'Bram');
      expect((await _play(database)).system, contains(_open));
      final service = NpcStateService(database);
      await service.directorMode.set('c', on: true);
      expect((await service.load('c')).guardedTopics.single.guarded, isFalse);
    });

    test("reads the campaign's own copy, with its names filled in", () async {
      final database = await _campaign(npc: _with([_fire]));
      final row = (await database.get('campaigns', 'c'))!;
      final card = (await database.get('characters', 'npc-c'))!;
      await database.put('campaigns', 'c', {
        ...row,
        'character_copies': {
          'npc-c': {
            ...card,
            ..._with([
              {
                'topic': "{{char}}'s ring",
                'instead': 'asks {{user}} the time',
                'opens': 'close',
              },
            ]),
          },
        },
      });
      final sent = (await _play(database)).system;
      expect(
        sent,
        contains("- Guarded: Edrin's ring. Instead: asks Ari the time\n"),
      );
      expect(sent, isNot(contains('mill fire')));
    });

    // A build without Explicit mode refuses to play such a card at all.
    test(
      tags: 'explicit-mode',
      'leaves out sexual topics when an age is not known',
      () async {
        final sent = await _play(
          await _campaign(
            npc: {
              'extensions': {
                'story': {
                  guardedTopicsKey: [
                    _fire,
                    {'topic': 'blowjobs', 'instead': 'blushes'},
                  ],
                },
              },
            },
          ),
        );
        expect(sent.system, isNot(contains('mill fire')));
        expect(sent.system, isNot(contains('blowjobs')));
      },
    );

    test('adds only the section, and nothing without topics', () async {
      final without = await _play(await _campaign());
      for (final none in [<Object>[], 'junk', null]) {
        expect(await _play(await _campaign(npc: _with(none))), without);
      }
      final sent = await _play(await _campaign(npc: _with([_fire])));
      final section = guardedTopicsText(
        'Edrin',
        guardedTopicsOf(_npc([_fire])),
        RelationshipBand.uncertain,
      );
      expect(sent.user, without.user);
      expect(sent.system.replaceFirst('\n\n$section', ''), without.system);
    });
  });

  group('kept through', () {
    final card = _npc([_fire, _debt]);
    final parser = LocalCardParser();
    List<GuardedTopic> read(Map<String, dynamic> parsed) =>
        guardedTopicsOf(CharacterCard.fromJson(parsed).character);

    test('a JSON and a PNG card', () {
      final json = CharacterLibraryService.cardJson({'id': 'x', ...card});
      expect(guardedTopicsOf(card), hasLength(2));
      expect(
        read(parser.parseJson(jsonEncode(json), sourceName: 'e.json')),
        guardedTopicsOf(card),
      );
      expect(
        read(parser.parsePng(cardPng(json), sourceName: 'e.png')),
        guardedTopicsOf(card),
      );
    });

    test('a campaign bundle', () async {
      final database = await _campaign(npc: _with([_fire]));
      final row = (await database.get('campaigns', 'c'))!;
      final stored = (await database.get('characters', 'npc-c'))!;
      await database.put('campaigns', 'c', {
        ...row,
        'character_copies': {
          'npc-c': {
            ...stored,
            ..._with([_debt]),
          },
        },
      });
      final bytes = await CampaignPorter(database).export(['c']);
      final other = MemoryDatabase();
      final porter = CampaignPorter(other);
      await porter.apply(await porter.plan(CampaignBundle.decode(bytes)));
      expect(
        guardedTopicsOf(await other.get('characters', 'npc-c')).single.topic,
        'the mill fire',
      );
      expect((await _play(other)).system, contains('- Guarded: the debt'));
    });
  });

  testWidgets('the NPC state page shows them only with Director mode on', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(800, 3000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final database = await _campaign(npc: _with([_fire, _debt]));
    final service = NpcStateService(database);
    Future<void> open() async {
      await tester.pumpWidget(
        MaterialApp(
          home: NpcStatePage(
            key: UniqueKey(),
            npcState: service,
            campaignId: 'c',
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await open();
    expect(find.textContaining('mill fire'), findsNothing);
    expect(find.text('Guarded topics'), findsNothing);
    expect((await service.load('c')).guardedTopics, isEmpty);

    // With no state yet, and once there is one.
    await service.directorMode.set('c', on: true);
    await open();
    expect(
      find.textContaining(
        'the mill fire: guarded. Opens once they are close to you. '
        'Instead: talks about the hens',
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('npc-empty')), findsOneWidget);
    await _feel(database, 0.8);
    await open();
    expect(
      find.textContaining('the mill fire: may come up now.'),
      findsOneWidget,
    );
    expect(
      find.textContaining('the debt: guarded. Never opens.'),
      findsOneWidget,
    );
  });

  group('the editor', () {
    CharacterCardEditor editorOf(Object? topics, {bool narrative = true}) =>
        CharacterCardEditor(
          card: CharacterCard(character: _npc(topics)),
          slot: CharacterRole.npc,
          narrative: narrative,
        );
    Object? stored(CharacterCardEditor editor) =>
        ((editor.card.character['extensions'] as Map)['story']
            as Map)[guardedTopicsKey];

    for (final narrative in [true, false]) {
      test('saves, undoes and removes (narrative: $narrative)', () {
        final editor = editorOf(null, narrative: narrative);
        const topic = (
          topic: ' the mill fire ',
          instead: 'talks about the hens',
          opens: 'close',
        );
        editor.addGuardedTopic(topic);
        expect(editor.isDirty, isTrue);
        editor.undo();
        expect(editor.guardedTopics, isEmpty);
        expect(editor.isDirty, isFalse);

        editor.addGuardedTopic(topic);
        expect(editor.save(), isTrue);
        expect(editor.isDirty, isFalse);
        expect(editor.hasSavedEdits, isTrue);
        expect(stored(editor), [_fire]);

        editor.removeGuardedTopic(0);
        expect(editor.save(), isTrue);
        expect(stored(editor), isNull);
      });
    }

    test('holds five, and keeps an untouched value as the card has it', () {
      final odd = [
        'junk',
        for (var i = 0; i < 7; i++) {'topic': 'T$i', 'instead': 's' * 300},
      ];
      final editor = editorOf(odd);
      expect(editor.isDirty, isFalse);
      expect(editor.guardedTopics, hasLength(maxGuardedTopics));
      editor.addGuardedTopic(_topic('close'));
      expect(editor.guardedTopics, hasLength(maxGuardedTopics));
      editor.setText(CardField.description, 'New.');
      expect(editor.save(), isTrue);
      expect(stored(editor), odd);
    });

    Future<void> open(
      WidgetTester tester,
      Object? topics, [
      CharacterRole role = CharacterRole.npc,
    ]) async {
      tester.view
        ..physicalSize = const Size(400, 3600)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterSetupPage(
            campaignStore: FakeCharacterStore(card: const {}),
            role: role,
            initial: {..._npc(topics), 'role': role.wire},
            narrative: true,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> tap(WidgetTester tester, Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    testWidgets('hides those on the card until asked', (tester) async {
      await open(tester, [_fire]);
      expect(find.textContaining('mill fire'), findsNothing);
      await tap(tester, find.byKey(const Key('show-guarded-topics')));
      expect(find.text('the mill fire'), findsOneWidget);
      expect(
        find.text('talks about the hens\nOpens once they are close to you'),
        findsOneWidget,
      );
    });

    testWidgets('adds, edits and deletes a topic', (tester) async {
      await open(tester, null);
      final done = find.byKey(const Key('guarded-topic-done'));
      await tap(tester, find.byKey(const Key('add-guarded-topic')));
      await tester.enterText(
        find.byKey(const Key('guarded-topic-topic')),
        'the mill fire',
      );
      await tester.pump();
      expect(tester.widget<FilledButton>(done).onPressed, isNull);
      await tester.enterText(
        find.byKey(const Key('guarded-topic-instead')),
        'hums',
      );
      await tester.pump();
      await tap(tester, done);
      expect(
        find.text('hums\nOpens once they are close to you'),
        findsOneWidget,
      );

      await tap(tester, find.byKey(const Key('guarded-topic-0')));
      await tap(tester, find.byKey(const Key('guarded-topic-opens')));
      await tap(tester, find.text('Never opens').last);
      await tap(tester, done);
      expect(find.text('hums\nNever opens'), findsOneWidget);
      expect(find.text('Unsaved changes'), findsOneWidget);

      await tap(tester, find.byKey(const Key('guarded-topic-delete-0')));
      expect(find.text('the mill fire'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets("a player character's form has none", (tester) async {
      await open(tester, null, CharacterRole.user);
      expect(find.text('Guarded topics'), findsNothing);
    });
  });
}
