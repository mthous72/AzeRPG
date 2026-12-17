// Suggested and skipped places in the app (#804): turns in Ask me, the
// service operations, Undo and restore, and export and import.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/places/place_editor.dart';
import 'package:azerpg_client/services/places/places_service.dart';
import 'package:azerpg_client/services/portable/campaign_bundle.dart';
import 'package:azerpg_client/services/portable/campaign_porter.dart';
import 'package:azerpg_client/services/settings/advanced_features_store.dart';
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

Map<String, dynamic> found(
  String name, {
  String? parent,
  bool visible = true,
}) => {
  'type': 'location',
  'updates': {
    'name': name,
    if (visible) 'visibility': 'player',
    if (parent != null) 'parent': parent,
  },
  'reason': 'Ari sees it.',
};

Map<String, dynamic> move(String name) => {
  'type': 'move',
  'updates': {'name': name},
  'reason': 'Ari goes there.',
};

String reply(String narration, [List<Object?> proposals = const []]) =>
    jsonEncode({'narration': narration, 'proposals': proposals});

void main() {
  late MemoryDatabase database;
  late LocalTurnStore store;
  late EngineStateStore state;
  late PlacesService places;

  Future<void> start({bool ask = true, bool advanced = true}) async {
    database = MemoryDatabase();
    store = LocalTurnStore(database, recapLabel: 'Recap');
    state = EngineStateStore(database);
    places = PlacesService(database);
    await saveCampaignRows(
      database,
      campaignId,
      campaign: {
        if (ask) 'engine_rules': {'new_places': 'ask'},
      },
    );
    await database.putSetting(AdvancedFeaturesStore.key, advanced);
  }

  DirectTurnProvider direct(List<String> replies) {
    var next = 0;
    return DirectTurnProvider(
      store: store,
      sx5: Sx5Loader(sourceUrl: ''),
      openRouter: OpenRouterClient(
        keyStore: FakeKeyStore(key: 'sk-test'),
        httpClient: MockClient.streaming((request, body) async {
          await utf8.decoder.bind(body).join();
          return sseResponse([
            openRouterDelta(replies[next++]),
            openRouterDone,
          ]);
        }),
      ),
    );
  }

  Future<List<String>> play(TurnProvider provider, String input) async {
    final outcomes = <String>[];
    await for (final event in provider.stream(
      TurnTrace('r'),
      campaignId: campaignId,
      playerInput: input,
    )) {
      if (event case TurnStateOutcome(:final summary)) outcomes.add(summary);
    }
    return outcomes;
  }

  Future<List<String>> onMap() async => [
    for (final p in await state.locations(campaignId)) p.name,
  ];

  Future<Map<String, Location>> pending() async => {
    for (final p in await state.suggestedLocations(campaignId)) p.name: p,
  };

  Map<String, dynamic> savedTurn(int index) =>
      (database.tables['turns'] ?? const {}).values.toList()[index];

  group('a turn in Ask me', () {
    setUp(start);

    test(
      'keeps a new player-visible place as suggested, off the map',
      () async {
        final outcomes = await play(
          direct([
            reply('Ari sees an oak.', [found('The Old Oak')]),
          ]),
          'look',
        );

        expect(await onMap(), isEmpty);
        expect(
          (await pending())['The Old Oak']!.suggestion,
          LocationSuggestion.suggested,
        );
        expect(outcomes, isEmpty);
        // Not in the Places list or the map.
        expect((await places.load(campaignId)).places, isEmpty);
        expect((await places.map(campaignId)).places, isEmpty);
        expect(
          (await places.suggestions.suggested(campaignId)).single.name,
          'The Old Oak',
        );
      },
    );

    test('adds a hidden new place as today', () async {
      await play(
        direct([
          reply('A rumour.', [found('The Keep', visible: false)]),
        ]),
        'ask',
      );

      expect(await onMap(), ['The Keep']);
      expect(await pending(), isEmpty);
    });

    test(
      'keeps the place off the next turn\'s prompt, and does not ask again',
      () async {
        final provider = direct([
          reply('Ari sees an oak.', [found('The Old Oak')]),
          reply('The oak again.', [found('The Old Oak')]),
        ]);
        await play(provider, 'look');
        await play(provider, 'look again');

        expect((await pending()).keys, ['The Old Oak']);
        expect(await onMap(), isEmpty);
      },
    );

    test('a skipped place is not offered again', () async {
      final provider = direct([
        reply('Ari sees an oak.', [found('The Old Oak')]),
        reply('The oak again.', [found('the old oak')]),
      ]);
      await play(provider, 'look');
      final id = (await pending())['The Old Oak']!.id;
      await places.suggestions.skip(campaignId, id);

      await play(provider, 'look again');

      expect(await onMap(), isEmpty);
      expect((await pending()).length, 1);
      expect(
        (await pending())['The Old Oak']!.suggestion,
        LocationSuggestion.skipped,
      );
      expect(savedTurn(1)['narration'], 'The oak again.');
    });

    test('a move to a suggested place adds it', () async {
      final provider = direct([
        reply('Ari sees an oak.', [found('The Old Oak')]),
        reply('Ari climbs it.', [move('The Old Oak')]),
      ]);
      await play(provider, 'look');

      final outcomes = await play(provider, 'climb');

      final oak = (await state.locations(campaignId)).single;
      expect(oak.name, 'The Old Oak');
      expect(oak.onMap, isTrue);
      expect(oak.discovery, LocationDiscovery.visited);
      expect(oak.position, isNotNull);
      expect(await pending(), isEmpty);
      expect(savedTurn(1)[placeKey], oak.id);
      expect(outcomes, ['Now at: The Old Oak']);
    });

    test(
      'a move to a skipped place is rejected and the turn is saved',
      () async {
        final provider = direct([
          reply('Ari sees an oak.', [found('The Old Oak')]),
          reply('Ari climbs it.', [move('The Old Oak')]),
        ]);
        await play(provider, 'look');
        await places.suggestions.skip(
          campaignId,
          (await pending())['The Old Oak']!.id,
        );

        final outcomes = await play(provider, 'climb');

        expect(savedTurn(1)['narration'], 'Ari climbs it.');
        expect(savedTurn(1)[placeKey], isNull);
        expect(await onMap(), isEmpty);
        expect(outcomes, isEmpty);
      },
    );

    test('a move to a place the same turn found adds it', () async {
      final outcomes = await play(
        direct([
          reply('Ari steps in.', [found('The Inn'), move('The Inn')]),
        ]),
        'go in',
      );

      expect(await onMap(), ['The Inn']);
      expect(await pending(), isEmpty);
      expect(outcomes, ['Now at: The Inn']);
    });
  });

  group('Add automatically and simple mode behave as today', () {
    test('Add automatically puts a new place on the map', () async {
      await start(ask: false);
      final outcomes = await play(
        direct([
          reply('Ari sees an oak.', [found('The Old Oak')]),
        ]),
        'look',
      );

      expect(await onMap(), ['The Old Oak']);
      expect(await pending(), isEmpty);
      expect(outcomes, ['New place: The Old Oak']);
    });

    test('with advanced features off, Ask me adds automatically', () async {
      await start(advanced: false);
      await play(
        direct([
          reply('Ari sees an oak.', [found('The Old Oak')]),
        ]),
        'look',
      );

      expect(await onMap(), ['The Old Oak']);
      expect(await pending(), isEmpty);
    });
  });

  group('the service', () {
    setUp(start);

    Future<void> suggest(List<Map<String, dynamic>> proposals) =>
        play(direct([reply('Ari looks.', proposals)]), 'look');

    test('add puts a place on the map, laid out', () async {
      await suggest([found('The Old Oak')]);
      final id = (await pending())['The Old Oak']!.id;

      expect(await places.suggestions.add(campaignId, id), {id});

      final oak = (await state.locations(campaignId)).single;
      expect(oak.onMap, isTrue);
      expect(oak.position, isNotNull);
      expect(await pending(), isEmpty);
      expect((await places.load(campaignId)).places.single.place.id, id);
    });

    test('add brings the suggested parent, and lays both out', () async {
      await suggest([
        found('The Old Oak'),
        found('The Hollow', parent: 'The Old Oak'),
      ]);
      final waiting = await pending();

      final added = await places.suggestions.add(
        campaignId,
        waiting['The Hollow']!.id,
      );

      expect(added, {waiting['The Old Oak']!.id, waiting['The Hollow']!.id});
      final stored = {
        for (final p in await state.locations(campaignId)) p.name: p,
      };
      expect(stored.keys, {'The Old Oak', 'The Hollow'});
      expect(stored['The Hollow']!.parentId, stored['The Old Oak']!.id);
      for (final p in stored.values) {
        expect(p.position, isNotNull, reason: p.name);
      }
    });

    test('skip, then add a skipped one', () async {
      await suggest([found('The Old Oak')]);
      final id = (await pending())['The Old Oak']!.id;

      await places.suggestions.skip(campaignId, id);
      expect(await places.suggestions.suggested(campaignId), isEmpty);
      expect((await places.suggestions.skipped(campaignId)).single.id, id);
      expect(await onMap(), isEmpty);

      await places.suggestions.addSkipped(campaignId, id);
      expect(await onMap(), ['The Old Oak']);
      expect(await places.suggestions.skipped(campaignId), isEmpty);
    });

    test('add all and skip all', () async {
      await suggest([found('The Old Oak'), found('The Mill')]);
      expect(
        await places.suggestions.skipEverySuggested(campaignId),
        hasLength(2),
      );
      expect(await places.suggestions.suggested(campaignId), isEmpty);
      expect(await places.suggestions.skipped(campaignId), hasLength(2));

      await suggest([found('The Inn')]);
      expect(
        await places.suggestions.addEverySuggested(campaignId),
        hasLength(1),
      );
      expect(await onMap(), ['The Inn']);
      // Nothing left to add or skip.
      expect(await places.suggestions.addEverySuggested(campaignId), isEmpty);
      expect(await places.suggestions.skipEverySuggested(campaignId), isEmpty);
    });

    test('an unknown place, or one not skipped, is refused', () async {
      await suggest([found('The Old Oak')]);
      final id = (await pending())['The Old Oak']!.id;

      await expectLater(
        places.suggestions.add(campaignId, 'nope'),
        throwsA(
          isA<PlaceEditException>().having(
            (e) => e.code,
            'code',
            PlaceEditException.placeNotFound,
          ),
        ),
      );
      await expectLater(
        places.suggestions.addSkipped(campaignId, id),
        throwsA(isA<PlaceEditException>()),
      );
      await expectLater(
        places.suggestions.add('missing', id),
        throwsA(
          isA<PlaceEditException>().having(
            (e) => e.code,
            'code',
            PlaceEditException.campaignNotFound,
          ),
        ),
      );
      expect(await pending(), isNotEmpty);
    });

    test('a failed save changes nothing', () async {
      await suggest([found('The Old Oak')]);
      final id = (await pending())['The Old Oak']!.id;
      database.failNextChanges = true;

      await expectLater(
        places.suggestions.add(campaignId, id),
        throwsA(anything),
      );

      expect(await onMap(), isEmpty);
      expect(
        (await pending())['The Old Oak']!.suggestion,
        LocationSuggestion.suggested,
      );
    });
  });

  group('Undo, Regenerate and restore', () {
    setUp(start);

    test('Undo removes the suggestions its turn made', () async {
      final provider = direct([
        reply('Ari sees an oak.', [found('The Old Oak')]),
        reply('And a mill.', [found('The Mill')]),
      ]);
      await play(provider, 'look');
      await play(provider, 'look more');
      expect((await pending()).keys, {'The Old Oak', 'The Mill'});

      await store.undoLastTurn(campaignId);

      expect((await pending()).keys, ['The Old Oak']);
      await store.undoLastTurn(campaignId);
      expect(await pending(), isEmpty);
      expect(await onMap(), isEmpty);
    });

    test('Regenerate leaves only the new reply\'s suggestions', () async {
      await play(
        direct([
          reply('Ari sees an oak.', [found('The Old Oak')]),
        ]),
        'look',
      );

      await store.undoLastTurn(campaignId);
      await play(
        direct([
          reply('Ari sees a mill.', [found('The Mill')]),
        ]),
        'look',
      );

      expect((await pending()).keys, ['The Mill']);
    });

    test('Undo puts a skipped place back as it was before the turn', () async {
      final provider = direct([
        reply('Ari sees an oak.', [found('The Old Oak')]),
        reply('Nothing.'),
      ]);
      await play(provider, 'look');
      await play(provider, 'wait');
      await places.suggestions.skip(
        campaignId,
        (await pending())['The Old Oak']!.id,
      );

      await store.undoLastTurn(campaignId);

      // Undoing the second turn restores the state after the first, where
      // the oak was still only suggested.
      expect(
        (await pending())['The Old Oak']!.suggestion,
        LocationSuggestion.suggested,
      );
    });

    test(
      'restoring a snapshot rolls suggestions back with the turns',
      () async {
        final provider = direct([
          reply('Ari sees an oak.', [found('The Old Oak')]),
          reply('And a mill.', [found('The Mill')]),
        ]);
        await play(provider, 'look');
        await play(provider, 'look more');

        await database.restoreCampaignTo(campaignId, 1);

        expect((await pending()).keys, ['The Old Oak']);
      },
    );
  });

  group('the latest turn\'s suggestions (#805)', () {
    setUp(start);

    test(
      'are the latest turn\'s undecided places, with the parents they bring',
      () async {
        final provider = direct([
          reply('Ari sees an oak.', [found('The Old Oak')]),
          reply('A hollow, and a mill.', [
            found('The Hollow', parent: 'The Old Oak'),
            found('The Mill'),
          ]),
        ]);
        await play(provider, 'look');
        await play(provider, 'look more');

        final notes = await places.suggestions.ofLatestTurn(campaignId);

        expect(notes.map((n) => n.place.name), ['The Hollow', 'The Mill']);
        expect(notes.first.alsoAdds.map((p) => p.name), ['The Old Oak']);
        expect(notes.last.alsoAdds, isEmpty);
      },
    );

    test('go when decided, and with the turn on Undo', () async {
      final provider = direct([
        reply('Ari sees an oak.', [found('The Old Oak')]),
        reply('A mill.', [found('The Mill')]),
      ]);
      await play(provider, 'look');
      await play(provider, 'look more');
      final mill = (await pending())['The Mill']!.id;

      await places.suggestions.skip(campaignId, mill);
      expect(await places.suggestions.ofLatestTurn(campaignId), isEmpty);

      await store.undoLastTurn(campaignId);
      // The turn before found the oak, still undecided.
      expect(
        (await places.suggestions.ofLatestTurn(campaignId))
            .map((n) => n.place.name),
        ['The Old Oak'],
      );
      await store.undoLastTurn(campaignId);
      expect(await places.suggestions.ofLatestTurn(campaignId), isEmpty);
    });
  });

  group('export and import', () {
    test('keep suggested and skipped places', () async {
      await start();
      final provider = direct([
        reply('Ari sees things.', [
          found('The Old Oak'),
          found('The Mill'),
          found('The Inn'),
        ]),
      ]);
      await play(provider, 'look');
      final waiting = await pending();
      await places.suggestions.skip(campaignId, waiting['The Mill']!.id);
      await places.suggestions.add(campaignId, waiting['The Inn']!.id);

      final bytes = await CampaignPorter(database).export([campaignId]);
      final other = MemoryDatabase();
      final porter = CampaignPorter(other);
      await porter.apply(await porter.plan(CampaignBundle.decode(bytes)));

      final copyState = EngineStateStore(other);
      final imported = (await other.list('campaigns')).single['id'] as String;
      expect(
        [for (final p in await copyState.locations(imported)) p.name],
        ['The Inn'],
      );
      final copied = {
        for (final p in await copyState.suggestedLocations(imported))
          p.name: p.suggestion,
      };
      expect(copied, {
        'The Old Oak': LocationSuggestion.suggested,
        'The Mill': LocationSuggestion.skipped,
      });
    });

    test('the Ask me setting travels with the campaign', () async {
      await start();
      final bytes = await CampaignPorter(database).export([campaignId]);
      final other = MemoryDatabase();
      final porter = CampaignPorter(other);
      await porter.apply(await porter.plan(CampaignBundle.decode(bytes)));

      final row = (await other.list('campaigns')).single;
      expect(row['engine_rules'], {'new_places': 'ask'});
    });
  });
}
