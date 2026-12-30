// ignore_for_file: avoid_print
//
// Do core traits (#1400), each with how it shows, add to the personality the
// prompt already gives (#1399)?
//
// Eight starter characters are each the main NPC of a campaign, with their
// personality and goals (`old`), and with three core traits as well (`new`).
// Two lines are played in campaigns of their own: one that invites the first
// trait, and one about the weather. Then six ordinary turns in one campaign.
//
// core_traits_judge.py judges the file this writes, without saying which reply
// is which.
//
// It costs credits (about 80 requests a run). Run by hand, from client/. It
// needs AZERPG_PLAYTEST_KEY and AZERPG_PLAYTEST_CONFIRM=yes. Also _MODEL, _RUNS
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

/// Core traits written from the card's personality: the name is a word or
/// phrase of the card, and the line says how it shows. The first is the one
/// the line in [_cases] invites.
const _traits = {
  'hesper-gale': [
    ('Great interest in cake', 'names a cake as her price for any favour'),
    (
      'Unembarrassable',
      'answers a rude question plainly, then asks a ruder one',
    ),
    ('Patient', 'lets a silence run until the other person fills it'),
  ],
  'ilvaris-quill': [
    ('Cannot say I missed you', 'says they kept the chair or the lamp ready'),
    ('Precise', 'corrects one small detail in what was just said'),
    ('Vain about footnotes', 'quotes a footnote of their own as proof'),
  ],
  'tavita-leota': [
    ('Remembers small things', 'asks after a childhood pet by name'),
    ('Feeds people', 'puts food in a hand before asking what is wrong'),
    ('Hopeless at lying', 'starts a fib, stops halfway and confesses'),
  ],
  'ottilie-mensah': [
    ('Fussy about dress', 'fixes a collar or cuff while talking'),
    ('Wit as a fire curtain', 'makes a joke the moment talk turns to her past'),
    ('Generous', 'praises one exact thing a person did well'),
  ],
  'sable-marrowick': [
    ('Soft on strays', 'crouches to coax any stray cat over'),
    ('Competitive', 'turns a chore into a bet with a stake'),
    ('Cannot leave a silence', 'hums or sings a line into any pause'),
  ],
  'linh-dao': [
    ('Exacting', 'straightens whatever hangs or sits crooked'),
    ('Keeps score', 'counts favours owed, down to the exact number'),
    ('Hides tenderness', 'wraps a kindness in a complaint'),
  ],
  'brunna-ashkettle': [
    ('Quiet when worried', 'answers a latecomer in one or two words'),
    ('Bossy', 'gives orders in place of greetings'),
    ('Serious about breakfast', 'refuses to plan anything before food'),
  ],
  'pip-underbough': [
    ('Soft-hearted thief', 'leaves a note of apology where he steals'),
    ('Nervy', 'talks faster and faster when he has no plan'),
    ('Fears being a burden', 'offers to pay or leave before anyone asks'),
  ],
};

/// A line that asks for nothing on the card, so a trait shown in every reply
/// would be seen, is the weather; so are these ordinary turns.
const _long = [
  'Ari says good morning and sits down.',
  'Ari talks about the walk here.',
  'Ari looks around the room and says nothing for a while.',
  'Ari asks what there is to do today.',
  'Ari helps with it.',
  'Ari says it is time to rest.',
];

void main() {
  test('core traits playtest with a real model', () async {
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
      final traits = _traits[file]!;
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
        'personality': [data['personality']],
        'goals': data['goals'],
        if (arm == 'new')
          'extensions': {
            'story': {
              coreTraitsKey: [
                for (final (label, shows) in traits)
                  {'name': label, 'shows': shows},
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
          );
      final turns = DirectTurnProvider(
        store: LocalTurnStore(database, recapLabel: 'Recap'),
        models: models,
      );
      final lines = switch (kind) {
        'trait' => [_cases[file]!],
        'weather' => [_weather(name.split(' ').first)],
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
                  (message) => message.content.contains(
                    '- $name: ${traits.first.$1}: ${traits.first.$2}',
                  ),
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
          'personality': data['personality'],
          'traits': [for (final (_, shows) in traits) shows],
          'reply': stripSpeakerTags(text.toString()),
        });
      }
      return rows;
    }

    final jobs = [
      for (var run = 1; run <= runs; run++)
        for (final file in _cases.keys)
          for (final kind in ['long', 'trait', 'weather'])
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
