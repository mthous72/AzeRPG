// Writes this build's upgrade fixtures (#253). Skipped unless FIXTURE_OUT is
// set; see fixtures/upgrade/README.md:
//
//   FIXTURE_OUT=../fixtures/upgrade FIXTURE_LABEL=<commit> \
//     flutter test test/upgrade_fixture_writer_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/campaigns/campaign_store.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/local_database_io.dart' as native;
import 'package:azerpg_client/services/portable/campaign_porter.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_storage.dart';

const _encoder = JsonEncoder.withIndent('  ');

void main() {
  final out = Platform.environment['FIXTURE_OUT'];
  final label = Platform.environment['FIXTURE_LABEL'] ?? 'current';
  final storage = useIsolatedAppStorage();

  test('writes a database and a bundle from this build', () async {
    final database = await LocalDatabase.open();
    final store = LocalCampaignStore.fromDatabase(database);
    Future<SavedCharacter> character(Map<String, String> card) async {
      final preview = await store.previewCharacter(
        format: 'json',
        content: jsonEncode(card),
        sourceName: 'fixture',
      );
      return store.saveCharacter(
        character: preview.character,
        expectedRole: card['role']!,
      );
    }

    final user = await character({
      'name': 'Ari Tidewell',
      'role': 'user',
      'description': 'A tide-reader.',
    });
    final npc = await character({
      'name': 'Edrin Vale',
      'role': 'npc',
      'description': 'The harbor master.',
    });
    final campaign = await store.createCampaign(
      title: 'The Sea Gate',
      premise: 'A harbor town waits for a ship that never comes.',
      userCharacterId: user.id,
      primaryNpcId: npc.id,
    );
    final turns = TurnStreamClient(
      mode: ProviderMode.offline,
      localDatabase: database,
      offlineSeed: 7,
    );
    // Engine state (schema v4). It changes after each turn, so each
    // snapshot keeps something different.
    final engine = EngineStateStore(database);
    await engine.saveOutline(
      const DeterministicOutlineProvider().build(
        OutlineRequest.validate({
          'mode': 'guided',
          'brief': 'Find out why the ship never comes.',
          'campaign_id': campaign.id,
          'act_count': 1,
        }),
      ),
    );
    Future<void> saveState(int step) async {
      await engine.saveNpcState(
        campaign.id,
        NpcState.validate({
          'character_id': npc.id,
          'goals': ['Keep the harbor calm', 'Goal after turn $step'],
          'emotions': {'worry': step / 4},
        }),
      );
      await engine.saveMechanicalState(
        campaign.id,
        user.id,
        MechanicalState.validate({
          'hit_points_current': 10 - step,
          'hit_points_maximum': 10,
        }),
      );
    }

    final engineSteps = <Map<String, dynamic>>[];
    await saveState(0);
    for (final action in [
      'I climb the lighthouse.',
      'I ask Edrin about the ship.',
      'I row out past the sea gate.',
    ]) {
      await turns
          .streamTurnEvents(campaignId: campaign.id, playerInput: action)
          .drain<void>();
      final played = await turns.loadTurns(campaign.id);
      // What the snapshot of this turn kept, and the journal up to it.
      await engine.saveJournalEntry(
        JournalEntry.validate({
          'campaign_id': campaign.id,
          'turn_id': played.last.id,
          'title': 'Turn ${played.length}',
          'summary': action,
          'event_type': 'turn',
        }),
      );
      engineSteps.add({
        'sequence': played.length,
        'npc_goals': (await engine.npcState(campaign.id, npc.id))!.goals,
        'hit_points_current': (await engine.mechanicalState(
          campaign.id,
          user.id,
        ))!.hitPointsCurrent,
        'journal_titles': [
          for (final entry in await engine.journal(campaign.id)) entry.title,
        ],
      });
      await saveState(played.length);
    }
    final saved = await turns.loadTurns(campaign.id);
    final snapshots = await store.listSnapshots(campaign.id);
    final bundle = await CampaignPorter(database).export([campaign.id]);

    final manifest = {
      'commit': label,
      'schema_version': native.LocalDatabase.schemaVersion,
      'campaign_id': campaign.id,
      'title': campaign.title,
      'character_ids': [user.id, npc.id],
      'turns': [
        for (final turn in saved)
          {'id': turn.id, 'player_input': turn.playerInput},
      ],
      'snapshots': [
        for (final snapshot in snapshots)
          {'id': snapshot.id, 'sequence': snapshot.sequence},
      ],
      // The engine state now, and what each snapshot kept.
      'engine_state': {
        'npc_character_id': npc.id,
        'mechanical_character_id': user.id,
        'outline_versions': [
          for (final outline in await engine.outlines(campaign.id))
            outline.version,
        ],
        'npc_goals': (await engine.npcState(campaign.id, npc.id))!.goals,
        'hit_points_current': (await engine.mechanicalState(
          campaign.id,
          user.id,
        ))!.hitPointsCurrent,
        'journal_titles': [
          for (final entry in await engine.journal(campaign.id)) entry.title,
        ],
        'at_snapshot': engineSteps,
      },
    };
    await database.close();
    final client = Directory('$out/client')..createSync(recursive: true);
    final bundles = Directory('$out/bundles')..createSync(recursive: true);
    final dbLabel = '$label-schema-v${native.LocalDatabase.schemaVersion}';
    await File(storage.databasePath).copy('${client.path}/$dbLabel.sqlite3');
    await File('${client.path}/$dbLabel.json')
        .writeAsString('${_encoder.convert(manifest)}\n');
    final formatVersion = jsonDecode(utf8.decode(bundle))['format_version'];
    final bundleLabel = '$label-format-v$formatVersion';
    await File('${bundles.path}/$bundleLabel.azerpg.json').writeAsBytes(bundle);
    await File('${bundles.path}/$bundleLabel.json').writeAsString(
      '${_encoder.convert({...manifest, 'bundle_format_version': formatVersion})}\n',
    );
  }, skip: out == null ? 'Set FIXTURE_OUT to write upgrade fixtures' : false);
}
