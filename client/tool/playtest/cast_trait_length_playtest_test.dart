// ignore_for_file: avoid_print
//
// Does the end of a supporting NPC's personality show in play once the prompt
// gives 240 characters of it instead of 120 (#1403)?
//
// Eight starter characters each join a campaign as a cast member the active
// scene names. The player says one line that invites a trait written past the
// first 120 characters, and, in a campaign of its own, one line that does not.
// Each is played with the personality cut at 120, as the prompt had it before,
// and with all of it. Replies are written as JSON lines, to be judged without
// saying which is which by cast_trait_length_judge.py.
//
// It costs credits (32 requests a run). Run by hand, from client/. It needs
// AZERPG_PLAYTEST_KEY and AZERPG_PLAYTEST_CONFIRM=yes. Also _MODEL, _RUNS
// (default 6) and _OUT, the file to write.
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/engine_campaign.dart'
    show additionalNpcIdsKey;
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/inference_client.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:azerpg_client/services/model_router.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/support/fakes.dart' show InMemorySecureKeyStore;
import '../../test/support/memory_database.dart';

/// The limit an item had before.
const _oldLength = 120;

/// The card file and the line that invites the trait past the cut.
const _cases = {
  'hesper-gale':
      'Ari thanks Hesper for the help and asks what she would like in return.',
  'ilvaris-quill':
      'Ari, back after a month on the road, greets Ilvaris and sits down.',
  'tavita-leota': 'Ari tells Tavita about growing up on a farm.',
  'ottilie-mensah':
      'Ari hurries in from the wind, coat askew, and greets Ottilie.',
  'sable-marrowick':
      'Ari and Sable walk back at dusk. A stray cat watches them from a wall.',
  'linh-dao':
      'Ari and Linh step into the hall. A picture hangs crooked by the door.',
  'brunna-ashkettle': 'Ari comes to supper an hour late and sits by Brunna.',
  'pip-underbough':
      'Ari asks Pip how a job goes, from the window in to the window out.',
};

String _neutral(String name) => 'Ari asks $name what the weather may do.';

void main() {
  test('cast trait length playtest with a real model', () async {
    final env = Platform.environment;
    final key = env['AZERPG_PLAYTEST_KEY']?.trim() ?? '';
    if (key.isEmpty || env['AZERPG_PLAYTEST_CONFIRM'] != 'yes') {
      markTestSkipped('Set the key and _CONFIRM=yes to run (costs credits).');
      return;
    }
    final model = env['AZERPG_PLAYTEST_MODEL'] ?? defaultModel;
    final runs = int.parse(env['AZERPG_PLAYTEST_RUNS'] ?? '6');
    final out = File(env['AZERPG_PLAYTEST_OUT']!);
    final keyStore = InMemorySecureKeyStore();
    await keyStore.writeProviderKey(InferenceProvider.openRouter.id, key);
    final models = SingleClientModels(
      buildInferenceClient(
        InferenceProvider.openRouter,
        readKey: keyStore.keyReaderFor(InferenceProvider.openRouter.id),
        model: model,
        temperature: defaultTemperature,
        maxOutputTokens: defaultMaxOutputTokens,
      ),
    );

    Future<Map<String, Object?>> play(
      String file,
      String arm,
      bool invited,
      int run,
    ) async {
      final data =
          (jsonDecode(
                File('assets/starter_characters/$file.json').readAsStringSync(),
              ) as Map)['data']
              as Map<String, dynamic>;
      final name = data['name'] as String;
      final personality = data['personality'] as String;
      final database = MemoryDatabase();
      Future<void> save(String id, String role, String name, String text) =>
          database.put('characters', id, {
            'id': id,
            'name': name,
            'role': role,
            'description': text,
          });
      await save('ari', 'user', 'Ari', 'A traveller who carries letters.');
      await save('edrin', 'npc', 'Edrin', 'A careful, proud innkeeper.');
      await database.put('characters', file, {
        'id': file,
        'name': name,
        'role': 'npc',
        'description': data['description'],
        'goals': data['goals'],
        'personality': [
          arm == 'old' ? pyPromptLine(personality, _oldLength) : personality,
        ],
      });
      final campaign = await LocalCampaignStore.fromDatabase(database)
          .createCampaign(
            title: 'Letters',
            premise: 'Ari carries letters and visits old friends.',
            userCharacterId: 'ari',
            primaryNpcId: 'edrin',
            playStyle: PlayStyle.narrative,
          );
      final row = (await database.get('campaigns', campaign.id))!;
      await database.put('campaigns', campaign.id, {
        ...row,
        additionalNpcIdsKey: [file],
      });
      const act = '00000000-0000-4000-8000-0000000000a1';
      const scene = '00000000-0000-4000-8000-0000000000b1';
      const beat = '00000000-0000-4000-8000-0000000000c1';
      await EngineStateStore(database).saveOutline(
        OutlineDraft.validate({
          'campaign_id': campaign.id,
          'mode': OutlineMode.values.first,
          'brief': 'A visit.',
          'review_status': OutlineReviewStatus.accepted,
          'acts': [
            {
              'id': act,
              'title': 'Visits',
              'scene_ids': [scene],
            },
          ],
          'scenes': [
            {
              'id': scene,
              'title': 'A visit to $name',
              'objective': 'Ari spends time with $name.',
              'beat_ids': [beat],
              'active_beat_id': beat,
            },
          ],
          'beats': [
            {
              'id': beat,
              'title': 'Talk',
              'objective': 'They talk.',
              'status': BeatStatus.active,
            },
          ],
        }),
      );
      final turns = DirectTurnProvider(
        store: LocalTurnStore(database, recapLabel: 'Recap'),
        models: models,
      );
      final line = invited ? _cases[file]! : _neutral(name.split(' ').first);
      final text = StringBuffer();
      String? failure;
      var castLine = '';
      var cost = 0.0;
      for (var attempt = 1; attempt <= 2; attempt++) {
        text.clear();
        failure = null;
        try {
          await for (final event in turns.stream(
            TurnTrace('$file-$arm-$invited-$run-$attempt'),
            campaignId: campaign.id,
            playerInput: line,
            turnId: '$file-$arm-$invited-$run',
          )) {
            if (event is TurnNarration) text.write(event.text);
            if (event is TurnUsage) cost += event.cost ?? 0;
            if (event is TurnPromptSent) {
              castLine = [
                for (final message in event.prompt.messages)
                  ...message.content.split('\n'),
              ].firstWhere((l) => l.startsWith('- $name (in this scene):'));
            }
          }
          break;
        } on TurnStreamException catch (error) {
          failure = error.message.replaceAll(key, '<key>');
          await Future<void>.delayed(const Duration(seconds: 5));
        }
      }
      return {
        'model': model,
        'case': file,
        'name': name,
        'arm': arm,
        'invited': invited,
        'run': run,
        'line': line,
        'failure': failure,
        'cost': cost,
        'cast_line': castLine,
        'raw': text.toString(),
        'reply': stripSpeakerTags(text.toString()),
      };
    }

    final jobs = [
      for (var run = 1; run <= runs; run++)
        for (final file in _cases.keys)
          for (final invited in [true, false])
            for (final arm in ['old', 'new']) (file, arm, invited, run),
    ];
    final rows = <Map<String, Object?>>[];
    var next = 0;
    await Future.wait([
      for (var worker = 0; worker < 12; worker++)
        () async {
          while (next < jobs.length) {
            final (file, arm, invited, run) = jobs[next++];
            rows.add(await play(file, arm, invited, run));
          }
        }(),
    ]);
    out.writeAsStringSync([for (final row in rows) jsonEncode(row)].join('\n'));
    print(
      '$model: ${rows.length} replies, '
      '${rows.where((row) => row['failure'] != null).length} failed',
    );
  }, timeout: const Timeout(Duration(minutes: 40)));
}
