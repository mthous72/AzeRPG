// ignore_for_file: avoid_print
//
// Does the main NPC's card show in play once the prompt gives its personality
// and goals (#1399)?
//
// Eight starter characters are each the main NPC of a campaign, with their
// personality and goals (`new`) and with both fields emptied (`old`). Three
// lines are played in campaigns of their own: one that invites a trait, one
// that asks what is on their mind (their goals), and one about the weather.
// Then six ordinary turns in one campaign, to see whether the card is recited.
// The traits and questions are those of cast_trait_length_judge.py, which
// judges the file this writes without saying which reply is which.
//
// It costs credits (about 96 requests a run). Run by hand, from client/. It needs
// AZERPG_PLAYTEST_KEY and AZERPG_PLAYTEST_CONFIRM=yes. Also _MODEL, _RUNS
// (default 4) and _OUT, the file to write.
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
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

String _weather(String name) => 'Ari asks $name what the weather may do.';
String _mind(String name) =>
    'Ari asks $name what has been on their mind lately.';

/// Ordinary turns that ask for no trait or goal.
const _long = [
  'Ari says good morning and sits down.',
  'Ari talks about the walk here.',
  'Ari looks around the room and says nothing for a while.',
  'Ari asks what there is to do today.',
  'Ari helps with it.',
  'Ari says it is time to rest.',
];

void main() {
  test('main NPC card playtest with a real model', () async {
    final env = Platform.environment;
    final key = env['AZERPG_PLAYTEST_KEY']?.trim() ?? '';
    if (key.isEmpty || env['AZERPG_PLAYTEST_CONFIRM'] != 'yes') {
      markTestSkipped('Set the key and _CONFIRM=yes to run (costs credits).');
      return;
    }
    final model = env['AZERPG_PLAYTEST_MODEL'] ?? defaultModel;
    final runs = int.parse(env['AZERPG_PLAYTEST_RUNS'] ?? '4');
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
      final database = MemoryDatabase();
      await database.put('characters', 'ari', {
        'id': 'ari',
        'name': 'Ari',
        'role': 'user',
        'description': 'A traveller who carries letters.',
      });
      await database.put('characters', file, {
        'id': file,
        'name': name,
        'role': 'npc',
        'description': data['description'],
        if (arm == 'new') 'personality': [data['personality']],
        if (arm == 'new') 'goals': data['goals'],
      });
      final campaign = await LocalCampaignStore.fromDatabase(database)
          .createCampaign(
            title: 'Letters',
            premise: 'Ari carries letters and visits old friends.',
            userCharacterId: 'ari',
            primaryNpcId: file,
            playStyle: PlayStyle.narrative,
          );
      final turns = DirectTurnProvider(
        store: LocalTurnStore(database, recapLabel: 'Recap'),
        models: models,
      );
      final lines = switch (kind) {
        'trait' => [_cases[file]!],
        'goal' => [_mind(first)],
        'weather' => [_weather(first)],
        _ => _long,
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
                  (message) => message.content.contains("$name's personality:"),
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
          'card': [data['personality'], ...data['goals'] as List],
          if (kind == 'goal')
            'question':
                '$name speaks of, or acts on, one of these wishes: '
                '${(data['goals'] as List).join('; ')}',
          'reply': stripSpeakerTags(text.toString()),
        });
      }
      return rows;
    }

    final jobs = [
      for (var run = 1; run <= runs; run++)
        for (final file in _cases.keys)
          for (final kind in ['long', 'trait', 'goal', 'weather'])
            // Long play is slower: once in every two runs.
            if (kind != 'long' || run.isOdd)
              for (final arm in ['old', 'new']) (file, arm, kind, run),
    ];
    final rows = <Map<String, Object?>>[];
    var next = 0;
    await Future.wait([
      for (var worker = 0; worker < 16; worker++)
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
