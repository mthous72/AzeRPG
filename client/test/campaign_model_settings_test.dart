// Changing the model of an existing campaign (#334): the play screen's
// Model button changes one campaign's model, temperature and maximum output
// tokens from its next turn, and Turn events record the change.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart' show effectiveModelSettings;
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/services/campaigns/campaign_model_settings_service.dart';
import 'package:azerpg_client/services/crash/turn_events.dart';
import 'package:azerpg_client/services/diagnostic_logger.dart';
import 'package:azerpg_client/services/engine_campaign.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/openrouter_model_catalog.dart';
import 'package:azerpg_client/services/settings/campaign_settings_form.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'openrouter_models_test.dart' show modelsReply;
import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';

/// A catalog whose OpenRouter answers `/models` with [modelsReply], as in
/// model_picker_test.dart.
OpenRouterModelCatalog _catalog() => OpenRouterModelCatalog(
      client: OpenRouterClient(
        keyStore: FakeKeyStore(key: 'sk-or-v1-test'),
        baseUrl: 'https://example.test/api/v1',
        httpClient:
            MockClient((request) async => http.Response(modelsReply, 200)),
      ),
      cache: SecureStorageCacheStore(MemoryStorage()),
      now: () => DateTime.utc(2026, 12, 10, 9),
    );

const campaignId = 'model-campaign';

void main() {
  group('CampaignModelSettingsService', () {
    late MemoryDatabase database;
    late List<DiagnosticRecord> records;
    late CampaignModelSettingsService service;

    setUp(() {
      database = MemoryDatabase();
      records = [];
      service = CampaignModelSettingsService(database,
          logger: DiagnosticLogger(sink: records.add));
    });

    Future<Map<String, dynamic>> row() async =>
        (await database.get('campaigns', campaignId))!;

    test('loads nothing stored as the defaults', () async {
      await saveCampaignRows(database, campaignId);

      final settings = await service.load(campaignId);

      expect(settings.model, isNull);
      expect(settings.temperature, isNull);
      expect(settings.maxOutputTokens, isNull);
    });

    test('loads the stored settings, and ones out of range as the default',
        () async {
      await saveCampaignRows(database, campaignId, campaign: {
        'prompt_settings': {
          'model_settings': {
            'model': 'anthropic/claude-3.5-sonnet',
            'temperature': 5.0,
            'max_output_tokens': 4096,
          },
        },
      });

      final settings = await service.load(campaignId);

      expect(settings.model, 'anthropic/claude-3.5-sonnet');
      expect(settings.temperature, isNull);
      expect(settings.maxOutputTokens, 4096);
    });

    test('changes only the model settings', () async {
      await saveCampaignRows(database, campaignId, campaign: {
        'play_style': 'narrative',
        'content_limits': {'romance': false},
        'prompt_settings': {
          'story_tone': 'Grim',
          'world_rules': 'No magic',
          'model_settings': {'model': 'openai/gpt-4o-mini'},
        },
      });

      final changed = await service.set(
          campaignId,
          const CampaignModelSettings(
              model: 'anthropic/claude-3.5-sonnet',
              temperature: 1.1,
              maxOutputTokens: 1024));

      expect(changed, isTrue);
      final stored = await row();
      expect(stored['play_style'], 'narrative');
      expect(stored['content_limits'], {'romance': false});
      expect(stored['title'], 'Ash Coast');
      final prompt = stored['prompt_settings'] as Map<String, dynamic>;
      expect(prompt['story_tone'], 'Grim');
      expect(prompt['world_rules'], 'No magic');
      expect(prompt['model_settings'], {
        'model': 'anthropic/claude-3.5-sonnet',
        'temperature': 1.1,
        'max_output_tokens': 1024,
      });
      expect((await service.load(campaignId)).model,
          'anthropic/claude-3.5-sonnet');
    });

    test('stores full prompt settings when none were stored', () async {
      await saveCampaignRows(database, campaignId);

      await service.set(campaignId,
          const CampaignModelSettings(model: 'meta-llama/llama-3-70b'));

      final prompt = (await row())['prompt_settings'] as Map<String, dynamic>;
      expect(prompt['story_tone'], '');
      expect(prompt['prompt_version'], 1);
      expect(
          (prompt['model_settings'] as Map)['model'], 'meta-llama/llama-3-70b');
    });

    test('writes and logs nothing when nothing changes', () async {
      await saveCampaignRows(database, campaignId, campaign: {
        'prompt_settings': {
          'model_settings': {'model': 'openai/gpt-4o', 'temperature': 0.5},
        },
      });
      final before = jsonEncode(await row());

      final changed = await service.set(
          campaignId,
          const CampaignModelSettings(
              model: 'openai/gpt-4o', temperature: 0.5));

      expect(changed, isFalse);
      expect(records, isEmpty);
      expect(jsonEncode(await row()), before);
    });

    test('stores the reasoning switch only when on, and logs it (#481)',
        () async {
      await saveCampaignRows(database, campaignId);

      expect((await service.load(campaignId)).reasoning, isFalse);
      expect(
          await service.set(
              campaignId, const CampaignModelSettings(reasoning: true)),
          isTrue);
      expect((await service.load(campaignId)).reasoning, isTrue);
      final stored = (await row())['prompt_settings']['model_settings'];
      expect(stored['reasoning'], isTrue);
      expect(records.single.fields['reasoning'], isTrue);

      await service.set(campaignId, const CampaignModelSettings());
      expect(
          ((await row())['prompt_settings']['model_settings'] as Map)
              .containsKey('reasoning'),
          isFalse);
    });

    test('logs the change with the defaults resolved and no campaign ID',
        () async {
      await saveCampaignRows(database, campaignId);

      await service.set(campaignId,
          const CampaignModelSettings(model: 'anthropic/claude-3.5-sonnet'));

      final record = records.single;
      expect(record.fields['event'], campaignModelChangedEvent);
      expect(record.fields['model'], 'anthropic/claude-3.5-sonnet');
      expect(record.fields['previous_model'], 'anthropic/claude-haiku-5.5');
      expect(record.fields['temperature'], 0.7);
      expect(record.fields['max_output_tokens'], 2048);
      expect(record.toJson(), isNot(contains(campaignId)));
    });

    test('says when the campaign is not on this device', () async {
      expect(
          () => service.set(
              campaignId, const CampaignModelSettings(model: 'openai/gpt-4o')),
          throwsA(isA<CampaignModelSettingsException>().having((e) => e.message,
              'message', 'This campaign is not on this device.')));
    });

    test('the next turn reads the new model', () async {
      await saveCampaignRows(database, campaignId);
      final before = await loadEngineCampaign(database, campaignId);
      expect(
          effectiveModelSettings(before!).model, 'anthropic/claude-haiku-5.5');

      await service.set(campaignId,
          const CampaignModelSettings(model: 'anthropic/claude-3.5-sonnet'));

      final after = await loadEngineCampaign(database, campaignId);
      expect(
          effectiveModelSettings(after!).model, 'anthropic/claude-3.5-sonnet');
    });
  });

  group('screen', () {
    late MemoryDatabase database;
    late List<DiagnosticRecord> records;
    late CampaignModelSettingsService service;

    setUp(() {
      database = MemoryDatabase();
      records = [];
      service = CampaignModelSettingsService(database,
          logger: DiagnosticLogger(sink: records.add));
    });

    Future<void> open(WidgetTester tester,
        {OpenRouterModelCatalog? models, bool withService = true}) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.runAsync(() => saveCampaignRows(database, campaignId));
      await tester.pumpWidget(MaterialApp(
        home: ConversationPage(
          campaignId: campaignId,
          cache: SecureStorageCacheStore(MemoryStorage()),
          streamClient: FakeTurnProvider().client,
          modelSettings: withService ? service : null,
          models: models,
        ),
      ));
      await tester.pumpAndSettle();
    }

    Future<CampaignModelSettings> stored(WidgetTester tester) async =>
        (await tester.runAsync(() => service.load(campaignId)))!;

    Future<void> openDialog(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key('campaign-model')));
      await tester.pumpAndSettle();
    }

    Future<void> save(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key('campaign-model-save')));
      await tester.pumpAndSettle();
    }

    testWidgets('the play screen changes the model', (tester) async {
      await open(tester, models: _catalog());

      await openDialog(tester);
      expect(
          find.textContaining('Applies from the next turn.'), findsOneWidget);
      await tester.tap(find.text('Choose model'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('model-anthropic/claude-opus')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('model-expensive')), findsOneWidget);
      await save(tester);

      expect((await stored(tester)).model, 'anthropic/claude-opus');
      expect(find.text('Model saved. Applies from the next turn.'),
          findsOneWidget);
      expect(records.single.fields['event'], campaignModelChangedEvent);
    });

    testWidgets('the dialog turns the reasoning switch on (#481)',
        (tester) async {
      await open(tester);

      await openDialog(tester);
      final toggle = find.byKey(const Key('campaign-model-reasoning'));
      await tester.ensureVisible(toggle);
      expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      await save(tester);

      expect((await stored(tester)).reasoning, isTrue);
    });

    testWidgets('types the model when there is no list', (tester) async {
      await open(tester);

      await openDialog(tester);
      await tester.enterText(
          find.widgetWithText(TextField, 'OpenRouter model'), 'mistral/large');
      await tester.enterText(
          find.widgetWithText(TextField, 'Maximum output tokens'), '1024');
      await save(tester);

      final settings = await stored(tester);
      expect(settings.model, 'mistral/large');
      expect(settings.maxOutputTokens, 1024);
      expect(settings.temperature, isNull);
    });

    testWidgets('keeps the dialog open on an invalid temperature',
        (tester) async {
      await open(tester);

      await openDialog(tester);
      await tester.enterText(
          find.widgetWithText(TextField, CampaignSettingsForm.temperatureLabel),
          '3');
      await save(tester);

      expect(find.text('Temperature must be a number from 0 to 2'),
          findsOneWidget);
      expect(find.byKey(const Key('campaign-model-save')), findsOneWidget);
      expect((await stored(tester)).temperature, isNull);
      expect(records, isEmpty);
    });

    testWidgets('cancel and an unchanged save store and log nothing',
        (tester) async {
      await open(tester);

      await openDialog(tester);
      await tester.enterText(
          find.widgetWithText(TextField, 'OpenRouter model'), 'mistral/large');
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect((await stored(tester)).model, isNull);

      await openDialog(tester);
      await save(tester);

      expect(records, isEmpty);
      expect(
          find.text('Model saved. Applies from the next turn.'), findsNothing);
    });

    testWidgets('no model button without the service', (tester) async {
      await open(tester, withService: false);

      expect(find.byKey(const Key('campaign-model')), findsNothing);
    });
  });
}
