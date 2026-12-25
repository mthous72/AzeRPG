// Read-aloud voices (#772) are an optional key of the campaign's JSON row, so
// the database schema does not change: a campaign saved before them opens and
// reads as it did, with every voice automatic.
import 'package:azerpg_client/services/engine_campaign.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/speech/campaign_voices.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_storage.dart';

void main() {
  useIsolatedAppStorage(perTest: true);

  test('an existing database reads unchanged; the schema stays 16', () async {
    expect(LocalDatabase.schemaVersion, 16);
    final first = await LocalDatabase.open();
    await first.put('campaigns', 'c1', {
      'id': 'c1',
      'title': 'Marsh Lights',
      'user_character_id': 'pc',
    });
    await first.close();

    final reopened = await LocalDatabase.open();
    addTearDown(reopened.close);
    final row = (await reopened.get('campaigns', 'c1'))!;
    expect(row.containsKey(readAloudVoicesKey), isFalse);
    expect(CampaignVoices.ofRow(row).isEmpty, isTrue);
    expect(storyKindProblem(row), isNull);

    await reopened.put('campaigns', 'c1', {
      ...row,
      readAloudVoicesKey: const CampaignVoices().withVoice(
        narratorVoiceKey,
        'gemini',
        (name: 'Kore', locale: ''),
      ).toJson(),
    });
    final saved = (await reopened.get('campaigns', 'c1'))!;
    expect(
      CampaignVoices.ofRow(saved).voiceFor('narrator', 'gemini')?.name,
      'Kore',
    );
  });
}
