// Creating a campaign and playing one turn in each provider mode (#111).
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/main.dart';
import 'package:azerpg_client/services/campaign_api_client.dart';
import 'package:azerpg_client/services/direct_turn_prompt.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/secure_key_store.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

String _uid(String prefix) =>
    '$prefix-${DateTime.now().microsecondsSinceEpoch}';

http.StreamedResponse _sse(List<String> lines, {int status = 200}) =>
    http.StreamedResponse(
      Stream.value(utf8.encode(lines.map((line) => '$line\n\n').join())),
      status,
    );

String _delta(String content, {String? finishReason}) => 'data: ${jsonEncode({
          'choices': [
            {
              'delta': {'content': content},
              if (finishReason != null) 'finish_reason': finishReason,
            }
          ],
        })}';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
    const MethodChannel('plugins.flutter.io/path_provider'),
    (call) async => Directory.systemTemp.path,
  );

  test('provider mode parsing defaults to offline', () {
    expect(ProviderMode.parse('backend'), ProviderMode.backend);
    expect(ProviderMode.parse(' Direct '), ProviderMode.direct);
    expect(ProviderMode.parse('offline'), ProviderMode.offline);
    expect(ProviderMode.parse('unknown'), ProviderMode.offline);
    expect(ProviderMode.backend.storesLocally, isFalse);
    expect(ProviderMode.direct.storesLocally, isTrue);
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
        return _sse([
          'data: {"text":"The gate creaks."}',
          // One event: the backend sends the type and its data together.
          'event: complete\ndata: {"turn_id":"t1"}',
        ]);
      });
      final api = CampaignApiClient(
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
        providerMode: 'backend',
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
        providerMode: 'backend',
        keyStore: InMemorySecureKeyStore(),
        httpClient: MockClient.streaming((request, _) async {
          sent = request;
          return _sse(['data: {"detail":"key"}'], status: 401);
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
        providerMode: 'backend',
        keyStore: keyStore,
        httpClient: MockClient.streaming((_, __) async {
          called = true;
          return _sse([]);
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

    Future<String> createLocalCampaign() async {
      final api = CampaignApiClient(baseUrl: '', localDatabase: database);
      final user = await api.saveCharacter(
        character: {'id': _uid('user'), 'name': 'Ari', 'role': 'user'},
        expectedRole: 'user',
      );
      final npc = await api.saveCharacter(
        character: {
          'id': _uid('npc'),
          'name': 'Edrin',
          'role': 'npc',
          'description': 'The harbor master.',
        },
        expectedRole: 'npc',
      );
      final campaign = await api.createCampaign(
        title: 'Ash Coast',
        premise: 'A storm is coming.',
        userCharacterId: user['id'] as String,
        primaryNpcId: npc['id'] as String,
      );
      return campaign.id;
    }

    test('streams the turn from OpenRouter and saves it locally', () async {
      final campaignId = await createLocalCampaign();
      final bodies = <Map<String, dynamic>>[];
      final headers = <Map<String, String>>[];
      final openRouter = OpenRouterClient(
        keyStore: keyStore,
        httpClient: MockClient.streaming((request, body) async {
          headers.add(request.headers);
          bodies.add(jsonDecode(await utf8.decoder.bind(body).join())
              as Map<String, dynamic>);
          return _sse([
            _delta('Edrin raises '),
            _delta('the gate.', finishReason: 'stop'),
            'data: [DONE]',
          ]);
        }),
      );
      final turns = TurnStreamClient(
        baseUrl: '',
        providerMode: 'direct',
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
      expect([for (final m in messages) m['role']], ['system', 'user']);
      expect(messages.last['content'], contains('Player action: ask Edrin'));
      expect(messages.last['content'], contains('Primary NPC: Edrin'));
      final saved = await turns.loadTurns(campaignId);
      expect(saved.single['narration'], 'Edrin raises the gate.');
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
      final campaignId = await createLocalCampaign();
      final turns = TurnStreamClient(
        baseUrl: '',
        providerMode: 'direct',
        localDatabase: database,
        openRouterClient: OpenRouterClient(
          keyStore: keyStore,
          httpClient: MockClient.streaming((_, __) async =>
              _sse([_delta('Edrin begins to', finishReason: 'length')])),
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
      final campaignId = await createLocalCampaign();
      final turns = TurnStreamClient(
        baseUrl: '',
        providerMode: 'direct',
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

  test('direct prompt keeps protected text in the system prompt', () {
    final prompt = DirectTurnPrompt.build(
      campaign: {
        'title': 'Ash Coast',
        'premise': 'A storm is coming.',
        'prompt_settings': {
          'custom_instructions': 'Rhyme everything.',
          'content_boundaries': 'No gore.',
          'model_settings': {
            'model': 'test/model',
            'temperature': 0.2,
            'max_output_tokens': 900,
          },
        },
      },
      userCharacter: {'name': 'Ari'},
      primaryNpc: {'name': 'Edrin'},
      history: [
        for (var i = 1; i <= 10; i++)
          {'sequence': i, 'player_input': 'act $i', 'narration': 'scene $i'},
      ],
      playerInput: 'open the gate',
    );

    expect(prompt.systemPrompt, contains('No gore.'));
    expect(prompt.systemPrompt, isNot(contains('Rhyme everything.')));
    expect(prompt.userMessage, contains('Rhyme everything.'));
    expect(prompt.userMessage, contains('User character: Ari'));
    expect(prompt.userMessage, isNot(contains('act 2\n')));
    expect(prompt.userMessage, contains('Player: act 10'));
    expect(prompt.userMessage, endsWith('Player action: open the gate'));
    expect(prompt.model, 'test/model');
    expect(prompt.temperature, 0.2);
    expect(prompt.maxOutputTokens, 900);
  });

  group('campaign page', () {
    testWidgets('local modes without storage (web) are marked unsupported',
        (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: CampaignsPage(mode: ProviderMode.offline),
      ));

      expect(find.byKey(const Key('unsupported-mode-banner')), findsOneWidget);
      final button = tester.widget<FilledButton>(
          find.widgetWithText(FilledButton, 'New campaign'));
      expect(button.onPressed, isNull);
    });

    testWidgets('backend mode needs no local storage', (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: CampaignsPage(mode: ProviderMode.backend),
      ));

      expect(find.byKey(const Key('unsupported-mode-banner')), findsNothing);
      final button = tester.widget<FilledButton>(
          find.widgetWithText(FilledButton, 'New campaign'));
      expect(button.onPressed, isNotNull);
    });
  });
}
