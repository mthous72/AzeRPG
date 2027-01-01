// AppServices builds each client once and decides per mode what the pages
// get (#152).
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart'
    show inventedStockNames, stockNameRule;
import 'package:azerpg_client/services/campaign_prompt_settings.dart'
    show previousDefaultModel;
import 'package:azerpg_client/main.dart';
import 'package:azerpg_client/screens/campaign_creation_page.dart';
import 'package:azerpg_client/services/app_services.dart';
import 'package:azerpg_client/services/character_generator.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:azerpg_client/services/campaigns/campaign_store.dart';

import 'support/fakes.dart';
import 'support/memory_database.dart';

class _FakeGenerator implements CharacterGenerator {
  final concepts = <String>[];

  @override
  Future<Map<String, dynamic>> generate({
    required String role,
    required String concept,
  }) async {
    concepts.add(concept);
    return {
      'name': 'Ilse',
      'description': 'A lighthouse keeper.',
      'role': role,
    };
  }
}

/// A generator that always fails with [error].
class _FailingGenerator implements CharacterGenerator {
  _FailingGenerator(this.error);

  final Object error;

  @override
  Future<Map<String, dynamic>> generate({
    required String role,
    required String concept,
  }) async => throw error;
}

AppServices _services(ProviderMode mode) => AppServices(
  mode: mode,
  database: MemoryDatabase(),
  keyStore: InMemorySecureKeyStore(),
);

void main() {
  group('AppServices', () {
    test('builds each client once', () {
      final services = _services(ProviderMode.direct);

      expect(identical(services.campaignStore, services.campaignStore), isTrue);
      expect(identical(services.turnStream, services.turnStream), isTrue);
      expect(
        identical(services.openRouterClient, services.openRouterClient),
        isTrue,
      );
      services.close();
    });

    test('offers character and card help with a model only in direct mode', () {
      expect(_services(ProviderMode.offline).characterGenerator, isNull);
      expect(_services(ProviderMode.direct).characterGenerator, isNotNull);
      expect(_services(ProviderMode.offline).cardRepairer, isNull);
      expect(_services(ProviderMode.direct).cardRepairer, isNotNull);
    });

    test('the configured services are offline under flutter test (#438)', () {
      final services = AppServices.configured(
        database: MemoryDatabase(),
        keyStore: InMemorySecureKeyStore(),
      );
      addTearDown(services.close);

      expect(services.mode, ProviderMode.offline);
    });

    test('changes a campaign model only in direct mode (#334)', () {
      expect(
        _services(ProviderMode.offline).campaignModelSettingsService,
        isNull,
      );
      expect(
        _services(ProviderMode.direct).campaignModelSettingsService,
        isNotNull,
      );
    });
  });

  testWidgets('the app hands its services to the home page', (tester) async {
    final services = _services(ProviderMode.offline);

    await tester.pumpWidget(AzeRpgApp(services: services));

    final page = tester.widget<CampaignsPage>(find.byType(CampaignsPage));
    expect(identical(page.services, services), isTrue);
  });

  group('CharacterSetupPage', () {
    CampaignStore api() => FakeCampaignStore();

    testWidgets('hides Generate with LLM without a generator', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterSetupPage(
            campaignStore: api(),
            role: CharacterRole.npc,
          ),
        ),
      );

      expect(find.text('Generate with LLM'), findsNothing);
      expect(find.text('Randomize'), findsOneWidget);
    });

    testWidgets('generates through the given generator', (tester) async {
      // Tall enough that the buttons stay on the book's page while the
      // description field is focused.
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final generator = _FakeGenerator();
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterSetupPage(
            campaignStore: api(),
            role: CharacterRole.npc,
            generator: generator,
          ),
        ),
      );

      await tester.enterText(
        find.widgetWithText(TextField, 'Description'),
        'keeps the light',
      );
      await tester.tap(find.text('Generate with LLM'));
      await tester.pumpAndSettle();

      expect(generator.concepts, ['keeps the light']);
      expect(find.widgetWithText(TextField, 'Ilse'), findsOneWidget);
    });

    Future<void> generateWith(WidgetTester tester, Object error) async {
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterSetupPage(
            campaignStore: api(),
            role: CharacterRole.npc,
            generator: _FailingGenerator(error),
          ),
        ),
      );
      await tester.tap(find.text('Generate with LLM'));
      await tester.pumpAndSettle();
    }

    testWidgets('an error that is not about the key does not blame it (#389)', (
      tester,
    ) async {
      await generateWith(tester, const FormatException('bad json'));

      expect(
        find.text(
          'Could not generate a character. Try again, or use the '
          'offline randomizer.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Configure an OpenRouter key'), findsNothing);
    });

    testWidgets('a missing key still says so', (tester) async {
      await generateWith(
        tester,
        const OpenRouterException(
          'OpenRouter key is not configured',
          code: OpenRouterException.keyMissing,
        ),
      );

      expect(
        find.text(
          'Could not generate a character: OpenRouter key is not configured',
        ),
        findsOneWidget,
      );
    });
  });

  test('OpenRouterCharacterGenerator reads a fenced JSON reply', () async {
    final keyStore = InMemorySecureKeyStore();
    await keyStore.writeOpenRouterKey('sk-or-v1-test');
    final client = OpenRouterClient(
      model: previousDefaultModel,
      keyStore: keyStore,
      httpClient: MockClient(
        (_) async => http.Response(
          jsonEncode({
            'choices': [
              {
                'message': {
                  'content': '```json\n{"name": "Ilse", "role": "user"}\n```',
                },
              },
            ],
          }),
          200,
        ),
      ),
    );

    final character = await OpenRouterCharacterGenerator(client)
        .generate(role: 'npc', concept: 'keeps the light');

    expect(character['name'], 'Ilse');
    expect(character['role'], 'npc');
    expect(character['provenance'], {
      'source_format': 'generated',
      'generator': 'openrouter_direct',
    });
  });

  test('a generated character has no invented stock name (#1442)', () async {
    final keyStore = InMemorySecureKeyStore();
    await keyStore.writeOpenRouterKey('sk-or-v1-test');
    late String sent;
    final generator = OpenRouterCharacterGenerator(
      OpenRouterClient(
        model: previousDefaultModel,
        keyStore: keyStore,
        httpClient: MockClient((request) async {
          sent = request.body;
          final character = jsonEncode({
            'name': 'Captain Maren Voss',
            'description': 'Maren sails with Silas.',
            'role': 'npc',
          });
          return http.Response(
            jsonEncode({
              'choices': [
                {
                  'message': {'content': character},
                },
              ],
            }),
            200,
          );
        }),
      ),
    );

    final made = await generator.generate(
      role: 'npc',
      concept: 'a captain who sails with her brother silas',
    );

    expect(inventedStockNames(made), {'silas'});
    final first = (made['name'] as String).split(' ')[1];
    expect(made['description'], '$first sails with Silas.');
    expect(sent, contains(stockNameRule(inUse: {'silas'})));
  });
}
