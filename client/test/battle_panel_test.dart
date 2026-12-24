// The battle panel (#1089): who is in the fight and what they have left. It
// comes with a fight and goes with it, follows turns, Undo and Regenerate,
// shows the Characters sheets' own numbers, and fits every window.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/screens/widgets/play/battle_panel.dart';
import 'package:azerpg_client/services/campaigns/campaign_characters_service.dart';
import 'package:azerpg_client/services/campaigns/play_sheet.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/settings/advanced_features_store.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'campaign_characters_test.dart'
    show addNpc, giveSheet, listNpcs, wizardSheet;
import 'engine/srd_support.dart';
import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/settle.dart';
import 'support/sse.dart';

const _id = 'c';

String _reply([List<Map<String, dynamic>> updates = const []]) => jsonEncode({
  'narration': 'Steel rings out.',
  'proposals': [
    for (final update in updates) {...update, 'reason': 'It happens.'},
  ],
});

Map<String, dynamic> _fight(Map<String, dynamic> updates) => {
  'type': 'fight',
  'updates': updates,
};

Map<String, dynamic> _change(String who, Map<String, dynamic> updates) => {
  'type': 'mechanical_change',
  'updates': {'character': who, ...updates},
};

final _begins = _reply([
  _fight({
    'change': 'started',
    'foes': [
      {'name': 'Cutpurse', 'like': 'Bandit', 'count': 2},
    ],
  }),
]);

final _panel = find.byKey(const Key('battle-panel'));
final _button = find.byKey(const Key('open-battle'));

/// The texts of the row [key], in order.
List<String> _row(WidgetTester tester, String key) => [
  for (final text in tester.widgetList<Text>(
    find.descendant(of: find.byKey(Key(key)), matching: find.byType(Text)),
  ))
    text.data!,
];

void _window(WidgetTester tester, Size size, [double scale = 1]) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

void main() {
  late MemoryDatabase db;
  late CampaignCharactersService service;

  /// What the story model replies, first to last.
  late List<String> replies;

  setUp(() {
    db = MemoryDatabase();
    service = CampaignCharactersService(db, rules: () async => loadSrdRules());
    replies = [];
  });

  /// Ari the wizard, Edrin with hit points of his own, and Bram, of whom
  /// nothing is recorded.
  Future<void> seed({String style = 'rules'}) async {
    await saveCampaignRows(db, _id, campaign: {'play_style': style});
    // With the numbers the sheet builder saves, which the engine plays by.
    final sheet = characterSheetOf({
      'extensions': {characterSheetKey: wizardSheet()},
    })!;
    await giveSheet(
      db,
      'user-$_id',
      wizardSheet(),
      extra: {
        'mechanical': sheetMechanical(
          deriveSheet(sheet, loadSrdRules()),
          const {},
        ),
      },
    );
    await giveSheet(
      db,
      'npc-$_id',
      null,
      extra: {
        'mechanical': {'hit_points_current': 12, 'hit_points_maximum': 12},
      },
    );
    await addNpc(db, 'bram', 'Bram');
    await listNpcs(db, ['bram']);
    await db.putSetting(AdvancedFeaturesStore.key, true);
  }

  Future<void> pumpPlay(
    WidgetTester tester, {
    required Size size,
    double scale = 1,
    bool advanced = true,
  }) async {
    _window(tester, size, scale);
    final client = TurnStreamClient(
      mode: ProviderMode.direct,
      localDatabase: db,
      sx5Loader: Sx5Loader(sourceUrl: ''),
      openRouterClient: OpenRouterClient(
        keyStore: FakeKeyStore(key: 'sk-test'),
        httpClient: MockClient.streaming(
          (request, body) async => sseResponse([
            openRouterDelta(replies.removeAt(0)),
            openRouterUsage(promptTokens: 1, completionTokens: 1, cost: 0.001),
            openRouterDone,
          ]),
        ),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: storybookTheme(),
        home: ConversationPage(
          campaignId: _id,
          cache: SecureStorageCacheStore(MemoryStorage()),
          streamClient: client,
          characters: service,
          advancedFeatures: advanced,
        ),
      ),
    );
    await settle(tester);
  }

  /// Lets the turn, the reload after it and the read of the battle finish.
  Future<void> finish(WidgetTester tester) async {
    // First without settling: a turn's progress bar never settles.
    await waitFor(tester, pageIdle, reason: 'the page to be idle');
    await settle(tester);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();
  }

  Future<void> play(WidgetTester tester, String reply) async {
    replies.add(reply);
    await tester.enterText(find.byType(TextField), 'I press on.');
    await tester.tap(find.byTooltip('Send'));
    await tester.pump();
    await waitFor(tester, () => replies.isEmpty, reason: 'the turn');
    await finish(tester);
  }

  Future<void> undo(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('undo-turn')).last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-undo')));
    await finish(tester);
  }

  /// The panel says of Ari and Edrin exactly what their sheets do.
  Future<void> expectMatchesSheets(WidgetTester tester) async {
    final data = (await tester.runAsync(() => service.load(_id)))!;
    for (final id in ['user-$_id', 'npc-$_id']) {
      final sheet = playSheetOf(
        data.characters.singleWhere((one) => one.id == id),
        rules: data.rules,
      );
      String? line(String section, String start) => sheet
          .section(section)
          ?.lines
          .where((line) => line.startsWith(start))
          .firstOrNull
          ?.substring(start.length);
      final row = _row(tester, 'battle-character-$id');
      expect(row, contains('${line('vitals', 'Hit points: ')} hit points'));
      final slots = line('spells', 'Slots: ');
      expect(
        row.where((text) => text.startsWith('Spell slots')),
        slots == null ? isEmpty : ['Spell slots: $slots'],
      );
    }
  }

  testWidgets('comes with a fight, follows its turns, Undo and Regenerate, '
      'and goes when it ends', (tester) async {
    await tester.runAsync(seed);
    await pumpPlay(tester, size: const Size(1280, 800));
    expect(_panel, findsNothing);

    await play(tester, _reply());
    expect(_panel, findsNothing);

    await play(tester, _begins);
    expect(_panel, findsOneWidget);
    expect(_button, findsNothing);
    expect(_row(tester, 'battle-foe-Cutpurse 1'), [
      'Cutpurse 1',
      '11/11 hit points',
    ]);
    expect(find.byKey(const Key('battle-foe-Cutpurse 2')), findsOneWidget);
    await expectMatchesSheets(tester);
    final before = _row(tester, 'battle-character-user-$_id');

    // Ari is hurt and casts; a foe falls and the other fights on.
    await play(
      tester,
      _reply([
        _change('player', {'change': 'damage', 'severity': 'minor'}),
        _change('player', {
          'change': 'resource_spent',
          'resource': 'spell_slots_1',
          'amount': 1,
        }),
        _change('Cutpurse 1', {'change': 'damage', 'severity': 'deadly'}),
        _change('Cutpurse 1', {'change': 'damage', 'severity': 'deadly'}),
      ]),
    );
    final after = _row(tester, 'battle-character-user-$_id');
    expect(after, isNot(before));
    expect(after.last, contains('1st 3 of 4'));
    await expectMatchesSheets(tester);
    expect(_row(tester, 'battle-foe-Cutpurse 1'), ['Cutpurse 1', 'Dead']);
    expect(_row(tester, 'battle-foe-Cutpurse 2').last, '11/11 hit points');
    // The panel has them, so the status lines beside it leave them out.
    expect(find.textContaining('Cutpurse 2: '), findsNothing);

    await undo(tester);
    expect(_row(tester, 'battle-character-user-$_id'), before);
    expect(_row(tester, 'battle-foe-Cutpurse 1').last, '11/11 hit points');
    await expectMatchesSheets(tester);

    // The turn that began the fight, undone: there is none. Played again,
    // there is.
    await undo(tester);
    expect(_panel, findsNothing);
    await play(tester, _begins);
    expect(_panel, findsOneWidget);
    replies.add(_begins);
    await tester.tap(find.byKey(const Key('regenerate-turn')).last);
    await tester.pump();
    await waitFor(tester, () => replies.isEmpty, reason: 'the turn');
    await finish(tester);
    expect(_panel, findsOneWidget);
    await expectMatchesSheets(tester);

    await play(
      tester,
      _reply([
        _fight({'change': 'ended'}),
      ]),
    );
    expect(_panel, findsNothing);
    await undo(tester);
    expect(_panel, findsOneWidget);
  });

  testWidgets('a phone opens it from a button, which goes with the fight', (
    tester,
  ) async {
    await tester.runAsync(seed);
    await pumpPlay(tester, size: const Size(412, 915), advanced: false);
    expect(_button, findsNothing);
    await play(tester, _begins);
    expect(_panel, findsNothing);
    expect(find.text('Battle: 2 foes standing'), findsOneWidget);

    await tester.tap(_button);
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    await expectMatchesSheets(tester);
    await tester.tap(find.byKey(const Key('close-battle')));
    await tester.pumpAndSettle();
    expect(_panel, findsNothing);

    await undo(tester);
    expect(_button, findsNothing);
  });

  testWidgets('an open sheet follows the fight and closes when it ends', (
    tester,
  ) async {
    await tester.runAsync(seed);
    final characters = (await tester.runAsync(() => service.load(_id)))!;
    Battle battle(int life) => Battle(
      foes: [Foe(name: 'Wolf', armorClass: 12, hitPoints: life, maximum: 11)],
      characters: characters,
    );
    final now = ValueNotifier<Battle?>(battle(11));
    addTearDown(now.dispose);
    _window(tester, const Size(412, 915));
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showBattleSheet(context, now),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('11/11 hit points'), findsOneWidget);
    now.value = battle(4);
    await tester.pumpAndSettle();
    expect(find.text('4/11 hit points'), findsOneWidget);
    now.value = null;
    await tester.pumpAndSettle();
    expect(_panel, findsNothing);
    expect(find.text('open'), findsOneWidget);
  });

  testWidgets('a Story campaign has no battle', (tester) async {
    await tester.runAsync(() => seed(style: 'narrative'));
    await pumpPlay(tester, size: const Size(1280, 800));
    await play(tester, _begins);
    expect(_panel, findsNothing);
    expect(_button, findsNothing);
    expect(await tester.runAsync(() => service.battle(_id)), isNull);
  });

  test('a campaign switched to Story shows none, even mid-fight', () async {
    await seed();
    await db.put('turns', 't', {
      'id': 't',
      'campaign_id': _id,
      'sequence': 1,
      'outcomes': [
        {
          'kind': 'fight',
          'payload': {
            'foes': [
              const Foe(
                name: 'Wolf',
                armorClass: 12,
                hitPoints: 5,
                maximum: 11,
              ).json,
            ],
          },
        },
      ],
    });
    expect((await service.battle(_id))!.standing, 1);
    final row = (await db.get('campaigns', _id))!;
    await db.put('campaigns', _id, {...row, 'play_style': 'narrative'});
    expect(await service.battle(_id), isNull);
    expect(await service.battle('gone'), isNull);
  });

  group('the panel', () {
    Future<Battle> battle() async {
      await seed();
      final states = EngineStateStore(db);
      await states.saveMechanicalState(
        _id,
        'npc-$_id',
        MechanicalState.validate({
          'hit_points_current': 5,
          'hit_points_maximum': 12,
          'conditions': ['poisoned'],
          'held_bonuses': [
            {
              'source': 'Bardic Inspiration',
              'die': 6,
              'from': 'Ari',
              'ends': 'hour',
            },
          ],
        }),
      );
      await states.saveNpcState(
        _id,
        NpcState.validate({
          'character_id': 'npc-$_id',
          'private_notes': ['Edrin is the smuggler.'],
        }),
      );
      return Battle(
        foes: [
          for (var i = 1; i <= 6; i++)
            Foe(
              name: 'Hooded stranger $i',
              like: 'Assassin',
              armorClass: 17,
              attack: 'Shortsword +7, 1d6+4 piercing',
              hitPoints: i == 1 ? 0 : 78,
              maximum: 78,
              conditions: i == 2 ? const ['prone'] : const [],
              left: i == 3,
            ),
        ],
        characters: await service.load(_id),
      );
    }

    test('Pact Magic slots are told apart from the others', () {
      final warlock = PlayCharacter(
        id: 'w',
        role: PlayCharacterRole.player,
        card: const {'name': 'Wren'},
        story: MechanicalState.validate({
          'resources': {'spell_slots_1': 2, 'pact_slots_1': 1},
          'resources_spent': {'pact_slots_1': 1},
        }),
      );
      expect(spellSlotsOf(warlock), ['1st 2']);
      expect(pactSlotsOf(warlock), ['1st 0 of 1']);
    });

    testWidgets('shows what each has left, and nothing hidden', (tester) async {
      final shown = (await tester.runAsync(battle))!;
      _window(tester, const Size(800, 1600));
      await tester.pumpWidget(
        MaterialApp(
          theme: storybookTheme(),
          home: Scaffold(body: BattlePanel(battle: shown)),
        ),
      );
      expect(_row(tester, 'battle-character-npc-$_id'), [
        'Edrin',
        '5/12 hit points',
        'poisoned',
        'Holds a d6 of Bardic Inspiration from Ari',
      ]);
      expect(
        _row(tester, 'battle-character-user-$_id').last,
        startsWith('Spell slots: 1st 4'),
      );
      // Nothing is recorded of Bram.
      expect(find.byKey(const Key('battle-character-bram')), findsNothing);
      expect(_row(tester, 'battle-foe-Hooded stranger 1').last, 'Dead');
      expect(_row(tester, 'battle-foe-Hooded stranger 2'), [
        'Hooded stranger 2',
        '78/78 hit points',
        'prone',
      ]);
      expect(
        _row(tester, 'battle-foe-Hooded stranger 3').last,
        'Left the fight',
      );
      final all = [
        for (final text in tester.widgetList<Text>(find.byType(Text)))
          text.data!,
      ].join('\n');
      for (final hidden in ['Assassin', 'Shortsword', '17', 'smuggler']) {
        expect(all, isNot(contains(hidden)));
      }
    });

    for (final size in const [
      Size(320, 568),
      Size(412, 915),
      Size(1000, 600),
      Size(1280, 800),
    ]) {
      for (final scale in const [1.0, 2.0]) {
        testWidgets('fits ${size.width.toInt()}x${size.height.toInt()} at '
            '${(scale * 100).toInt()}% text', (tester) async {
          await tester.runAsync(() async {
            final shown = await battle();
            await db.put('turns', 't', {
              'id': 't',
              'campaign_id': _id,
              'sequence': 1,
              'player_input': 'Go.',
              'narration': 'They come.',
              'outcomes': [
                {
                  'kind': 'fight',
                  'payload': {
                    'foes': [for (final foe in shown.foes) foe.json],
                  },
                },
              ],
            });
          });
          await pumpPlay(tester, size: size, scale: scale);
          await finish(tester);
          if (size.width < 1000) {
            await tester.ensureVisible(_button);
            await tester.tap(_button);
            await tester.pumpAndSettle();
          }
          expect(_panel, findsOneWidget);
          final last = find.byKey(const Key('battle-foe-Hooded stranger 6'));
          await tester.ensureVisible(last);
          await tester.pumpAndSettle();
          final rect = tester.getRect(last);
          expect(rect.left, greaterThanOrEqualTo(0));
          expect(rect.right, lessThanOrEqualTo(size.width));
          expect(rect.bottom, lessThanOrEqualTo(size.height));
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
