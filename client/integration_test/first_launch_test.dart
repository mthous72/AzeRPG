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

  late String realSupport;
  late Set<String> before;

  setUpAll(() async {
    // Read before the smoke folder replaces path_provider; nothing is written.
    realSupport = (await getApplicationSupportDirectory()).path;
    before = await realDataFiles(realSupport);
  });

  tearDownAll(() async {
    expect((await realDataFiles(realSupport)).containsAll(before), isTrue,
        reason: "the smoke removed a file from the player's data folders");
  });

  test('the real app-support folder is the per-user app data folder', () {
    if (Platform.isWindows) {
      expect(realSupport, startsWith(Platform.environment['APPDATA']!));
    } else if (Platform.isMacOS) {
      expect(realSupport, contains('/Library/'));
    }
    // ignore: avoid_print
    print('app-support folder: $realSupport');
  });

  test('secure storage writes and reads back a value', () async {
    // The plugin keeps its file in the app-support folder, so the probe goes
    // into the smoke folder, never the player's key file (#389).
    await resetSmokeDirectory();
    useSmokeDirectory();
    const storage = FlutterSecureStorage();
    await storage.write(key: secureProbeKey, value: secureProbeValue);
    // A second instance reads through the platform store, not a cache.
    expect(await const FlutterSecureStorage().read(key: secureProbeKey),
        secureProbeValue);
    if (Platform.isWindows) {
      expect(
          File('${smokeDirectory.path}${Platform.pathSeparator}'
                  'flutter_secure_storage.dat')
              .existsSync(),
          isTrue,
          reason: 'the probe must be written into the smoke folder');
    }
  });

  testWidgets('plays offline and is interrupted mid-turn', (tester) async {
    // The secure-storage test resets the smoke folder; run alone, this test
    // makes it.
    if (!await smokeDirectory.exists()) await resetSmokeDirectory();
    useSmokeDirectory();
    expectNoLegacyMigration();
    final database = await LocalDatabase.open();
    final api = LocalCampaignStore.fromDatabase(database);
    final turns =
        TurnStreamClient(mode: ProviderMode.offline, localDatabase: database);

    // 1. The campaign settings randomizer reproduces a proposal from its seed.
    const randomizer = CampaignSettingsRandomizer();
    final seed = CampaignSettingsRandomizer.newSeed();
    final first = randomizer.generate(
        seed: seed, sections: RandomizerSection.values.toSet());
    final again = randomizer.generate(
        seed: seed, sections: RandomizerSection.values.toSet());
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
        character: card.character, expectedRole: 'user');

    // 3. Generate a character with the deterministic randomizer.
    final generated =
        LocalCharacterRandomizer().generate(seed: 11, role: 'npc');
    expect(LocalCharacterRandomizer().generate(seed: 11, role: 'npc')['name'],
        generated['name']);
    final npc =
        await api.saveCharacter(character: generated, expectedRole: 'npc');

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
            turnId: interruptedTurnId)
        .first;

    // The app starts on this database and shows its home screen.
    await tester.pumpWidget(AzeRpgApp(localDatabase: database));
    await tester.pumpAndSettle();
    expect(find.text('Resume campaign'), findsOneWidget);
  });
}
