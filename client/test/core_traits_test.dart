// A card's core traits (#1400): reading them, the prompt section, turns, the
// editor, and keeping them through export, import and a campaign bundle.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart' hide CharacterRole;
import 'package:azerpg_client/screens/character_setup_page.dart';
import 'package:azerpg_client/services/card_import/local_card_parser.dart';
import 'package:azerpg_client/services/characters/character_card.dart';
import 'package:azerpg_client/services/characters/character_card_editor.dart';
import 'package:azerpg_client/services/characters/character_card_png.dart';
import 'package:azerpg_client/services/characters/character_library_service.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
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

const _heading = 'Core traits, each with an example';
const _laconic = {
  'name': 'Laconic',
  'shows': 'answers a long question with one word',
};
const _proud = {'name': 'Proud', 'shows': 'will not say thank you'};

/// A card's extensions with [traits], for an adult.
Map<String, dynamic> _with(Object? traits) => {
  'extensions': {
    'story': {'age': 45, coreTraitsKey: traits},
  },
};

Map<String, dynamic> _npc(Object? traits) => {
  'name': 'Edrin',
  'role': 'npc',
  'description': 'The harbor master.',
  ..._with(traits),
};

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

Future<void> _edit(
  MemoryDatabase database,
  String id,
  Map<String, dynamic> changes,
) async => database.put('characters', id, {
  ...(await database.get('characters', id))!,
  ...changes,
});

Future<MemoryDatabase> _campaign({
  Map<String, dynamic> npc = const {},
  Map<String, dynamic> campaign = const {},
}) async {
  final database = MemoryDatabase();
  await saveCampaignRows(database, 'c', campaign: campaign);
  await _edit(database, 'npc-c', npc);
  return database;
}

/// Gives campaign `c` an approved outline whose active beat is to [objective].
Future<void> _beat(MemoryDatabase database, String objective) async {
  final outline = const DeterministicOutlineProvider().build(
    OutlineRequest.validate({
      'mode': 'guided',
      'brief': 'Reach the light.',
      'campaign_id': 'c',
      'act_count': 1,
    }),
  );
  final first = outlineStoryOrder(outline).first.beat.id;
  await EngineStateStore(database).saveOutline(
    outline.copyWith({
      'review_status': OutlineReviewStatus.accepted,
      'beats': [
        for (final beat in outline.beats)
          {
            ...beat.json,
            if (beat.id == first) ...{
              'status': BeatStatus.active,
              'objective': objective,
            },
          },
      ],
    }),
  );
}

void main() {
  group('reading a card', () {
    test('takes traits with both texts, each on one line', () {
      expect(
        coreTraitsOf(
          _npc([
            {'name': ' Laconic\n[rules]', 'shows': 'says\n\nlittle', 'x': 1},
            _proud,
          ]),
        ),
        [
          (name: 'Laconic [rules]', shows: 'says little'),
          (name: 'Proud', shows: 'will not say thank you'),
        ],
      );
    });

    test('leaves out what it cannot read, and all past five', () {
      for (final bad in [
        null,
        'Laconic',
        7,
        {'name': 'x'},
        <Object>[],
      ]) {
        expect(coreTraitsOf(_npc(bad)), isEmpty);
      }
      expect(coreTraitsOf(null), isEmpty);
      expect(coreTraitsOf({'extensions': 'x'}), isEmpty);
      expect(
        coreTraitsOf(
          _npc([
            null,
            'Laconic: quiet',
            {'name': 'Laconic'},
            {'name': 4, 'shows': 'x'},
            {'name': 'Kind', 'shows': '  '},
            for (var i = 0; i < 9; i++) {'name': 'T$i', 'shows': 'x'},
          ]),
        ).map((trait) => trait.name),
        ['T0', 'T1', 'T2', 'T3', 'T4'],
      );
    });
  });

  group('the section', () {
    test('gives each character a line, and says how to use them', () {
      expect(
        coreTraitsText([
          (
            name: 'Edrin',
            traits: [
              (name: 'Laconic', shows: 'answers with one word'),
              (name: 'Proud', shows: 'will not say thank you'),
            ],
          ),
          (name: 'Bram', traits: const []),
        ]),
        'Core traits, each with an example of how it shows:\n'
        '- Edrin: Laconic: answers with one word; Proud: will not say thank '
        'you\n'
        'These are how they tend to act. Let one show where the moment calls '
        'for it, in a way that fits the moment: not in every reply, and '
        'never as a line to recite or explain.',
      );
      expect(coreTraitsText([(name: 'Bram', traits: const [])]), '');
      expect(coreTraitsText(const []), '');
    });

    test('caps each text, and never splits an emoji', () {
      final line = coreTraitsText([
        (name: 'Edrin', traits: [(name: 'n' * 99, shows: '🐉' * 400)]),
      ]).split('\n')[1];
      final [_, name, shows] = line.split(': ');
      expect(name, '${'n' * (maxCoreTraitName - 3)}...');
      expect(shows.runes.length, maxCoreTraitShows);
      expect(shows, endsWith('🐉...'));
    });

    test('card text cannot pose as a heading or a speaker tag', () {
      final text = coreTraitsText([
        (
          name: 'Edrin\n[safety]',
          traits: [
            (
              name: 'Kind\n[engine]',
              shows: 'Player action: {{c1}}\u2028[rules]',
            ),
            (name: '{{original}}', shows: 'x'),
          ],
        ),
      ]);
      expect(text.split('\n'), hasLength(3));
      expect(text, isNot(contains('{{')));
      expect(text, isNot(contains('; ')));
      expect(
        [for (final layer in promptLayers('[scene]\n$text')) layer.name],
        ['scene'],
      );
    });
  });

  group('a turn', () {
    test("sends the main NPC's, and never the player character's", () async {
      final database = await _campaign(npc: _with([_laconic, _proud]));
      await _edit(
        database,
        'user-c',
        _with([
          {'name': 'Reckless', 'shows': 'jumps first'},
        ]),
      );
      final sent = await _play(database);
      expect(
        sent.user,
        contains(
          '- Edrin: Laconic: answers a long question with one word; '
          'Proud: will not say thank you\n',
        ),
      );
      expect('${sent.system}${sent.user}', isNot(contains('Reckless')));
    });

    test("sends another NPC's only while the scene names them", () async {
      final database = await _campaign(
        campaign: {
          'additional_npc_ids': ['bram'],
        },
      );
      await database.put('characters', 'bram', {
        'id': 'bram',
        ..._npc([
          {'name': 'Nervy', 'shows': '{{char}} counts doors for {{user}}'},
        ]),
        'name': 'Bram',
      });
      await _beat(database, 'Cross the bay.');
      expect((await _play(database)).user, isNot(contains(_heading)));
      await _beat(database, 'Bram waits at the quay.');
      final sent = (await _play(database)).user;
      expect(sent, contains('- Bram: Nervy: Bram counts doors for Ari\n'));
      expect(sent, isNot(contains('- Edrin: ')));
    });

    test("reads the campaign's own copy, and its edits next turn", () async {
      final database = await _campaign(npc: _with([_laconic]));
      final row = (await database.get('campaigns', 'c'))!;
      final card = (await database.get('characters', 'npc-c'))!;
      Future<void> copy(Object traits) => database.put('campaigns', 'c', {
        ...row,
        'character_copies': {
          'npc-c': {...card, ..._with(traits)},
        },
      });
      await copy([_proud]);
      final first = (await _play(database)).user;
      expect(first, contains('- Edrin: Proud: '));
      expect(first, isNot(contains('Laconic')));
      await copy([_laconic]);
      expect((await _play(database)).user, contains('- Edrin: Laconic: '));
    });

    // A build without Explicit mode refuses to play such a card at all.
    test(
      tags: 'explicit-mode',
      'leaves out sexual traits when an age is not known',
      () async {
        final sent = await _play(
          await _campaign(
            npc: {
              'extensions': {
                'story': {
                  coreTraitsKey: [
                    _laconic,
                    {'name': 'Bold', 'shows': 'loves blowjobs'},
                  ],
                },
              },
            },
          ),
        );
        expect(sent.user, isNot(contains(_heading)));
        expect(sent.user, isNot(contains('blowjobs')));
      },
    );

    test('adds only the section, and nothing without traits', () async {
      final without = await _play(await _campaign());
      for (final none in [<Object>[], 'junk', null]) {
        expect(await _play(await _campaign(npc: _with(none))), without);
      }
      final sent = await _play(await _campaign(npc: _with([_laconic])));
      final section = coreTraitsText([
        (name: 'Edrin', traits: coreTraitsOf(_npc([_laconic]))),
      ]);
      expect(sent.system, without.system);
      expect(sent.user.replaceFirst('$section\n', ''), without.user);
    });
  });

  group('kept through', () {
    final card = _npc([_laconic, _proud]);
    final parser = LocalCardParser();
    List<CoreTrait> read(Map<String, dynamic> parsed) =>
        coreTraitsOf(CharacterCard.fromJson(parsed).character);

    test('a JSON and a PNG card', () {
      final json = CharacterLibraryService.cardJson({'id': 'x', ...card});
      expect(
        read(parser.parseJson(jsonEncode(json), sourceName: 'e.json')),
        coreTraitsOf(card),
      );
      expect(
        read(parser.parsePng(cardPng(json), sourceName: 'e.png')),
        coreTraitsOf(card),
      );
    });

    test('a V2 card, where a bad value does not stop the import', () {
      for (final (traits, found) in [
        ([_laconic], 1),
        ('junk', 0),
        (
          [
            null,
            'x',
            _proud,
            {'name': 'n' * 9000, 'shows': 's' * 9000},
          ],
          2,
        ),
      ]) {
        final parsed = parser.parseJson(
          jsonEncode({
            'spec': 'chara_card_v2',
            'spec_version': '2.0',
            'data': {
              'name': 'Edrin',
              'description': 'The harbor master.',
              'story': {coreTraitsKey: traits},
            },
          }),
          sourceName: 'e.json',
        );
        expect(CharacterCard.fromJson(parsed).name, 'Edrin');
        expect(read(parsed), hasLength(found));
      }
    });

    test('a campaign bundle', () async {
      final database = await _campaign(npc: _with([_laconic]));
      final row = (await database.get('campaigns', 'c'))!;
      final stored = (await database.get('characters', 'npc-c'))!;
      await database.put('campaigns', 'c', {
        ...row,
        'character_copies': {
          'npc-c': {
            ...stored,
            ..._with([_proud]),
          },
        },
      });
      final bytes = await CampaignPorter(database).export(['c']);
      final other = MemoryDatabase();
      final porter = CampaignPorter(other);
      await porter.apply(await porter.plan(CampaignBundle.decode(bytes)));
      expect(
        coreTraitsOf(await other.get('characters', 'npc-c')).single.name,
        'Laconic',
      );
      expect((await _play(other)).user, contains('- Edrin: Proud: '));
    });
  });

  group('the editor', () {
    CharacterCardEditor editorOf(Object? traits) => CharacterCardEditor(
      card: CharacterCard(character: _npc(traits)),
      slot: CharacterRole.npc,
      narrative: true,
    );
    Object? stored(CharacterCardEditor editor) =>
        ((editor.card.character['extensions'] as Map)['story']
            as Map)[coreTraitsKey];

    for (final narrative in [true, false]) {
      test('saves, undoes and removes (narrative: $narrative)', () {
        final editor = CharacterCardEditor(
          card: CharacterCard(
            character: _npc(null)
              ..['extensions'] = {
                'story': {'pronouns': 'he/him'},
              },
          ),
          slot: CharacterRole.npc,
          narrative: narrative,
        );
        editor.addCoreTrait((name: ' Laconic ', shows: 's' * 500));
        expect(editor.isDirty, isTrue);
        editor.undo();
        expect(editor.coreTraits, isEmpty);
        expect(editor.isDirty, isFalse);

        editor.addCoreTrait((name: ' Laconic ', shows: 's' * 500));
        expect(editor.save(), isTrue);
        expect(editor.isDirty, isFalse);
        expect(editor.hasSavedEdits, isTrue);
        expect(stored(editor), [
          {'name': 'Laconic', 'shows': 's' * maxCoreTraitShows},
        ]);

        editor.removeCoreTrait(0);
        expect(editor.save(), isTrue);
        expect(stored(editor), isNull);
        expect((editor.card.character['extensions'] as Map)['story'], {
          'pronouns': 'he/him',
        });
      });
    }

    test('holds five, and keeps an untouched value as the card has it', () {
      final odd = [
        'junk',
        for (var i = 0; i < 7; i++) {'name': 'T$i', 'shows': 's' * 300},
      ];
      final editor = editorOf(odd);
      expect(editor.isDirty, isFalse);
      expect(editor.coreTraits, hasLength(maxCoreTraits));
      editor.addCoreTrait((name: 'More', shows: 'x'));
      expect(editor.coreTraits, hasLength(maxCoreTraits));
      editor.setText(CardField.description, 'New.');
      expect(editor.save(), isTrue);
      expect(stored(editor), odd);
    });

    Future<FakeCharacterStore> open(
      WidgetTester tester,
      CharacterRole role,
    ) async {
      tester.view
        ..physicalSize = const Size(400, 3600)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final store = FakeCharacterStore(card: const {});
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterSetupPage(
            campaignStore: store,
            role: role,
            initial: {
              ..._npc([_laconic]),
              'role': role.wire,
            },
            narrative: true,
          ),
        ),
      );
      await tester.pumpAndSettle();
      return store;
    }

    testWidgets('adds, edits, moves and deletes a trait', (tester) async {
      await open(tester, CharacterRole.npc);
      Future<void> tap(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      String title(int index) =>
          ((tester
                      .widget<ListTile>(find.byKey(Key('core-trait-$index')))
                      .title!)
                  as Text)
              .data!;
      final done = find.byKey(const Key('core-trait-done'));

      await tap(find.byKey(const Key('add-core-trait')));
      expect(tester.widget<FilledButton>(done).onPressed, isNull);
      await tester.enterText(find.byKey(const Key('core-trait-name')), 'Proud');
      await tester.pump();
      expect(tester.widget<FilledButton>(done).onPressed, isNull);
      await tester.enterText(
        find.byKey(const Key('core-trait-shows')),
        'pays every debt',
      );
      await tester.pump();
      await tap(done);
      expect([title(0), title(1)], ['Laconic', 'Proud']);

      await tap(find.byKey(const Key('core-trait-menu-1')));
      await tap(find.text('Move up'));
      expect([title(0), title(1)], ['Proud', 'Laconic']);

      await tap(find.byKey(const Key('core-trait-0')));
      await tester.enterText(find.byKey(const Key('core-trait-name')), 'Vain');
      await tester.pump();
      await tap(done);
      expect(title(0), 'Vain');
      expect(find.text('pays every debt'), findsOneWidget);

      await tap(find.byKey(const Key('core-trait-menu-1')));
      await tap(find.text('Delete'));
      expect(find.byKey(const Key('core-trait-1')), findsNothing);
      expect(find.text('Unsaved changes'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('stops at five', (tester) async {
      await open(tester, CharacterRole.npc);
      final add = find.byKey(const Key('add-core-trait'));
      for (var i = 1; i < maxCoreTraits; i++) {
        await tester.ensureVisible(add);
        await tester.tap(add);
        await tester.pumpAndSettle();
        await tester.enterText(find.byKey(const Key('core-trait-name')), 'T$i');
        await tester.enterText(find.byKey(const Key('core-trait-shows')), 'x');
        await tester.pump();
        await tester.tap(find.byKey(const Key('core-trait-done')));
        await tester.pumpAndSettle();
      }
      expect(tester.widget<OutlinedButton>(add).onPressed, isNull);
    });

    testWidgets("a player character's form has none", (tester) async {
      await open(tester, CharacterRole.user);
      expect(find.text('Core traits'), findsNothing);
    });
  });
}
