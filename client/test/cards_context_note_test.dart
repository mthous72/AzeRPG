// The note when the character cards take more than half the chosen
// model's context (#531): in the play screen's Model dialog and when a
// campaign is created.
import 'dart:convert';

import 'package:azerpg_client/screens/campaign_creation_page.dart';
import 'package:azerpg_client/screens/widgets/campaign_model_panel.dart';
import 'package:azerpg_client/services/campaigns/campaign_model_settings_service.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/local_repositories.dart';
import 'package:azerpg_client/services/model_router.dart' show ModelContext;
import 'package:azerpg_client/services/picked_file.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/model_router.dart';
import 'support/png_fixtures.dart';

const _note = Key('cards-context-note');

/// Taps [finder] once it is scrolled into view.
Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

String _noteText(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(_note)).data!;

void main() {
  group('the Model dialog', () {
    late InMemorySecureKeyStore keys;

    setUp(() async {
      keys = InMemorySecureKeyStore();
      await keys.writeProviderKey('groq', 'gsk-test');
      await keys.writeProviderKey('mistral', 'mistral-test');
    });

    Future<void> open(
      WidgetTester tester, {
      required String model,
      int? cardTokens,
    }) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: CampaignModelPanel(
                onSave: (_) {},
                current: CampaignModelSettings(provider: 'groq', model: model),
                router: testRouter(keys),
                cardTokens: cardTokens,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('notes cards that take more than half the context', (
      tester,
    ) async {
      await open(tester, model: 'vision-1', cardTokens: 5000);

      expect(
        _noteText(tester),
        'The character cards take about 5,000 tokens, more than half of '
        "Vision One's 8,000-token context. Turns may lose their history, "
        'or fail. Choose a model with a larger context, or shorten the '
        'cards.',
      );
    });

    testWidgets('choosing another model updates the note', (tester) async {
      await open(tester, model: 'vision-1', cardTokens: 5000);
      expect(find.byKey(_note), findsOneWidget);

      // Mistral's default model has no known context.
      await _tap(tester, find.byKey(const Key('turns-provider')));
      await tester.tap(find.text('Mistral').last);
      await tester.pumpAndSettle();

      expect(find.byKey(_note), findsNothing);
    });

    testWidgets('no note for a large context, small cards or no cards', (
      tester,
    ) async {
      await open(tester, model: 'llama-3.3-70b', cardTokens: 5000);
      expect(find.byKey(_note), findsNothing);

      await open(tester, model: 'vision-1', cardTokens: 3000);
      expect(find.byKey(_note), findsNothing);

      await open(tester, model: 'vision-1');
      expect(find.byKey(_note), findsNothing);
    });

    test(
      "the cards' size is the player character's and primary NPC's",
      () async {
        final database = MemoryDatabase();
        await saveCampaignRows(database, 'c');
        await database.put('characters', 'user-c', {
          'id': 'user-c',
          'name': 'Ari',
          'role': 'user',
          'description': 'x' * 8000,
        });
        final service = CampaignModelSettingsService(database);
        // 2,000 for Ari's card, 5 for "The harbor master."
        expect(await service.cardTokens('c'), 2005);
        expect(await service.cardTokens('missing'), 0);
      },
    );
  });

  group('creating a campaign', () {
    PickedFile card(String description) {
      final bytes = utf8.encode(
        jsonEncode(
          charaCardV2(name: 'Aria', data: {'description': description}),
        ),
      );
      return PickedFile(name: 'aria.json', size: bytes.length, bytes: bytes);
    }

    Future<void> importCharacter(
      WidgetTester tester,
      String description, {
      required ModelContext? storyModel,
    }) async {
      tester.view.physicalSize = const Size(1400, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final database = MemoryDatabase();
      final files = [card(description)];
      await tester.pumpWidget(
        MaterialApp(
          home: CampaignCreationPage(
            campaignStore: LocalCampaignStore(
              campaigns: LocalCampaignRepository(database),
              characters: LocalCharacterRepository(database),
              snapshots: LocalSnapshotRepository(database),
              settings: LocalSettingsRepository(database),
            ),
            onCreated: (_) {},
            advancedFeatures: false,
            pickFile: () async => files.isEmpty ? null : files.removeAt(0),
            storyModel: () async => storyModel,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.byKey(const Key('simple-character')));
      await _tap(tester, find.text('Use this character'));
    }

    testWidgets("notes cards that take more than half the story model's "
        'context', (tester) async {
      await importCharacter(
        tester,
        'x' * 12000,
        storyModel: const ModelContext(name: 'Small', contextLength: 4096),
      );

      expect(
        _noteText(tester),
        contains(
          "more than half of Small's "
          '4,096-token context',
        ),
      );
    });

    testWidgets('no note for small cards or an unknown context', (
      tester,
    ) async {
      await importCharacter(
        tester,
        'A wandering cartographer.',
        storyModel: const ModelContext(name: 'Small', contextLength: 4096),
      );
      expect(find.byKey(_note), findsNothing);

      await importCharacter(
        tester,
        'x' * 12000,
        storyModel: const ModelContext(name: 'Small'),
      );
      expect(find.byKey(_note), findsNothing);
    });
  });
}
