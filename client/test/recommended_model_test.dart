// The recommended OpenRouter model (#1187): first and tagged in both model
// lists and in a search, never a variant, and not the default.
import 'dart:convert';

import 'package:azerpg_client/screens/model_selection_page.dart';
import 'package:azerpg_client/screens/widgets/model_picker.dart';
import 'package:azerpg_client/services/campaign_prompt_settings.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/model_profiles.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/openrouter_model_catalog.dart';
import 'package:azerpg_client/services/openrouter_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'openrouter_models_test.dart' show modelsReply;
import 'support/fakes.dart';
import 'support/model_router.dart';

const _key = 'sk-or-v1-recommended0123456789';

OpenRouterModel _model(String id, String name) => OpenRouterModel(
  id: id,
  name: name,
  promptPrice: 0.00000003,
  completionPrice: 0.0000002,
);

final _haiku = _model('anthropic/claude-haiku-5.5', 'Claude Haiku 5.5');
final _qwen = _model('qwen/qwen4-35b-a3b', 'Qwen4 35B A3B');
final _variant = _model('qwen/qwen4-35b-a3b:nitro', 'Qwen4 35B A3B (nitro)');

OpenRouterModelList _list(List<OpenRouterModel> models) =>
    OpenRouterModelList(models: models, fetchedAt: DateTime.utc(2026, 12, 25));

final _tag = find.textContaining('Recommended');

Finder _tagIn(String id) =>
    find.descendant(of: find.byKey(Key('model-$id')), matching: _tag);

double _top(WidgetTester tester, String id) =>
    tester.getTopLeft(find.byKey(Key('model-$id'))).dy;

void main() {
  test('is one model with a profile, and not the default', () {
    expect([_haiku, _qwen, _variant].where((model) => model.isRecommended), [
      _qwen,
    ]);
    expect(
      defaultOutputTokensFor(openRouterProviderId, recommendedOpenRouterModel),
      isNot(defaultMaxOutputTokens),
    );
    expect(defaultModel, 'deepseek/deepseek-v4.1-flash-1214');
  });

  test(
    'comes first; the rest keep their order, and a search still filters',
    () {
      final list = _list([_haiku, _variant, _qwen]);
      expect(list.search(''), [_qwen, _haiku, _variant]);
      expect(list.search('qwen4'), [_qwen, _variant]);
      expect(list.search('haiku'), [_haiku]);
      // Without it, the list is as OpenRouter gives it.
      expect(_list([_variant, _haiku]).search(''), [_variant, _haiku]);
    },
  );

  group('the model picker dialog', () {
    Future<void> open(
      WidgetTester tester,
      List<OpenRouterModel> models, {
      double textScale = 1,
      Size size = const Size(800, 2400),
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: size,
              textScaler: TextScaler.linear(textScale),
            ),
            child: Scaffold(
              body: ModelPickerDialog(
                list: _list(models),
                refresh: () async => _list(models),
                selected: null,
                outputTokens: 2048,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('lists and tags it first, and in a search', (tester) async {
      await open(tester, [_haiku, _variant, _qwen]);
      expect(_tag, findsOneWidget);
      expect(_tagIn(_qwen.id), findsOneWidget);
      expect(_top(tester, _qwen.id), lessThan(_top(tester, _haiku.id)));
      expect(
        tester.getTopLeft(find.text('Use the default model')).dy,
        lessThan(_top(tester, _qwen.id)),
      );

      await tester.enterText(find.byKey(const Key('model-search')), 'qwen');
      await tester.pumpAndSettle();
      expect(_tagIn(_qwen.id), findsOneWidget);
      expect(find.byKey(Key('model-${_haiku.id}')), findsNothing);
    });

    testWidgets('recommends nothing when the list lacks it', (tester) async {
      await open(tester, [_haiku, _variant]);
      expect(_tag, findsNothing);
    });

    testWidgets('the tag is read out and fits a phone at large text', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await open(
        tester,
        [_haiku, _qwen],
        textScale: 2,
        size: const Size(360, 1600),
      );
      await tester.scrollUntilVisible(
        _tagIn(_qwen.id),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      // An overflow would fail the test.
      expect(_tagIn(_qwen.id), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp('Qwen4 35B A3B[^]*Recommended')),
        findsWidgets,
      );
      semantics.dispose();
    });
  });

  testWidgets('the model page lists and tags it first', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final keys = InMemorySecureKeyStore();
    await keys.writeOpenRouterKey(_key);
    final reply = jsonDecode(modelsReply) as Map<String, dynamic>;
    (reply['data'] as List).add({
      'id': _qwen.id,
      'name': _qwen.name,
      'pricing': {'prompt': '0.00000003', 'completion': '0.0000002'},
    });
    await tester.pumpWidget(
      MaterialApp(
        home: ModelSelectionPage(
          router: testRouter(keys),
          title: 'Story turns',
          provider: openRouterProviderId,
          model: '',
          outputTokens: 2048,
          openRouterModels: OpenRouterModelCatalog(
            client: OpenRouterClient(
              keyStore: FakeKeyStore(key: _key),
              baseUrl: 'https://example.test/api/v1',
              httpClient: MockClient(
                (request) async => http.Response(jsonEncode(reply), 200),
              ),
            ),
            cache: SecureStorageCacheStore(MemoryStorage()),
            now: () => DateTime.utc(2026, 12, 25),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(_tag, findsOneWidget);
    expect(_tagIn(_qwen.id), findsOneWidget);
    expect(
      _top(tester, _qwen.id),
      lessThan(_top(tester, 'openai/gpt-4o-mini')),
    );
    // The default row still names the default model.
    expect(
      find.descendant(
        of: find.byKey(const Key('model-page-default')),
        matching: find.text(defaultModel),
      ),
      findsOneWidget,
    );
  });
}
