// Building a map from the story so far (#355): a model reads the journal
// and proposes places, the player picks the ones to keep, and those are
// saved as story places, with the turns that ended there linked to them.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/diagnostic_logger.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/places/places_service.dart';
import 'package:azerpg_client/services/places/story_map_builder.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'engine/support.dart' show TestEnv;
import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/sse.dart';
import 'support/story_map_reply.dart';

const campaignId = 'c';

String placeId(int n) =>
    '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';

void main() {
  late MemoryDatabase database;
  late EngineStateStore state;
  late List<Map<String, dynamic>> requests;
  late List<DiagnosticRecord> logs;

  setUp(() async {
    database = MemoryDatabase();
    state = EngineStateStore(database);
    requests = [];
    logs = [];
    await saveCampaignRows(database, campaignId);
  });

  /// A builder whose model answers with each of [replies] in turn, or with
  /// [respond].
  StoryMapBuilder builder(
    List<String> replies, {
    Future<http.StreamedResponse> Function()? respond,
  }) {
    var next = 0;
    return StoryMapBuilder(
      database: database,
      env: TestEnv(),
      logger: DiagnosticLogger(sink: logs.add),
      openRouter: OpenRouterClient(
        keyStore: FakeKeyStore(key: 'sk-test'),
        httpClient: MockClient.streaming((request, body) async {
          requests.add(
            jsonDecode(await utf8.decoder.bind(body).join())
                as Map<String, dynamic>,
          );
          if (respond != null) return respond();
          final text = replies[next++];
          return sseResponse([
            for (var start = 0; start < text.length; start += 40)
              openRouterDelta(
                text.substring(
                  start,
                  start + 40 < text.length ? start + 40 : text.length,
                ),
              ),
            openRouterDone,
          ]);
        }),
      ),
    );
  }

  Matcher failsWith(String code) => throwsA(
    isA<StoryMapException>().having((error) => error.code, 'code', code),
  );

  Future<Map<String, Location>> stored() async => {
    for (final place in await state.locations(campaignId)) place.name: place,
  };

  Future<Map<String, String?>> turnPlaces() async => {
    for (final turn in await database.listCampaignItems('turns', campaignId))
      turn['id'] as String: turn['location_id'] as String?,
  };

  Future<Location> savePlace(
    int n,
    String name, {
    bool visible = true,
    String kind = LocationKind.other,
    String description = '',
  }) async {
    final place = Location.validate({
      'id': placeId(n),
      'name': name,
      'kind': kind,
      'description': description,
      'source': LocationSource.player,
      'visibility': visible ? Visibility.player : Visibility.director,
      'created_at': '2000-01-01T00:00:0${n}Z',
      'position': {'x': n * 20.0, 'y': 40.0},
    });
    await state.saveLocation(campaignId, place);
    return place;
  }

  Set<int> all(StoryMapDraft draft) => {
    for (final item in draft.items) item.index,
  };

  group('a 50-turn campaign with no places', () {
    setUp(() => saveStoryTurns(database, campaignId, 50));

    test('gets a map of its story', () async {
      final maps = builder([storyMapReply]);
      final draft = await maps.propose(campaignId);

      expect([for (final item in draft.items) item.name], storyPlaceNames);
      expect(draft.items.any((item) => item.onMap), isFalse);
      final inn = draft.items[3];
      expect(inn.kind, LocationKind.building);
      expect(inn.buildingType, BuildingType.inn);
      expect(inn.parentName, 'Saltmarsh');
      expect(inn.turnCount, 11);
      expect(inn.description, 'A smoky inn by the harbour.');
      expect(draft.items[2].parentName, 'The Rusty Anchor');

      // One request: the protected text, then the journal as user text.
      final messages = requests.single['messages'] as List;
      expect(
        [for (final m in messages) (m as Map)['role']],
        ['system', 'user'],
      );
      expect(
        (messages.first as Map)['content'],
        startsWith(storyMapInstructions),
      );
      final user = (messages.last as Map)['content'] as String;
      final journal =
          jsonDecode(user.substring(user.indexOf('\n[') + 1)) as List;
      expect(
        [for (final item in journal) (item as Map)['turn']],
        [for (var n = 1; n <= 50; n++) n],
      );
      expect(requests.single['max_tokens'], storyMapOutputTokens);
      // Nothing is saved before the player keeps the places.
      expect(await stored(), isEmpty);

      final result = await maps.keep(campaignId, draft, all(draft));

      expect(result.created, 8);
      expect(result.updated, 0);
      expect(result.turnsLinked, 50);
      final places = await stored();
      expect(places.keys, unorderedEquals(storyPlaceNames));
      for (final place in places.values) {
        expect(place.source, LocationSource.story);
        expect(place.playerVisible, isTrue);
        expect(place.position, isNotNull);
        expect(place.discovery, LocationDiscovery.visited);
      }
      final turns = await turnPlaces();
      for (var n = 1; n <= 50; n++) {
        expect(turns['t$n'], places[storyTurnPlace(n)]!.id, reason: 't$n');
      }

      final view = await PlacesService(database).load(campaignId);
      expect(
        [for (final item in view.places) (item.place.name, item.depth)],
        [
          ('The Grey Marches', 0),
          ('Saltmarsh', 1),
          ('The Rusty Anchor', 2),
          ("The Anchor's Cellar", 3),
          ('Fenwick', 1),
          ('Whispering Wood', 0),
          ('Blackstone Keep', 0),
          ("The King's Road", 0),
        ],
      );
      expect(
        [
          for (final item in view.places)
            if (item.current) item.place.name,
        ],
        ["The King's Road"],
      );
      final wood = places['Whispering Wood']!;
      expect(
        LocationMap(places.values)
            .routeBetween(wood.id, places['Blackstone Keep']!.id)
            ?.direction,
        CompassDirection.north,
      );
    });

    test('a restore keeps the story places and their turns', () async {
      final maps = builder([storyMapReply]);
      final draft = await maps.propose(campaignId);
      await maps.keep(campaignId, draft, all(draft));
      final before = await stored();

      await database.restoreCampaignTo(campaignId, 10);

      final places = await stored();
      expect(places.keys, unorderedEquals(storyPlaceNames));
      final turns = await turnPlaces();
      expect(turns, hasLength(10));
      for (var n = 1; n <= 10; n++) {
        expect(turns['t$n'], before[storyTurnPlace(n)]!.id);
      }
    });

    test('a second run adds no duplicates', () async {
      final maps = builder([storyMapReply, storyMapReply]);
      final first = await maps.propose(campaignId);
      await maps.keep(campaignId, first, all(first));
      final before = await stored();

      final again = await maps.propose(campaignId);
      expect(again.items, hasLength(8));
      expect(again.items.every((item) => item.onMap), isTrue);
      // The second request lists the known places by name.
      final user =
          ((requests.last['messages'] as List).last as Map)['content']
              as String;
      expect(user, startsWith('Places already on the map.'));

      final result = await maps.keep(campaignId, again, all(again));
      expect(result.created, 0);
      final after = await stored();
      expect(after.keys, unorderedEquals(storyPlaceNames));
      expect(
        {for (final p in after.values) p.id},
        {for (final p in before.values) p.id},
      );
    });

    test('leaving out a parent keeps the child, without it', () async {
      final maps = builder([storyMapReply]);
      final draft = await maps.propose(campaignId);

      final result = await maps.keep(campaignId, draft, all(draft)..remove(3));

      expect(result.created, 7);
      final places = await stored();
      expect(places.containsKey('The Rusty Anchor'), isFalse);
      expect(places["The Anchor's Cellar"]!.parentId, isNull);
      // Turns 10 to 20 ended at the inn: 10 goes to the town instead.
      final turns = await turnPlaces();
      expect(turns['t10'], places['Saltmarsh']!.id);
      expect(turns['t11'], isNull);
    });
  });

  group('a campaign with places', () {
    setUp(() => saveStoryTurns(database, campaignId, 50));

    test('a known place keeps its details and gains other names', () async {
      await savePlace(1, 'Rusty Anchor', description: 'My favourite inn.');
      final maps = builder([storyMapReply]);
      final draft = await maps.propose(campaignId);

      final inn = draft.items.singleWhere((item) => item.index == 3);
      expect(inn.onMap, isTrue);
      expect(inn.name, 'Rusty Anchor');
      expect(inn.kind, LocationKind.other);
      expect(draft.items.where((item) => item.onMap), hasLength(1));

      final result = await maps.keep(campaignId, draft, all(draft));
      expect(result.created, 7);
      expect(result.updated, 1);
      final places = await stored();
      final kept = places['Rusty Anchor']!;
      expect(kept.kind, LocationKind.other);
      expect(kept.description, 'My favourite inn.');
      expect(kept.aliases, ['the Anchor']);
      expect(kept.parentId, isNull);
      expect(kept.source, LocationSource.player);
      expect(places["The Anchor's Cellar"]!.parentId, kept.id);
      expect((await turnPlaces())['t15'], kept.id);
    });

    test('a hidden place is never sent, shown or changed', () async {
      final keep = await savePlace(
        1,
        'Blackstone Keep',
        visible: false,
        description: 'Secret.',
      );
      final maps = builder([storyMapReply]);
      final draft = await maps.propose(campaignId);

      expect(jsonEncode(requests.single), isNot(contains('Blackstone')));
      expect(
        draft.items.map((item) => item.name),
        isNot(contains('Blackstone Keep')),
      );
      expect(draft.items, hasLength(7));

      await maps.keep(campaignId, draft, all(draft));
      final places = await stored();
      expect(places['Blackstone Keep']!.json, keep.json);
      expect(places['Whispering Wood']!.links, isEmpty);
      expect((await turnPlaces())['t44'], isNull);
    });

    test('a turn that has a place keeps it', () async {
      final lighthouse = await savePlace(1, 'Lighthouse');
      final row = await database.get('turns', 't5');
      await database.put('turns', 't5', {
        ...row!,
        'location_id': lighthouse.id,
      });
      final maps = builder([storyMapReply]);
      final draft = await maps.propose(campaignId);

      await maps.keep(campaignId, draft, all(draft));

      final turns = await turnPlaces();
      expect(turns['t5'], lighthouse.id);
      expect(turns['t4'], (await stored())['Saltmarsh']!.id);
    });
  });

  group('nothing is saved when', () {
    Future<String> snapshot() async => jsonEncode(database.tables);

    setUp(() => saveStoryTurns(database, campaignId, 50));

    for (final (what, code, respond) in [
      (
        'the reply is not JSON',
        storyMapInvalidReply,
        () async => sseResponse([
          openRouterDelta('Here are the places.'),
          openRouterDone,
        ]),
      ),
      (
        'the reply is cut off',
        'provider_truncated',
        () async => sseResponse([
          openRouterDelta('{"places": [', finishReason: 'length'),
        ]),
      ),
      (
        'the key is refused',
        'provider_auth',
        () async => sseResponse([], status: 401),
      ),
      (
        'the reply has no usable place',
        StoryMapException.noPlaces,
        () async => sseResponse([
          openRouterDelta('{"places": [{"kind": "room"}]}'),
          openRouterDone,
        ]),
      ),
    ]) {
      test(what, () async {
        final before = await snapshot();

        await expectLater(
          builder([], respond: respond).propose(campaignId),
          failsWith(code),
        );

        expect(await snapshot(), before);
        final event = logs.single.fields;
        expect(event['event'], storyMapProposedEvent);
        expect(event['outcome'], 'error');
        expect(event['category'], code);
        expect(logs.single.level, 'warning');
      });
    }

    test('the key is refused, with its status', () async {
      await expectLater(
        builder(
          [],
          respond: () async => sseResponse([], status: 401),
        ).propose(campaignId),
        throwsA(
          isA<StoryMapException>().having(
            (error) => error.httpStatus,
            'httpStatus',
            401,
          ),
        ),
      );
      expect(logs.single.fields['http_status'], 401);
    });

    test('the save fails part way', () async {
      final maps = builder([storyMapReply]);
      final draft = await maps.propose(campaignId);
      final before = await snapshot();
      database.failNextChanges = true;

      await expectLater(
        maps.keep(campaignId, draft, all(draft)),
        throwsStateError,
      );

      expect(await snapshot(), before);
    });
  });

  test('a campaign with no turns has no story to read', () async {
    final before = jsonEncode(database.tables);

    await expectLater(
      builder([storyMapReply]).propose(campaignId),
      failsWith(StoryMapException.noTurns),
    );

    expect(requests, isEmpty);
    expect(jsonEncode(database.tables), before);
  });

  test('an unknown campaign is reported', () async {
    final maps = builder([storyMapReply]);
    await expectLater(
      maps.propose('gone'),
      failsWith(StoryMapException.campaignNotFound),
    );
    await expectLater(
      maps.keep('gone', const StoryMapDraft(proposals: [], items: []), {}),
      failsWith(StoryMapException.campaignNotFound),
    );
  });

  test('the logs hold counts, never names or journal text', () async {
    await saveStoryTurns(database, campaignId, 50);
    final maps = builder([storyMapReply]);
    final draft = await maps.propose(campaignId);
    await maps.keep(campaignId, draft, all(draft));

    final [proposed, kept] = [for (final log in logs) log.fields];
    expect(proposed, {
      'level': 'info',
      'logger': 'azerpg.client',
      'event': storyMapProposedEvent,
      'outcome': 'ok',
      'category': null,
      'http_status': null,
      'model': defaultModel,
      'turns_read': 50,
      'turns_left_out': 0,
      'places_proposed': 8,
      'items_skipped': 2,
      'hidden_matches': 0,
      'proposals_rejected': 0,
      'items_shown': 8,
      'duration_ms': isA<int>(),
    });
    expect(kept, {
      'level': 'info',
      'logger': 'azerpg.client',
      'event': storyMapKeptEvent,
      'places_kept': 8,
      'places_created': 8,
      'places_updated': 0,
      'parts_dropped': 0,
      'location_contradictions': 0,
      'turns_linked': 50,
      'turns_unclear': 0,
    });
    final forbidden = [
      for (final name in storyPlaceNames) name.toLowerCase(),
      'saltmarsh',
      'search the docks',
      'tide turns',
      'smoky inn',
    ];
    for (final log in logs) {
      for (final value in log.fields.values) {
        if (value is! String) continue;
        for (final text in forbidden) {
          expect(value.toLowerCase(), isNot(contains(text)));
        }
      }
    }
  });
}
