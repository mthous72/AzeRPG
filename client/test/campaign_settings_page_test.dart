import 'dart:convert';

import 'package:azerpg_client/screens/campaign_settings_page.dart';
import 'package:azerpg_client/services/campaign_api_client.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/fakes.dart';

void main() {
  testWidgets('edits and saves campaign prompt settings', (tester) async {
    CampaignPromptSettings? saved;

    await tester.pumpWidget(
      MaterialApp(
        home: CampaignSettingsPage(onSave: (settings) => saved = settings),
      ),
    );

    await tester.enterText(
      find.byType(TextField).at(2),
      'Favor meaningful NPC reactions.',
    );
    await tester.drag(find.byType(ListView), const Offset(0, -500));
    await tester.pump();

    final saveButton = find.text('Save settings');
    await tester.ensureVisible(saveButton);
    await tester.tap(saveButton);
    await tester.pump();

    expect(saved?.customInstructions, 'Favor meaningful NPC reactions.');
    expect(
      find.text('Campaign settings saved. New campaigns will use them.'),
      findsOneWidget,
    );
  });
  testWidgets('saved settings persist and reload in a new page',
      (tester) async {
    _useTallView(tester);
    final repository = MemorySettingsRepository();

    await tester.pumpWidget(MaterialApp(
      home: CampaignSettingsPage(
          defaults: DefaultPromptSettingsStore(repository)),
    ));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'Grim and quiet');
    await tester.enterText(find.byType(TextField).at(5), '1.2');
    await _tapSave(tester);

    final stored = repository.values[defaultCampaignPromptSettingsKey]
        as Map<String, dynamic>;
    expect(stored['story_tone'], 'Grim and quiet');
    expect(
        (stored['model_settings'] as Map<String, dynamic>)['temperature'], 1.2);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(MaterialApp(
      home: CampaignSettingsPage(
          defaults: DefaultPromptSettingsStore(repository)),
    ));
    await tester.pumpAndSettle();

    expect(
      tester.widget<TextField>(find.byType(TextField).at(0)).controller!.text,
      'Grim and quiet',
    );
    expect(
      tester.widget<TextField>(find.byType(TextField).at(5)).controller!.text,
      '1.2',
    );
  });

  testWidgets('rejects out-of-range model settings without saving',
      (tester) async {
    _useTallView(tester);
    final repository = MemorySettingsRepository();
    await tester.pumpWidget(MaterialApp(
      home: CampaignSettingsPage(
          defaults: DefaultPromptSettingsStore(repository)),
    ));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(5), '3');
    await _tapSave(tester);
    expect(
        find.text('Temperature must be a number from 0 to 2'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(5), '0.7');
    await tester.enterText(find.byType(TextField).at(6), '10');
    await _tapSave(tester);
    expect(
        find.textContaining('Maximum output tokens must be'), findsOneWidget);

    expect(repository.values, isEmpty);
  });

  testWidgets('a storage failure is reported, not shown as saved',
      (tester) async {
    _useTallView(tester);
    await tester.pumpWidget(MaterialApp(
      home: CampaignSettingsPage(
        defaults: DefaultPromptSettingsStore(
            MemorySettingsRepository(failWrites: true)),
      ),
    ));
    await tester.pumpAndSettle();

    await _tapSave(tester);

    expect(find.text('Could not save campaign settings'), findsOneWidget);
    expect(find.textContaining('Campaign settings saved'), findsNothing);
  });

  test('new local campaigns copy the saved default settings', () async {
    final campaigns = MemoryCampaignRepository();
    final settings = MemorySettingsRepository()
      ..values[defaultCampaignPromptSettingsKey] =
          const CampaignPromptSettings(storyTone: 'Grim').toJson();
    final client = CampaignApiClient(
      baseUrl: 'http://test',
      campaignRepository: campaigns,
      settingsRepository: settings,
    );

    await client.createCampaign(
      title: 'Ash Coast',
      premise: '',
      userCharacterId: 'user',
      primaryNpcId: 'npc',
    );

    final saved =
        campaigns.saved.single['prompt_settings'] as Map<String, dynamic>;
    expect(CampaignPromptSettings.fromJson(saved).storyTone, 'Grim');
  });

  test('backend campaigns send the saved defaults as prompt_settings',
      () async {
    Map<String, dynamic>? body;
    final client = CampaignApiClient(
      baseUrl: 'http://test',
      settingsRepository: MemorySettingsRepository()
        ..values[defaultCampaignPromptSettingsKey] =
            const CampaignPromptSettings(worldRules: 'Magic costs blood')
                .toJson(),
      httpClient: MockClient((request) async {
        body = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({'id': 'c1', 'title': 'Ash Coast'}),
          201,
        );
      }),
    );

    await client.createCampaign(
      title: 'Ash Coast',
      premise: '',
      userCharacterId: 'user',
      primaryNpcId: 'npc',
    );

    final sent = body!['prompt_settings'] as Map<String, dynamic>;
    expect(sent['world_rules'], 'Magic costs blood');
    // Unset model settings are sent as null: the server's settings apply.
    expect(sent['model_settings'], {
      'model': null,
      'temperature': null,
      'max_output_tokens': null,
    });
  });

  test('settings saved before #159 keep meaning "use the default"', () async {
    // The old key held the defaults explicitly; equal values meant "unset".
    final repository = MemorySettingsRepository()
      ..values[legacyCampaignPromptSettingsKey] = {
        'world_rules': 'Magic costs blood',
        'model_settings': {
          'model': 'openai/gpt-4o-mini',
          'temperature': 0.9,
          'max_output_tokens': 2048,
        },
      };

    final loaded = await DefaultPromptSettingsStore(repository).load();

    expect(loaded!.worldRules, 'Magic costs blood');
    expect(loaded.modelSettings.model, isNull);
    expect(loaded.modelSettings.temperature, 0.9);
    expect(loaded.modelSettings.maxOutputTokens, isNull);
  });

  test('a value equal to the default is kept as the player\'s choice',
      () async {
    final repository = MemorySettingsRepository()
      ..values[defaultCampaignPromptSettingsKey] = const CampaignPromptSettings(
        modelSettings: CampaignModelSettings(
          model: defaultModel,
          temperature: defaultTemperature,
          maxOutputTokens: defaultMaxOutputTokens,
        ),
      ).toJson();

    final loaded = await DefaultPromptSettingsStore(repository).load();

    expect(loaded!.modelSettings.model, defaultModel);
    expect(loaded.modelSettings.temperature, defaultTemperature);
    expect(loaded.modelSettings.maxOutputTokens, defaultMaxOutputTokens);
  });

  test('campaigns are created without settings when none are saved', () async {
    final campaigns = MemoryCampaignRepository();
    await CampaignApiClient(
      baseUrl: 'http://test',
      campaignRepository: campaigns,
      settingsRepository: MemorySettingsRepository(),
    ).createCampaign(
      title: 'Ash Coast',
      premise: '',
      userCharacterId: 'user',
      primaryNpcId: 'npc',
    );

    expect(campaigns.saved.single.containsKey('prompt_settings'), isFalse);
  });
}

/// The settings ListView builds lazily; a tall view builds every field.
void _useTallView(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> _tapSave(WidgetTester tester) async {
  final saveButton = find.text('Save settings');
  await tester.ensureVisible(saveButton);
  await tester.tap(saveButton);
  await tester.pumpAndSettle();
}
