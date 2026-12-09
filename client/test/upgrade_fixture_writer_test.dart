// Writes this build's upgrade fixtures (#253). Skipped unless FIXTURE_OUT is
// set; see fixtures/upgrade/README.md:
//
//   FIXTURE_OUT=../fixtures/upgrade FIXTURE_LABEL=<commit> \
//     flutter test test/upgrade_fixture_writer_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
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
    Future<Map<String, dynamic>> character(Map<String, String> card) async {
      final preview = await store.previewCharacter(
          format: 'json', content: jsonEncode(card), sourceName: 'fixture');
      return store.saveCharacter(
          character: preview['character'] as Map<String, dynamic>,
          expectedRole: card['role']!);
    }

    final user = await character({
      'name': 'Ari Tidewell',
      'role': 'user',
      'description': 'A tide-reader.'
    });
    final npc = await character({
      'name': 'Edrin Vale',
      'role': 'npc',
      'description': 'The harbor master.'
    });
    final campaign = await store.createCampaign(
      title: 'The Sea Gate',
      premise: 'A harbor town waits for a ship that never comes.',
      userCharacterId: user['id'] as String,
      primaryNpcId: npc['id'] as String,
    );
    final turns = TurnStreamClient(
        baseUrl: 'http://unused',
        mode: ProviderMode.offline,
        localDatabase: database,
        offlineSeed: 7);
    for (final action in [
      'I climb the lighthouse.',
      'I ask Edrin about the ship.',
      'I row out past the sea gate.',
    ]) {
      await turns
          .streamTurnEvents(campaignId: campaign.id, playerInput: action)
          .drain<void>();
    }
    final saved = await turns.loadTurns(campaign.id);
    final snapshots = await store.listSnapshots(campaign.id);
    final bundle = await CampaignPorter(database).export([campaign.id]);
    await database.close();

    final manifest = {
      'commit': label,
      'schema_version': native.LocalDatabase.schemaVersion,
      'campaign_id': campaign.id,
      'title': campaign.title,
      'character_ids': [user['id'], npc['id']],
      'turns': [
        for (final turn in saved)
          {'id': turn['id'], 'player_input': turn['player_input']}
      ],
      'snapshots': [
        for (final snapshot in snapshots)
          {'id': snapshot.id, 'sequence': snapshot.sequence}
      ],
    };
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
        '${_encoder.convert({
          ...manifest,
          'bundle_format_version': formatVersion
        })}\n');
  }, skip: out == null ? 'Set FIXTURE_OUT to write upgrade fixtures' : false);
}
