// Desktop offline smoke, first launch. Run it on the desktop device, then run
// relaunch_test.dart: each file is a separate launch of the app, so the
// second one checks what survives the process ending. See
// docs/platform-support.md.
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/main.dart';
import 'package:azerpg_client/services/campaign_settings_randomizer.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/local_randomizer.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';

import 'support/desktop_smoke.dart';
import '../test/support/turn_stream.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    // A smoke folder left by an earlier run. path_provider is not replaced
    // here: the first test reads the real app-support path.
    if (await smokeDirectory.exists()) {
      await smokeDirectory.delete(recursive: true);
    }
  });

  test('the real app-support folder is the per-user app data folder', () async {
    // Read before the smoke folder replaces path_provider; nothing is written.
    final support = (await getApplicationSupportDirectory()).path;
    if (Platform.isWindows) {
      expect(support, startsWith(Platform.environment['APPDATA']!));
    } else if (Platform.isMacOS) {
      expect(support, contains('/Library/'));
    }
    // ignore: avoid_print
    print('app-support folder: $support');
  });

  test('secure storage writes and reads back a value', () async {
    // The probe is kept in the smoke folder, so the player's key file is
    // never rewritten (#391).
    useSmokeDirectory();
    const storage = FlutterSecureStorage();
    await storage.write(key: secureProbeKey, value: secureProbeValue);
    // A second instance reads through the platform store, not a cache.
    expect(
      await const FlutterSecureStorage().read(key: secureProbeKey),
      secureProbeValue,
    );
  });

  testWidgets('plays offline and is interrupted mid-turn', (tester) async {
    useSmokeDirectory();
    final database = await LocalDatabase.open();
    final api = LocalCampaignStore.fromDatabase(database);
    final turns = TurnStreamClient(
      mode: ProviderMode.offline,
      localDatabase: database,
    );

    // 1. The campaign settings randomizer reproduces a proposal from its seed.
    const randomizer = CampaignSettingsRandomizer();
    final seed = CampaignSettingsRandomizer.newSeed();
    final first = randomizer.generate(
      seed: seed,
      sections: RandomizerSection.values.toSet(),
    );
    final again = randomizer.generate(
      seed: seed,
      sections: RandomizerSection.values.toSet(),
    );
    expect(again.storyTone, first.storyTone);
    expect(again.worldRules, first.worldRules);

    // 2. Import a local character card.
    final card = await api.previewCharacter(
      format: 'json',
      sourceName: 'mara.json',
      content: jsonEncode({
        'spec': 'chara_card_v2',
        'spec_version': '2.0',
        'data': {
          'name': 'Mara',
          'description': 'A wandering cartographer.',
          'role': 'player',
        },
      }),
    );
    expect(card.diagnostics, isEmpty);
    final player = await api.saveCharacter(
      character: card.character,
      expectedRole: 'user',
    );

    // 3. Generate a character with the deterministic randomizer.
    final generated = LocalCharacterRandomizer().generate(
      seed: 11,
      role: 'npc',
    );
    expect(
      LocalCharacterRandomizer().generate(seed: 11, role: 'npc')['name'],
      generated['name'],
    );
    final npc = await api.saveCharacter(
      character: generated,
      expectedRole: 'npc',
    );

    // 4. Save the campaign and play a turn.
    final campaign = await api.createCampaign(
      title: smokeCampaignTitle,
      premise: 'A storm traps travelers at an inn.',
      userCharacterId: player.id,
      primaryNpcId: npc.id,
    );
    final narration = await turns
        .streamTurn(campaignId: campaign.id, playerInput: 'look around')
        .join();
    expect(narration, contains('look around'));

    // 7. Start a second turn and stop after its first chunk. The test ends
    // without closing anything, so the app process ends mid-turn.
    await turns
        .streamTurn(
          campaignId: campaign.id,
          playerInput: 'open the gate',
          turnId: interruptedTurnId,
        )
        .first;

    // The app starts on this database and shows the simple home of a fresh
    // install: Advanced features is off (#435).
    await tester.pumpWidget(AzeRpgApp(localDatabase: database));
    await tester.pumpAndSettle();
    expect(find.text('New campaign'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
    for (final hidden in [
      'Resume campaign',
      'Campaign settings',
      'OpenRouter settings',
    ]) {
      expect(find.text(hidden), findsNothing, reason: hidden);
    }
  });
}
