// Databases and campaign exports saved by earlier builds still load, restore
// and play after an upgrade (#253). See fixtures/upgrade/README.md.
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart' show FactKind;
import 'package:azerpg_client/services/campaign_prompt_settings.dart';
import 'package:azerpg_client/services/campaigns/campaign_model_settings_service.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/local_database_io.dart' as native;
import 'package:azerpg_client/services/model_router.dart';
import 'package:azerpg_client/services/portable/campaign_bundle.dart';
import 'package:azerpg_client/services/portable/campaign_porter.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/app_storage.dart';
import 'support/fakes.dart';

final _fixtures = Directory('../fixtures/upgrade');

List<File> _files(String folder, String suffix) {
  final dir = Directory('${_fixtures.path}/$folder');
  if (!dir.existsSync()) return [];
  return [
    for (final entity in dir.listSync())
      if (entity is File && entity.path.endsWith(suffix)) entity,
  ]..sort((a, b) => a.path.compareTo(b.path));
}

String _name(File file) => file.uri.pathSegments.last;

Map<String, dynamic> _manifest(File fixture, String suffix) {
  final path = fixture.path.substring(0, fixture.path.length - suffix.length);
  return jsonDecode(File('$path.json').readAsStringSync())
      as Map<String, dynamic>;
}

TurnStreamClient _offline(LocalDatabase database) => TurnStreamClient(
  mode: ProviderMode.offline,
  localDatabase: database,
  offlineSeed: 11,
);

List<Map<String, dynamic>> _turnSummaries(List<TurnRecord> turns) => [
  for (final turn in turns) {'id': turn.id, 'player_input': turn.playerInput},
];

/// Checks that [campaignId]'s model choice, saved before #446, reads as
/// OpenRouter with no task of its own and no backup (#448), and that every task resolves to the
/// OpenRouter client without the provider catalog being read.
Future<void> _expectOpenRouterChoice(
  LocalDatabase database,
  String campaignId,
) async {
  final settings = await CampaignModelSettingsService(database)
      .load(campaignId);
  expect(settings.provider, openRouterProviderId);
  expect(settings.tasks, isEmpty);
  expect(settings.backup, isNull, reason: 'no backup before #448');
  final openRouter = FakeOpenRouterClient();
  final router = ModelRouter(
    keyStore: InMemorySecureKeyStore(),
    loadCatalog: () => throw StateError('OpenRouter needs no catalog'),
    openRouter: openRouter,
    clientForCatalog: (_) => throw StateError('no other provider'),
    campaignSettings: (id) => CampaignModelSettingsService(database).load(id),
    defaultSettings: () async => null,
  );
  for (final task in ModelTask.values) {
    final model = await router.forCampaign(campaignId, task);
    expect(model.client, same(openRouter), reason: task.name);
  }
  expect((await router.backupFor(campaignId)).state, BackupState.none);
  final defaults = await database.getSetting<Map<String, dynamic>>(
    defaultCampaignPromptSettingsKey,
  );
  if (defaults != null) {
    expect(
      CampaignPromptSettings.fromJson(defaults).modelSettings.provider,
      openRouterProviderId,
    );
  }
}

/// The parts of a campaign's engine state that a manifest records.
Future<Map<String, dynamic>> _engineState(
  EngineStateStore engine,
  String campaignId,
  Map<String, dynamic> manifest,
) async => {
  'npc_goals': (await engine.npcState(
    campaignId,
    manifest['npc_character_id'] as String,
  ))?.goals,
  'hit_points_current': (await engine.mechanicalState(
    campaignId,
    manifest['mechanical_character_id'] as String,
  ))?.hitPointsCurrent,
  'journal_titles': [
    for (final entry in await engine.journal(campaignId)) entry.title,
  ],
};

/// The IDs of the memories [campaignId]'s primary NPC owns as campaign
/// facts, sorted. A fixture written before schema v14 (#600) kept them in
/// the NPC's own state; the upgrade moves them, with their IDs.
Future<List<String>> _npcMemoryIds(
  EngineStateStore engine,
  String campaignId,
  Map<String, dynamic> manifest,
) async => [
  for (final fact in await engine.campaignFacts(campaignId))
    if (fact.kind == FactKind.memory &&
        fact.ownerId == manifest['npc_character_id'])
      fact.id,
]..sort();

/// Checks what [manifest] says the NPC remembered (`npc_memory_ids`, when a
/// fixture records it): [ids] are those memories as campaign facts, and the
/// NPC's state keeps none of its own.
Future<void> _expectNpcMemories(
  EngineStateStore engine,
  String campaignId,
  Map<String, dynamic> manifest,
  List<dynamic>? ids,
) async {
  if (ids == null) return;
  expect(await _npcMemoryIds(engine, campaignId, manifest), [...ids]..sort());
  final state = await engine.npcState(
    campaignId,
    manifest['npc_character_id'] as String,
  );
  expect(state!.memories, isEmpty);
}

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
        expect(
          manifest['schema_version'],
          lessThanOrEqualTo(native.LocalDatabase.schemaVersion),
        );
        await database.close();
        final raw = await databaseFactoryFfi.openDatabase(
          storage.databasePath,
          options: OpenDatabaseOptions(readOnly: true),
        );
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
        expect([
          for (final c in characters) c['id'],
        ], containsAll(manifest['character_ids'] as List));
        final turns = await _offline(database).loadTurns(campaignId);
        expect(_turnSummaries(turns), manifest['turns']);
      });

      test('engine state still loads', () async {
        final engine = EngineStateStore(database);
        final expected = manifest['engine_state'] as Map<String, dynamic>?;
        if (expected == null) {
          // Written before schema v4: the new tables are there, and empty.
          for (final table in EngineTables.all) {
            expect(
              await database.listCampaignItems(table, campaignId),
              isEmpty,
              reason: table,
            );
          }
          return;
        }
        expect(await _engineState(engine, campaignId, expected), {
          'npc_goals': expected['npc_goals'],
          'hit_points_current': expected['hit_points_current'],
          'journal_titles': expected['journal_titles'],
        });
        expect([
          for (final outline in await engine.outlines(campaignId))
            outline.version,
        ], expected['outline_versions']);
        await _expectNpcMemories(
          engine,
          campaignId,
          expected,
          expected['npc_memory_ids'] as List?,
        );
        // Written before places were stored (schema v6): it has none.
        if ((manifest['schema_version'] as int) < 6) {
          expect(await engine.locations(campaignId), isEmpty);
        }
      });

      test('an earlier snapshot restores', () async {
        final store = LocalCampaignStore.fromDatabase(database);
        final snapshots = await store.listSnapshots(campaignId);
        expect([
          for (final s in snapshots) s.id,
        ], containsAll([for (final s in manifest['snapshots']) s['id']]));
        final first = snapshots.reduce(
          (a, b) => a.sequence < b.sequence ? a : b,
        );

        await store.restoreSnapshot(
          campaignId: campaignId,
          snapshotId: first.id,
        );

        final turns = await _offline(database).loadTurns(campaignId);
        expect(
          _turnSummaries(turns),
          (manifest['turns'] as List).take(first.sequence).toList(),
        );

        final engine = EngineStateStore(database);
        final expected = manifest['engine_state'] as Map<String, dynamic>?;
        if (expected == null) {
          expect(await engine.outlines(campaignId), isEmpty);
          return;
        }
        final kept = (expected['at_snapshot'] as List)
            .cast<Map<String, dynamic>>()
            .singleWhere((step) => step['sequence'] == first.sequence);
        expect(
          await _engineState(engine, campaignId, expected),
          {...kept}
            ..remove('sequence')
            ..remove('npc_memory_ids'),
        );
        // The memories the snapshot's NPC state kept are facts again.
        await _expectNpcMemories(
          engine,
          campaignId,
          expected,
          kept['npc_memory_ids'] as List?,
        );
      });

      test(
        'its model choice reads as OpenRouter (#446)',
        () => _expectOpenRouterChoice(database, campaignId),
      );

      test('play continues', () async {
        final client = _offline(database);
        await client
            .streamTurnEvents(campaignId: campaignId, playerInput: 'I wait.')
            .drain<void>();
        final turns = await client.loadTurns(campaignId);
        expect(turns, hasLength((manifest['turns'] as List).length + 1));
        expect(turns.last.playerInput, 'I wait.');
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
        await _expectOpenRouterChoice(database, campaignId);
        final turns = await _offline(database).loadTurns(campaignId);
        expect(
          [for (final t in turns) t.playerInput],
          [for (final t in manifest['turns']) t['player_input']],
        );
        final snapshots = await store.listSnapshots(campaignId);
        expect(snapshots, hasLength((manifest['snapshots'] as List).length));

        final engine = EngineStateStore(database);
        final expected = manifest['engine_state'] as Map<String, dynamic>?;
        if (expected == null) {
          // Format 1 carried no engine state.
          for (final table in EngineTables.all) {
            expect(
              await database.listCampaignItems(table, campaignId),
              isEmpty,
              reason: table,
            );
          }
          return;
        }
        // The engine state came with the campaign, and each snapshot still
        // restores what it kept.
        expect(await _engineState(engine, campaignId, expected), {
          'npc_goals': expected['npc_goals'],
          'hit_points_current': expected['hit_points_current'],
          'journal_titles': expected['journal_titles'],
        });
        expect([
          for (final outline in await engine.outlines(campaignId))
            outline.version,
        ], expected['outline_versions']);
        await _expectNpcMemories(
          engine,
          campaignId,
          expected,
          expected['npc_memory_ids'] as List?,
        );
        // Exported before places were (format 5): it has none.
        if ((manifest['bundle_format_version'] as int? ?? 1) < 5) {
          expect(await engine.locations(campaignId), isEmpty);
        }
        final first = snapshots.reduce(
          (a, b) => a.sequence < b.sequence ? a : b,
        );
        await store.restoreSnapshot(
          campaignId: campaignId,
          snapshotId: first.id,
        );
        final kept = (expected['at_snapshot'] as List)
            .cast<Map<String, dynamic>>()
            .singleWhere((step) => step['sequence'] == first.sequence);
        expect(
          await _engineState(engine, campaignId, expected),
          {...kept}
            ..remove('sequence')
            ..remove('npc_memory_ids'),
        );
        await _expectNpcMemories(
          engine,
          campaignId,
          expected,
          kept['npc_memory_ids'] as List?,
        );
      } finally {
        await database.close();
      }
    });
  }
}
