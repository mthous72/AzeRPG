// The OpenRouter key on the client: stored securely, sent only where it is
// allowed, and never shown, logged or saved anywhere else (#91).
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/services/app_services.dart';
import 'package:azerpg_client/services/campaign_prompt_settings.dart';
import 'package:azerpg_client/services/diagnostic_logger.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/secure_key_store.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/app_storage.dart';
import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/sse.dart';
import 'support/turn_stream.dart';

const _key = 'sk-or-v1-clientboundary0123456789abcdef01';

Future<InMemorySecureKeyStore> _storedKey() async =>
    InMemorySecureKeyStore.withOpenRouterKey(_key);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final storage = useIsolatedAppStorage();

  group('secure key loading', () {
    setUp(() => FlutterSecureStorage.setMockInitialValues({}));

    test('stores the trimmed key in platform secure storage', () async {
      final storage = const FlutterSecureStorage();
      final store = FlutterSecureKeyStore(storage: storage);

      await store.writeOpenRouterKey('  $_key\n');

      expect(await storage.readAll(), {'openrouter_api_key': _key});
      expect(await store.readOpenRouterKey(), _key);
      await store.deleteOpenRouterKey();
      expect(await store.readOpenRouterKey(), isNull);
    });

    test('refuses an empty key', () async {
      final store = FlutterSecureKeyStore();
      for (final blank in ['', '   ']) {
        await expectLater(
          store.writeOpenRouterKey(blank),
          throwsA(isA<ArgumentError>()),
        );
      }
      expect(await store.readOpenRouterKey(), isNull);
    });
  });

  group('offline mode', () {
    test('plays a turn without reading the key or using the network', () async {
      final database = await LocalDatabase.open();
      addTearDown(database.close);
      final client = TurnStreamClient(
        mode: ProviderMode.offline,
        localDatabase: database,
        offlineSeed: 7,
        httpClient: MockClient((_) => throw StateError('no network offline')),
      );

      await saveCampaignRows(database, 'offline-91');

      final narration = await client
          .streamTurn(campaignId: 'offline-91', playerInput: 'look')
          .join();

      expect(narration, startsWith('Offline turn'));
    });
  });

  group('direct mode', () {
    late LocalDatabase database;

    setUp(() async => database = await LocalDatabase.open());
    tearDown(() => database.close());

    Future<String> campaign() => seedLocalCampaign(database);

    /// Every byte the local database has on disk: the file and its side
    /// files, including freed pages.
    Future<String> everythingStored() async {
      final base = storage.databasePath;
      final bytes = <int>[];
      for (final suffix in ['', '-wal', '-journal', '-shm']) {
        final file = File('$base$suffix');
        if (file.existsSync()) bytes.addAll(await file.readAsBytes());
      }
      expect(bytes, isNotEmpty);
      return latin1.decode(bytes);
    }

    test(
      'sends the key only as the Authorization header and stores it nowhere',
      () async {
        final id = await campaign();
        final requests = <http.BaseRequest>[];
        final bodies = <String>[];
        final records = <DiagnosticRecord>[];
        final client = TurnStreamClient(
          mode: ProviderMode.direct,
          localDatabase: database,
          logger: DiagnosticLogger(sink: records.add),
          openRouterClient: OpenRouterClient(
            keyStore: await _storedKey(),
            httpClient: MockClient.streaming((request, body) async {
              requests.add(request);
              bodies.add(await utf8.decoder.bind(body).join());
              return sseResponse([
                openRouterDelta(storyReply('Calm.')),
                openRouterDone,
              ]);
            }),
          ),
        );

        final narration = await client
            .streamTurn(campaignId: id, playerInput: 'look', turnId: 'd91-$id')
            .join();

        expect(narration, 'Calm.');
        expect(requests.single.url.scheme, 'https');
        expect(requests.single.headers['Authorization'], 'Bearer $_key');
        expect(bodies.single, isNot(contains(_key)));
        expect(await everythingStored(), isNot(contains(_key)));
        expect(records.map((r) => r.toJson()).join(), isNot(contains(_key)));
      },
    );

    test(
      'a failure that quotes the key shows and logs a safe message',
      () async {
        final id = await campaign();
        final records = <DiagnosticRecord>[];
        final client = TurnStreamClient(
          mode: ProviderMode.direct,
          localDatabase: database,
          logger: DiagnosticLogger(sink: records.add),
          openRouterClient: OpenRouterClient(
            keyStore: await _storedKey(),
            httpClient: MockClient.streaming(
              (_, __) async => http.StreamedResponse(
                Stream.value(utf8.encode('{"error": "bad key $_key"}')),
                401,
              ),
            ),
          ),
        );

        final error = await client
            .streamTurn(campaignId: id, playerInput: 'look', turnId: 'f91-$id')
            .drain<void>()
            .then<Object?>((_) => null, onError: (Object e) => e);

        expect(error, isA<TurnStreamException>());
        expect((error! as TurnStreamException).message, contains('rejected'));
        expect(error.toString(), isNot(contains(_key)));
        expect(records.map((r) => r.toJson()).join(), isNot(contains(_key)));
        expect(await everythingStored(), isNot(contains(_key)));
      },
    );

    test(
      'a transport error that quotes the key shows a safe message',
      () async {
        final client = OpenRouterClient(
          keyStore: await _storedKey(),
          httpClient: MockClient.streaming(
            (_, __) async => throw http.ClientException('refused for $_key'),
          ),
        );

        final error = await client
            .streamGenerate(systemPrompt: 's', userMessage: 'u')
            .drain<void>()
            .then<Object?>((_) => null, onError: (Object e) => e);

        expect(error, isA<OpenRouterException>());
        expect(error.toString(), isNot(contains(_key)));
        expect((error! as OpenRouterException).code, 'provider_network');
      },
    );

    test('with no stored key the turn fails before any request', () async {
      final id = await campaign();
      var requests = 0;
      final client = TurnStreamClient(
        mode: ProviderMode.direct,
        localDatabase: database,
        openRouterClient: OpenRouterClient(
          keyStore: InMemorySecureKeyStore(),
          httpClient: MockClient((_) async {
            requests++;
            return http.Response('', 200);
          }),
        ),
      );

      await expectLater(
        client
            .streamTurn(campaignId: id, playerInput: 'look', turnId: 'n91-$id')
            .drain<void>(),
        throwsA(
          isA<TurnStreamException>()
              .having((e) => e.code, 'code', 'provider_key_missing')
              .having((e) => e.message, 'message', contains('not configured')),
        ),
      );
      expect(requests, 0);
    });
  });

  group('paid providers (#508)', () {
    const keys = {
      'openrouter': _key,
      'anthropic': 'sk-ant-api03-boundary0123456789abcdefABCDEF',
      'openai': 'sk-proj-boundary0123456789abcdefABCDEF',
      'xai': 'xai-boundary0123456789abcdefABCDEFghij',
      'groq': 'gsk_boundary0123456789abcdefABCDEF',
    };
    const hosts = {
      'anthropic': 'api.anthropic.com',
      'openai': 'api.openai.com',
      'xai': 'api.x.ai',
    };

    test('each key goes only to its own host, in its own header', () async {
      final store = InMemorySecureKeyStore();
      await store.writeOpenRouterKey(keys['openrouter']!);
      for (final id in ['anthropic', 'openai', 'xai', 'groq']) {
        await store.writeProviderKey(id, keys[id]!);
      }
      final requests = <http.BaseRequest>[];
      final bodies = <String>[];
      final services = AppServices(
        mode: ProviderMode.direct,
        database: MemoryDatabase(),
        keyStore: store,
        httpClient: MockClient.streaming((request, body) async {
          requests.add(request);
          bodies.add(await utf8.decoder.bind(body).join());
          return request.url.host == 'api.anthropic.com'
              ? sseResponse(anthropicStream(['Calm.']))
              : sseResponse([openRouterDelta('Calm.'), openRouterDone]);
        }),
      );
      addTearDown(services.close);

      for (final id in hosts.keys) {
        final task = await services.modelRouter.resolve(
          CampaignModelSettings(provider: id),
          ModelTask.turns,
        );
        final text = await task.client
            .streamChat(
              messages: [
                {'role': 'user', 'content': 'look'},
              ],
            )
            .join();
        expect(text, 'Calm.', reason: id);
      }

      expect(requests, hasLength(3));
      for (final (index, id) in hosts.keys.indexed) {
        final request = requests[index];
        expect(request.url.scheme, 'https');
        expect(request.url.host, hosts[id], reason: id);
        final headers = request.headers.toString() + request.url.toString();
        for (final other in keys.entries) {
          if (other.key != id) {
            expect(
              headers,
              isNot(contains(other.value)),
              reason: '${other.key} key sent to $id',
            );
          }
        }
        expect(bodies[index], isNot(contains(keys[id]!)));
        if (id == 'anthropic') {
          expect(request.headers['x-api-key'], keys[id]);
          expect(
            request.headers.keys.map((h) => h.toLowerCase()),
            isNot(contains('authorization')),
          );
        } else {
          expect(request.headers['Authorization'], 'Bearer ${keys[id]}');
          expect(request.headers.containsKey('x-api-key'), isFalse);
        }
      }
    });

    test('every paid key shape is redacted from diagnostics', () {
      for (final (text, secret) in [
        ('key ${keys['anthropic']} leaked', 'boundary0123456789'),
        ('key ${keys['openai']} leaked', 'boundary0123456789'),
        ('key ${keys['xai']} leaked', 'boundary0123456789'),
        ('x-api-key: ${keys['anthropic']}', 'boundary0123456789'),
        ('{"x-api-key": "short-secret"}', 'short-secret'),
      ]) {
        final safe = DiagnosticLogger.redact(text);
        expect(safe, isNot(contains(secret)), reason: text);
        expect(safe, contains('[REDACTED]'), reason: text);
      }
    });
  });
}
