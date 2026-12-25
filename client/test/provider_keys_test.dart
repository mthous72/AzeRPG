// A saved key for each provider (#444, ADR-014): keys side by side, the
// OpenRouter key kept from older versions, and each client reading only its
// own provider's key. Platform secure storage is never touched: the store
// runs on the plugin's in-memory mock or on a fake.
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/services/app_services.dart';
import 'package:azerpg_client/services/diagnostic_logger.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/provider_catalog.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/secure_key_store.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/app_storage.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/sse.dart';
import 'support/turn_stream.dart';

const _openRouterKey = 'sk-or-v1-providerkeys0123456789abcdef';
const _groqKey = 'gsk_providerkeys0123456789abcdef';

const _groq = InferenceProvider(
  id: 'groq',
  name: 'Groq',
  baseUrl: 'https://api.groq.com/openai/v1',
);

http.Response _chatReply(String content) => http.Response(
  jsonEncode({
    'choices': [
      {
        'message': {'content': content},
      },
    ],
  }),
  200,
  headers: {'content-type': 'application/json'},
);

/// Every byte the local database at [base] has on disk, with its side files.
Future<String> _everythingStored(String base) async {
  final bytes = <int>[];
  for (final suffix in ['', '-wal', '-journal', '-shm']) {
    final file = File('$base$suffix');
    if (file.existsSync()) bytes.addAll(await file.readAsBytes());
  }
  expect(bytes, isNotEmpty);
  return latin1.decode(bytes);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final storage = useIsolatedAppStorage();

  group('FlutterSecureKeyStore', () {
    setUp(() => FlutterSecureStorage.setMockInitialValues({}));

    test('keeps keys for two providers side by side', () async {
      final store = FlutterSecureKeyStore();

      await store.writeOpenRouterKey(_openRouterKey);
      await store.writeProviderKey('groq', '  $_groqKey\n');

      expect(await const FlutterSecureStorage().readAll(), {
        'openrouter_api_key': _openRouterKey,
        'provider_api_key_groq': _groqKey,
      });
      expect(await store.readProviderKey('openrouter'), _openRouterKey);
      expect(await store.readOpenRouterKey(), _openRouterKey);
      expect(await store.readProviderKey('groq'), _groqKey);
      expect(await store.readProviderKey('cerebras'), isNull);
      expect(
        await store.providersWithKeys(['openrouter', 'groq', 'cerebras']),
        {'openrouter', 'groq'},
      );
    });

    test(
      'an upgrade keeps the OpenRouter key saved by an older version',
      () async {
        // What a version before #444 left in secure storage.
        FlutterSecureStorage.setMockInitialValues({
          'openrouter_api_key': _openRouterKey,
        });
        final store = FlutterSecureKeyStore();

        expect(await store.readProviderKey('openrouter'), _openRouterKey);
        expect(await store.hasOpenRouterKey(), isTrue);
        expect(await store.providersWithKeys(['openrouter']), {'openrouter'});

        await store.writeProviderKey('groq', _groqKey);
        await store.deleteProviderKey('groq');

        expect(await const FlutterSecureStorage().readAll(), {
          'openrouter_api_key': _openRouterKey,
        });
      },
    );

    test('replaces a key', () async {
      final store = FlutterSecureKeyStore();
      await store.writeProviderKey('groq', 'gsk_old');

      await store.writeProviderKey('groq', _groqKey);

      expect(await store.readProviderKey('groq'), _groqKey);
    });

    test('deleting one provider\'s key leaves the others alone', () async {
      final store = FlutterSecureKeyStore();
      await store.writeOpenRouterKey(_openRouterKey);
      await store.writeProviderKey('groq', _groqKey);
      await store.writeProviderKey('cloudflare-workers-ai', 'cf-key');
      await store.writeProviderSetup('cloudflare-workers-ai', {
        'account_id': '0123abcd',
      });

      await store.deleteProviderKey('cloudflare-workers-ai');

      expect(await store.readProviderKey('cloudflare-workers-ai'), isNull);
      expect(await store.readProviderSetup('cloudflare-workers-ai'), isEmpty);
      expect(await store.readOpenRouterKey(), _openRouterKey);
      expect(await store.readProviderKey('groq'), _groqKey);

      await store.deleteOpenRouterKey();

      expect(await store.readOpenRouterKey(), isNull);
      expect(await store.readProviderKey('groq'), _groqKey);
      expect(await const FlutterSecureStorage().readAll(), {
        'provider_api_key_groq': _groqKey,
      });
    });

    test(
      'keeps setup values next to the key, checked as the catalog does',
      () async {
        final store = FlutterSecureKeyStore();
        const id = 'cloudflare-workers-ai';

        await store.writeProviderSetup(id, {'account_id': ' 0123abcd '});

        expect(await store.readProviderSetup(id), {'account_id': '0123abcd'});
        expect(await store.readProviderSetup('groq'), isEmpty);
        for (final bad in ['evil.example/x', 'a b', '', '../x', 'id?x=1']) {
          expect(
            () => store.writeProviderSetup(id, {'account_id': bad}),
            throwsArgumentError,
            reason: bad,
          );
        }
        expect(
          () => store.writeProviderSetup(id, {'Account ID': 'abc'}),
          throwsArgumentError,
        );
        expect(await store.readProviderSetup(id), {'account_id': '0123abcd'});

        await store.writeProviderSetup(id, {});

        expect(await store.readProviderSetup(id), isEmpty);
      },
    );

    test('drops damaged setup values instead of trusting them', () async {
      FlutterSecureStorage.setMockInitialValues({
        'provider_setup_a': 'not json',
        'provider_setup_b': '{"account_id": "evil.example/x"}',
        'provider_setup_c': '[1]',
      });
      final store = FlutterSecureKeyStore();

      for (final id in ['a', 'b', 'c']) {
        expect(await store.readProviderSetup(id), isEmpty, reason: id);
      }
    });

    test('refuses a blank key', () async {
      final store = FlutterSecureKeyStore();

      for (final blank in ['', '   ']) {
        await expectLater(
          store.writeProviderKey('groq', blank),
          throwsA(isA<ArgumentError>()),
        );
      }
      expect(await store.readProviderKey('groq'), isNull);
    });

    test('refuses an ID that is not a provider ID', () async {
      final store = FlutterSecureKeyStore();

      for (final bad in ['', 'Groq', '../groq', 'groq key', 'a/b']) {
        expect(
          () => store.writeProviderKey(bad, _groqKey),
          throwsArgumentError,
          reason: bad,
        );
        expect(
          () => store.readProviderKey(bad),
          throwsArgumentError,
          reason: bad,
        );
        expect(() => store.keyReaderFor(bad), throwsArgumentError, reason: bad);
      }
      expect(await const FlutterSecureStorage().readAll(), isEmpty);
    });
  });

  group('a client for one provider', () {
    late InMemorySecureKeyStore store;
    late AppServices services;

    setUp(() async {
      store = InMemorySecureKeyStore();
      await store.writeOpenRouterKey(_openRouterKey);
      await store.writeProviderKey('groq', _groqKey);
    });

    AppServices servicesWith(http.Client httpClient) => services = AppServices(
      mode: ProviderMode.direct,
      database: MemoryDatabase(),
      keyStore: store,
      httpClient: httpClient,
    );

    tearDown(() => services.close());

    test('reads only its own key and sends it only to its base URL', () async {
      final requests = <http.Request>[];
      final client = servicesWith(
        MockClient((request) async {
          requests.add(request);
          return _chatReply('Hello.');
        }),
      ).clientFor(_groq);

      expect(store.readIds, isEmpty, reason: 'read only at request time');
      expect(
        await client.generate(systemPrompt: 's', userMessage: 'u'),
        'Hello.',
      );

      expect(store.readIds, ['groq']);
      final request = requests.single;
      expect(
        request.url.toString(),
        'https://api.groq.com/openai/v1/chat/completions',
      );
      expect(request.headers['Authorization'], 'Bearer $_groqKey');
      expect(request.body, isNot(contains(_groqKey)));
      expect(
        '${request.headers}${request.body}',
        isNot(contains(_openRouterKey)),
      );
    });

    test('OpenRouter keeps its own client and key', () async {
      final requests = <http.Request>[];
      final services = servicesWith(
        MockClient((request) async {
          requests.add(request);
          return _chatReply('Hi.');
        }),
      );

      final client = services.clientFor(InferenceProvider.openRouter);
      expect(client, same(services.openRouterClient));
      await client.generate(
        systemPrompt: 's',
        userMessage: 'u',
        model: 'openai/gpt-4o-mini',
      );

      expect(store.readIds, ['openrouter']);
      expect(requests.single.url.host, 'openrouter.ai');
      expect(
        requests.single.headers['Authorization'],
        'Bearer $_openRouterKey',
      );
    });

    test('a provider with no saved key sends nothing', () async {
      var sent = 0;
      final client =
          servicesWith(
            MockClient((_) async {
              sent++;
              return _chatReply('no');
            }),
          ).clientFor(
            const InferenceProvider(
              id: 'cerebras',
              name: 'Cerebras',
              baseUrl: 'https://api.cerebras.ai/v1',
            ),
          );

      await expectLater(
        client.generate(systemPrompt: 's', userMessage: 'u'),
        throwsA(
          isA<InferenceException>().having(
            (e) => e.code,
            'code',
            InferenceException.keyMissing,
          ),
        ),
      );
      expect(sent, 0);
      expect(store.readIds, ['cerebras']);
    });

    test(
      'a catalog provider uses the setup values saved next to its key',
      () async {
        final catalog = await ProviderCatalogLoader().load();
        final cloudflare = catalog.provider('cloudflare-workers-ai')!;
        final requests = <http.Request>[];
        final services = servicesWith(
          MockClient((request) async {
            requests.add(request);
            return _chatReply('Hi.');
          }),
        );
        await store.writeProviderKey(cloudflare.id, 'cf-key');

        await expectLater(
          services.clientForCatalog(cloudflare),
          throwsArgumentError,
        );

        await store.writeProviderSetup(cloudflare.id, {
          'account_id': '0123abcd',
        });
        final client = await services.clientForCatalog(cloudflare);
        await client.generate(systemPrompt: 's', userMessage: 'u');

        expect(
          requests.single.url.toString(),
          'https://api.cloudflare.com/client/v4/accounts/0123abcd/ai/v1/chat/completions',
        );
        expect(requests.single.headers['Authorization'], 'Bearer cf-key');
        expect(store.readIds, [cloudflare.id]);
      },
    );
  });

  group('logs', () {
    late LocalDatabase database;

    setUp(() async => database = await LocalDatabase.open());
    tearDown(() => database.close());

    test('never hold any provider\'s key', () async {
      final store = InMemorySecureKeyStore();
      await store.writeOpenRouterKey(_openRouterKey);
      await store.writeProviderKey('groq', _groqKey);
      final id = await seedLocalCampaign(database);
      final records = <DiagnosticRecord>[];
      var calls = 0;
      final client = TurnStreamClient(
        mode: ProviderMode.direct,
        localDatabase: database,
        logger: DiagnosticLogger(sink: records.add),
        openRouterClient: InferenceClient(
          provider: _groq,
          readKey: store.keyReaderFor('groq'),
          httpClient: MockClient.streaming((request, _) async {
            calls++;
            // First a rejection that quotes both keys, then a reply.
            return calls == 1
                ? http.StreamedResponse(
                    Stream.value(
                      utf8.encode(
                        '{"error": "bad key $_groqKey or $_openRouterKey"}',
                      ),
                    ),
                    401,
                  )
                : sseResponse([openRouterDelta('Calm.'), openRouterDone]);
          }),
        ),
      );

      final error = await client
          .streamTurn(campaignId: id, playerInput: 'look', turnId: 'k1-$id')
          .drain<void>()
          .then<Object?>((_) => null, onError: (Object e) => e);
      final narration = await client
          .streamTurn(campaignId: id, playerInput: 'look', turnId: 'k2-$id')
          .join();

      expect(error, isA<TurnStreamException>());
      expect(narration, 'Calm.');
      expect(records, isNotEmpty);
      final everything = [
        error.toString(),
        ...records.map((r) => jsonEncode(r.toJson())),
        await _everythingStored(storage.databasePath),
      ].join('\n');
      for (final key in [_groqKey, _openRouterKey]) {
        expect(everything, isNot(contains(key)));
      }
    });
  });
}
