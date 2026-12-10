// Creating a campaign and playing one turn in each provider mode (#111).
import 'dart:convert';

import 'package:azerpg_client/main.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:azerpg_client/services/campaigns/http_campaign_store.dart';
import 'package:azerpg_client/services/app_services.dart';

import 'support/app_storage.dart';
import 'support/sse.dart';
import 'support/turn_stream.dart';
import 'support/fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  useIsolatedAppStorage();

  test('provider mode parsing defaults to offline', () {
    expect(ProviderMode.parse('backend'), ProviderMode.backend);
    expect(ProviderMode.parse(' Direct '), ProviderMode.direct);
    expect(ProviderMode.parse('offline'), ProviderMode.offline);
    expect(ProviderMode.parse('unknown'), ProviderMode.offline);
    expect(ProviderMode.backend.storesLocally, isFalse);
    expect(ProviderMode.direct.storesLocally, isTrue);
  });

  group('backend mode is for the web build only (#267)', () {
    test('Android and desktop builds have the two local modes', () {
      expect(ProviderMode.offline.supportedOn(web: false), isTrue);
      expect(ProviderMode.direct.supportedOn(web: false), isTrue);
      expect(ProviderMode.backend.supportedOn(web: false), isFalse);
    });

    test('the web build keeps backend mode', () {
      expect(ProviderMode.backend.supportedOn(web: true), isTrue);
      expect(unsupportedBuild(ProviderMode.backend, isWeb: true), isNull);
    });

    test('a supported build starts the app', () {
      for (final mode in [ProviderMode.offline, ProviderMode.direct]) {
        expect(unsupportedBuild(mode, isWeb: false), isNull);
        // The web build in a local mode starts and shows its own notice.
        expect(unsupportedBuild(mode, isWeb: true), isNull);
      }
    });

    testWidgets('a backend build for Android or desktop is refused',
        (tester) async {
      final refusal = unsupportedBuild(ProviderMode.backend, isWeb: false);

      await tester.pumpWidget(refusal!);

      final message =
          tester.widget<Text>(find.byKey(const Key('unsupported-build'))).data!;
      expect(message, contains('backend mode'));
      expect(message, contains('AZERPG_PROVIDER_MODE=offline'));
      expect(message, contains('AZERPG_PROVIDER_MODE=direct'));
      // Nothing of the app is offered.
      expect(find.byType(FilledButton), findsNothing);
    });
  });

  group('backend mode', () {
    test('creates the campaign on the backend and streams its turn', () async {
      final requests = <http.BaseRequest>[];
      final bodies = <String>[];
      final httpClient = MockClient.streaming((request, body) async {
        requests.add(request);
        bodies.add(await utf8.decoder.bind(body).join());
        if (request.url.path == '/api/v1/campaigns') {
          return http.StreamedResponse(
            Stream.value(utf8.encode(jsonEncode({
              'id': 'server-campaign-1',
              'title': 'Ash Coast',
            }))),
            201,
          );
        }
        return sseResponse([
          'data: {"text":"The gate creaks."}',
          // One event: the backend sends the type and its data together.
          'event: complete\ndata: {"turn_id":"t1"}',
        ]);
      });
      final api = HttpCampaignStore(
          baseUrl: 'http://localhost:8000', httpClient: httpClient);
      final campaign = await api.createCampaign(
        title: 'Ash Coast',
        premise: 'A storm is coming.',
        userCharacterId: 'u1',
        primaryNpcId: 'n1',
      );
      final keyStore = InMemorySecureKeyStore();
      await keyStore.writeOpenRouterKey('sk-test');
      final turns = TurnStreamClient(
        baseUrl: 'http://localhost:8000',
        httpClient: httpClient,
        mode: ProviderMode.backend,
        keyStore: keyStore,
      );

      final narration = await turns
          .streamTurn(campaignId: campaign.id, playerInput: 'open the gate')
          .join();

      expect(campaign.id, 'server-campaign-1');
      expect(narration, 'The gate creaks.');
      expect(requests.last.url.path,
          '/api/v1/campaigns/server-campaign-1/turns/stream');
      // A loopback server may receive the key over plain HTTP.
      expect(requests.last.headers['X-OpenRouter-Key'], 'sk-test');
      expect(jsonDecode(bodies.last)['player_input'], 'open the gate');
    });

    test('sends no key when none is stored, and explains a 401', () async {
      http.BaseRequest? sent;
      final turns = TurnStreamClient(
        baseUrl: 'http://localhost:8000',
        mode: ProviderMode.backend,
        keyStore: InMemorySecureKeyStore(),
        httpClient: MockClient.streaming((request, _) async {
          sent = request;
          return sseResponse(['data: {"detail":"key"}'], status: 401);
        }),
      );

      await expectLater(
        turns.streamTurn(campaignId: 'c', playerInput: 'look'),
        emitsError(isA<TurnStreamException>().having(
            (e) => e.message, 'message', contains('OpenRouter settings'))),
      );
      expect(sent!.headers.containsKey('X-OpenRouter-Key'), isFalse);
    });

    test('refuses to send a stored key over plain HTTP to a remote host',
        () async {
      final keyStore = InMemorySecureKeyStore();
      await keyStore.writeOpenRouterKey('sk-test');
      var called = false;
      final turns = TurnStreamClient(
        baseUrl: 'http://campaigns.example.com',
        mode: ProviderMode.backend,
        keyStore: keyStore,
        httpClient: MockClient.streaming((_, __) async {
          called = true;
          return sseResponse([]);
        }),
      );

      await expectLater(
        turns.streamTurn(campaignId: 'c', playerInput: 'look'),
        emitsError(isA<TurnStreamException>()
            .having((e) => e.message, 'message', contains('HTTPS'))),
      );
      expect(called, isFalse);
    });
  });

  group('direct mode', () {
    late LocalDatabase database;
    late InMemorySecureKeyStore keyStore;

    setUp(() async {
      database = await LocalDatabase.open();
      keyStore = InMemorySecureKeyStore();
      await keyStore.writeOpenRouterKey('sk-direct');
    });

    tearDown(() => database.close());

    test('streams the turn from OpenRouter and saves it locally', () async {
      final campaignId = await seedLocalCampaign(database);
      final bodies = <Map<String, dynamic>>[];
      final headers = <Map<String, String>>[];
      final openRouter = OpenRouterClient(
        keyStore: keyStore,
        httpClient: MockClient.streaming((request, body) async {
          headers.add(request.headers);
          bodies.add(jsonDecode(await utf8.decoder.bind(body).join())
              as Map<String, dynamic>);
          return sseResponse([
            openRouterDelta('Edrin raises '),
            openRouterDelta('the gate.', finishReason: 'stop'),
            'data: [DONE]',
          ]);
        }),
      );
      final turns = TurnStreamClient(
        baseUrl: '',
        mode: ProviderMode.direct,
        localDatabase: database,
        openRouterClient: openRouter,
      );

      final narration = await turns
          .streamTurn(
              campaignId: campaignId, playerInput: 'ask Edrin', turnId: 't-1')
          .join();

      expect(narration, 'Edrin raises the gate.');
      expect(headers.single['Authorization'], 'Bearer sk-direct');
      final messages = bodies.single['messages'] as List<dynamic>;
      expect([for (final m in messages) m['role']], ['system', 'user', 'user']);
      expect(messages[1]['content'], contains('Primary NPC: Edrin'));
      expect(messages.last['content'], contains('Player action: ask Edrin'));
      final saved = await turns.loadTurns(campaignId);
      expect(saved.single.narration, 'Edrin raises the gate.');
      expect(await turns.loadRecap(campaignId), contains('1 turn'));

      // Retrying the finished turn replays it without a second request.
      final replay = await turns
          .streamTurn(
              campaignId: campaignId, playerInput: 'ask Edrin', turnId: 't-1')
          .join();
      expect(replay, 'Edrin raises the gate.');
      expect(bodies, hasLength(1));
    });

    test('a cut-off reply fails the turn and saves nothing', () async {
      final campaignId = await seedLocalCampaign(database);
      final turns = TurnStreamClient(
        baseUrl: '',
        mode: ProviderMode.direct,
        localDatabase: database,
        openRouterClient: OpenRouterClient(
          keyStore: keyStore,
          httpClient: MockClient.streaming((_, __) async => sseResponse(
              [openRouterDelta('Edrin begins to', finishReason: 'length')])),
        ),
      );

      await expectLater(
        turns.streamTurn(campaignId: campaignId, playerInput: 'wait').drain(),
        throwsA(isA<TurnStreamException>()
            .having((e) => e.message, 'message', contains('cut off'))),
      );
      expect(await turns.loadTurns(campaignId), isEmpty);
    });

    test('without a stored key the turn fails clearly', () async {
      final campaignId = await seedLocalCampaign(database);
      final turns = TurnStreamClient(
        baseUrl: '',
        mode: ProviderMode.direct,
        localDatabase: database,
        openRouterClient: OpenRouterClient(keyStore: InMemorySecureKeyStore()),
      );

      await expectLater(
        turns.streamTurn(campaignId: campaignId, playerInput: 'wait').drain(),
        throwsA(isA<TurnStreamException>()
            .having((e) => e.message, 'message', contains('not configured'))),
      );
    });
  });

  group('campaign page', () {
    testWidgets('local modes without storage (web) are marked unsupported',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: CampaignsPage(services: AppServices(mode: ProviderMode.offline)),
      ));

      expect(find.byKey(const Key('unsupported-mode-banner')), findsOneWidget);
      final button = tester.widget<FilledButton>(
          find.widgetWithText(FilledButton, 'New campaign'));
      expect(button.onPressed, isNull);
    });

    testWidgets('backend mode needs no local storage', (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: CampaignsPage(services: AppServices(mode: ProviderMode.backend)),
      ));

      expect(find.byKey(const Key('unsupported-mode-banner')), findsNothing);
      final button = tester.widget<FilledButton>(
          find.widgetWithText(FilledButton, 'New campaign'));
      expect(button.onPressed, isNotNull);
    });
  });
}
