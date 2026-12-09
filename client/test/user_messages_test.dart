// Errors are worded the same way on every screen, and match the mode
// (#203).
import 'package:azerpg_client/services/campaigns/campaign_store.dart';
import 'package:azerpg_client/services/conversation/conversation_cache.dart';
import 'package:azerpg_client/services/conversation/conversation_controller.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:azerpg_client/services/user_messages.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';

/// A client whose history always fails with [error].
class _FailingClient extends TurnStreamClient {
  _FailingClient(this.error, {super.mode}) : super(baseUrl: 'http://test');

  final Object error;

  @override
  Future<List<Map<String, dynamic>>> loadTurns(String campaignId) async =>
      throw error;

  @override
  Future<String> loadRecap(String campaignId) async => '';
}

void main() {
  group('describeFailure', () {
    test('passes through messages written for the player', () {
      for (final error in <Object>[
        const CampaignApiException('Unable to reach the campaign server'),
        const TurnStreamException('Unable to reach the campaign server'),
        const OpenRouterException('Unable to reach the campaign server'),
      ]) {
        expect(describeFailure('Could not save', error),
            'Could not save: Unable to reach the campaign server');
      }
    });

    test('hides other errors behind the hint', () {
      final error = StateError('database is locked');
      expect(playerMessage(error), isNull);
      expect(describeFailure('Could not save', error),
          'Could not save. Try again.');
      expect(describeFailure('Could not import', error, hint: 'Check it.'),
          'Could not import. Check it.');
    });
  });

  group('a conversation that cannot load its history', () {
    Future<String?> errorFor(Object error, ProviderMode mode) async {
      final conversation = ConversationController(
        campaignId: 'c',
        streamClient: _FailingClient(error, mode: mode),
        cache: ConversationCache(
            LocalCacheStore.forDevice(storage: MemoryStorage()), 'c'),
      );
      addTearDown(conversation.dispose);
      await conversation.reload();
      return conversation.errorMessage;
    }

    test('names the server in backend mode', () async {
      expect(await errorFor(StateError('socket'), ProviderMode.backend),
          'Unable to reach the campaign server. Showing saved history.');
    });

    for (final mode in [ProviderMode.offline, ProviderMode.direct]) {
      test('names the device in ${mode.name} mode', () async {
        expect(
            await errorFor(StateError('locked'), mode),
            'Unable to load this campaign from the device. '
            'Showing saved history.');
      });
    }

    test("keeps the provider's own message", () async {
      expect(
          await errorFor(
              const TurnStreamException('Offline storage is not available'),
              ProviderMode.offline),
          'Offline storage is not available. Showing saved history.');
    });
  });
}
