// Snapshots kept as changes in bundles (#757): safety copies carry every
// restore point as the device keeps them, in format 11, and a file in that
// form imports and restores to each of them. Exports stay whole.
import 'dart:convert';
import 'dart:typed_data';

import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/local_database_api.dart';
import 'package:azerpg_client/services/portable/campaign_bundle.dart';
import 'package:azerpg_client/services/portable/campaign_porter.dart';
import 'package:azerpg_client/services/portable/safety_copies.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_storage.dart';
import 'support/long_campaign.dart';
import 'support/memory_database.dart';

/// The engine tables a restore writes back.
const _restoredTables = [
  EngineTables.outlines,
  EngineTables.npcStates,
  EngineTables.mechanicalStates,
  EngineTables.campaignFacts,
  EngineTables.locations,
];

/// [bytes] as a JSON document.
Map<String, dynamic> _document(Uint8List bytes) =>
    jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;

/// [content] as a file of format [version], with its checksum.
Uint8List _fileWith(Map<String, dynamic> content, int version) =>
    Uint8List.fromList(
      utf8.encode(
        jsonEncode({
          'format': CampaignBundle.format,
          'format_version': version,
          'database_schema': CampaignPorter.databaseSchema,
          'checksum': CampaignBundle.checksumOf(content),
          'content': content,
        }),
      ),
    );

/// The bytes [value] takes as JSON.
int _jsonBytes(Object? value) => utf8.encode(jsonEncode(value)).length;

/// Campaign [id]'s rows in [_restoredTables] and its turn count, to compare
/// two devices.
Future<String> _played(LocalDatabaseApi db, String id) async => canonicalJson({
  'turns': (await db.listCampaignItems('turns', id)).length,
  for (final table in _restoredTables)
    table: (await db.listCampaignItems(table, id))
      ..sort((a, b) => '${a['id']}'.compareTo('${b['id']}')),
});

void main() {
  useIsolatedAppStorage();

  final campaign = LongCampaign.load();
  late MemoryDatabase phone;

  setUp(() async {
    phone = MemoryDatabase();
    await campaign.playInto(phone);
  });

  test('a safety copy of the long campaign is about its latest state plus '
      'its changes, not a whole state per turn', () async {
    // One time for every export: a file holds when it was made, and a time
    // with no microseconds is written shorter (#1072).
    final time = DateTime.utc(2026);
    final porter = CampaignPorter(phone, clock: () => time);
    final compact = (await porter.exportFile(
      [campaign.id],
      allSnapshots: true,
      compactSnapshots: true,
    )).bytes;
    final whole = (await porter.exportFile([
      campaign.id,
    ], allSnapshots: true)).bytes;

    final snapshots =
        (((_document(compact)['content'] as Map<String, dynamic>)['campaigns']
                        as List)
                    .single
                as Map<String, dynamic>)['snapshots']
            as List;
    expect(
      snapshots,
      hasLength(
        (await phone.listCampaignItems('snapshots', campaign.id)).length,
      ),
      reason: 'every restore point the device has',
    );
    expect(snapshots.length, greaterThan(campaign.turns.length));
    final changes = [for (final s in snapshots) (s as Map)['changes']];
    expect(changes.last, isNull, reason: 'the latest stays whole');
    expect(changes.where((c) => c != null), hasLength(snapshots.length - 1));

    // The snapshots take what the latest state and the changes take, with
    // a little per snapshot for its ID, turn and time.
    final latestState = (snapshots.last as Map)['state'];
    final chain =
        _jsonBytes(latestState) +
        changes.fold<int>(0, (sum, c) => sum + (c == null ? 0 : _jsonBytes(c)));
    final snapshotBytes = _jsonBytes(snapshots);
    expect(snapshotBytes, lessThan(chain + snapshots.length * 200));
    // Whole, each snapshot carries the whole state.
    expect(
      whole.length - compact.length,
      greaterThan(snapshots.length ~/ 2 * _jsonBytes(latestState)),
    );

    // The safety copy is that file.
    final copies = SafetyCopies(phone, porter: porter);
    await copies.keep([campaign.id], SafetyCopyReason.restore);
    final [copy] = await copies.list();
    expect(copy.bytes, compact.length);
    expect(_document(compact)['format_version'], 11);
  });

  test('a file with snapshots as changes imports and restores to every '
      'snapshot it carries', () async {
    final bytes = (await CampaignPorter(phone).exportFile(
      [campaign.id],
      allSnapshots: true,
      compactSnapshots: true,
    )).bytes;
    final desktop = MemoryDatabase();
    final porter = CampaignPorter(desktop);
    await porter.apply(await porter.plan(CampaignBundle.decode(bytes)));

    final phoneStore = LocalCampaignStore.fromDatabase(phone);
    final desktopStore = LocalCampaignStore.fromDatabase(desktop);
    final offered = await desktopStore.listSnapshots(campaign.id);
    expect(
      [for (final s in offered) s.sequence],
      [for (final s in await phoneStore.listSnapshots(campaign.id)) s.sequence],
    );
    expect(offered.length, greaterThan(campaign.turns.length));

    // Newest first, so each restore leaves the earlier ones; each puts
    // back on the desktop what the same restore does on the phone.
    for (final snapshot in [
      ...offered,
    ]..sort((a, b) => b.sequence.compareTo(a.sequence))) {
      await desktopStore.restoreSnapshot(
        campaignId: campaign.id,
        snapshotId: snapshot.id,
      );
      await phoneStore.restoreSnapshot(
        campaignId: campaign.id,
        snapshotId: snapshot.id,
      );
      expect(
        await _played(desktop, campaign.id),
        await _played(phone, campaign.id),
        reason: 'restored to sequence ${snapshot.sequence}',
      );
    }
  });

  test('a file of snapshots as changes reads back whole', () async {
    final porter = CampaignPorter(phone);
    final compact = CampaignBundle.decode(
      (await porter.exportFile(
        [campaign.id],
        allSnapshots: true,
        compactSnapshots: true,
      )).bytes,
    );
    final whole = CampaignBundle.decode(
      (await porter.exportFile([campaign.id], allSnapshots: true)).bytes,
    );

    expect(
      canonicalJson(compact.campaigns.single.snapshots),
      canonicalJson(whole.campaigns.single.snapshots),
    );
  });

  test(
    'exports and backups stay whole, in the formats older apps read',
    () async {
      final porter = CampaignPorter(phone);
      final export = _document(await porter.export([campaign.id]));
      final backup = _document((await porter.backupFile()).bytes);

      expect(export['format_version'], CampaignBundle.campaignsFormatVersion);
      expect(backup['format_version'], CampaignBundle.backupFormatVersion);
      for (final document in [export, backup]) {
        final campaigns = (document['content'] as Map)['campaigns'] as List;
        for (final s in (campaigns.single as Map)['snapshots'] as List) {
          expect((s as Map).containsKey('changes'), isFalse);
          expect(s.containsKey('state'), isTrue);
        }
      }
    },
  );

  group('a damaged chain is refused', () {
    late Map<String, dynamic> content;
    late List<Object?> snapshots;

    setUp(() async {
      final bytes = (await CampaignPorter(phone).exportFile(
        [campaign.id],
        allSnapshots: true,
        compactSnapshots: true,
      )).bytes;
      content = _document(bytes)['content'] as Map<String, dynamic>;
      snapshots =
          ((content['campaigns'] as List).single
                  as Map<String, dynamic>)['snapshots']
              as List;
    });

    Future<void> expectRefused(String message) => expectLater(
      () => CampaignBundle.decode(_fileWith(content, 11)),
      throwsA(
        isA<BundleException>().having(
          (e) => e.message,
          'message',
          contains(message),
        ),
      ),
    );

    test('changes from a snapshot that is not the next one', () async {
      (snapshots[3] as Map)['changes_from'] = (snapshots[10] as Map)['id'];
      await expectRefused('its snapshots cannot be rebuilt from their changes');
    });

    test('changes with no newer whole state', () async {
      (snapshots.last as Map).remove('state');
      await expectRefused('its snapshots cannot be rebuilt from their changes');
    });

    test('a snapshot with both changes and a state', () async {
      final snapshot = snapshots[5] as Map;
      snapshot['state'] = (snapshots.last as Map)['state'];
      await expectRefused(
        'its snapshot of turn ${snapshot['sequence']} cannot be read',
      );
    });

    test('changes that rebuild a state that cannot be read', () async {
      final snapshot = snapshots[5] as Map;
      snapshot['changes'] = {
        'set': {'npc_states': 'not rows'},
      };
      await expectRefused('is damaged');
    });

    test('the file as written imports', () {
      expect(
        CampaignBundle.decode(_fileWith(content, 11)).campaigns,
        hasLength(1),
      );
    });

    test('a newer format than this app reads is refused', () async {
      await expectLater(
        () => CampaignBundle.decode(
          _fileWith(content, CampaignBundle.formatVersion + 1),
        ),
        throwsA(
          isA<BundleException>().having(
            (e) => e.message,
            'message',
            contains('newer version'),
          ),
        ),
      );
    });
  });
}
