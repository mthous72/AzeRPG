// Turns say where the scene is (#347): a move makes a known place current,
// revealed and visited. Each turn row records the place it ended at, so the
// current place is the latest turn's, later prompts name it, and a restore
// puts the earlier place back.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/diagnostic_logger.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:azerpg_client/services/turns/current_place.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/offline_turn_provider.dart';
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
  },
  'reason': 'Ari walked in.',
};

const millPlace = {
  'type': 'location',
  'updates': {'name': 'The Mill', 'visibility': 'player'},
  'reason': 'Ari sees it.',
};

Map<String, dynamic> move(String name) => {
  'type': 'move',
  'updates': {'name': name},
  'reason': 'Ari goes there.',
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

  group('a move', () {
    test('to a place the turn creates makes it current and visited', () async {
      final provider = direct([
        reply('Ari steps into the tavern.', [
          anchorPlace,
          move('The Rusty Anchor'),
        ]),
      ]);

      final played = await play(provider, 'go inside');

      final anchor = (await places())['The Rusty Anchor']!;
      expect(anchor.discovery, LocationDiscovery.visited);
      expect(savedTurn(0)[placeKey], anchor.id);
      expect(played.outcomes, [
        'New place: The Rusty Anchor',
        'Now at: The Rusty Anchor',
      ]);
      expect(played.trace.moved, isTrue);
      expect(played.trace.moveProposalsRejected, 0);
      expect(savedTurn(0)['applied_update_ids'], hasLength(2));
      expect(await provider.loadPlace(campaignId), 'The Rusty Anchor');
    });

    test('to a hidden stored place reveals it and marks it visited', () async {
      await state.saveLocation(
        campaignId,
        Location.validate({
          'name': 'Vault of Ashes',
          'source': LocationSource.card,
          'visibility': 'director',
        }),
      );

      final played = await play(
        direct([
          reply('Ari climbs down.', [move('vault of ashes')]),
        ]),
        'climb down',
      );

      final vault = (await places())['Vault of Ashes']!;
      expect(vault.playerVisible, isTrue);
      expect(vault.discovery, LocationDiscovery.visited);
      expect(savedTurn(0)[placeKey], vault.id);
      expect(played.outcomes, ['Now at: Vault of Ashes']);
    });

    test('to an unknown place is refused and the place stays', () async {
      final provider = direct([
        reply('Ari steps into the tavern.', [
          anchorPlace,
          move('The Rusty Anchor'),
        ]),
        reply('Ari dreams of elsewhere.', [move('Nowhere Keep')]),
      ]);
      await play(provider, 'go inside');
      final anchorId = savedTurn(0)[placeKey];

      final played = await play(provider, 'dream');

      expect(savedTurn(1)['narration'], 'Ari dreams of elsewhere.');
      expect(savedTurn(1)[placeKey], anchorId);
      expect(played.trace.moveProposalsRejected, 1);
      expect(played.trace.moved, isFalse);
      expect(played.outcomes, isEmpty);
    });
  });

  group('the current place', () {
    test('is carried by a direct turn that does not move', () async {
      final provider = direct([
        reply('Ari steps into the tavern.', [
          anchorPlace,
          move('The Rusty Anchor'),
        ]),
        reply('Ari orders a drink.'),
      ]);
      await play(provider, 'go inside');

      final played = await play(provider, 'order a drink');

      expect(savedTurn(1)[placeKey], savedTurn(0)[placeKey]);
      expect(played.trace.moved, isFalse);
      expect(played.outcomes, isEmpty);
    });

    test('is carried by an offline turn', () async {
      await play(
        direct([
          reply('Ari steps into the tavern.', [
            anchorPlace,
            move('The Rusty Anchor'),
          ]),
        ]),
        'go inside',
      );

      final offline = OfflineTurnProvider(store: store);
      await play(offline, 'wait');

      expect(savedTurn(1)[placeKey], savedTurn(0)[placeKey]);
      expect(await offline.loadPlace(campaignId), 'The Rusty Anchor');
    });

    test('is not set when the campaign has none', () async {
      await play(
        direct([
          reply('Ari waits.', [anchorPlace]),
        ]),
        'wait',
      );

      expect(savedTurn(0).containsKey(placeKey), isFalse);
      expect(await direct(const []).loadPlace(campaignId), isNull);
    });

    test('is not shown when the player may not know it', () async {
      final provider = direct([
        reply('Ari steps into the tavern.', [
          anchorPlace,
          move('The Rusty Anchor'),
        ]),
        reply('Ari orders a drink.'),
      ]);
      await play(provider, 'go inside');
      final anchor = (await places())['The Rusty Anchor']!;
      await state.saveLocation(
        campaignId,
        anchor.copyWith({'visibility': Visibility.director}),
      );

      expect(await provider.loadPlace(campaignId), isNull);
      await play(provider, 'order a drink');
      for (final message in messages()) {
        expect(message, isNot(contains('Current place:')));
      }
    });
  });

  test('the prompt names the current place and lists it first', () async {
    final provider = direct([
      reply('Ari sees the mill and steps into the tavern.', [
        millPlace,
        anchorPlace,
        move('The Rusty Anchor'),
      ]),
      reply('Ari orders a drink.'),
    ]);
    await play(provider, 'go inside');
    expect(messages()[0], contains(moveContract));

    await play(provider, 'order a drink');

    final all = messages();
    expect(all[0], contains(moveContract));
    expect(
      all[1],
      contains(
        'Current place: The Rusty Anchor\n'
        'Known places:\n'
        '- The Rusty Anchor',
      ),
    );
  });

  test('a restore puts back the place the kept turn ended at', () async {
    final provider = direct([
      reply('Ari steps into the tavern.', [
        anchorPlace,
        move('The Rusty Anchor'),
      ]),
      reply('Ari walks to the mill.', [millPlace, move('The Mill')]),
    ]);
    await play(provider, 'go inside');
    await play(provider, 'walk');
    expect(await provider.loadPlace(campaignId), 'The Mill');
    final anchorId = savedTurn(0)[placeKey];

    await database.restoreCampaignTo(campaignId, 1);

    expect(latestPlaceId(await store.listTurns(campaignId)), anchorId);
    expect(await provider.loadPlace(campaignId), 'The Rusty Anchor');
  });

  group('latestPlaceId', () {
    test('reads only the latest turn', () {
      expect(latestPlaceId(const []), isNull);
      expect(
        latestPlaceId([
          {placeKey: 'a'},
          {'narration': 'x'},
        ]),
        isNull,
      );
      expect(
        latestPlaceId([
          {placeKey: 'a'},
          {placeKey: 'b'},
        ]),
        'b',
      );
      expect(
        latestPlaceId([
          {placeKey: 7},
        ]),
        isNull,
      );
      expect(
        latestPlaceId([
          {placeKey: ''},
        ]),
        isNull,
      );
    });
  });

  group('the trace (#407)', () {
    test('records what a clean reply held, with no repairs', () async {
      final played = await play(
        direct([
          reply('Ari steps into the tavern.', [
            anchorPlace,
            move('The Rusty Anchor'),
          ]),
        ]),
        'go inside',
      );

      final trace = played.trace;
      expect(trace.replyFormat, TurnReplyFormat.structured);
      expect(trace.proposalsRead, 2);
      expect(trace.locationProposalsRead, 1);
      expect(trace.moveProposalsRead, 1);
      expect(trace.replyRepairs, isNull);
      expect(trace.replyProblem, isNull);
      expect(trace.unknownProposalTypes, isNull);
      expect(trace.locationRejectionReasons, isNull);
      expect(trace.locationDropReasons, isNull);
      expect(trace.locationRepairs, isNull);
      expect(trace.moveRejectionReasons, isNull);
      expect(trace.moveRepairs, isNull);
    });

    test('records a plain reply, and the turn is saved', () async {
      final played = await play(
        direct(['Ari looks around the quiet harbour.']),
        'look',
      );

      expect(played.trace.replyFormat, TurnReplyFormat.plain);
      expect(played.trace.proposalsRead, 0);
      expect(savedTurn(0)['narration'], 'Ari looks around the quiet harbour.');
    });

    test('records a proposal type it does not know', () async {
      final played = await play(
        direct([
          reply('Ari reads the notice.', [
            {
              'type': 'lore_note',
              'updates': {'text': 'x'},
            },
          ]),
        ]),
        'read',
      );

      expect(played.trace.proposalsRead, 1);
      expect(played.trace.locationProposalsRead, 0);
      expect(played.trace.unknownProposalTypes, 'lore_note');
    });

    test('records why a move was refused', () async {
      final played = await play(
        direct([
          reply('Ari dreams of elsewhere.', [move('Nowhere Keep')]),
        ]),
        'dream',
      );

      expect(played.trace.moveRejectionReasons, 'no known place has that name');
    });

    test('records why a cut-off reply could not be read', () async {
      final played = Played();
      final stream = direct(['{"narration": "x"'])
          .stream(played.trace, campaignId: campaignId, playerInput: 'look');

      await expectLater(
        stream.drain<void>(),
        throwsA(
          isA<TurnStreamException>().having(
            (error) => error.code,
            'code',
            invalidOutput,
          ),
        ),
      );
      expect(played.trace.replyProblem, TurnReplyProblem.cutOff);
      expect(played.trace.replyFormat, TurnReplyFormat.structured);
    });

    test('logs no place name or narration', () async {
      final records = <DiagnosticRecord>[];
      final client = TurnStreamClient.withProvider(
        direct([
          reply('SECRETWORD: Ari finds Zzq Hollow.', [
            {
              'type': 'Location',
              'updates': {
                'name': 'Zzq Hollow',
                'kind': 'zzq',
                'owner': 'Zzq',
                'visibility': 'Player',
              },
            },
            {
              'type': 'lore_note',
              'updates': {'text': 'SECRETWORD'},
            },
            move('Zzq Hollow'),
            move('Zzq Nowhere'),
          ]),
        ]),
        mode: ProviderMode.direct,
        logger: DiagnosticLogger(sink: records.add),
      );

      await client
          .streamTurnEvents(campaignId: campaignId, playerInput: 'look')
          .drain<void>();

      final event = records
          .map((record) => record.fields)
          .singleWhere((fields) => fields['event'] == 'turn_stream');
      expect(event['places_created'], 1);
      expect(event['location_drop_reasons'], isNotNull);
      expect(event['move_rejection_reasons'], isNotNull);
      for (final MapEntry(:key, :value) in event.entries) {
        final text = '$value'.toLowerCase();
        expect(text, isNot(contains('zzq')), reason: key);
        expect(text, isNot(contains('secretword')), reason: key);
      }
    });
  });
}
