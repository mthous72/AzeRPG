// Databases and campaign exports saved by earlier builds still load, restore
// and play after an upgrade (#253). See fixtures/upgrade/README.md.
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/local_database_io.dart' as native;
import 'package:azerpg_client/services/portable/campaign_bundle.dart';
import 'package:azerpg_client/services/portable/campaign_porter.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/app_storage.dart';

final _fixtures = Directory('../fixtures/upgrade');

List<File> _files(String folder, String suffix) {
  final dir = Directory('${_fixtures.path}/$folder');
  if (!dir.existsSync()) return [];
  return [
    for (final entity in dir.listSync())
      if (entity is File && entity.path.endsWith(suffix)) entity
  ]..sort((a, b) => a.path.compareTo(b.path));
}

String _name(File file) => file.uri.pathSegments.last;

Map<String, dynamic> _manifest(File fixture, String suffix) {
  final path = fixture.path.substring(0, fixture.path.length - suffix.length);
  return jsonDecode(File('$path.json').readAsStringSync())
      as Map<String, dynamic>;
}

TurnStreamClient _offline(LocalDatabase database) => TurnStreamClient(
    baseUrl: 'http://unused',
    mode: ProviderMode.offline,
    localDatabase: database,
    offlineSeed: 11);

List<Map<String, dynamic>> _turnSummaries(List<Map<String, dynamic>> turns) => [
      for (final turn in turns)
        {'id': turn['id'], 'player_input': turn['player_input']}
    ];

void main() {
  final storage = useIsolatedAppStorage(perTest: true);
  final databases = _files('client', '.sqlite3');
  final bundles = _files('bundles', '.azerpg.json');

  test('there are upgrade fixtures', () {
    expect(databases, isNotEmpty);
    expect(bundles, isNotEmpty);
  });

  for (final fixture in databases) {
    group('database ${_name(fixture)}', () {
      final manifest = _manifest(fixture, '.sqlite3');
      final campaignId = manifest['campaign_id'] as String;
      late LocalDatabase database;

      setUp(() async {
        await fixture.copy(storage.databasePath);
        database = await LocalDatabase.open();
      });
      tearDown(() => database.close());

      test('upgrades to the current schema', () async {
        expect(manifest['schema_version'],
            lessThanOrEqualTo(native.LocalDatabase.schemaVersion));
        await database.close();
        final raw = await databaseFactoryFfi.openDatabase(storage.databasePath,
            options: OpenDatabaseOptions(readOnly: true));
        try {
          expect(await raw.getVersion(), native.LocalDatabase.schemaVersion);
        } finally {
          await raw.close();
        }
        database = await LocalDatabase.open();
      });

      test('campaign, characters and turns still load', () async {
        final store = LocalCampaignStore.fromDatabase(database);
        final campaigns = await store.listCampaigns();
        final campaign = campaigns.singleWhere((c) => c.id == campaignId);
        expect(campaign.title, manifest['title']);
        final characters = await database.list('characters');
        expect([for (final c in characters) c['id']],
            containsAll(manifest['character_ids'] as List));
        final turns = await _offline(database).loadTurns(campaignId);
        expect(_turnSummaries(turns), manifest['turns']);
      });

      test('an earlier snapshot restores', () async {
        final store = LocalCampaignStore.fromDatabase(database);
        final snapshots = await store.listSnapshots(campaignId);
        expect([for (final s in snapshots) s.id],
            containsAll([for (final s in manifest['snapshots']) s['id']]));
        final first =
            snapshots.reduce((a, b) => a.sequence < b.sequence ? a : b);

        await store.restoreSnapshot(
            campaignId: campaignId, snapshotId: first.id);

        final turns = await _offline(database).loadTurns(campaignId);
        expect(_turnSummaries(turns),
            (manifest['turns'] as List).take(first.sequence).toList());
      });

      test('play continues', () async {
        final client = _offline(database);
        await client
            .streamTurnEvents(campaignId: campaignId, playerInput: 'I wait.')
            .drain<void>();
        final turns = await client.loadTurns(campaignId);
        expect(turns, hasLength((manifest['turns'] as List).length + 1));
        expect(turns.last['player_input'], 'I wait.');
      });
    });
  }

  for (final fixture in bundles) {
    test('bundle ${_name(fixture)} imports', () async {
      final manifest = _manifest(fixture, '.azerpg.json');
      final database = await LocalDatabase.open();
      try {
        final porter = CampaignPorter(database);
        final bundle = CampaignBundle.decode(await fixture.readAsBytes());
        final result = await porter.apply(await porter.plan(bundle));

        expect(result.titles, [manifest['title']]);
        final store = LocalCampaignStore.fromDatabase(database);
        final campaigns = await store.listCampaigns();
        expect(campaigns, hasLength(1));
        final campaignId = campaigns.single.id;
        final turns = await _offline(database).loadTurns(campaignId);
        expect([for (final t in turns) t['player_input']],
            [for (final t in manifest['turns']) t['player_input']]);
        final snapshots = await store.listSnapshots(campaignId);
        expect(snapshots, hasLength((manifest['snapshots'] as List).length));
      } finally {
        await database.close();
      }
    });
  }
}
