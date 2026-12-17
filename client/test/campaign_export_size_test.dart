// Exports stay importable (#552): an export carries each campaign's latest
// snapshots only, and never returns a file larger than the import accepts.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:azerpg_client/engine/engine.dart' as engine;
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_database_api.dart';
import 'package:azerpg_client/services/portable/campaign_bundle.dart';
import 'package:azerpg_client/services/portable/campaign_porter.dart';
import 'package:flutter_test/flutter_test.dart';

import 'campaign_portability_test.dart' show seedCampaign, snapshotTime;
import 'support/app_storage.dart';
import 'support/long_campaign.dart';
import 'support/memory_database.dart';

const _limit = CampaignPorter.exportedSnapshots;

/// The snapshot sequences of [campaign] in a bundle.
List<int> _sequences(BundledCampaign campaign) => [
  for (final snapshot in campaign.snapshots) snapshot['sequence'] as int,
];

/// Imports [bytes] into [db] with the suggested choices, or [choices].
Future<void> _import(
  LocalDatabaseApi db,
  Uint8List bytes, {
  Map<String, ImportChoice> choices = const {},
}) async {
  final porter = CampaignPorter(db);
  await porter.apply(
    await porter.plan(CampaignBundle.decode(bytes)),
    choices: choices,
  );
}

/// Gives each snapshot of campaign [id], as [seedCampaign] saved it, the
/// player character's hit points at that turn: its sequence. A restore to
/// a snapshot puts them back, so a test can tell which one was restored.
Future<void> _giveSnapshotsHitPoints(MemoryDatabase db, String id) async {
  for (final snapshot in await db.listCampaignItems('snapshots', id)) {
    final sequence = snapshot['sequence'] as int;
    await db.put('snapshots', snapshot['id'] as String, {
      ...snapshot,
      'state': SnapshotState(
        mechanicalStates: [
          EngineStateStore.mechanicalStateRow(
            id,
            '$id-pc',
            _hitPoints(sequence),
          ).payload,
        ],
      ).toJson(),
    });
  }
}

engine.MechanicalState _hitPoints(int current) =>
    engine.MechanicalState.validate({
      'hit_points_current': current,
      'hit_points_maximum': 500,
    });

Future<int?> _hitPointsOf(LocalDatabaseApi db, String id) async =>
    (await EngineStateStore(
          db,
        ).mechanicalState(id, '$id-pc'))?.json['hit_points_current']
        as int?;

void main() {
  useIsolatedAppStorage();

  late MemoryDatabase phone;
  late MemoryDatabase desktop;

  setUp(() {
    phone = MemoryDatabase();
    desktop = MemoryDatabase();
  });

  group('latest snapshots', () {
    test('a campaign with more than the limit exports every turn and only '
        'its latest snapshots', () async {
      await seedCampaign(phone, 'c1', turns: _limit + 5);

      final export = await CampaignPorter(phone).exportFile(['c1']);

      final campaign = CampaignBundle.decode(export.bytes).campaigns.single;
      expect(campaign.turns, hasLength(_limit + 5));
      expect(_sequences(campaign), [for (var i = 6; i <= _limit + 5; i++) i]);
      expect(export.snapshotsLeftOut, 5);
      expect(export.restorePointsLeftOut, isTrue);
    });

    test('a campaign within the limit exports all its snapshots', () async {
      await seedCampaign(phone, 'c1', turns: _limit);

      final export = await CampaignPorter(phone).exportFile(['c1']);

      final campaign = CampaignBundle.decode(export.bytes).campaigns.single;
      expect(_sequences(campaign), [for (var i = 1; i <= _limit; i++) i]);
      expect(export.restorePointsLeftOut, isFalse);
    });

    test('export all keeps each campaign\'s latest snapshots', () async {
      await seedCampaign(phone, 'c1', turns: _limit + 3);
      await seedCampaign(phone, 'c2', turns: 4, prefix: 'u', title: 'Short');

      final export = await CampaignPorter(phone).exportFile(['c1', 'c2']);

      final [long, short] = CampaignBundle.decode(export.bytes).campaigns;
      expect(_sequences(long), [for (var i = 4; i <= _limit + 3; i++) i]);
      expect(_sequences(short), [1, 2, 3, 4]);
      expect(export.snapshotsLeftOut, 3);
    });

    test('an imported campaign restores to each snapshot it has', () async {
      await seedCampaign(phone, 'c1', turns: _limit + 5);
      await _giveSnapshotsHitPoints(phone, 'c1');
      await _import(desktop, await CampaignPorter(phone).export(['c1']));
      final store = LocalCampaignStore.fromDatabase(desktop);
      // The file's snapshots are whole; the device keeps all but the latest
      // as changes (#564).
      final stored = await desktop.listCampaignItems('snapshots', 'c1')
        ..sort(
          (a, b) => (a['sequence'] as int).compareTo(b['sequence'] as int),
        );
      expect(
        [for (final s in stored) s.containsKey('changes')],
        [for (var i = 0; i < stored.length; i++) i < stored.length - 1],
      );

      final offered = await store.listSnapshots('c1');
      final sequences = [for (final s in offered) s.sequence];
      expect(sequences, [
        for (var i = 6; i <= _limit + 5; i++) i,
      ], reason: 'restore offers only the snapshots the file had');
      // Newest first, so each restore leaves the earlier ones to try.
      for (final snapshot in offered.reversed) {
        await store.restoreSnapshot(campaignId: 'c1', snapshotId: snapshot.id);
        final turns = await desktop.listCampaignItems('turns', 'c1');
        expect(turns, hasLength(snapshot.sequence));
        expect(await _hitPointsOf(desktop, 'c1'), snapshot.sequence);
        expect(
          [for (final s in await store.listSnapshots('c1')) s.sequence],
          [for (var i = 6; i <= snapshot.sequence; i++) i],
        );
      }
    });

    test('a merge keeps the device\'s own earlier snapshots', () async {
      await seedCampaign(phone, 'c1', turns: _limit + 5);
      await seedCampaign(desktop, 'c1', turns: 10);

      await _import(
        desktop,
        await CampaignPorter(phone).export(['c1']),
        choices: {'c1': ImportChoice.merge},
      );

      expect(
        await desktop.listCampaignItems('turns', 'c1'),
        hasLength(_limit + 5),
      );
      expect(
        [
          for (final s in await desktop.listCampaignItems('snapshots', 'c1'))
            s['sequence'],
        ],
        [for (var i = 1; i <= _limit + 5; i++) i],
      );
    });

    test('a replace keeps only the imported snapshots', () async {
      await seedCampaign(phone, 'c1', turns: _limit + 5);
      await seedCampaign(desktop, 'c1', turns: 10);

      await _import(
        desktop,
        await CampaignPorter(phone).export(['c1']),
        choices: {'c1': ImportChoice.replace},
      );

      expect(
        [
          for (final s in await desktop.listCampaignItems('snapshots', 'c1'))
            s['sequence'],
        ],
        [for (var i = 6; i <= _limit + 5; i++) i],
      );
    });
  });

  group('size check', () {
    test('an export over the limit is refused with a message', () async {
      await seedCampaign(phone, 'c1');
      final size = (await CampaignPorter(phone).export(['c1'])).length;

      // At the limit it is written; one byte over, it is not.
      expect(
        await CampaignPorter(phone, maxBytes: size).export(['c1']),
        hasLength(size),
      );
      await expectLater(
        CampaignPorter(phone, maxBytes: size - 1).exportFile(['c1']),
        throwsA(
          isA<BundleException>().having(
            (e) => e.message,
            'message',
            allOf(
              startsWith('This campaign is too large to export'),
              isNot(contains('one at a time')),
            ),
          ),
        ),
      );
    });

    test('export all over the limit suggests one campaign at a time', () async {
      await seedCampaign(phone, 'c1');
      await seedCampaign(phone, 'c2', prefix: 'u', title: 'Second');

      await expectLater(
        CampaignPorter(phone, maxBytes: 1000).exportFile(['c1', 'c2']),
        throwsA(
          isA<BundleException>().having(
            (e) => e.message,
            'message',
            allOf(
              startsWith('These campaigns are too large to export'),
              contains('the limit is 1 KB'),
              endsWith('Export them one at a time.'),
            ),
          ),
        ),
      );
    });
  });

  group('a long campaign', () {
    test(
      'of about 400 turns exports a file that imports back with every '
      'turn, its current state and its latest snapshots',
      () async {
        const turns = 400;
        final generated = _LongGeneratedCampaign(turns);
        generated.seed(phone);
        // Every snapshot, as exports before #552 wrote them, would make a file
        // the import refuses.
        expect(
          generated.allSnapshotBytes(phone),
          greaterThan(CampaignBundle.maxBytes),
        );

        final export = await CampaignPorter(phone).exportFile(['c1']);

        expect(export.bytes.length, lessThanOrEqualTo(CampaignBundle.maxBytes));
        expect(export.snapshotsLeftOut, turns - _limit);
        final campaign = CampaignBundle.decode(export.bytes).campaigns.single;
        expect(_sequences(campaign), [
          for (var i = turns - _limit + 1; i <= turns; i++) i,
        ]);

        await _import(desktop, export.bytes);
        expect(
          await desktop.listCampaignItems('turns', 'c1'),
          hasLength(turns),
        );
        final facts = await EngineStateStore(desktop).campaignFacts('c1');
        expect(facts, hasLength(turns), reason: 'the current state');
        expect(await _hitPointsOf(desktop, 'c1'), turns);
        // The earliest snapshot the file has restores.
        final store = LocalCampaignStore.fromDatabase(desktop);
        final earliest = (await store.listSnapshots('c1')).first;
        expect(earliest.sequence, turns - _limit + 1);
        await store.restoreSnapshot(campaignId: 'c1', snapshotId: earliest.id);
        expect(
          await desktop.listCampaignItems('turns', 'c1'),
          hasLength(earliest.sequence),
        );
        expect(
          await EngineStateStore(desktop).campaignFacts('c1'),
          hasLength(earliest.sequence),
        );
        expect(await _hitPointsOf(desktop, 'c1'), earliest.sequence);
      },
      // About 90 MB of snapshot JSON is measured and a 10 MB file built,
      // read and imported: slower than most tests on a loaded machine.
      timeout: const Timeout(Duration(minutes: 3)),
    );

    test('the fixture bundle still round-trips', () async {
      final bytes = File(
        '${LongCampaign.directory.path}/long-campaign.azerpg.json',
      ).readAsBytesSync();
      final fixture = CampaignBundle.decode(bytes).campaigns.single;
      // Written before #552, with a snapshot of every turn.
      expect(_sequences(fixture), [
        for (var i = 1; i <= fixture.turns.length; i++) i,
      ]);

      await _import(phone, bytes);
      final export = await CampaignPorter(phone).exportFile([fixture.id]);
      final again = CampaignBundle.decode(export.bytes).campaigns.single;

      expect(canonicalJson(again.campaign), canonicalJson(fixture.campaign));
      expect(
        canonicalJson(again.characters),
        canonicalJson(fixture.characters),
      );
      expect(canonicalJson(again.turns), canonicalJson(fixture.turns));
      expect(canonicalJson(again.recap), canonicalJson(fixture.recap));
      expect(
        canonicalJson(again.engineState.toJson()),
        canonicalJson(fixture.engineState.toJson()),
      );
      expect(
        canonicalJson(again.snapshots),
        canonicalJson(
          fixture.snapshots.sublist(fixture.snapshots.length - _limit),
        ),
      );
      expect(export.snapshotsLeftOut, fixture.snapshots.length - _limit);

      await _import(desktop, export.bytes);
      expect(
        await desktop.listCampaignItems('turns', fixture.id),
        hasLength(fixture.turns.length),
      );
    });
  });
}

/// A generated campaign `c1` of [turns] turns whose engine state grows by
/// about 1 KB a turn, as a played one does (#552): one memory a turn, and
/// the player character's hit points at the turn's sequence. Each turn's
/// snapshot keeps the state as it was after that turn.
class _LongGeneratedCampaign {
  _LongGeneratedCampaign(this.turns);

  final int turns;

  static const id = 'c1';
  static final _detail = 'A detail the story may need later. ' * 26;

  /// Writes the campaign into [db]'s tables directly, so every snapshot
  /// shares the fact rows instead of copying them: the test then needs a
  /// few MB rather than the hundreds that 400 copies of growing state
  /// would take.
  void seed(MemoryDatabase db) {
    void put(String table, String rowId, Map<String, dynamic> payload) =>
        (db.tables[table] ??= {})[rowId] = payload;

    put('characters', '$id-pc', {
      'id': '$id-pc',
      'name': 'Mara',
      'role': 'user',
    });
    put('characters', '$id-npc', {
      'id': '$id-npc',
      'name': 'Oren',
      'role': 'npc',
    });
    put('campaigns', id, {
      'id': id,
      'title': 'The Long Road',
      'user_character_id': '$id-pc',
      'primary_npc_id': '$id-npc',
    });
    final facts = <Map<String, dynamic>>[];
    for (var sequence = 1; sequence <= turns; sequence++) {
      final turnId = '$id-t$sequence';
      put('turns', turnId, {
        'id': turnId,
        'campaign_id': id,
        'sequence': sequence,
        'player_input': 'I take step $sequence of the road.',
        'narration': 'Step $sequence. ${'The road goes on. ' * 40}',
      });
      final fact = EngineStateStore.campaignFactRow(
        engine.CampaignFact.memory(
          id,
          '$id-npc',
          engine.Memory.validate({
            'id': '00000000-0000-4000-8000-${'$sequence'.padLeft(12, '0')}',
            'content': 'Turn $sequence. $_detail',
            'visibility': 'player',
            'source_turn_id': turnId,
            'created_at': snapshotTime(sequence),
          }),
        ),
      ).payload;
      facts.add(fact);
      put(EngineTables.campaignFacts, fact['id'] as String, fact);
      final hitPoints = EngineStateStore.mechanicalStateRow(
        id,
        '$id-pc',
        _hitPoints(sequence),
      ).payload;
      put(EngineTables.mechanicalStates, hitPoints['id'] as String, hitPoints);
      put('snapshots', 'snapshot-$turnId', {
        'id': 'snapshot-$turnId',
        'campaign_id': id,
        'sequence': sequence,
        'created_at': snapshotTime(sequence),
        'state': SnapshotState(
          mechanicalStates: [hitPoints],
          campaignFacts: facts.sublist(0, sequence),
        ).toJson(),
      });
    }
  }

  /// The JSON size of every snapshot [seed] wrote, encoded one at a time.
  int allSnapshotBytes(MemoryDatabase db) => [
    for (final snapshot in db.tables['snapshots']!.values)
      utf8.encode(jsonEncode(snapshot)).length,
  ].fold(0, (sum, size) => sum + size);
}
