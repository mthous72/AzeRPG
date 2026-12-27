// Hazards, locks and secrets across played turns (#1128): a turn keeps the one the story sets,
// tells the player nothing, and Undo, a restore, a branch, an export and a
// merge of places all leave it right.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/campaigns/campaign_duplicator.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_database_api.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/places/places_service.dart';
import 'package:azerpg_client/services/portable/campaign_bundle.dart';
import 'package:azerpg_client/services/portable/campaign_porter.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/current_place.dart';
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

String placeId(int n) =>
    '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';

Location place(int n, String name, String source) => Location.validate({
  'id': placeId(n),
  'name': name,
  'visibility': Visibility.player,
  'source': source,
  'position': {'x': n * 4.0, 'y': 0.0},
});

const setTrap = {
  'type': 'hazard',
  'updates': {
    'name': 'Dart Trap',
    'trigger': 'stepping on the loose flagstone',
    'ability': 'dexterity',
    'difficulty': 'moderate',
    'severity': 'serious',
  },
};

const setLock = {
  'type': 'feature',
  'updates': {
    'kind': 'lock',
    'name': 'Iron Gate',
    'opens': 'the vault',
    'difficulty': 'hard',
  },
};

const openLock = {
  'type': 'feature',
  'updates': {'id': 'F1', 'state': 'open'},
};

Map<String, dynamic> moveTo(String name) => {
  'type': 'move',
  'updates': {'name': name},
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late MemoryDatabase database;
  late List<String> requests;
  var turnNumber = 0;

  LocalTurnStore store() => LocalTurnStore(database, recapLabel: 'Recap');

  /// Plays a turn whose reply holds [proposals].
  Future<({TurnTrace trace, List<String> shown})> play([
    List<Map<String, dynamic>> proposals = const [],
  ]) async {
    requests = [];
    final provider = DirectTurnProvider(
      store: store(),
      sx5: Sx5Loader(sourceUrl: ''),
      narrativeChecks: false,
      openRouter: OpenRouterClient(
        keyStore: FakeKeyStore(key: 'sk-test'),
        httpClient: MockClient.streaming((request, body) async {
          requests.add(await utf8.decoder.bind(body).join());
          return sseResponse([
            openRouterDelta(
              jsonEncode({
                'narration': 'Dust falls.',
                'proposals': [
                  for (final proposal in proposals)
                    {...proposal, 'reason': 'It happens.'},
                ],
              }),
            ),
            openRouterUsage(promptTokens: 10, completionTokens: 5, cost: 0.001),
            openRouterDone,
          ]);
        }),
      ),
    );
    final trace = TurnTrace('r');
    final shown = <String>[];
    await for (final event in provider.stream(
      trace,
      campaignId: campaignId,
      playerInput: 'Ari walks on.',
      turnId: 'turn-${++turnNumber}',
    )) {
      if (event case TurnStateOutcome(:final summary)) shown.add(summary);
    }
    return (trace: trace, shown: shown);
  }

  Future<List<Hazard>> hazards([String id = campaignId]) async =>
      savedHazards(await store().listTurns(id), placeKey: placeKey);

  Future<void> start({String style = 'rules'}) async {
    await saveCampaignRows(
      database,
      campaignId,
      campaign: {'play_style': style},
    );
    await database.applyChanges(
      LocalChanges(
        rows: [
          for (final here in [
            place(1, 'Old Crypt', LocationSource.card),
            place(2, 'Mill', LocationSource.play),
          ])
            EngineStateStore.locationRow(campaignId, here),
        ],
      ),
    );
  }

  setUp(() {
    database = MemoryDatabase();
    turnNumber = 0;
  });

  test('a trap is kept at the place the turn ends at, unsaid', () async {
    await start();
    final set = await play([setTrap, moveTo('Old Crypt')]);
    expect(set.trace.hazardsSet, 1);
    expect(set.shown.join('\n'), isNot(contains('Trap')));
    expect(set.shown.join('\n'), isNot(contains('updates')));
    final kept = (await hazards()).single;
    expect((kept.id, kept.placeId), ('H1', placeId(1)));

    // Said again it is not set twice. Only the protected instructions name
    // it, as one the player may not know of.
    final again = await play([setTrap]);
    expect(again.trace.hazardsSet, 0);
    expect(await hazards(), hasLength(1));
    final messages = (jsonDecode(requests.single) as Map)['messages'] as List;
    String text(Iterable<Object?> some) => some.join();
    expect(text(messages.take(1)), contains('- Dart Trap (stepping on'));
    expect(text(messages.skip(1)), isNot(contains('Dart Trap')));

    // In the next place it is another one.
    await play([setTrap, moveTo('Mill')]);
    expect(hazardsAt(await hazards(), placeId(2)).single.id, 'H2');
  });

  test('a bad one is refused and the turn is kept', () async {
    await start();
    final played = await play([
      {
        'type': 'hazard',
        'updates': {'name': 'Dart Trap'},
      },
    ]);
    expect(played.trace.hazardsSet, 0);
    expect(
      played.trace.hazardRejectionReasons,
      'a hazard says nothing of what sets it off',
    );
    expect(await store().listTurns(campaignId), hasLength(1));
  });

  test('a Story campaign keeps none', () async {
    await start(style: 'narrative');
    expect((await play([setTrap])).trace.hazardsSet, 0);
    expect(await hazards(), isEmpty);
  });

  for (final (name, number) in [('a card', 1), ('play', 2)]) {
    test('Undo, a restore, a branch and an export put it back as it was, '
        'in a place from $name', () async {
      await start();
      final where = number == 1 ? 'Old Crypt' : 'Mill';
      await play([setTrap, moveTo(where)]);
      // Nothing springs a trap yet, so the turn that did is saved by hand.
      await store().saveTurn(
        campaignId: campaignId,
        existing: await store().listTurns(campaignId),
        id: 'sprung',
        playerInput: 'Ari steps on it.',
        narration: 'Darts fly.',
        engineTurn: {
          placeKey: placeId(number),
          'outcomes': [
            {
              'kind': hazardOutcomeKind,
              'payload': const HazardChanges(
                changed: {'H1': HazardState.sprung},
              ).payload,
            },
          ],
        },
      );
      Future<HazardState> now([String id = campaignId]) async =>
          (await hazards(id)).single.state;
      expect(await now(), HazardState.sprung);

      final whole = await CampaignDuplicator(database)
          .branch(campaignId, sequence: 2);
      final earlier = await CampaignDuplicator(database)
          .branch(campaignId, sequence: 1);
      expect(await now(whole.id), HazardState.sprung);
      expect(await now(earlier.id), HazardState.armed);

      final bytes = await CampaignPorter(database).export([campaignId]);
      final phone = database;
      database = MemoryDatabase();
      final porter = CampaignPorter(database);
      await porter.apply(await porter.plan(CampaignBundle.decode(bytes)));
      expect(await now(), HazardState.sprung);
      expect((await hazards()).single.placeId, placeId(number));
      database = phone;

      expect(await store().undoLastTurn(campaignId), isNotNull);
      expect(await now(), HazardState.armed);
      expect(await store().undoLastTurn(campaignId), isNotNull);
      expect(await hazards(), isEmpty);
    });
  }

  test('merging two places keeps their hazards', () async {
    await start();
    await play([setTrap, moveTo('Mill')]);
    await PlacesService(database).editor
        .merge(campaignId, keepId: placeId(1), mergeId: placeId(2));
    expect(hazardsAt(await hazards(), placeId(1)).single.id, 'H1');
  });

  test('a locked door is in the prompt on a later visit, and once open it '
      'stays open', () async {
    await start();
    await play([setLock, moveTo('Old Crypt')]);
    await play([moveTo('Mill')]);
    expect(requests.last, contains('Iron Gate; locked'));
    await play();
    expect(requests.last, isNot(contains('Iron Gate; ')));
    await play([moveTo('Old Crypt')]);
    await play([openLock]);
    expect(requests.last, contains('Iron Gate; locked; leads to'));
    await play([setLock]);
    expect(requests.last, contains('Iron Gate; open; leads to'));
    await play();
    expect(requests.last, contains('Iron Gate; open; leads to'));
    expect(requests.last, isNot(contains('F2')));
  });

  test('Undo, a branch, an export and a merge of places keep a lock as it '
      'was', () async {
    await start();
    await play([setLock, moveTo('Mill')]);
    await play([openLock]);
    Future<PlaceFeature> now([String id = campaignId]) async =>
        savedFeatures(await store().listTurns(id), placeKey: placeKey).single;
    expect((await now()).done, isTrue);

    final whole = await CampaignDuplicator(database)
        .branch(campaignId, sequence: 2);
    final earlier = await CampaignDuplicator(database)
        .branch(campaignId, sequence: 1);
    expect((await now(whole.id)).done, isTrue);
    expect((await now(earlier.id)).done, isFalse);

    final bytes = await CampaignPorter(database).export([campaignId]);
    final phone = database;
    database = MemoryDatabase();
    final porter = CampaignPorter(database);
    await porter.apply(await porter.plan(CampaignBundle.decode(bytes)));
    expect((await now()).done, isTrue);
    expect((await now()).placeId, placeId(2));
    database = phone;

    await store().undoLastTurn(campaignId);
    expect((await now()).done, isFalse);
    await PlacesService(database).editor
        .merge(campaignId, keepId: placeId(1), mergeId: placeId(2));
    expect((await now()).placeId, placeId(1));
  });
}
