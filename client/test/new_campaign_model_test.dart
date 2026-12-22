// The story model chosen on the New campaign screens (#1024).
import 'package:azerpg_client/screens/campaign_creation_page.dart';
import 'package:azerpg_client/screens/game_master_creation_page.dart';
import 'package:azerpg_client/screens/widgets/new_campaign_model.dart';
import 'package:azerpg_client/services/campaigns/campaign_model_settings_service.dart';
import 'package:azerpg_client/services/campaigns/campaign_store.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/characters/character_library_service.dart';
import 'package:azerpg_client/services/local_repositories.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/model_router.dart';

Map<String, dynamic> _character(String id, String name, String role) => {
  'id': id,
  'name': name,
  'role': role,
  'description': 'Someone called $name.',
  'aliases': <String>[],
  'goals': ['Find the lost bell'],
  'personality': ['Curious'],
  'extensions': <String, dynamic>{},
};

void main() {
  late MemoryDatabase database;
  late LocalCampaignStore store;
  late CampaignModelSettingsService settings;
  CampaignSummary? created;

  /// The model the campaign had when the page asked to open it.
  String? modelAtOpen;

  setUp(() async {
    database = MemoryDatabase();
    store = LocalCampaignStore(
      campaigns: LocalCampaignRepository(database),
      characters: LocalCharacterRepository(database),
      snapshots: LocalSnapshotRepository(database),
      settings: LocalSettingsRepository(database),
    );
    settings = CampaignModelSettingsService(database);
    created = null;
    modelAtOpen = null;
    for (final (id, name, role) in [
      ('aria', 'Aria', 'user'),
      ('brann', 'Brann', 'npc'),
      ('cora', 'Cora', 'npc'),
    ]) {
      await database.put('characters', id, _character(id, name, role));
    }
  });

  NewCampaignModels models() =>
      NewCampaignModels(defaults: () async => null, save: settings.set);

  void opened(CampaignSummary campaign) {
    created = campaign;
    modelAtOpen =
        (database.tables['campaigns']![campaign.id]!['prompt_settings']
                as Map?)?['model_settings']?['model']
            as String?;
  }

  Future<void> pump(WidgetTester tester, Widget page) async {
    tester.view.physicalSize = const Size(1400, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: page));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> tapKey(WidgetTester tester, String key) =>
      tap(tester, find.byKey(Key(key)));

  Future<void> chooseModel(WidgetTester tester, String model) async {
    await tap(tester, find.text('Story model'));
    final field = find.widgetWithText(TextField, 'OpenRouter model');
    await tester.ensureVisible(field);
    await tester.enterText(field, model);
    await tester.pumpAndSettle();
  }

  for (final advanced in [false, true]) {
    testWidgets('a character campaign opens with the model chosen '
        '(advanced: $advanced)', (tester) async {
      await pump(
        tester,
        CampaignCreationPage(
          campaignStore: store,
          onCreated: opened,
          advancedFeatures: advanced,
          library: CharacterLibraryService(database),
          models: models(),
        ),
      );
      if (advanced) {
        await tap(tester, find.text('Set up').first);
        await tapKey(tester, 'saved-character-aria');
        await tester.enterText(
          find.widgetWithText(TextField, 'Campaign title'),
          'Bells',
        );
      } else {
        await tapKey(tester, 'simple-character');
        await tapKey(tester, 'saved-character-aria');
      }
      await chooseModel(tester, 'vendor/chosen-model');
      await tap(
        tester,
        advanced
            ? find.text('Create and play')
            : find.byKey(const Key('simple-play')),
      );
      expect(created, isNotNull);
      expect(modelAtOpen, 'vendor/chosen-model');
    });
  }

  testWidgets('a directed story opens with the model chosen', (tester) async {
    await pump(
      tester,
      GameMasterCreationPage(
        campaignStore: store,
        onCreated: opened,
        library: CharacterLibraryService(database),
        models: models(),
      ),
    );
    for (final id in ['brann', 'cora']) {
      await tapKey(tester, 'gm-add-npc');
      await tapKey(tester, 'saved-character-$id');
    }
    await chooseModel(tester, 'vendor/chosen-model');
    await tapKey(tester, 'gm-start');
    expect(created, isNotNull);
    expect(modelAtOpen, 'vendor/chosen-model');
  });

  testWidgets('left alone, nothing is stored for the model', (tester) async {
    var saves = 0;
    await pump(
      tester,
      CampaignCreationPage(
        campaignStore: store,
        onCreated: opened,
        advancedFeatures: false,
        library: CharacterLibraryService(database),
        models: NewCampaignModels(
          defaults: () async => null,
          save: (_, _) async => saves++,
        ),
      ),
    );
    await tapKey(tester, 'simple-character');
    await tapKey(tester, 'saved-character-aria');
    await tapKey(tester, 'simple-play');
    expect(created, isNotNull);
    expect(saves, 0);
  });

  testWidgets('another provider can be chosen for the new campaign', (
    tester,
  ) async {
    final keys = InMemorySecureKeyStore();
    await keys.writeProviderKey('groq', 'gsk-test');
    await pump(
      tester,
      CampaignCreationPage(
        campaignStore: store,
        onCreated: opened,
        advancedFeatures: false,
        library: CharacterLibraryService(database),
        models: NewCampaignModels(
          defaults: () async => null,
          save: settings.set,
          router: testRouter(keys),
        ),
      ),
    );
    await tapKey(tester, 'simple-character');
    await tapKey(tester, 'saved-character-aria');
    await tap(tester, find.text('Story model'));
    await tapKey(tester, 'turns-provider');
    await tap(tester, find.text('Groq').last);
    await tapKey(tester, 'simple-play');

    final stored = await tester.runAsync(() => settings.load(created!.id));
    expect(stored!.provider, 'groq');
  });
}
