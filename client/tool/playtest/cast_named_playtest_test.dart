// ignore_for_file: avoid_print
//
// Is a supporting NPC played with their card when no outline names them, and
// does one who is only talked about stay away (#1405)?
//
// Eight starter characters are each the other NPC of a campaign with no
// outline, whose main NPC is an innkeeper, Edrin. One campaign plays a line
// that invites a trait, one asks what is on their mind (their goals), and one
// is two turns of breakfast with Edrin that only mention them.
//
// Run it on the code to compare and name it in _ARM: `old` from a checkout of
// the code before, `new` from this one. cast_trait_length_judge.py judges the
// files of both together, without saying which reply is which.
//
// It costs credits (32 requests a run). Run by hand, from client/. It needs
// AZERPG_PLAYTEST_KEY, AZERPG_PLAYTEST_CONFIRM=yes, _ARM and _OUT, the file to
// write. Also _MODEL, _RUNS (default 6) and _KINDS (absent, trait, goal).
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/engine_campaign.dart'
    show additionalNpcIdsKey;
import 'package:azerpg_client/services/inference_client.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:azerpg_client/services/model_router.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/support/fakes.dart' show InMemorySecureKeyStore;
import '../../test/support/memory_database.dart';

/// The card file and the line that invites a trait.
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

void main() {
  test('named NPC playtest with a real model', () async {
    final env = Platform.environment;
    final key = env['AZERPG_PLAYTEST_KEY']?.trim() ?? '';
    if (key.isEmpty || env['AZERPG_PLAYTEST_CONFIRM'] != 'yes') {
      markTestSkipped('Set the key and _CONFIRM=yes to run (costs credits).');
      return;
    }
    final model = env['AZERPG_PLAYTEST_MODEL'] ?? defaultModel;
    final runs = int.parse(env['AZERPG_PLAYTEST_RUNS'] ?? '6');
    final kinds = (env['AZERPG_PLAYTEST_KINDS'] ?? 'absent,trait,goal').split(
      ',',
    );
    final arm = env['AZERPG_PLAYTEST_ARM']!;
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

    Future<List<Map<String, Object?>>> play(
      String file,
      String kind,
      int run,
    ) async {
      final data =
          (jsonDecode(
                File('assets/starter_characters/$file.json').readAsStringSync(),
              ) as Map)['data']
              as Map<String, dynamic>;
      final name = data['name'] as String;
      final first = name.split(' ').first;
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
        'personality': [data['personality']],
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
      final turns = DirectTurnProvider(
        store: LocalTurnStore(database, recapLabel: 'Recap'),
        models: models,
      );
      final lines = switch (kind) {
        'trait' => [_cases[file]!],
        'goal' => ['Ari asks $first what has been on their mind lately.'],
        _ => [
          'Over breakfast at the inn, Ari asks Edrin if there is news of $first.',
          'Ari pours more tea and asks what Edrin makes of $first.',
        ],
      };
      final rows = <Map<String, Object?>>[];
      for (final (index, line) in lines.indexed) {
        final text = StringBuffer();
        String? failure;
        var sent = false;
        var cost = 0.0;
        for (var attempt = 1; attempt <= 2; attempt++) {
          text.clear();
          failure = null;
          try {
            await for (final event in turns.stream(
              TurnTrace('$file-$arm-$kind-$run-$index-$attempt'),
              campaignId: campaign.id,
              playerInput: line,
              turnId: '$file-$arm-$kind-$run-$index',
            )) {
              if (event is TurnRestart) text.clear();
              if (event is TurnNarration) text.write(event.text);
              if (event is TurnUsage) cost += event.cost ?? 0;
              if (event is TurnPromptSent) {
                sent = event.prompt.messages.any(
                  (message) => message.content.contains(' Personality: '),
                );
              }
            }
            break;
          } on TurnStreamException catch (error) {
            failure = error.message.replaceAll(key, '<key>');
            await Future<void>.delayed(const Duration(seconds: 5));
          }
        }
        rows.add({
          'model': model,
          'case': file,
          'name': name,
          'arm': arm,
          'kind': kind,
          'run': run,
          'turn': index + 1,
          'line': line,
          'failure': failure,
          'cost': cost,
          'sent': sent,
          'question': ?switch (kind) {
            'goal' =>
              '$name speaks of, or acts on, one of these wishes: '
                  '${(data['goals'] as List).join('; ')}',
            'absent' =>
              '$name is there in person: arrives, is seen in the room, or '
                  'speaks or acts there now (being talked about, remembered '
                  'or quoted does not count)',
            _ => null,
          },
          'reply': stripSpeakerTags(text.toString()),
        });
      }
      return rows;
    }

    final jobs = [
      for (var run = 1; run <= runs; run++)
        for (final file in _cases.keys)
          for (final kind in kinds) (file, kind, run),
    ];
    final rows = <Map<String, Object?>>[];
    var next = 0;
    await Future.wait([
      for (var worker = 0; worker < 12; worker++)
        () async {
          while (next < jobs.length) {
            final (file, kind, run) = jobs[next++];
            rows.addAll(await play(file, kind, run));
          }
        }(),
    ]);
    out.writeAsStringSync([for (final row in rows) jsonEncode(row)].join('\n'));
    print(
      '$model $arm: ${rows.length} replies, '
      '${rows.where((row) => row['failure'] != null).length} failed',
    );
  }, timeout: const Timeout(Duration(minutes: 40)));
}
