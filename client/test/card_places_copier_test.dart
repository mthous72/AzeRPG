// Copying the places kept with characters into a campaign (#356).
import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/characters/lorebook_review.dart';
import 'package:azerpg_client/services/diagnostic_logger.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_database_api.dart';
import 'package:azerpg_client/services/places/card_places_copier.dart';
import 'package:flutter_test/flutter_test.dart';

import 'engine/support.dart' show TestEnv;
import 'support/campaign_rows.dart';
import 'support/memory_database.dart';

const campaignId = 'c';

Map<String, dynamic> withPlaces(
        Map<String, dynamic> character, List<CardPlace> places,
        {bool showAll = false}) =>
    {
      ...character,
      'extensions': {
        lorebookReviewKey: StoredLorebookReview(
                reviewedAt: '2026-12-12T10:00:00Z',
                showAll: showAll,
                places: places)
            .toJson(),
      },
    };

void main() {
  late MemoryDatabase database;
  late List<DiagnosticRecord> logs;
  late CardPlacesCopier copier;

  setUp(() async {
    database = MemoryDatabase();
    logs = [];
    copier = CardPlacesCopier(database,
        logger: DiagnosticLogger(sink: logs.add), env: TestEnv());
    await saveCampaignRows(database, campaignId);
  });

  Future<void> give(String id, List<CardPlace> places,
      {bool showAll = false}) async {
    final row = (await database.get('characters', id))!;
    await database.put(
        'characters', id, withPlaces(row, places, showAll: showAll));
  }

  List<Location> placesIn(List<LocalRow> rows) => [
        for (final row in rows)
          if (LocationRows.read(row.payload) case final place?) place,
      ];

  test('fills the card macros and cuts the result to fit', () async {
    await give('npc-c', [
      CardPlace(
        name: "{{char}}'s Boat",
        aliases: ['<BOT> boat'],
        description: '{{user}} rows it. ${'x' * 2000}',
      ),
    ]);

    final rows = await copier.rowsFor(campaignId, ['npc-c'],
        userName: 'Ari', newCampaign: true);

    final boat = placesIn(rows).single;
    expect(boat.name, "Edrin's Boat");
    expect(boat.aliases, ['Edrin boat']);
    expect(boat.description, startsWith('Ari rows it. '));
    expect(boat.description, hasLength(2000));
    expect(rows.single.table, EngineTables.locations);
    expect(rows.single.id, '$campaignId:${boat.id}');
  });

  test('the player, the primary NPC and the others add places in order',
      () async {
    await database.put('characters', 'bram', {
      'id': 'bram',
      'name': 'Bram',
      'role': 'npc',
      'description': 'A fisher.',
    });
    await give('user-c', [const CardPlace(name: 'Courier Post')]);
    await give('npc-c', [
      const CardPlace(name: 'Harbor Office', description: 'Edrin works here.'),
      const CardPlace(name: 'courier post', aliases: ['the post']),
    ]);
    await give('bram', [const CardPlace(name: 'Net Shed')], showAll: true);

    final rows = await copier.rowsFor(campaignId, ['user-c', 'npc-c', 'bram'],
        userName: 'Ari', newCampaign: true);

    final places = placesIn(rows);
    expect([for (final place in places) place.name],
        ['Courier Post', 'Harbor Office', 'Net Shed']);
    expect(places.first.aliases, ['the post']);
    expect([for (final place in places) place.visibility],
        [Visibility.director, Visibility.director, Visibility.player]);
    expect(
        places.every((place) => place.source == LocationSource.card), isTrue);

    final event = logs.single.fields;
    expect(event['event'], cardPlacesCopiedEvent);
    expect(event['characters'], 3);
    expect(event['places'], 4);
    expect(event['created'], 3);
    expect(event['merged'], 1);
    expect(event['unchanged'], 0);
    expect(event['rejected'], 0);
    expect(event['aliases_dropped'], 0);
    // Counts only: no names or descriptions.
    expect(event.values.whereType<String>().toSet(),
        {'info', 'azerpg.client', cardPlacesCopiedEvent});
  });

  test('characters without a review add nothing and log nothing', () async {
    await database.put('characters', 'odd', {
      'id': 'odd',
      'name': 'Odd',
      'role': 'npc',
      'extensions': {lorebookReviewKey: 'not a review'},
    });

    final rows = await copier.rowsFor(
        campaignId, ['user-c', 'npc-c', 'odd', 'missing'],
        userName: 'Ari');

    expect(rows, isEmpty);
    expect(logs, isEmpty);
  });

  test("a campaign's stored places are matched", () async {
    final env = TestEnv();
    final known = Location.validate({
      'name': 'Harbor Office',
      'visibility': Visibility.player,
      'source': LocationSource.player,
      'description': 'Typed in.',
    }, env);
    await database
        .applyChanges(LocalChanges(rows: [LocationRows.of(campaignId, known)]));
    await give('npc-c', [
      const CardPlace(
          name: 'Harbor Office', aliases: ['office'], description: 'Card.'),
    ]);

    final rows = await copier.rowsFor(campaignId, ['npc-c'], userName: 'Ari');

    final merged = placesIn(rows).single;
    expect(merged.id, known.id);
    expect(merged.aliases, ['office']);
    expect(merged.description, 'Typed in.');
    expect(merged.visibility, Visibility.player);
    expect(
        (await EngineStateStore(database).locations(campaignId)), hasLength(1));
  });
}
