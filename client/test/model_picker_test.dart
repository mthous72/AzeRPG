import 'package:azerpg_client/screens/campaign_settings_page.dart';
import 'package:azerpg_client/screens/widgets/model_picker.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/openrouter_model_catalog.dart';
import 'package:azerpg_client/services/openrouter_models.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'openrouter_models_test.dart' show modelsReply;
import 'support/fakes.dart';

/// A catalog whose OpenRouter answers `/models` with [modelsReply], counting
/// the requests in [requests].
OpenRouterModelCatalog _catalog({
  String? key = 'sk-or-v1-test',
  List<http.Request>? requests,
}) => OpenRouterModelCatalog(
  client: OpenRouterClient(
    keyStore: FakeKeyStore(key: key),
    baseUrl: 'https://example.test/api/v1',
    httpClient: MockClient((request) async {
      requests?.add(request);
      return http.Response(modelsReply, 200);
    }),
  ),
  cache: SecureStorageCacheStore(MemoryStorage()),
  now: () => DateTime.utc(2026, 12, 10, 9),
);

Future<void> _openPage(
  WidgetTester tester, {
  required OpenRouterModelCatalog catalog,
  ValueChanged<CampaignPromptSettings>? onSave,
}) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: CampaignSettingsPage(models: catalog, onSave: onSave ?? (_) {}),
    ),
  );
  await tester.pumpAndSettle();
}

/// Opens the model dialog alone on [catalog]'s list, refreshing with
/// [refresh] (#540).
Future<void> _openDialog(
  WidgetTester tester, {
  required OpenRouterModelCatalog catalog,
  required Future<OpenRouterModelList> Function() refresh,
}) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final list = await catalog.load();
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: ModelPickerDialog(
          list: list,
          refresh: refresh,
          selected: null,
          outputTokens: 2048,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

String _text(WidgetTester tester, String key) =>
    tester.widget<Text>(find.byKey(Key(key))).data!;

void main() {
  testWidgets('shows the default model with its prices and a turn estimate', (
    tester,
  ) async {
    await _openPage(tester, catalog: _catalog());

    expect(_text(tester, 'model-chosen'), 'Default: Qwen: Qwen4 35B A3B');
    expect(
      _text(tester, 'model-price'),
      r'$0.10 in, $0.50 out per million tokens · 1M context',
    );
    // 4,000 x $0.10/M + 4,096 x $0.50/M = $0.0024.
    expect(
      _text(tester, 'model-turn-cost'),
      r'Estimated cost per turn: about $0.0024',
    );
    expect(
      find.text(
        'Estimate for about 4,000 prompt tokens and up to 4,096 '
        'output tokens.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('model-expensive')), findsNothing);
    expect(find.byKey(const Key('model-not-listed')), findsNothing);
  });

  testWidgets(
    'chooses a model by search, flags it as expensive, and saves it',
    (tester) async {
      CampaignPromptSettings? saved;
      await _openPage(
        tester,
        catalog: _catalog(),
        onSave: (settings) => saved = settings,
      );

      await tester.tap(find.text('Choose model'));
      await tester.pumpAndSettle();
      expect(find.text('Choose a model'), findsOneWidget);
      expect(find.text('Free'), findsOneWidget);
      expect(find.text('Expensive'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('model-search')), 'claude');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('model-openai/gpt-4o-mini')), findsNothing);
      await tester.tap(find.byKey(const Key('model-anthropic/claude-opus')));
      await tester.pumpAndSettle();

      expect(_text(tester, 'model-chosen'), 'Anthropic: Claude Opus');
      expect(find.byKey(const Key('model-expensive')), findsOneWidget);

      await tester.ensureVisible(find.text('Save settings'));
      await tester.tap(find.text('Save settings'));
      await tester.pump();
      expect(saved?.modelSettings.model, 'anthropic/claude-opus');
    },
  );

  testWidgets('the estimate follows the maximum output tokens', (tester) async {
    await _openPage(tester, catalog: _catalog());

    await tester.enterText(
      find.widgetWithText(TextField, 'Maximum output tokens'),
      '1000',
    );
    await tester.pump();
    // 4,000 x $0.10/M + 1,000 x $0.50/M = $0.0009.
    expect(
      _text(tester, 'model-turn-cost'),
      r'Estimated cost per turn: about $0.0009',
    );
  });

  testWidgets('keeps a model that is no longer listed, and marks it', (
    tester,
  ) async {
    await _openPage(tester, catalog: _catalog());
    await tester.tap(find.text('Choose model'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('model-meta/llama:free')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('model-meta/llama:free')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('model-turn-cost')),
      findsNothing,
      reason: 'a free model has no cost to estimate',
    );

    // A stored model OpenRouter no longer offers.
    await tester.pumpWidget(const SizedBox());
    final repository = MemorySettingsRepository();
    await DefaultPromptSettingsStore(repository).save(
      const CampaignPromptSettings(
        modelSettings: CampaignModelSettings(model: 'old/retired'),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: CampaignSettingsPage(
          defaults: DefaultPromptSettingsStore(repository),
          models: _catalog(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(_text(tester, 'model-chosen'), 'old/retired');
    expect(find.byKey(const Key('model-not-listed')), findsOneWidget);
  });

  testWidgets('asks for a key when none is saved, and sends nothing', (
    tester,
  ) async {
    final requests = <http.Request>[];
    await _openPage(tester, catalog: _catalog(key: null, requests: requests));

    expect(
      find.text(
        'Save an OpenRouter key on the Providers page to choose '
        'from its models.',
      ),
      findsOneWidget,
    );
    expect(
      tester
          .widget<OutlinedButton>(
            find.widgetWithText(OutlinedButton, 'Choose model'),
          )
          .onPressed,
      isNull,
    );
    expect(requests, isEmpty);
  });

  testWidgets('a failure that is not about the key does not ask for one', (
    tester,
  ) async {
    // A storage error reaches the picker as itself, not as an
    // OpenRouterException (#389).
    final catalog = OpenRouterModelCatalog(
      client: OpenRouterClient(
        keyStore: FakeKeyStore(readError: StateError('storage failed')),
        baseUrl: 'https://example.test/api/v1',
        httpClient: MockClient((_) async => http.Response(modelsReply, 200)),
      ),
      cache: SecureStorageCacheStore(MemoryStorage()),
      now: () => DateTime.utc(2026, 12, 10, 9),
    );
    await _openPage(tester, catalog: catalog);

    expect(
      find.text('Could not load the model list. Try again.'),
      findsOneWidget,
    );
    expect(find.widgetWithText(TextButton, 'Retry'), findsOneWidget);
    expect(find.textContaining('Save an OpenRouter key'), findsNothing);
  });

  testWidgets('uses the kept list and refreshes it on request', (tester) async {
    final requests = <http.Request>[];
    final catalog = _catalog(requests: requests);
    await catalog.refresh();
    requests.clear();

    await _openPage(tester, catalog: catalog);
    expect(requests, isEmpty, reason: 'the kept list opens the page');

    await tester.tap(find.text('Choose model'));
    await tester.pumpAndSettle();
    expect(find.textContaining('5 models, updated'), findsOneWidget);
    await tester.tap(find.text('Refresh list'));
    await tester.pumpAndSettle();
    expect(requests, hasLength(1));

    await tester.tap(find.text('Use the default model'));
    await tester.pumpAndSettle();
    expect(_text(tester, 'model-chosen'), 'Default: Qwen: Qwen4 35B A3B');
  });

  testWidgets('says when a model costs more at some hours (#1478)', (
    tester,
  ) async {
    const model = OpenRouterModel(
      id: 'a/b',
      name: 'B',
      promptPrice: 0.00000015,
      completionPrice: 0.0000006,
      priceVariesByTime: true,
    );
    expect(
      priceLine(model),
      r'$0.15 in, $0.60 out per million tokens, costs more at some hours',
    );
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ModelCostEstimate(model: model, outputTokens: 2048),
        ),
      ),
    );
    expect(
      find.textContaining('This model costs more at some hours.'),
      findsOneWidget,
    );
  });

  testWidgets('an offline build keeps the typed model field', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(home: CampaignSettingsPage(onSave: (_) {})),
    );
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'OpenRouter model'), findsOneWidget);
    expect(find.text('Choose model'), findsNothing);
  });

  group('dialog refresh', () {
    testWidgets('a failure that is not about the key keeps the list', (
      tester,
    ) async {
      // A storage error escaped the dialog with no message (#540).
      await _openDialog(
        tester,
        catalog: _catalog(),
        refresh: () async => throw StateError('storage failed'),
      );
      expect(find.textContaining('5 models, updated'), findsOneWidget);

      await tester.tap(find.text('Refresh list'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(
        find.text('Could not load the model list. Try again.'),
        findsOneWidget,
      );
      expect(find.textContaining('Save an OpenRouter key'), findsNothing);
      expect(find.textContaining('5 models, updated'), findsOneWidget);
      expect(
        find.byKey(const Key('model-anthropic/claude-opus')),
        findsOneWidget,
      );
      expect(find.text('Refresh list'), findsOneWidget);
    });

    testWidgets('an inference failure shows its own message', (tester) async {
      await _openDialog(
        tester,
        catalog: _catalog(),
        refresh: () async =>
            throw const InferenceException('OpenRouter is down'),
      );

      await tester.tap(find.text('Refresh list'));
      await tester.pumpAndSettle();

      expect(
        find.text('Could not load the model list: OpenRouter is down'),
        findsOneWidget,
      );
      expect(
        find.text('Could not load the model list. Try again.'),
        findsNothing,
      );
      expect(find.textContaining('5 models, updated'), findsOneWidget);
    });
  });

  group('slip', () {
    testWidgets('the picker fits a phone at large text', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        MaterialApp(
          theme: storybookTheme(),
          home: CampaignSettingsPage(models: _catalog(), onSave: (_) {}),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final choose = find.text('Choose model');
      await tester.scrollUntilVisible(
        choose,
        200,
        maxScrolls: 200,
        scrollable: find
            .descendant(
              of: find.byKey(const Key('open-book-page-0')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(choose);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Choose a model'), findsOneWidget);

      final opus = find.byKey(const Key('model-anthropic/claude-opus'));
      await tester.scrollUntilVisible(
        opus,
        200,
        maxScrolls: 200,
        scrollable: find
            .descendant(
              of: find.descendant(
                of: find.byType(Dialog),
                matching: find.byType(CustomScrollView),
              ),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(opus);
      await tester.pumpAndSettle();

      expect(find.text('Choose a model'), findsNothing);
      expect(_text(tester, 'model-chosen'), 'Anthropic: Claude Opus');
      expect(tester.takeException(), isNull);
    });
  });
}
