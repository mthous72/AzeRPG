// The OpenRouter key on the client: stored securely, sent only where it is
// allowed, and never shown, logged or saved anywhere else (#91).
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/services/campaign_api_client.dart';
import 'package:azerpg_client/services/diagnostic_logger.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/secure_key_store.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _key = 'sk-or-v1-clientboundary0123456789abcdef01';

class _ThrowingKeyStore implements SecureKeyStore {
  @override
  Future<String?> readOpenRouterKey() =>
      throw StateError('the key must not be read');
  @override
  Future<void> writeOpenRouterKey(String key) async {}
  @override
  Future<void> deleteOpenRouterKey() async {}
}

http.StreamedResponse _completeTurn() => http.StreamedResponse(
      Stream.value(utf8.encode('data: {"text": "Calm."}\n\n'
          'event: complete\ndata: {"turn_id": "t"}\n\n')),
      200,
    );

Future<InMemorySecureKeyStore> _storedKey() async =>
    InMemorySecureKeyStore()..writeOpenRouterKey(_key);

/// This file's own folder for the local database, so test files running in
/// parallel never share (and lock) one SQLite file.
final _storage = Directory.systemTemp.createTempSync('azerpg-credentials-');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
    const MethodChannel('plugins.flutter.io/path_provider'),
    (call) async => _storage.path,
  );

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
            store.writeOpenRouterKey(blank), throwsA(isA<ArgumentError>()));
      }
      expect(await store.readOpenRouterKey(), isNull);
    });
  });

  group('backend mode transport', () {
    Future<http.BaseRequest?> send(String baseUrl,
        {SecureKeyStore? keyStore}) async {
      http.BaseRequest? sent;
      final client = TurnStreamClient(
        baseUrl: baseUrl,
        keyStore: keyStore ?? await _storedKey(),
        httpClient: MockClient.streaming((request, _) async {
          sent = request;
          return _completeTurn();
        }),
      );
      await client
          .streamTurn(campaignId: 'c', playerInput: 'look')
          .drain<void>();
      return sent;
    }

    test('sends the key over HTTPS', () async {
      final sent = await send('https://campaigns.example.test');
      expect(sent!.headers['X-OpenRouter-Key'], _key);
    });

    test('sends the key over plain HTTP only to this machine', () async {
      for (final host in ['localhost', '127.0.0.1', '[::1]']) {
        final sent = await send('http://$host:8000');
        expect(sent!.headers['X-OpenRouter-Key'], _key, reason: host);
      }
    });

    test('refuses to send the key over plain HTTP to another machine',
        () async {
      final records = <DiagnosticRecord>[];
      var requests = 0;
      final client = TurnStreamClient(
        baseUrl: 'http://campaigns.example.test',
        keyStore: await _storedKey(),
        logger: DiagnosticLogger(sink: records.add),
        httpClient: MockClient.streaming((_, __) async {
          requests++;
          return _completeTurn();
        }),
      );

      await expectLater(
        client.streamTurn(campaignId: 'c', playerInput: 'look').drain<void>(),
        throwsA(isA<TurnStreamException>()
            .having((e) => e.code, 'code', 'insecure_transport')
            .having((e) => e.message, 'message', isNot(contains(_key)))),
      );
      expect(requests, 0);
      expect(records.map((r) => r.toJson()).join(), isNot(contains(_key)));
    });

    test('without a stored key, sends no key header at all', () async {
      final sent = await send('http://campaigns.example.test',
          keyStore: InMemorySecureKeyStore());
      expect(sent!.headers.keys.map((k) => k.toLowerCase()),
          isNot(contains('x-openrouter-key')));
    });

    test('a server that needs a key tells the player where to add it',
        () async {
      final client = TurnStreamClient(
        baseUrl: 'https://campaigns.example.test',
        keyStore: InMemorySecureKeyStore(),
        httpClient: MockClient.streaming(
            (_, __) async => http.StreamedResponse(const Stream.empty(), 401)),
      );

      await expectLater(
        client.streamTurn(campaignId: 'c', playerInput: 'look').drain<void>(),
        throwsA(isA<TurnStreamException>()
            .having(
                (e) => e.message, 'message', contains('OpenRouter settings'))
            .having((e) => e.code, 'code', 'server_key_required')),
      );
    });
  });

  group('offline mode', () {
    test('plays a turn without reading the key or using the network', () async {
      final database = await LocalDatabase.open();
      addTearDown(database.close);
      final client = TurnStreamClient(
        baseUrl: 'https://campaigns.example.test',
        providerMode: 'offline',
        localDatabase: database,
        offlineSeed: 7,
        keyStore: _ThrowingKeyStore(),
        httpClient: MockClient((_) => throw StateError('no network offline')),
      );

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

    Future<String> campaign() async {
      final api = CampaignApiClient(baseUrl: '', localDatabase: database);
      final stamp = DateTime.now().microsecondsSinceEpoch;
      final user = await api.saveCharacter(
          character: {'id': 'u91-$stamp', 'name': 'Ari', 'role': 'user'},
          expectedRole: 'user');
      final npc = await api.saveCharacter(
          character: {'id': 'n91-$stamp', 'name': 'Mara', 'role': 'npc'},
          expectedRole: 'npc');
      return (await api.createCampaign(
        title: 'Key boundary',
        premise: 'A storm.',
        userCharacterId: user['id'] as String,
        primaryNpcId: npc['id'] as String,
      ))
          .id;
    }

    /// Every byte the local database has on disk: the file and its side
    /// files, including freed pages.
    Future<String> everythingStored() async {
      final base = '${_storage.path}${Platform.pathSeparator}azerpg.sqlite3';
      final bytes = <int>[];
      for (final suffix in ['', '-wal', '-journal', '-shm']) {
        final file = File('$base$suffix');
        if (file.existsSync()) bytes.addAll(await file.readAsBytes());
      }
      expect(bytes, isNotEmpty);
      return latin1.decode(bytes);
    }

    test('sends the key only as the Authorization header and stores it nowhere',
        () async {
      final id = await campaign();
      final requests = <http.BaseRequest>[];
      final bodies = <String>[];
      final records = <DiagnosticRecord>[];
      final client = TurnStreamClient(
        baseUrl: '',
        providerMode: 'direct',
        localDatabase: database,
        logger: DiagnosticLogger(sink: records.add),
        openRouterClient: OpenRouterClient(
          keyStore: await _storedKey(),
          httpClient: MockClient.streaming((request, body) async {
            requests.add(request);
            bodies.add(await utf8.decoder.bind(body).join());
            return http.StreamedResponse(
                Stream.value(utf8.encode(
                    'data: {"choices":[{"delta":{"content":"Calm."}}]}\n\n'
                    'data: [DONE]\n\n')),
                200);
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
    });

    test('a failure that quotes the key shows and logs a safe message',
        () async {
      final id = await campaign();
      final records = <DiagnosticRecord>[];
      final client = TurnStreamClient(
        baseUrl: '',
        providerMode: 'direct',
        localDatabase: database,
        logger: DiagnosticLogger(sink: records.add),
        openRouterClient: OpenRouterClient(
          keyStore: await _storedKey(),
          httpClient: MockClient.streaming((_, __) async =>
              http.StreamedResponse(
                  Stream.value(utf8.encode('{"error": "bad key $_key"}')),
                  401)),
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
    });

    test('a transport error that quotes the key shows a safe message',
        () async {
      final client = OpenRouterClient(
        keyStore: await _storedKey(),
        httpClient: MockClient.streaming(
            (_, __) async => throw http.ClientException('refused for $_key')),
      );

      final error = await client
          .streamGenerate(systemPrompt: 's', userMessage: 'u')
          .drain<void>()
          .then<Object?>((_) => null, onError: (Object e) => e);

      expect(error, isA<OpenRouterException>());
      expect(error.toString(), isNot(contains(_key)));
      expect((error! as OpenRouterException).code, 'provider_network');
    });

    test('with no stored key the turn fails before any request', () async {
      final id = await campaign();
      var requests = 0;
      final client = TurnStreamClient(
        baseUrl: '',
        providerMode: 'direct',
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
        throwsA(isA<TurnStreamException>()
            .having((e) => e.code, 'code', 'provider_key_missing')
            .having((e) => e.message, 'message', contains('not configured'))),
      );
      expect(requests, 0);
    });
  });
}
