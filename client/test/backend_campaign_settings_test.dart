// Default campaign settings reach backend campaigns, and a build that cannot
// store them says so instead of reporting a save (#140).
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/main.dart';
import 'package:azerpg_client/screens/campaign_settings_page.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

const _pathProvider = MethodChannel('plugins.flutter.io/path_provider');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory dir;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('azerpg-backend-settings');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_pathProvider, (call) async => dir.path);
  });

  tearDown(() async {
    await LocalDatabase.current?.close();
    LocalDatabase.current = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_pathProvider, null);
    await dir.delete(recursive: true);
  });

  test('backend campaigns are created with the saved default settings',
      () async {
    final database = await LocalDatabase.open();
    await LocalSettingsRepository(database).save(
      defaultCampaignPromptSettingsKey,
      const CampaignPromptSettings(worldRules: 'Magic costs blood').toJson(),
    );
    Map<String, dynamic>? posted;
    final httpClient = MockClient((request) async {
      posted = jsonDecode(request.body) as Map<String, dynamic>;
      return http.Response(jsonEncode({'id': 'c1', 'title': 'Ash Coast'}), 201,
          headers: {'content-type': 'application/json'});
    });

    final page = CampaignsPage(
      mode: ProviderMode.backend,
      localDatabase: database,
      baseUrl: 'http://backend.test',
    );
    final campaign =
        await page.campaignApiClient(httpClient: httpClient).createCampaign(
              title: 'Ash Coast',
              premise: '',
              userCharacterId: 'user',
              primaryNpcId: 'npc',
            );

    expect(campaign.id, 'c1');
    final settings = posted!['prompt_settings'] as Map<String, dynamic>;
    expect(settings['world_rules'], 'Magic costs blood');
    // The campaign itself still lives on the backend, not in the database.
    expect(await LocalCampaignRepository(database).list(), isEmpty);
  });

  testWidgets('a build without storage does not claim settings were saved',
      (tester) async {
    // The settings list builds lazily; a tall view builds the Save button.
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: CampaignSettingsPage()));

    expect(find.byKey(const Key('settings-not-stored')), findsOneWidget);

    final saveButton = find.text('Save settings');
    await tester.ensureVisible(saveButton);
    await tester.tap(saveButton);
    await tester.pump();

    expect(find.textContaining('Campaign settings saved'), findsNothing);
    expect(find.textContaining('cannot be saved'), findsNWidgets(2));
  });
}
