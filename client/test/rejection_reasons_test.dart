// The reasons a turn's proposals were refused, on its trace (#916): fixed
// words and the change type only, never the model's text, a name, an item or
// a number.
import 'dart:convert';

import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/sse.dart';

const campaignId = 'c';

Map<String, dynamic> mechanical(Map<String, dynamic> updates) => {
  'type': 'mechanical_change',
  'updates': {'character': 'player', ...updates},
  'reason': 'The story says so.',
};

void main() {
  late MemoryDatabase database;

  setUp(() async {
    database = MemoryDatabase();
    await saveCampaignRows(database, campaignId);
  });

  Future<TurnTrace> play(List<Object?> proposals) async {
    final provider = DirectTurnProvider(
      store: LocalTurnStore(database, recapLabel: 'Recap'),
      sx5: Sx5Loader(sourceUrl: ''),
      openRouter: OpenRouterClient(
        keyStore: FakeKeyStore(key: 'sk-test'),
        httpClient: MockClient.streaming(
          (request, body) async => sseResponse([
            openRouterDelta(
              jsonEncode({
                'narration': 'Edrin glares.',
                'proposals': proposals,
              }),
            ),
            openRouterDone,
          ]),
        ),
      ),
    );
    final trace = TurnTrace('r');
    await for (final _ in provider.stream(
      trace,
      campaignId: campaignId,
      playerInput: 'Ari pushes past him.',
      turnId: 't1',
    )) {}
    return trace;
  }

  test('a refused item loss and spend give their change type and reason, '
      'and none of the story', () async {
    final trace = await play([
      mechanical({'change': 'item_lost', 'item': 'Moonlit Rope of Secrets'}),
      mechanical({'change': 'resource_spent', 'resource': 'Dragon Breath'}),
      mechanical({'change': 'gold_changed', 'amount': -987}),
      mechanical({'change': 'summon_dragon', 'amount': 1}),
    ]);

    expect(trace.mechanicalRejected, 4);
    final reasons = trace.mechanicalRejectionReasons!;
    expect(reasons, contains('item_lost: the character does not have it'));
    expect(reasons, contains('resource_spent: '));
    // A change type the engine does not know is never repeated.
    expect(reasons, contains('other: '));
    expect(
      reasons,
      contains('gold_changed: the character has too little money'),
    );
    for (final story in [
      'Moonlit',
      'Rope',
      'Dragon',
      'Breath',
      '987',
      'summon',
    ]) {
      expect(reasons, isNot(contains(story)));
    }
  });

  test('an NPC score out of range gives its reason, no number', () async {
    final trace = await play([
      {
        'type': 'npc_state',
        'updates': {'trust_delta': 7.5},
        'reason': 'He is moved.',
      },
    ]);

    expect(trace.npcProposalsRejected, 1);
    expect(trace.npcRejectionReasons, 'not a valid change');
  });

  test('a fact about a stranger gives its reason, no name', () async {
    final trace = await play([
      {
        'type': 'memory',
        'updates': {
          'character': 'Zorblax the Unseen',
          'content': 'Ari owes him a secret.',
          'visibility': 'player',
        },
        'reason': 'It happened.',
      },
    ]);

    expect(trace.factProposalsRejected, 1);
    expect(
      trace.factRejectionReasons,
      'its "character" is not a character of the campaign',
    );
    expect(trace.factRejectionReasons, isNot(contains('Zorblax')));
  });

  test('a turn with nothing refused has no reasons', () async {
    final trace = await play(const []);
    expect(trace.mechanicalRejectionReasons, isNull);
    expect(trace.npcRejectionReasons, isNull);
    expect(trace.factRejectionReasons, isNull);
  });
}
