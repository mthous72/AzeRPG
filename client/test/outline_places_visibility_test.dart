// An outline's new places stay off the player's map until play gets there
// (#352): generating an outline adds hidden places, director mode shows
// them, and a turn that moves to one reveals that one only.
import 'dart:convert';

import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/outlines/outline_service.dart';
import 'package:azerpg_client/services/places/places_service.dart';
import 'package:azerpg_client/services/provider_mode.dart';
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

void main() {
  late MemoryDatabase database;
  late PlacesService places;

  setUp(() async {
    database = MemoryDatabase();
    places = PlacesService(database);
    await saveCampaignRows(database, campaignId);
  });

  DirectTurnProvider direct(String reply) => DirectTurnProvider(
    store: LocalTurnStore(database, recapLabel: 'Recap'),
    sx5: Sx5Loader(sourceUrl: ''),
    openRouter: OpenRouterClient(
      keyStore: FakeKeyStore(key: 'sk-test'),
      httpClient: MockClient.streaming((request, body) async {
        await utf8.decoder.bind(body).join();
        return sseResponse([openRouterDelta(reply), openRouterDone]);
      }),
    ),
  );

  Future<List<String>> shown({bool director = false}) async => [
    for (final item in (await places.map(
      campaignId,
      director: director,
    )).places)
      item.place.name,
  ];

  test('outline places are hidden until a turn moves to one', () async {
    final draft =
        await OutlineService(
          database: database,
          mode: ProviderMode.offline,
        ).generate(campaignId, {
          'mode': 'guided',
          'brief': 'Reach the harbour.',
          'act_count': 1,
          'scenes_per_act': 3,
        });
    final stored = {
      for (final place in await EngineStateStore(
        database,
      ).locations(campaignId))
        place.id: place.name,
    };
    expect(stored, hasLength(3));
    expect(
      stored.keys,
      containsAll([for (final scene in draft.scenes) scene.locationId]),
    );

    expect(await shown(), isEmpty);
    expect((await places.load(campaignId)).places, isEmpty);
    expect(await shown(director: true), unorderedEquals(stored.values));

    final target = stored[draft.scenes.first.locationId]!;
    await for (final _ in direct(
      jsonEncode({
        'narration': 'Ari reaches the crossroads.',
        'proposals': [
          {
            'type': 'move',
            'updates': {'name': target},
            'reason': 'Ari goes there.',
          },
        ],
      }),
    ).stream(TurnTrace('r'), campaignId: campaignId, playerInput: 'walk')) {}

    expect(await shown(), [target]);
    expect(await shown(director: true), unorderedEquals(stored.values));
  });
}
