// Desktop offline smoke, second launch. Run first_launch_test.dart first;
// this launch checks that its campaign survived the app ending, then removes
// the smoke data.
import 'package:azerpg_client/main.dart';
import 'package:azerpg_client/services/local_database.dart';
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

  test('secure storage keeps the value across launches', () async {
    // The probe lives in the smoke folder, never the player's key file.
    useSmokeDirectory();
    const storage = FlutterSecureStorage();
    expect(await storage.read(key: secureProbeKey), secureProbeValue,
        reason: 'Run first_launch_test.dart first');
    await storage.delete(key: secureProbeKey);
    expect(await storage.read(key: secureProbeKey), isNull);
  });

  testWidgets('resumes, recovers the interrupted turn and restores',
      (tester) async {
    expect(await smokeDirectory.exists(), isTrue,
        reason: 'Run first_launch_test.dart first');
    useSmokeDirectory();
    expectNoLegacyMigration();
    final database = await LocalDatabase.open();
    final api = LocalCampaignStore.fromDatabase(database);
    final turns =
        TurnStreamClient(mode: ProviderMode.offline, localDatabase: database);

    // 5. Resume the campaign saved by the first launch.
    await tester.pumpWidget(AzeRpgApp(localDatabase: database));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Resume campaign'));
    await tester.pumpAndSettle();
    expect(find.text(smokeCampaignTitle), findsOneWidget);

    final campaign = (await api.listCampaigns())
        .singleWhere((item) => item.title == smokeCampaignTitle);
    expect(await database.list('characters'), hasLength(2));

    // 7. The interrupted turn was saved; retrying its ID replays it.
    final saved = await turns.loadTurns(campaign.id);
    expect(saved.map((turn) => turn.sequence), [1, 2]);
    expect(saved.last.id, interruptedTurnId);
    final retried = await turns
        .streamTurn(
            campaignId: campaign.id,
            playerInput: 'open the gate',
            turnId: interruptedTurnId)
        .join();
    expect(retried, saved.last.narration);
    expect(await turns.loadTurns(campaign.id), hasLength(2));

    // 6. Recap, snapshots and restore are available.
    expect(await turns.loadRecap(campaign.id), contains('2 turns'));
    final snapshots = await api.listSnapshots(campaign.id);
    expect(snapshots.map((snapshot) => snapshot.sequence),
        unorderedEquals([1, 2]));
    await api.restoreSnapshot(
        campaignId: campaign.id,
        snapshotId: snapshots.singleWhere((s) => s.sequence == 1).id);
    expect(await turns.loadTurns(campaign.id), hasLength(1));
    expect(await turns.loadRecap(campaign.id), contains('1 turn'));

    await database.close();
    await smokeDirectory.delete(recursive: true);
  });
}
