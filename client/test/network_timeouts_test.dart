// The client's network timeouts come from one NetworkTimeouts value (#204).
import 'package:azerpg_client/services/app_services.dart';
import 'package:azerpg_client/services/campaigns/http_campaign_store.dart';
import 'package:azerpg_client/services/conversation/conversation_cache.dart';
import 'package:azerpg_client/services/conversation/conversation_controller.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/secure_key_store.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'support/fakes.dart';

void main() {
  test('the conversation waits longer than the backend stream', () {
    const timeouts = NetworkTimeouts.standard;
    expect(timeouts.turnSilence, greaterThan(timeouts.turnIdle));

    const short = NetworkTimeouts(turnIdle: Duration(seconds: 2));
    expect(short.turnSilence,
        const Duration(seconds: 2) + NetworkTimeouts.turnSilenceMargin);
  });

  test('clients default to the standard timeouts', () {
    final httpClient = http.Client();
    addTearDown(httpClient.close);
    expect(
        HttpCampaignStore(baseUrl: 'http://test', httpClient: httpClient)
            .timeout,
        NetworkTimeouts.standard.request);
    expect(
        OpenRouterClient(
                keyStore: InMemorySecureKeyStore(), httpClient: httpClient)
            .timeout,
        NetworkTimeouts.standard.openRouter);
    expect(
        TurnStreamClient(baseUrl: 'http://test', httpClient: httpClient)
            .timeouts,
        same(NetworkTimeouts.standard));
  });

  test('AppServices passes its timeouts to every client', () {
    const timeouts = NetworkTimeouts(
      request: Duration(seconds: 1),
      openRouter: Duration(seconds: 2),
      turnIdle: Duration(seconds: 3),
    );
    final services = AppServices(
        mode: ProviderMode.backend,
        keyStore: InMemorySecureKeyStore(),
        timeouts: timeouts);
    addTearDown(services.close);

    expect(services.openRouterClient.timeout, timeouts.openRouter);
    expect(services.turnStream.timeouts, same(timeouts));

    final conversation = ConversationController(
      campaignId: 'c',
      streamClient: services.turnStream,
      cache: ConversationCache(
          LocalCacheStore.forDevice(storage: MemoryStorage()), 'c'),
    );
    addTearDown(conversation.dispose);
    expect(conversation.silenceTimeout, timeouts.turnSilence);
  });
}
