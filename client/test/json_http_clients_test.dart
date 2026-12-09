// Every HTTP client turns each failure into its own exception type (#198).
import 'dart:async';

import 'package:azerpg_client/services/campaigns/campaign_store.dart';
import 'package:azerpg_client/services/campaigns/http_campaign_store.dart';
import 'package:azerpg_client/services/json_http.dart';
import 'package:azerpg_client/services/network_timeouts.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/turns/backend_turn_provider.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/fakes.dart';

MockClient _answer(String body, [int status = 200]) =>
    MockClient((_) async => http.Response(body, status));

final _never = MockClient((_) => Completer<http.Response>().future);

Matcher _failsWith(RequestFailure reason) => throwsA(isA<CampaignApiException>()
    .having((error) => error.message, 'reason', reason.name));

void main() {
  group('requestJson', () {
    Future<Object?> run(http.Client client,
            {Object? Function(Object? json)? read,
            Duration timeout = const Duration(seconds: 1)}) =>
        requestJson(
          () => client.get(Uri.parse('http://test/')),
          timeout: timeout,
          onFailure: (failure) => CampaignApiException(failure.reason.name),
          read: read ?? (json) => json,
        );

    test('reads the decoded body', () async {
      expect(await run(_answer('{"a": [1]}')), {
        'a': [1]
      });
    });

    test('maps every failure through onFailure', () async {
      await expectLater(run(_never, timeout: const Duration(milliseconds: 10)),
          _failsWith(RequestFailure.timeout));
      await expectLater(
          run(MockClient((_) async => throw http.ClientException('refused'))),
          _failsWith(RequestFailure.unreachable));
      await expectLater(
          run(_answer('{}', 500)), _failsWith(RequestFailure.status));
      await expectLater(
          run(_answer('<html>')), _failsWith(RequestFailure.malformed));
      await expectLater(run(_answer('[1]'), read: jsonObject),
          _failsWith(RequestFailure.malformed));
      await expectLater(
          run(_answer('{"n": "x"}'), read: (json) => (json as Map)['n'] as int),
          _failsWith(RequestFailure.malformed));
    });

    test('gives the response with a status failure', () async {
      FailedRequest? seen;
      await expectLater(
        requestJson(
          () => _answer('{"detail": "no"}', 409).get(Uri.parse('http://test/')),
          timeout: const Duration(seconds: 1),
          onFailure: (failure) {
            seen = failure;
            return Exception('failed');
          },
          read: (json) => json,
        ),
        throwsException,
      );
      expect(seen?.statusCode, 409);
    });
  });

  group('HttpCampaignStore', () {
    test('an unreadable body is a CampaignApiException', () async {
      for (final body in ['not json', '{"id": 1}', '[1]', '[{"id": 1}]']) {
        final store = HttpCampaignStore(
            baseUrl: 'http://test', httpClient: _answer(body));
        await expectLater(
          store.listCampaigns(),
          throwsA(isA<CampaignApiException>().having((error) => error.message,
              'message', 'The campaign server sent an unreadable reply')),
          reason: body,
        );
      }
    });

    test('any send error is a CampaignApiException', () async {
      final store = HttpCampaignStore(
        baseUrl: 'http://test',
        httpClient: MockClient((_) async => throw StateError('broken')),
      );
      await expectLater(
          store.listSnapshots('c1'), throwsA(isA<CampaignApiException>()));
    });
  });

  group('BackendTurnProvider loads', () {
    BackendTurnProvider provider(http.Client client) => BackendTurnProvider(
          baseUrl: 'http://test',
          httpClient: client,
          timeouts: const NetworkTimeouts(
            request: Duration(milliseconds: 10),
            recap: Duration(milliseconds: 10),
          ),
        );

    Matcher failsWith(String code, String message) =>
        throwsA(isA<TurnStreamException>()
            .having((error) => error.code, 'code', code)
            .having((error) => error.message, 'message', message));

    test('turns and the recap read the body', () async {
      final turns = await provider(_answer('[{"id": "t1"}]')).loadTurns('c1');
      expect(turns.map((turn) => turn.id), ['t1']);
      expect(await provider(_answer('{"summary": "So far."}')).loadRecap('c1'),
          'So far.');
    });

    test('a timeout or a dropped connection is a TurnStreamException',
        () async {
      await expectLater(
          provider(_never).loadTurns('c1'),
          failsWith(
              'server_timeout', 'The campaign server did not respond in time'));
      await expectLater(
          provider(MockClient((_) async => throw http.ClientException('x')))
              .loadRecap('c1'),
          failsWith(
              'server_unreachable', 'Unable to reach the campaign server'));
    });

    test('an error status or unreadable body keeps the load message', () async {
      await expectLater(provider(_answer('{}', 500)).loadTurns('c1'),
          failsWith('server_error', 'Unable to reload the campaign'));
      await expectLater(provider(_answer('{"turns": []}')).loadTurns('c1'),
          failsWith('response_malformed', 'Unable to reload the campaign'));
      await expectLater(provider(_answer('{"summary": 3}')).loadRecap('c1'),
          failsWith('response_malformed', 'Unable to load the recap'));
    });
  });

  group('OpenRouterClient', () {
    OpenRouterClient client(http.Client httpClient) => OpenRouterClient(
        keyStore: FakeKeyStore(key: 'sk-or-v1-test'), httpClient: httpClient);

    Future<String> generate(http.Client httpClient) =>
        client(httpClient).generate(systemPrompt: 's', userMessage: 'u');

    test('generate reports each error status with statusError', () async {
      for (final status in [402, 429, 503]) {
        final expected = OpenRouterClient.statusError(status);
        await expectLater(
          generate(_answer('{"error": "upstream detail"}', status)),
          throwsA(isA<OpenRouterException>()
              .having((error) => error.code, 'code', expected.code)
              .having((error) => error.message, 'message', expected.message)
              .having((error) => error.httpStatus, 'httpStatus', status)),
        );
      }
    });

    test('generate turns an unreadable body into an OpenRouterException',
        () async {
      await expectLater(
          generate(_answer('<html>')),
          throwsA(isA<OpenRouterException>().having(
              (error) => error.code, 'code', 'provider_malformed_response')));
      await expectLater(
          generate(_answer('{"choices": "none"}')),
          throwsA(isA<OpenRouterException>().having((error) => error.message,
              'message', 'OpenRouter returned no generated content')));
    });

    test('testConnection reports an outage with statusError', () async {
      await expectLater(
          client(_answer('{}', 503)).testConnection(),
          throwsA(isA<OpenRouterException>()
              .having((error) => error.code, 'code', 'provider_unavailable')));
    });
  });
}
