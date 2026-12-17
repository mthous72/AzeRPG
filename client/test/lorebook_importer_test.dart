// Importing a lorebook file into a campaign (#357): reading the file, its
// places and lore saved with the source `lorebook`, re-importing it, and the
// files that are refused.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/card_import/lorebook_reader.dart';
import 'package:azerpg_client/services/characters/lorebook_review.dart';
import 'package:azerpg_client/services/diagnostic_logger.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/places/lorebook_importer.dart';
import 'package:flutter_test/flutter_test.dart';

import 'engine/support.dart' show TestEnv;
import 'support/campaign_rows.dart';
import 'support/memory_database.dart';

const campaignId = 'c';
const fixture = '../fixtures/lorebooks/world_info_saltmere.json';

Uint8List bytesOf(Object? json) =>
    Uint8List.fromList(utf8.encode(json is String ? json : jsonEncode(json)));

/// The fixture's entries: Saltmere 0, The Lantern Inn 1, The Brine Guild 2,
/// The Long Storm 3, Drowned Isle 4.
LorebookFile saltmere() => LorebookImporter.read(
  File(fixture).readAsBytesSync(),
  fileName: 'world_info_saltmere.json',
);

const choices = {
  0: LorebookChoice.place,
  1: LorebookChoice.place,
  2: LorebookChoice.lore,
  3: LorebookChoice.lore,
  4: LorebookChoice.skip,
};

void main() {
  group('fixtures', () {
    final files = Directory('../fixtures/lorebooks')
        .listSync()
        .whereType<File>()
        .where(
          (file) =>
              file.path.endsWith('.json') &&
              !file.path.endsWith('.expected.json'),
        )
        .toList();

    test('there is at least one', () => expect(files, isNotEmpty));

    for (final file in files) {
      final name = file.uri.pathSegments.last;
      test(name, () {
        final expected = jsonDecode(
          File('${file.path}.expected.json').readAsStringSync(),
        ) as Map<String, dynamic>;
        final book = LorebookImporter.read(
          file.readAsBytesSync(),
          fileName: name,
        );
        expect({
          'name': book.name,
          'shape': book.read.shape.name,
          'entries': [
            for (final entry in book.read.reviewable)
              {
                'name': entry.name,
                'keys': entry.keys,
                'content': entry.content,
                'constant': entry.constant,
              },
          ],
          'disabled': book.read.disabled,
          'unnamed': book.read.unnamed,
          'over_limit': book.read.overLimit,
        }, expected);
      });
    }
  });

  group('read', () {
    test('a card book reads as the World Info file does', () {
      final book = LorebookImporter.read(
        bytesOf({
          'name': 'Harbor lore',
          'entries': [
            {
              'keys': ['Saltmere'],
              'name': 'Saltmere',
              'content': 'A town.',
              'enabled': true,
            },
          ],
        }),
        fileName: 'book.json',
      );
      expect(book.name, 'Harbor lore');
      expect(book.read.shape, LorebookShape.embedded);
      expect(book.read.reviewable.single.name, 'Saltmere');
    });

    test('a byte order mark is ignored', () {
      final book = LorebookImporter.read(
        Uint8List.fromList([
          0xEF,
          0xBB,
          0xBF,
          ...utf8.encode(
            jsonEncode({
              'entries': {
                '0': {
                  'key': ['Saltmere'],
                  'content': 'A town.',
                },
              },
            }),
          ),
        ]),
        fileName: r'C:\books\harbor.json',
      );
      expect(book.name, 'harbor');
      expect(book.read.reviewable.single.name, 'Saltmere');
    });

    test('reads up to 500 entries and counts the rest', () {
      final book = LorebookImporter.read(
        bytesOf({
          'entries': {
            for (var i = 0; i < 600; i++)
              '$i': {
                'key': ['Place $i'],
                'content': 'Entry $i.',
              },
          },
        }),
        fileName: 'big.json',
      );
      expect(book.read.entries, hasLength(maxLorebookFileEntries));
      expect(book.read.overLimit, 100);
      expect(
        lorebookSkippedMessage(book.read),
        '100 lorebook entries beyond the first 500 were skipped.',
      );
    });

    test('a card still reads at most 100 entries', () {
      final read = readLorebook({
        'entries': [
          for (var i = 0; i < 120; i++)
            {
              'keys': ['Place $i'],
            },
        ],
      });
      expect(read.entries, hasLength(maxLorebookEntries));
      expect(read.overLimit, 20);
    });

    void refused(Uint8List bytes, String code, Matcher message) => expect(
      () => LorebookImporter.read(bytes, fileName: 'x.json'),
      throwsA(
        isA<LorebookImportException>()
            .having((error) => error.code, 'code', code)
            .having((error) => error.message, 'message', message),
      ),
    );

    test('a file over 5 MB is refused', () {
      refused(
        Uint8List(maxLorebookFileBytes + 1),
        LorebookImportException.tooLarge,
        contains('up to 5 MB'),
      );
    });

    test('a file that is not JSON is refused', () {
      refused(
        bytesOf('not json {'),
        LorebookImportException.unreadable,
        contains('not a lorebook'),
      );
      refused(
        Uint8List.fromList([0xFF, 0xFE, 0x00]),
        LorebookImportException.unreadable,
        contains('not a lorebook'),
      );
    });

    test('JSON that is not a lorebook is refused', () {
      refused(
        bytesOf([1, 2]),
        LorebookImportException.unreadable,
        contains('not a lorebook'),
      );
      refused(
        bytesOf({'name': 'Ari'}),
        LorebookImportException.unreadable,
        contains('not a lorebook'),
      );
      refused(
        bytesOf({'entries': 'none'}),
        LorebookImportException.unreadable,
        contains('not a lorebook'),
      );
    });

    test('a lorebook with no entries to review is refused', () {
      refused(
        bytesOf({'entries': <String, dynamic>{}}),
        LorebookImportException.empty,
        equals('This lorebook has no entries to import.'),
      );
      refused(
        bytesOf({
          'entries': {
            '0': {
              'key': ['Cave'],
              'disable': true,
            },
          },
        }),
        LorebookImportException.empty,
        equals(
          'This lorebook has no entries to import. 1 lorebook entry '
          'was skipped: 1 disabled.',
        ),
      );
    });
  });

  group('keep', () {
    late MemoryDatabase database;
    late List<DiagnosticRecord> logs;
    late LorebookImporter importer;
    late EngineStateStore state;

    setUp(() async {
      database = MemoryDatabase();
      logs = [];
      importer = LorebookImporter(
        database,
        logger: DiagnosticLogger(sink: logs.add),
        env: TestEnv(),
      );
      state = EngineStateStore(database);
      await saveCampaignRows(database, campaignId);
    });

    Future<List<Location>> places() => state.locations(campaignId);
    Future<List<CampaignFact>> lore() async => [
      for (final fact in await state.campaignFacts(campaignId))
        if (fact.lore != null) fact,
    ];

    test('saves places and lore with the source lorebook', () async {
      final result = await importer.keep(
        campaignId,
        saltmere(),
        const LorebookReview(choices: choices, showAll: false),
      );

      expect(result.placesCreated, 2);
      expect(result.loreCreated, 2);
      final saved = await places();
      expect(saved.map((place) => place.name), ['Saltmere', 'The Lantern Inn']);
      final town = saved.first;
      expect(town.source, LocationSource.lorebook);
      expect(town.playerVisible, isFalse);
      expect(town.aliases, ['the harbor town']);
      // {{user}} is the player character's name; {{char}} stays.
      expect(
        town.description,
        'A fishing town of grey stone where Ari first came ashore.',
      );
      expect(saved[1].description, contains('owes {{char}} a favour'));

      final facts = await lore();
      expect(
        facts.map((fact) => fact.lore!.entry),
        containsAll(['The Brine Guild', 'The Long Storm']),
      );
      for (final fact in facts) {
        expect(fact.lore!.source, LoreSource.lorebook);
        expect(fact.lore!.characterId, isNull);
      }
      final storm = facts.singleWhere(
        (fact) => fact.lore!.entry == 'The Long Storm',
      );
      expect(storm.pinned, isTrue);
      expect((storm.record as WorldFact).visibility, Visibility.player);
      final guild = facts.singleWhere(
        (fact) => fact.lore!.entry == 'The Brine Guild',
      );
      expect(guild.pinned, isFalse);
      expect(
        (guild.record as WorldFact).statement,
        'The Brine Guild: The salt merchants who run Saltmere.',
      );
    });

    test('Show places from the start shows the new places', () async {
      await importer.keep(
        campaignId,
        saltmere(),
        const LorebookReview(choices: choices, showAll: true),
      );
      expect((await places()).every((place) => place.playerVisible), isTrue);
    });

    test('importing again adds nothing twice', () async {
      const review = LorebookReview(choices: choices, showAll: false);
      await importer.keep(campaignId, saltmere(), review);
      final again = await importer.keep(campaignId, saltmere(), review);

      expect(again.changed, isFalse);
      expect(await places(), hasLength(2));
      expect(await lore(), hasLength(2));
    });

    test(
      'importing again updates lore and only adds aliases to places',
      () async {
        await importer.keep(
          campaignId,
          saltmere(),
          const LorebookReview(choices: choices, showAll: false),
        );
        final changed = LorebookImporter.read(
          bytesOf({
            'entries': {
              '0': {
                'key': ['Saltmere', 'Salt Harbor'],
                'comment': 'Saltmere',
                'content': 'A different description.',
              },
              '1': {
                'key': ['Brine Guild'],
                'comment': 'The Brine Guild',
                'content': 'The merchants lost the town.',
              },
            },
          }),
          fileName: 'world_info_saltmere.json',
        );
        final result = await importer.keep(
          campaignId,
          changed,
          const LorebookReview(
            choices: {0: LorebookChoice.place, 1: LorebookChoice.lore},
            showAll: true,
          ),
        );

        expect(result.placesCreated, 0);
        expect(result.placesMerged, 1);
        expect(result.loreUpdated, 1);
        final town = (await places()).first;
        expect(town.aliases, containsAll(['the harbor town', 'Salt Harbor']));
        expect(town.description, startsWith('A fishing town'));
        expect(town.playerVisible, isFalse);
        final guild = (await lore()).singleWhere(
          (fact) => fact.lore!.entry == 'The Brine Guild',
        );
        expect(
          (guild.record as WorldFact).statement,
          'The Brine Guild: The merchants lost the town.',
        );
      },
    );

    test('a card lore entry of the same name is kept as it is', () async {
      final card = applyImportedLore(campaignId, [
        (
          entry: 'The Brine Guild',
          keys: const [],
          content: 'From the card.',
          constant: false,
          characterId: 'npc-c',
        ),
      ], env: TestEnv());
      await database.put(
        EngineStateStore.campaignFactRow(card.facts.single).table,
        EngineStateStore.campaignFactRow(card.facts.single).id,
        EngineStateStore.campaignFactRow(card.facts.single).payload,
      );

      await importer.keep(
        campaignId,
        saltmere(),
        const LorebookReview(choices: choices, showAll: false),
      );

      final guild = (await lore()).singleWhere(
        (fact) => fact.lore!.entry == 'The Brine Guild',
      );
      expect(guild.lore!.source, LoreSource.card);
      expect((guild.record as WorldFact).statement, contains('From the card'));
    });

    test('logs counts only', () async {
      await importer.keep(
        campaignId,
        saltmere(),
        const LorebookReview(choices: choices, showAll: false),
      );
      final event = logs.single.fields;
      expect(event['event'], lorebookImportedEvent);
      const counted = {
        'shape': 'worldInfo',
        'entries': 7,
        'over_limit': 0,
        'places': 2,
        'places_created': 2,
        'places_merged': 0,
        'places_unchanged': 0,
        'places_rejected': 0,
        'aliases_dropped': 0,
        'lore': 2,
        'lore_created': 2,
        'lore_updated': 0,
        'lore_unchanged': 0,
        'lore_kept': 0,
        'lore_rejected': 0,
      };
      expect({for (final key in counted.keys) key: event[key]}, counted);
      // Counts only: no names or descriptions.
      expect(event.values.whereType<String>().toSet(), {
        'info',
        'azerpg.client',
        lorebookImportedEvent,
        'worldInfo',
      });
    });

    test('a campaign not on this device is refused', () {
      expect(
        () => importer.keep(
          'missing',
          saltmere(),
          const LorebookReview(choices: choices, showAll: false),
        ),
        throwsA(
          isA<LorebookImportException>().having(
            (error) => error.code,
            'code',
            LorebookImportException.campaignNotFound,
          ),
        ),
      );
    });
  });

  group('earlierChoices', () {
    late MemoryDatabase database;
    late LorebookImporter importer;

    setUp(() async {
      database = MemoryDatabase();
      importer = LorebookImporter(database, env: TestEnv());
      await saveCampaignRows(database, campaignId);
    });

    test('null before any lorebook import', () async {
      expect(
        await importer.earlierChoices(campaignId, saltmere().read),
        isNull,
      );
    });

    test('restores the choices of an earlier import', () async {
      await importer.keep(
        campaignId,
        saltmere(),
        const LorebookReview(choices: choices, showAll: false),
      );
      expect(
        await importer.earlierChoices(campaignId, saltmere().read),
        choices,
      );
    });
  });
}
