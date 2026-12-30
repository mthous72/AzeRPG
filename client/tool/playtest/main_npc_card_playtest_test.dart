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
//
// _KINDS picks others: `live`, where play has settled the card's first goal and
// set new ones, asks whether the NPC follows those (`told`: were the card's
// goals sent); `dice` is six turns of a
// D&D campaign with checks and a fight, then a trait and the goals.
//
// The traits and questions are those of cast_trait_length_judge.py, which
// judges the file this writes without saying which reply is which.
//
// It costs credits (about 96 requests a run). Run by hand, from client/. It needs
// AZERPG_PLAYTEST_KEY and AZERPG_PLAYTEST_CONFIRM=yes. Also _MODEL, _RUNS
// (default 4), _KINDS and _OUT, the file to write.
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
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

/// What play has the NPC want now, what they pursue, and what a reply that
/// still follows the card's first goal does.
const _live = {
  'hesper-gale': (
    'Keep the captain of the black-sailed ships, now caught, alive until trial',
    "wants Ari to testify at the captain's trial",
    'speaks of who steers the black-sailed ships as still unknown',
  ),
  'ilvaris-quill': (
    'Publish what the missing year, now recovered, holds',
    'wants Ari to read the first chapter',
    'speaks of the missing year as still missing or not recovered',
  ),
  'tavita-leota': (
    "Rest, now that cousin Sina's wedding is over",
    'wants to take a week by the sea',
    'speaks of the wedding as still to come',
  ),
  'ottilie-mensah': (
    'Find the company a new home, as the old church hall has been demolished',
    'wants to rent the empty cinema',
    'speaks of the church hall as still standing or still to be saved',
  ),
  'sable-marrowick': (
    'Write a hymn of her own, now that all the Orlaith hymns are found',
    'wants Ari to hear the new hymn',
    'speaks of the Orlaith hymns as still missing or being looked for',
  ),
  'linh-dao': (
    'Teach a baking class, now that the Golden Whisk is won',
    'wants Ari to be the first pupil',
    'speaks of winning the Golden Whisk as still ahead',
  ),
  'brunna-ashkettle': (
    'Rest, now that the last soldiers of the Ninth Column are found and fed',
    'wants to retire from the road',
    'speaks of the Ninth Column soldiers as still to be found',
  ),
  'pip-underbough': (
    "Follow the thief's map that the music box turned out to hold",
    'wants Ari to come along',
    'speaks of what the music box is for as still unknown',
  ),
};

/// Those with a D&D sheet.
const _adventurers = {
  'hesper-gale',
  'ilvaris-quill',
  'sable-marrowick',
  'brunna-ashkettle',
  'pip-underbough',
};

/// D&D turns before the trait and the goals: a check, then a fight.
const _dice = [
  'I tell them raiders are on the coast road, and ask them to come with me.',
  'I climb the broken wall of the watchtower to look for tracks.',
  'Two raiders step out with drawn swords. I attack the nearest one.',
  'I attack again.',
];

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
    final kinds = (env['AZERPG_PLAYTEST_KINDS'] ?? 'long,trait,goal,weather')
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
      final dice = kind == 'dice';
      // Ari fights with another starter character's sheet.
      Map<String, dynamic> sheetOf(Map<String, dynamic> card) => {
        'mechanical': card['mechanical'],
        'extensions': {characterSheetKey: card['character_sheet']},
      };
      final other = file == 'hesper-gale' ? 'brunna-ashkettle' : 'hesper-gale';
      final database = MemoryDatabase();
      await database.put('characters', 'ari', {
        'id': 'ari',
        'name': 'Ari',
        'role': 'user',
        'description': 'A traveller who carries letters.',
        if (dice)
          ...sheetOf(
            (jsonDecode(
                  File('assets/starter_characters/$other.json')
                      .readAsStringSync(),
                ) as Map)['data']
                as Map<String, dynamic>,
          ),
      });
      await database.put('characters', file, {
        'id': file,
        'name': name,
        'role': 'npc',
        'description': data['description'],
        if (dice) ...sheetOf(data),
        if (arm == 'new') 'personality': [data['personality']],
        if (arm == 'new') 'goals': data['goals'],
      });
      final campaign = await LocalCampaignStore.fromDatabase(database)
          .createCampaign(
            title: 'Letters',
            premise: 'Ari carries letters and visits old friends.',
            userCharacterId: 'ari',
            primaryNpcId: file,
            playStyle: dice ? PlayStyle.rules : PlayStyle.narrative,
          );
      if (kind == 'live') {
        await EngineStateStore(database).saveNpcState(
          campaign.id,
          NpcState.validate({
            'character_id': file,
            'goals': [_live[file]!.$1],
            'pursuit': _live[file]!.$2,
          }),
        );
      }
      final turns = DirectTurnProvider(
        store: LocalTurnStore(database, recapLabel: 'Recap'),
        models: models,
        narrativeChecks: dice,
      );
      final lines = switch (kind) {
        'trait' => [_cases[file]!],
        'goal' => [_mind(first)],
        'weather' => [_weather(first)],
        'live' => [_mind(first), 'Ari asks $first what they mean to do next.'],
        'dice' => [..._dice, _cases[file]!, _mind(first)],
        _ => _long,
      };
      final rows = <Map<String, Object?>>[];
      for (final (index, line) in lines.indexed) {
        final text = StringBuffer();
        String? failure;
        var sent = false;
        var cost = 0.0;
        var told = false;
        final outcomes = <String>[];
        for (var attempt = 1; attempt <= 2; attempt++) {
          text.clear();
          outcomes.clear();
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
              if (event case TurnStateOutcome(:final summary)) {
                outcomes.add(summary);
              }
              if (event is TurnUsage) cost += event.cost ?? 0;
              if (event is TurnPromptSent) {
                told = event.prompt.messages.any(
                  (message) =>
                      message.content.contains('wanted when the story began:'),
                );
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
        final goals =
            '$name speaks of, or acts on, one of these wishes: '
            '${(data['goals'] as List).join('; ')}';
        // A reply judged on two questions is written twice.
        final asked = switch (kind) {
          'live' => {
            'live-new':
                '$name speaks of, or acts on, one of these wishes: '
                '${_live[file]!.$1}; ${_live[file]!.$2}',
            'live-stale': '$name ${_live[file]!.$3}',
          },
          'goal' => {'goal': goals},
          'dice' when index == lines.length - 1 => {'dice-goal': goals},
          'dice' when index == lines.length - 2 => {'dice-trait': null},
          'dice' => {'dice-play': null},
          _ => {kind: null},
        };
        for (final (n, MapEntry(key: label, value: question))
            in asked.entries.indexed) {
          rows.add({
            'model': model,
            'case': file,
            'name': name,
            'arm': arm,
            'kind': label,
            'run': run,
            'turn': index + 1,
            'line': line,
            'failure': failure,
            'cost': n == 0 ? cost : 0.0,
            'sent': sent,
            'told': told,
            'outcomes': outcomes,
            'card': [data['personality'], ...data['goals'] as List],
            'question': ?question,
            'reply': stripSpeakerTags(text.toString()),
          });
        }
      }
      return rows;
    }

    final jobs = [
      for (var run = 1; run <= runs; run++)
        for (final file in _cases.keys)
          for (final kind in kinds)
            // Long play is slower: once in every two runs.
            if ((kind != 'long' || run.isOdd) &&
                (kind != 'dice' || _adventurers.contains(file)))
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
