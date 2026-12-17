// Editing a campaign's characters from the play screen's Characters view
// (#515): the same editor as character creation, over the open view; saving
// changes only this campaign's copy, never the device's saved character; the
// typed text is kept; Edit is disabled while a turn plays.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart' show characterSheetKey;
import 'package:azerpg_client/screens/character_setup_page.dart';
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/screens/widgets/characters_view.dart';
import 'package:azerpg_client/services/campaigns/campaign_cards.dart';
import 'package:azerpg_client/services/campaigns/campaign_cast_service.dart';
import 'package:azerpg_client/services/campaigns/campaign_characters_service.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/local_repositories.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'campaign_characters_test.dart' show addNpc, listNpcs;
import 'engine/srd_support.dart';
import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/sse.dart';
import 'support/message_text.dart';
import 'support/settle.dart';

const _id = 'c';
const _user = 'user-c';
const _npc = 'npc-c';

CampaignCastService castOn(MemoryDatabase db) => CampaignCastService(
  db,
  characters: LocalCampaignStore(
    campaigns: LocalCampaignRepository(db),
    characters: LocalCharacterRepository(db),
  ),
);

/// Pumps frames for a second and a half: not pumpAndSettle, which does not
/// return while a turn's bar animates.
Future<void> _pumpFrames(WidgetTester tester) async {
  for (var i = 0; i < 15; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  late MemoryDatabase db;

  Future<void> seed(WidgetTester tester) => tester.runAsync(() async {
    db = MemoryDatabase();
    await saveCampaignRows(db, _id);
    await addNpc(db, 'bram', 'Bram');
    await listNpcs(db, ['bram']);
  });

  Future<HangingProvider> pumpPlay(
    WidgetTester tester, {
    required Size size,
    bool advanced = true,
    bool cast = true,
  }) async {
    await seed(tester);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final provider = HangingProvider.gated();
    await tester.pumpWidget(
      MaterialApp(
        theme: storybookTheme(),
        home: ConversationPage(
          campaignId: _id,
          cache: SecureStorageCacheStore(MemoryStorage()),
          streamClient: provider.client,
          cast: cast ? castOn(db) : null,
          characters: CampaignCharactersService(
            db,
            rules: () async => loadSrdRules(),
          ),
          advancedFeatures: advanced,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return provider;
  }

  final open = find.byKey(const Key('open-characters'));
  Finder edit(String id) => find.byKey(Key('edit-character-$id'));
  Finder field(String label) => find.widgetWithText(TextFormField, label);

  String storyText(WidgetTester tester) =>
      tester.widget<TextField>(find.byType(TextField).first).controller!.text;

  Future<Map<String, dynamic>> row(
    WidgetTester tester,
    String table,
    String id,
  ) async => (await tester.runAsync(() => db.get(table, id)))!;

  Future<String> library(WidgetTester tester) async =>
      jsonEncode(await tester.runAsync(() => db.list('characters')));

  Future<Map<String, dynamic>> copies(WidgetTester tester) async =>
      Map<String, dynamic>.from(
        (await row(tester, 'campaigns', _id))[characterCopiesKey] as Map? ??
            const {},
      );

  Future<void> openEditor(WidgetTester tester, String id) async {
    await tester.tap(open);
    await tester.pumpAndSettle();
    await tester.ensureVisible(edit(id));
    await tester.tap(edit(id));
    await tester.pumpAndSettle();
    expect(find.byType(CharacterSetupPage), findsOneWidget);
  }

  Future<void> setField(WidgetTester tester, String label, String value) async {
    await tester.ensureVisible(field(label));
    await tester.enterText(field(label), value);
    await tester.pump();
  }

  Future<void> save(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Save character'));
    await tester.tap(find.text('Save character'));
    await tester.pumpAndSettle();
  }

  group('play screen (#515)', () {
    testWidgets('a phone edits over the bottom sheet and keeps the draft', (
      tester,
    ) async {
      await pumpPlay(tester, size: const Size(412, 915));
      final before = await library(tester);
      await tester.enterText(find.byType(TextField), 'my draft');

      await openEditor(tester, _user);
      expect(find.text('Edit Ari'), findsWidgets);
      await setField(tester, 'Description', 'A sailor now.');
      await save(tester);

      expect(find.byType(CharacterSetupPage), findsNothing);
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.textContaining('A sailor now.'), findsOneWidget);
      expect(await library(tester), before);
      expect((await copies(tester))[_user]['description'], 'A sailor now.');
      await tester.tap(find.byKey(const Key('close-characters')));
      await tester.pumpAndSettle();
      expect(storyText(tester), 'my draft');
    });

    testWidgets('a wide window edits over the docked panel, keeping focus', (
      tester,
    ) async {
      await pumpPlay(tester, size: const Size(1280, 800));
      final before = await library(tester);
      await tester.enterText(find.byType(TextField), 'my draft');

      await openEditor(tester, _npc);
      await setField(tester, 'Description', 'The new harbor master.');
      await save(tester);

      expect(find.byKey(const Key('characters-view')), findsOneWidget);
      expect(find.text('The new harbor master.'), findsOneWidget);
      expect(await library(tester), before);
      expect(
        (await copies(tester))[_npc]['description'],
        'The new harbor master.',
      );
      expect(storyText(tester), 'my draft');
      expect(
        tester
            .widget<EditableText>(find.byType(EditableText).first)
            .focusNode
            .hasFocus,
        isTrue,
      );
    });

    testWidgets('cancel, then discard, writes nothing', (tester) async {
      await pumpPlay(tester, size: const Size(1280, 800));
      final before = jsonEncode(db.tables);

      await openEditor(tester, _npc);
      await setField(tester, 'Description', 'Changed.');
      await tester.ensureVisible(find.text('Cancel'));
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Discard unsaved changes?'), findsOneWidget);
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();

      expect(find.byType(CharacterSetupPage), findsNothing);
      expect(find.byKey(const Key('characters-view')), findsOneWidget);
      expect(jsonEncode(db.tables), before);
    });

    testWidgets('Edit is disabled while a turn plays', (tester) async {
      final provider = await pumpPlay(tester, size: const Size(1280, 800));
      await tester.tap(open);
      await tester.pumpAndSettle();
      expect(tester.widget<IconButton>(edit(_user)).onPressed, isNotNull);

      await tester.enterText(find.byType(TextField), 'open the door');
      await tester.tap(find.byTooltip('Send'));
      await _pumpFrames(tester);
      for (final id in [_user, _npc, 'bram']) {
        expect(
          tester.widget<IconButton>(edit(id)).onPressed,
          isNull,
          reason: id,
        );
      }

      provider.end.complete();
      await tester.pumpAndSettle();
      // The reload after the turn saves the history through the cache,
      // which needs real time to finish.
      await waitFor(
        tester,
        () => tester.widget<IconButton>(edit(_user)).onPressed != null,
        reason: 'Edit to be enabled again',
      );
      await tester.pumpAndSettle();
      expect(tester.widget<IconButton>(edit(_user)).onPressed, isNotNull);
    });

    testWidgets('the main NPC and an other NPC are edited in this campaign', (
      tester,
    ) async {
      await pumpPlay(tester, size: const Size(1280, 800));
      final before = await library(tester);

      await openEditor(tester, _npc);
      await setField(tester, 'Level', '4');
      await save(tester);
      expect(find.text('Main NPC · Level 4'), findsOneWidget);

      await tester.ensureVisible(edit('bram'));
      await tester.tap(edit('bram'));
      await tester.pumpAndSettle();
      await setField(tester, 'Description', 'A fisher of the reef.');
      await save(tester);

      expect(find.text('A fisher of the reef.'), findsOneWidget);
      final saved = await copies(tester);
      expect(saved[_npc]['mechanical']['level'], 4);
      expect(saved[_npc]['role'], 'npc');
      expect(saved['bram']['description'], 'A fisher of the reef.');
      expect(await library(tester), before);
    });

    testWidgets('a name another character has is refused, saving nothing', (
      tester,
    ) async {
      await pumpPlay(tester, size: const Size(1280, 800));
      final before = jsonEncode(db.tables);

      await openEditor(tester, _npc);
      await setField(tester, 'Name', 'ari');
      await save(tester);

      expect(find.byType(CharacterSetupPage), findsOneWidget);
      expect(find.textContaining('already called ari'), findsOneWidget);
      expect(jsonEncode(db.tables), before);
    });

    testWidgets('simple mode has Edit and the full editor', (tester) async {
      await pumpPlay(tester, size: const Size(412, 915), advanced: false);
      final before = await library(tester);

      await openEditor(tester, _user);
      expect(field('Description'), findsOneWidget);
      await setField(tester, 'Description', 'Simple edit.');
      await save(tester);

      expect((await copies(tester))[_user]['description'], 'Simple edit.');
      expect(await library(tester), before);
    });

    testWidgets('without Campaign NPCs there is no Edit', (tester) async {
      await pumpPlay(tester, size: const Size(1280, 800), cast: false);
      await tester.tap(open);
      await tester.pumpAndSettle();

      expect(find.byType(CharacterSheetCard), findsNWidgets(3));
      expect(edit(_user), findsNothing);
    });
  });

  group('the next turn (#515)', () {
    test(
      "uses the copy's sheet identity; the saved character is unchanged",
      () async {
        final db = MemoryDatabase();
        await saveCampaignRows(db, _id);
        final before = jsonEncode(await db.get('characters', _user));
        final requests = <Map<String, dynamic>>[];
        final provider = DirectTurnProvider(
          store: LocalTurnStore(db, recapLabel: 'Recap'),
          sx5: Sx5Loader(sourceUrl: ''),
          openRouter: OpenRouterClient(
            keyStore: FakeKeyStore(key: 'sk-test'),
            httpClient: MockClient.streaming((request, body) async {
              requests.add(
                jsonDecode(await utf8.decoder.bind(body).join())
                    as Map<String, dynamic>,
              );
              return sseResponse([
                openRouterDelta(
                  jsonEncode({'narration': 'You wait.', 'proposals': []}),
                ),
                openRouterDone,
              ]);
            }),
          ),
        );
        final cards = CampaignCards(db);
        final card = await cards.editable(_id, _user);
        await cards.save(_id, _user, {
          ...card,
          'extensions': {
            characterSheetKey: sheetJson(
              cls: 'wizard',
              subclass: 'evoker',
              level: 4,
              species: 'elf',
              background: 'sage',
              base: const [8, 13, 14, 15, 12, 10],
              bonuses: const {'intelligence': 2, 'wisdom': 1},
              skills: const [
                'arcana',
                'history',
                'investigation',
                'medicine',
                'perception',
              ],
            ),
          },
          'mechanical': {'hit_points_current': 20, 'hit_points_maximum': 20},
        }, expectedRole: 'user');

        await for (final _ in provider.stream(
          TurnTrace('r'),
          campaignId: _id,
          playerInput: 'wait',
          turnId: 't1',
        )) {}

        final system = messageText((requests.single['messages'] as List).first);
        expect(system, contains('level 4 elf wizard (Evoker); 20 of 20'));
        expect(jsonEncode(await db.get('characters', _user)), before);
      },
    );
  });
}
