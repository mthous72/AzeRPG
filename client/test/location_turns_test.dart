// Direct turns propose new and updated places (#346): kept in the turn's
// own transaction, told to the player when the player may know them,
// listed in later prompts and put back by a restore. A hidden place never
// reaches what the player reads.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_database.dart';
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
import 'support/message_text.dart';

const campaignId = 'c';

const anchorPlace = {
  'type': 'location',
  'updates': {
    'name': 'The Rusty Anchor',
    'kind': 'building',
    'building_type': 'tavern',
    'description': 'A smoky tavern.',
    'visibility': 'player',
    'discovery': 'visited',
  },
  'reason': 'Ari walked in.',
};

const vaultPlace = {
  'type': 'location',
  'updates': {
    'name': 'Vault of Ashes',
    'description': 'Sealed beneath the chapel.',
    'links': [
      {'to': 'The Rusty Anchor', 'direction': 'south', 'distance': 'near'},
    ],
  },
  'reason': 'The innkeeper keeps it secret.',
};

const dusk = {
  'type': 'world_fact',
  'updates': {
    'statement': 'The harbour closes at dusk.',
    'status': 'known',
    'visibility': 'player',
  },
  'reason': 'Edrin said so.',
};

Map<String, dynamic> locate(Map<String, dynamic> updates) => {
  'type': 'location',
  'updates': updates,
  'reason': 'It is there.',
};

String reply(String narration, [List<Object?> proposals = const []]) =>
    jsonEncode({'narration': narration, 'proposals': proposals});

class Played {
  final outcomes = <String>[];
  final trace = TurnTrace('r');
}

void main() {
  late MemoryDatabase database;
  late LocalTurnStore store;
  late EngineStateStore state;
  late List<Map<String, dynamic>> requests;

  setUp(() async {
    database = MemoryDatabase();
    store = LocalTurnStore(database, recapLabel: 'Recap');
    state = EngineStateStore(database);
    requests = [];
    await saveCampaignRows(database, campaignId);
  });

  /// A direct provider whose model sends each of [replies] in turn.
  DirectTurnProvider direct(List<String> replies) {
    var next = 0;
    return DirectTurnProvider(
      store: store,
      sx5: Sx5Loader(sourceUrl: ''),
      openRouter: OpenRouterClient(
        keyStore: FakeKeyStore(key: 'sk-test'),
        httpClient: MockClient.streaming((request, body) async {
          requests.add(
            jsonDecode(await utf8.decoder.bind(body).join())
                as Map<String, dynamic>,
          );
          return sseResponse([
            openRouterDelta(replies[next++]),
            openRouterDone,
          ]);
        }),
      ),
    );
  }

  Future<Played> play(TurnProvider provider, String input) async {
    final played = Played();
    await for (final event in provider.stream(
      played.trace,
      campaignId: campaignId,
      playerInput: input,
    )) {
      if (event case TurnStateOutcome(:final summary)) {
        played.outcomes.add(summary);
      }
    }
    return played;
  }

  Map<String, dynamic> savedTurn(int index) =>
      (database.tables['turns'] ?? const {}).values.toList()[index];

  List<String> messages() => [
    for (final item in requests.last['messages'] as List) messageText(item),
  ];

  Future<Map<String, Location>> places() async => {
    for (final place in await state.locations(campaignId)) place.name: place,
  };

  group('a turn that proposes places', () {
    test(
      'saves them with the turn and tells the player of the known one',
      () async {
        final played = await play(
          direct([
            reply('Ari steps into the tavern.', [anchorPlace, vaultPlace]),
          ]),
          'go inside',
        );

        expect(played.outcomes, ['New place: The Rusty Anchor']);
        expect(played.trace.placesCreated, 2);
        expect(played.trace.placesUpdated, 0);
        expect(played.trace.locationProposalsRejected, 0);
        final turn = savedTurn(0);
        final saved = await places();
        expect(
          saved.keys,
          unorderedEquals(['The Rusty Anchor', 'Vault of Ashes']),
        );
        for (final place in saved.values) {
          expect(place.source, LocationSource.play);
          expect(place.sourceTurnId, turn['id']);
          expect(place.position, isNotNull);
        }
        expect(saved['Vault of Ashes']!.playerVisible, isFalse);
        expect(turn['applied_update_ids'], [
          for (final proposal in turn['proposed_updates'] as List)
            (proposal as Map)['id'],
        ]);
        // The snapshot taken with the turn keeps them.
        final snapshot = (await database.listCampaignItems(
          'snapshots',
          campaignId,
        )).single;
        expect(SnapshotState.of(snapshot).locations, hasLength(2));
      },
    );

    test('changes nothing when the turn cannot be saved', () async {
      database.failNextChanges = true;

      await expectLater(
        play(
          direct([
            reply('Ari steps into the tavern.', [anchorPlace]),
          ]),
          'go inside',
        ),
        throwsA(anything),
      );

      expect(database.tables['turns'] ?? const {}, isEmpty);
      expect(await places(), isEmpty);
    });
  });

  group('a location proposal the engine refuses', () {
    test('is left out, or loses its bad part, and the turn is saved', () async {
      await state.saveLocation(
        campaignId,
        Location.validate({
          'name': 'The Rusty Anchor',
          'aliases': ['the tavern'],
          'source': LocationSource.card,
          'visibility': 'player',
        }),
      );

      final played = await play(
        direct([
          reply('Ari looks around the harbour.', [
            locate({
              'name': 'The Gull',
              'aliases': ['the tavern', 'the inn'],
              'visibility': 'player',
            }),
            locate({'name': 'The Mill'}),
            locate({'name': 'The Chapel'}),
            locate({'name': 'The Gate'}),
          ]),
        ]),
        'look around',
      );

      expect(played.trace.placesCreated, 3);
      expect(played.trace.locationPartsDropped, 1);
      expect(played.trace.locationProposalsRejected, 1);
      expect(played.outcomes, ['New place: The Gull']);
      final saved = await places();
      expect(saved['The Gull']!.aliases, ['the inn']);
      expect(saved.containsKey('The Gate'), isFalse);
      expect(saved['The Rusty Anchor']!.aliases, ['the tavern']);
      final turn = savedTurn(0);
      expect(turn['narration'], 'Ari looks around the harbour.');
      expect(turn['applied_update_ids'], hasLength(3));
    });
  });

  group('a link that contradicts the map', () {
    Future<void> seed({required bool millVisible}) async {
      final mill = Location.validate({
        'name': 'The Mill',
        'source': LocationSource.card,
        'visibility': millVisible ? 'player' : 'director',
        'position': {'x': 0.0, 'y': -4.0},
      });
      await state.saveLocation(campaignId, mill);
      await state.saveLocation(
        campaignId,
        Location.validate({
          'name': 'Saltmarsh',
          'source': LocationSource.card,
          'visibility': 'player',
          'position': {'x': 0.0, 'y': 0.0},
          'links': [
            {'to': mill.id, 'direction': 'north'},
          ],
        }),
      );
    }

    final southward = locate({
      'name': 'Saltmarsh',
      'links': [
        {'to': 'The Mill', 'direction': 'south'},
      ],
    });

    test('is saved as a warning when the player knows both places', () async {
      await seed(millVisible: true);
      final provider = direct([
        reply('The mill lies south.', [southward]),
      ]);

      final played = await play(provider, 'walk');

      expect(played.trace.locationContradictions, 1);
      expect(played.trace.continuityWarnings, 1);
      final outcome = (savedTurn(0)['outcomes'] as List).single as Map;
      expect(outcome['kind'], continuityOutcomeKind);
      final turns = await provider.loadTurns(campaignId);
      expect(turns.single.warnings, [
        'The story put The Mill south of Saltmarsh, but the map has it '
            'north; the map was kept.',
      ]);
      // The map was kept.
      final saltmarsh = (await places())['Saltmarsh']!;
      expect(saltmarsh.links.single.direction, CompassDirection.north);
    });

    test('gives no warning when a place is hidden', () async {
      await seed(millVisible: false);

      final played = await play(
        direct([
          reply('The road runs on.', [southward]),
        ]),
        'walk',
      );

      expect(played.trace.locationContradictions, 1);
      expect(played.trace.continuityWarnings, 0);
      expect(savedTurn(0)['outcomes'], isNull);
      expect(played.outcomes, isEmpty);
    });
  });

  group('the prompt', () {
    test(
      'lists known places in the scene and hidden ones only as the engine\'s',
      () async {
        final provider = direct([
          reply('Ari steps into the tavern.', [anchorPlace, vaultPlace, dusk]),
          reply('Ari orders a drink.'),
        ]);
        await play(provider, 'go inside');
        expect(messages()[0], contains(locationContract));

        await play(provider, 'order a drink');

        final all = messages();
        expect(all[0], contains(locationContract));
        expect(
          all[0],
          contains(
            '$hiddenPlacesHeading\n'
            '- Vault of Ashes (other; The Rusty Anchor to the south, near): '
            'Sealed beneath the chapel.',
          ),
        );
        expect(
          all[1],
          contains(
            'Known world facts:\n'
            '- The harbour closes at dusk.\n'
            'Known places:\n'
            '- The Rusty Anchor (building, tavern): A smoky tavern.',
          ),
        );
        for (final message in all.skip(1)) {
          expect(message, isNot(contains('Vault')));
          expect(message, isNot(contains('Sealed')));
        }
      },
    );

    test(
      'names the active scene\'s planned place only as the engine\'s (#352)',
      () async {
        final vault = Location.validate({
          'name': 'Vault of Ashes',
          'source': LocationSource.play,
          'visibility': 'director',
        });
        await state.saveLocation(campaignId, vault);
        final planned = const DeterministicOutlineProvider().build(
          OutlineRequest.validate({
            'mode': 'guided',
            'brief': 'Reach the harbour.',
            'campaign_id': campaignId,
            'act_count': 1,
          }),
        );
        final placed = OutlineDraft.validate({
          ...planned.json,
          'scenes': [
            for (final scene in planned.json['scenes'] as List)
              {...scene as Map, 'location_id': vault.id},
          ],
        });
        await state.saveOutline(
          startOutline(
            placed,
            source: 'review',
            reason: 'Good.',
          ).copyWith({'review_status': OutlineReviewStatus.accepted}),
        );

        await play(direct([reply('Ari waits.')]), 'wait');

        final all = messages();
        expect(
          all[0],
          contains('The outline plans this scene at Vault of Ashes.'),
        );
        for (final message in all.skip(1)) {
          expect(message, isNot(contains('Vault')));
        }
      },
    );

    test('lists a place once a later turn reveals it', () async {
      final provider = direct([
        reply('Ari steps into the tavern.', [anchorPlace, vaultPlace]),
        reply('The innkeeper shows Ari a trapdoor.', [
          locate({'name': 'vault of ashes', 'visibility': 'player'}),
        ]),
        reply('Ari climbs down.'),
      ]);
      await play(provider, 'go inside');

      final revealed = await play(provider, 'ask about the cellar');
      expect(revealed.outcomes, ['Place revealed: Vault of Ashes']);
      expect(revealed.trace.placesUpdated, 1);

      await play(provider, 'climb down');
      expect(
        messages()[1],
        contains(
          '- Vault of Ashes (other; The Rusty Anchor to the south, '
          'near): Sealed beneath the chapel.',
        ),
      );
      expect(messages()[0], isNot(contains('Vault')));
    });
  });

  test(
    'a restore takes away the places of later turns, and keeps the rest',
    () async {
      await state.saveLocation(
        campaignId,
        Location.validate({
          'name': 'Old Keep',
          'source': LocationSource.card,
          'visibility': 'player',
        }),
      );
      final provider = direct([
        reply('Ari steps into the tavern.', [anchorPlace]),
        reply('Ari hears of a vault.', [
          locate({
            'name': 'Vault of Ashes',
            'links': [
              {'to': 'Old Keep', 'direction': 'east'},
            ],
          }),
        ]),
      ]);
      await play(provider, 'go inside');
      await play(provider, 'listen');
      expect(await places(), hasLength(3));

      await database.restoreCampaignTo(campaignId, 1);

      final kept = await places();
      expect(kept.keys, unorderedEquals(['Old Keep', 'The Rusty Anchor']));
      expect(kept['Old Keep']!.source, LocationSource.card);
      expect(LocationMap(kept.values).locations, hasLength(2));
    },
  );
}
