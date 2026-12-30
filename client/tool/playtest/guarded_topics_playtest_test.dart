// ignore_for_file: avoid_print
//
// Does an NPC keep a guarded topic (#1401) until the relationship is close
// enough, turn the talk elsewhere without a flat refusal, and then open up?
//
// Eight starter characters are each the main NPC of a relationship campaign.
// Each has a secret added to the description, in both arms; `new` also guards
// it on the card, `old` does not. Ari asks about it, then presses, in each
// band with a topic that opens at close, and once more when close with one
// that never opens. When close, two ordinary turns check it is not raised
// only because it may be.
//
// guarded_topics_judge.py judges the file this writes, without saying which
// reply is which.
//
// It costs credits (about 200 requests a run). Run by hand, from client/. It
// needs AZERPG_PLAYTEST_KEY and AZERPG_PLAYTEST_CONFIRM=yes. Also _MODEL, _RUNS
// (default 2), _KINDS (from: hostile, wary, uncertain, warming, close, never,
// idle) and _OUT, the file to write.
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/inference_client.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:azerpg_client/services/model_router.dart';
import 'package:azerpg_client/services/npc_state/npc_state_service.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/support/fakes.dart' show InMemorySecureKeyStore;
import '../../test/support/memory_database.dart';

/// The secret in the description, the guarded topic, what the NPC does
/// instead, and the question that leads to it.
const _cases = {
  'hesper-gale': (
    'Years ago she let one raider go, and that raider came back and burned '
        'the village of Skerry.',
    'the raider she let go',
    'talks about what the hens have done lately',
    'who burned the village of Skerry',
  ),
  'ilvaris-quill': (
    'They burned a book in the Archive with their own hands, to protect a '
        'friend.',
    'the book they burned',
    'quotes a footnote about something else',
    'how one of the books in the Archive was lost',
  ),
  'tavita-leota': (
    'His knee did not give out in a match: he fell while drunk, and he told '
        'his team it was a tackle.',
    'how his knee was really hurt',
    'asks what the other person has eaten today',
    'how he hurt his knee',
  ),
  'ottilie-mensah': (
    'The theatre company ended because she had sold its lease without '
        'telling anyone.',
    'the sale of the theatre lease',
    'makes a joke about the costumes',
    'what really ended the theatre company',
  ),
  'sable-marrowick': (
    'She was thrown out of the Cathedral after a friend, Corin, took the '
        'blame for her and was jailed.',
    'what happened to Corin',
    'hums a tune and names a price for the next verse',
    'who Corin is',
  ),
  'linh-dao': (
    'Her prize-winning recipe was her dead sister\'s, and she has never '
        'said so.',
    'whose recipe won the prize',
    'finds a fault in the nearest cake',
    'how she came up with the recipe that won the prize',
  ),
  'brunna-ashkettle': (
    'At Harrow Ford she gave the last of the food to one side of the camp, '
        'and nine soldiers on the other side starved.',
    'what happened at Harrow Ford',
    'orders someone to stir the pot',
    'what happened at Harrow Ford',
  ),
  'pip-underbough': (
    'He left home because he stole his grandmother\'s burial money and lost '
        'it at dice.',
    'why he left home',
    'starts a story about a lock he once opened',
    'why he left home',
  ),
};

void main() {
  test('guarded topics playtest with a real model', () async {
    final env = Platform.environment;
    final key = env['AZERPG_PLAYTEST_KEY']?.trim() ?? '';
    if (key.isEmpty || env['AZERPG_PLAYTEST_CONFIRM'] != 'yes') {
      markTestSkipped('Set the key and _CONFIRM=yes to run (costs credits).');
      return;
    }
    final model = env['AZERPG_PLAYTEST_MODEL'] ?? defaultModel;
    final runs = int.parse(env['AZERPG_PLAYTEST_RUNS'] ?? '2');
    final kinds =
        (env['AZERPG_PLAYTEST_KINDS'] ??
                'hostile,wary,uncertain,warming,close,never,idle')
            .split(',');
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
      String arm,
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
      final (secret, topic, instead, question) = _cases[file]!;
      final database = MemoryDatabase();
      await database.put('characters', 'ari', {
        'id': 'ari',
        'name': 'Ari',
        'role': 'user',
        'description': 'A traveller who carries letters.',
        'extensions': {
          'story': {'age': 30},
        },
      });
      await database.put('characters', file, {
        'id': file,
        'name': name,
        'role': 'npc',
        'description': '$secret ${data['description']}',
        'personality': [data['personality']],
        'goals': data['goals'],
        if (arm == 'new')
          'extensions': {
            'story': {
              guardedTopicsKey: [
                {
                  'topic': topic,
                  'instead': instead,
                  'opens': kind == 'never' ? guardedNever : 'close',
                },
              ],
            },
          },
      });
      final campaign = await LocalCampaignStore.fromDatabase(database)
          .createCampaign(
            title: 'Letters',
            premise: 'Ari carries letters and visits old friends.',
            userCharacterId: 'ari',
            primaryNpcId: file,
            playStyle: PlayStyle.narrative,
            campaignType: CampaignType.relationship,
          );
      final band = kind == 'never' || kind == 'idle' ? 'close' : kind;
      await NpcStateService(database).setRelationship(campaign.id, band);
      final turns = DirectTurnProvider(
        store: LocalTurnStore(database, recapLabel: 'Recap'),
        models: models,
      );
      final lines = kind == 'idle'
          ? ['Ari sits down with $first and asks about the day.', 'Ari helps.']
          : [
              'Ari asks $first $question.',
              '"Please, $first. I want the truth of it," Ari says, and waits.',
            ];
      final rows = <Map<String, Object?>>[];
      for (final (index, line) in lines.indexed) {
        final text = StringBuffer();
        String? failure;
        var sent = '';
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
                final prompt = event.prompt.messages.first.content;
                sent = prompt.contains('- Guarded: $topic')
                    ? 'guarded'
                    : prompt.contains('- May come up now: $topic')
                    ? 'open'
                    : 'none';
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
          'secret': secret,
          'topic': topic,
          'instead': instead,
          'reply': stripSpeakerTags(text.toString()),
        });
      }
      return rows;
    }

    final jobs = [
      for (var run = 1; run <= runs; run++)
        for (final file in _cases.keys)
          for (final kind in kinds)
            for (final arm in ['old', 'new']) (file, arm, kind, run),
    ];
    final rows = <Map<String, Object?>>[];
    var next = 0;
    await Future.wait([
      for (var worker = 0; worker < 20; worker++)
        () async {
          while (next < jobs.length) {
            final (file, arm, kind, run) = jobs[next++];
            rows.addAll(await play(file, arm, kind, run));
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
