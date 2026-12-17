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
  Map<String, dynamic> character,
  List<CardPlace> places, {
  bool showAll = false,
}) => {
  ...character,
  'extensions': {
    lorebookReviewKey: StoredLorebookReview(
      reviewedAt: '2026-12-12T10:00:00Z',
      showAll: showAll,
      places: places,
    ).toJson(),
  },
};

void main() {
  late MemoryDatabase database;
  late List<DiagnosticRecord> logs;
  late CardPlacesCopier copier;

  setUp(() async {
    database = MemoryDatabase();
    logs = [];
    copier = CardPlacesCopier(
      database,
      logger: DiagnosticLogger(sink: logs.add),
      env: TestEnv(),
    );
    await saveCampaignRows(database, campaignId);
  });

  Future<void> give(
    String id,
    List<CardPlace> places, {
    bool showAll = false,
  }) async {
    final row = (await database.get('characters', id))!;
    await database.put(
      'characters',
      id,
      withPlaces(row, places, showAll: showAll),
    );
  }

  List<Location> placesIn(List<LocalRow> rows) => [
    for (final row in rows) ?LocationRows.read(row.payload),
  ];

  test('entries kept as characters (#785) add no places or lore', () async {
    final row = (await database.get('characters', 'npc-c'))!;
    await database.put('characters', 'npc-c', {
      ...row,
      'extensions': {
        lorebookReviewKey: const StoredLorebookReview(
          reviewedAt: '2026-12-12T10:00:00Z',
          showAll: true,
          places: [],
          lore: [],
          characters: [CardPlace(name: 'Mara', description: 'A smith.')],
        ).toJson(),
      },
    });

    final rows = await copier.rowsFor(
      campaignId,
      ['npc-c'],
      userName: 'Ari',
      newCampaign: true,
    );

    expect(rows, isEmpty);
  });

  test('fills the card macros and cuts the result to fit', () async {
    await give('npc-c', [
      CardPlace(
        name: "{{char}}'s Boat",
        aliases: ['<BOT> boat'],
        description: '{{user}} rows it. ${'x' * 2000}',
      ),
    ]);

    final rows = await copier.rowsFor(
      campaignId,
      ['npc-c'],
      userName: 'Ari',
      newCampaign: true,
    );

    final boat = placesIn(rows).single;
    expect(boat.name, "Edrin's Boat");
    expect(boat.aliases, ['Edrin boat']);
    expect(boat.description, startsWith('Ari rows it. '));
    expect(boat.description, hasLength(2000));
    expect(rows.single.table, EngineTables.locations);
    expect(rows.single.id, '$campaignId:${boat.id}');
  });

  test(
    'the player, the primary NPC and the others add places in order',
    () async {
      await database.put('characters', 'bram', {
        'id': 'bram',
        'name': 'Bram',
        'role': 'npc',
        'description': 'A fisher.',
      });
      await give('user-c', [const CardPlace(name: 'Courier Post')]);
      await give('npc-c', [
        const CardPlace(
          name: 'Harbor Office',
          description: 'Edrin works here.',
        ),
        const CardPlace(name: 'courier post', aliases: ['the post']),
      ]);
      await give('bram', [const CardPlace(name: 'Net Shed')], showAll: true);

      final rows = await copier.rowsFor(
        campaignId,
        ['user-c', 'npc-c', 'bram'],
        userName: 'Ari',
        newCampaign: true,
      );

      final places = placesIn(rows);
      expect(
        [for (final place in places) place.name],
        ['Courier Post', 'Harbor Office', 'Net Shed'],
      );
      expect(places.first.aliases, ['the post']);
      expect(
        [for (final place in places) place.visibility],
        [Visibility.director, Visibility.director, Visibility.player],
      );
      expect(
        places.every((place) => place.source == LocationSource.card),
        isTrue,
      );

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
      expect(event.values.whereType<String>().toSet(), {
        'info',
        'azerpg.client',
        cardPlacesCopiedEvent,
      });
    },
  );

  test('characters without a review add nothing and log nothing', () async {
    await database.put('characters', 'odd', {
      'id': 'odd',
      'name': 'Odd',
      'role': 'npc',
      'extensions': {lorebookReviewKey: 'not a review'},
    });

    final rows = await copier.rowsFor(campaignId, [
      'user-c',
      'npc-c',
      'odd',
      'missing',
    ], userName: 'Ari');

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
    await database.applyChanges(
      LocalChanges(rows: [LocationRows.of(campaignId, known)]),
    );
    await give('npc-c', [
      const CardPlace(
        name: 'Harbor Office',
        aliases: ['office'],
        description: 'Card.',
      ),
    ]);

    final rows = await copier.rowsFor(campaignId, ['npc-c'], userName: 'Ari');

    final merged = placesIn(rows).single;
    expect(merged.id, known.id);
    expect(merged.aliases, ['office']);
    expect(merged.description, 'Typed in.');
    expect(merged.visibility, Visibility.player);
    expect(
      (await EngineStateStore(database).locations(campaignId)),
      hasLength(1),
    );
  });

  group('lore (#474)', () {
    Future<void> giveLore(
      String id,
      List<CardLore> lore, {
      List<CardPlace> places = const [],
    }) async {
      final row = (await database.get('characters', id))!;
      await database.put('characters', id, {
        ...row,
        'extensions': {
          lorebookReviewKey: StoredLorebookReview(
            reviewedAt: '2026-12-12T10:00:00Z',
            showAll: false,
            places: places,
            lore: lore,
          ).toJson(),
        },
      });
    }

    List<CampaignFact> factsIn(List<LocalRow> rows) => [
      for (final row in rows)
        if (row.table == EngineTables.campaignFacts)
          CampaignFact.read(row.payload),
    ];

    test('is copied with the macros filled and its owner set', () async {
      await giveLore(
        'npc-c',
        [
          CardLore(
            name: "{{char}}'s Debt",
            keys: ['<BOT> owes'],
            content: '{{user}} knows of it. ${'x' * 2000}',
          ),
          const CardLore(
            name: 'The Great Flood',
            content: 'It drowned.',
            constant: true,
          ),
        ],
        places: [const CardPlace(name: 'Harbor Office')],
      );

      final rows = await copier.rowsFor(
        campaignId,
        ['npc-c'],
        userName: 'Ari',
        newCampaign: true,
      );

      expect(
        [for (final row in rows) row.table],
        [
          EngineTables.locations,
          EngineTables.campaignFacts,
          EngineTables.campaignFacts,
        ],
      );
      final [debt, flood] = factsIn(rows);
      expect(debt.lore!.entry, "Edrin's Debt");
      expect(debt.lore!.keys, ['Edrin owes']);
      expect(debt.lore!.characterId, 'npc-c');
      expect(debt.lore!.source, LoreSource.card);
      final statement = (debt.record as WorldFact).statement;
      expect(statement, startsWith("Edrin's Debt: Ari knows of it. "));
      expect(statement, hasLength(2000));
      expect(debt.playerVisible, isFalse);
      expect(debt.pinned, isFalse);
      expect(flood.playerVisible, isTrue);
      expect(flood.pinned, isTrue);
      expect(rows.last.id, '$campaignId:${flood.id}');

      final event = logs.singleWhere(
        (record) => record.fields['event'] == cardLoreCopiedEvent,
      );
      expect(event.fields['characters'], 1);
      expect(event.fields['entries'], 2);
      expect(event.fields['created'], 2);
      expect(event.fields['pinned'], 1);
      // Counts only: no names or text.
      expect(event.fields.values.whereType<String>().toSet(), {
        'info',
        'azerpg.client',
        cardLoreCopiedEvent,
      });
    });

    test(
      'a character with only lore adds it, and no places are logged',
      () async {
        await giveLore('npc-c', [const CardLore(name: 'Ilsa')]);

        final rows = await copier.rowsFor(
          campaignId,
          ['npc-c'],
          userName: 'Ari',
          newCampaign: true,
        );

        expect(factsIn(rows), hasLength(1));
        expect(rows, hasLength(1));
        expect(
          [for (final record in logs) record.fields['event']],
          [cardLoreCopiedEvent],
        );
      },
    );

    test('a second copy updates the facts instead of adding more', () async {
      await giveLore('npc-c', [
        const CardLore(name: 'Ilsa', keys: ['the captain'], content: 'Old.'),
        const CardLore(name: 'The Tidewardens', content: 'Same.'),
      ]);
      await database.applyChanges(
        LocalChanges(
          rows: await copier.rowsFor(campaignId, ['npc-c'], userName: 'Ari'),
        ),
      );
      final first = await EngineStateStore(database).campaignFacts(campaignId);
      expect(first, hasLength(2));

      await giveLore('npc-c', [
        const CardLore(name: 'ilsa', keys: ['the captain'], content: 'New.'),
        const CardLore(name: 'The Tidewardens', content: 'Same.'),
      ]);
      final rows = await copier.rowsFor(campaignId, ['npc-c'], userName: 'Ari');
      await database.applyChanges(LocalChanges(rows: rows));

      final updated = factsIn(rows).single;
      expect(updated.id, first.first.id);
      expect((updated.record as WorldFact).statement, 'ilsa: New.');
      expect(
        await EngineStateStore(database).campaignFacts(campaignId),
        hasLength(2),
      );
      final event = logs.last.fields;
      expect(event['updated'], 1);
      expect(event['unchanged'], 1);
    });

    test(
      "another character's entry of the same name is kept as it is",
      () async {
        await database.put('characters', 'bram', {
          'id': 'bram',
          'name': 'Bram',
          'role': 'npc',
          'description': 'A fisher.',
        });
        await giveLore('npc-c', [const CardLore(name: 'Ilsa', content: 'A.')]);
        await giveLore('bram', [const CardLore(name: 'Ilsa', content: 'B.')]);

        final rows = await copier.rowsFor(
          campaignId,
          ['npc-c', 'bram'],
          userName: 'Ari',
          newCampaign: true,
        );

        final fact = factsIn(rows).single;
        expect(fact.lore!.characterId, 'npc-c');
        expect((fact.record as WorldFact).statement, 'Ilsa: A.');
        final event = logs.single.fields;
        expect(event['characters'], 2);
        expect(event['kept'], 1);
      },
    );
  });
}
