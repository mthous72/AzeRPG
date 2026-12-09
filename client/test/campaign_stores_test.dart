// Each campaign client uses one store, local or HTTP, for every call (#154).
import 'dart:async';
import 'dart:convert';

import 'package:azerpg_client/services/app_services.dart';
import 'package:azerpg_client/services/json_http.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/campaigns/http_campaign_store.dart';
import 'package:azerpg_client/services/campaigns/campaign_store.dart';

import 'support/app_storage.dart';
import 'support/fakes.dart';

const _card = '{"name": "Mara", "description": "A cartographer.", '
    '"role": "user"}';

/// Fails the test if any request is sent.
final _noRequests =
    MockClient((request) async => fail('unexpected request to ${request.url}'));

void main() {
  useIsolatedAppStorage(perTest: true);

  group('choosing a store', () {
    test('a campaign repository alone keeps every call local', () async {
      final campaigns = MemoryCampaignRepository();
      final client = LocalCampaignStore(
        campaigns: campaigns,
      );

      final card = await client.previewCharacter(
          format: 'json', content: _card, sourceName: 'mara.json');
      await client.createCampaign(
          title: 'Ash Coast',
          premise: '',
          userCharacterId: 'u',
          primaryNpcId: 'n');

      expect(card.name, 'Mara');
      expect(campaigns.saved, hasLength(1));
    });

    test('a local call that needs a repository it was not given fails',
        () async {
      final client = LocalCampaignStore(campaigns: MemoryCampaignRepository());

      await expectLater(
          client
              .saveCharacter(character: {'name': 'Mara'}, expectedRole: 'user'),
          throwsStateError);
    });

    test('without local storage every call goes to the backend', () async {
      final paths = <String>[];
      final client = HttpCampaignStore(
        baseUrl: 'http://test',
        settings: MemorySettingsRepository(),
        httpClient: MockClient((request) async {
          paths.add(request.url.path);
          final saving = request.url.path.endsWith('/characters');
          return saving
              ? http.Response(jsonEncode({'id': 'c1', 'name': 'Mara'}), 201)
              : http.Response(jsonEncode({'character': {}}), 200);
        }),
      );

      await client.previewCharacter(
          format: 'json', content: _card, sourceName: 'mara.json');
      await client.saveCharacter(
          character: {'name': 'Mara', 'role': 'user'}, expectedRole: 'user');

      expect(paths, ['/api/v1/characters/preview', '/api/v1/characters']);
    });

    test('AppServices uses the database in local modes and HTTP in backend',
        () async {
      final database = await LocalDatabase.open();
      final local = AppServices(
        mode: ProviderMode.offline,
        localDatabase: database,
        keyStore: InMemorySecureKeyStore(),
        httpClient: _noRequests,
      );
      await local.campaignStore.createCampaign(
          title: 'Ash Coast',
          premise: '',
          userCharacterId: 'u',
          primaryNpcId: 'n');
      expect(await local.campaignStore.listCampaigns(), hasLength(1));

      var requests = 0;
      final backend = AppServices(
        mode: ProviderMode.backend,
        localDatabase: database,
        keyStore: InMemorySecureKeyStore(),
        httpClient: MockClient((_) async {
          requests++;
          return http.Response('[]', 200);
        }),
      );
      expect(await backend.campaignStore.listCampaigns(), isEmpty);
      expect(requests, 1);
    });
  });

  group('backend error messages', () {
    Future<String> messageFor(String body, int status) async {
      final client = HttpCampaignStore(
          baseUrl: 'http://test',
          httpClient: MockClient((_) async => http.Response(body, status)));
      try {
        await client.listCampaigns();
      } on CampaignApiException catch (error) {
        return error.message;
      }
      fail('expected a CampaignApiException');
    }

    test('show the backend detail', () async {
      expect(await messageFor('{"detail": "Campaign is archived"}', 409),
          'Campaign is archived');
    });

    test('fall back to a generic message', () async {
      expect(await messageFor('', 500), 'Campaign server returned an error');
      expect(await messageFor('{}', 500), 'Campaign server returned an error');
      expect(
          await messageFor('<html>', 502), 'Campaign server returned HTTP 502');
      expect(await messageFor('{"detail": [{"loc": ["body"]}]}', 422),
          'Campaign server returned HTTP 422');
    });
  });

  test('a saved character reply without an ID is unreadable', () async {
    final client = HttpCampaignStore(
        baseUrl: 'http://test',
        httpClient:
            MockClient((_) async => http.Response('{"name": "Mara"}', 201)));
    await expectLater(
        client.saveCharacter(character: {'name': 'Mara'}, expectedRole: 'user'),
        throwsA(isA<CampaignApiException>().having((e) => e.message, 'message',
            'The campaign server sent an unreadable reply')));
  });

  group('json_http', () {
    test('errorDetail reads a string or an object message', () {
      expect(errorDetail('Boom'), 'Boom');
      expect(errorDetail({'detail': 'Bad key'}), 'Bad key');
      expect(errorDetail({'message': 'First', 'detail': 'Second'}), 'First');
      expect(errorDetail({'message': ' '}), isNull);
      expect(errorDetail(42), isNull);
    });

    test('tryDecodeJson returns null for an empty or invalid body', () {
      expect(tryDecodeJson(''), isNull);
      expect(tryDecodeJson('not json'), isNull);
      expect(tryDecodeJson('{"a": 1}'), {'a': 1});
    });

    test('sendWithTimeout maps timeouts and network failures', () async {
      Exception onFailure(HttpFailure failure) =>
          CampaignApiException(failure.name);

      await expectLater(
          sendWithTimeout(() => Completer<int>().future,
              timeout: const Duration(milliseconds: 10), onFailure: onFailure),
          throwsA(isA<CampaignApiException>()
              .having((e) => e.message, 'message', 'timeout')));
      await expectLater(
          sendWithTimeout<int>(() => throw http.ClientException('refused'),
              timeout: const Duration(seconds: 1), onFailure: onFailure),
          throwsA(isA<CampaignApiException>()
              .having((e) => e.message, 'message', 'unreachable')));
    });

    test('sendWithTimeout passes other errors on unless anyError is set',
        () async {
      Exception onFailure(HttpFailure failure) =>
          CampaignApiException(failure.name);

      await expectLater(
          sendWithTimeout<int>(() => throw const FormatException('odd'),
              timeout: const Duration(seconds: 1), onFailure: onFailure),
          throwsFormatException);
      await expectLater(
          sendWithTimeout<int>(() => throw const FormatException('odd'),
              timeout: const Duration(seconds: 1),
              onFailure: onFailure,
              anyError: true),
          throwsA(isA<CampaignApiException>()));
    });
  });
}
