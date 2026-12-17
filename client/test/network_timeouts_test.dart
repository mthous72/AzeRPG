// The client's network timeouts come from one NetworkTimeouts value (#204).
import 'package:azerpg_client/services/app_services.dart';
import 'package:azerpg_client/services/conversation/conversation_cache.dart';
import 'package:azerpg_client/services/conversation/conversation_controller.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'support/fakes.dart';
import 'support/memory_database.dart';

void main() {
  test('the conversation waits longer than an OpenRouter reply', () {
    const timeouts = NetworkTimeouts.standard;
    expect(timeouts.turnSilence, greaterThan(timeouts.openRouter));
  });

  test('clients default to the standard timeouts', () {
    final httpClient = http.Client();
    addTearDown(httpClient.close);
    expect(
      OpenRouterClient(
        keyStore: InMemorySecureKeyStore(),
        httpClient: httpClient,
      ).timeout,
      NetworkTimeouts.standard.openRouter,
    );
    expect(
      TurnStreamClient(
        mode: ProviderMode.offline,
        httpClient: httpClient,
      ).timeouts,
      same(NetworkTimeouts.standard),
    );
  });

  test('AppServices passes its timeouts to every client', () {
    const timeouts = NetworkTimeouts(
      openRouter: Duration(seconds: 2),
      turnSilence: Duration(seconds: 3),
    );
    final services = AppServices(
      mode: ProviderMode.direct,
      database: MemoryDatabase(),
      keyStore: InMemorySecureKeyStore(),
      timeouts: timeouts,
    );
    addTearDown(services.close);

    expect(services.openRouterClient.timeout, timeouts.openRouter);
    expect(services.turnStream.timeouts, same(timeouts));

    final conversation = ConversationController(
      campaignId: 'c',
      streamClient: services.turnStream,
      cache: ConversationCache(SecureStorageCacheStore(MemoryStorage()), 'c'),
    );
    addTearDown(conversation.dispose);
    expect(conversation.silenceTimeout, timeouts.turnSilence);
  });
}
