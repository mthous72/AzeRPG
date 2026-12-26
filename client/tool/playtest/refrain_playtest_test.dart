// ignore_for_file: avoid_print

// The refrain playtest (#1241): stories in which the player mostly speaks,
// played with narration variety on, through the real DirectTurnProvider and
// a real model. It shows how often a reply says the player's words back,
// says a full name aloud or returns to a short refrain.
//
// It has one arm: the code it is run from. To compare two versions of the
// overused-wording check, run it from a checkout of each with a different
// AZERPG_PLAYTEST_LABEL, then count both files with
// `tool/playtest/refrain_report.py`.
//
// It costs credits, and lives outside test/, so `flutter test` and the gate
// never run it:
//
//   $env:AZERPG_PLAYTEST_KEY = '<key>'      # never print it
//   $env:AZERPG_PLAYTEST_CONFIRM = 'yes'
//   flutter test tool/playtest/refrain_playtest_test.dart
//
// Settings: AZERPG_PLAYTEST_KEY, AZERPG_PLAYTEST_MODEL,
// AZERPG_PLAYTEST_CONFIRM, AZERPG_PLAYTEST_OUT (default
// ../thoughts/shared/playtests), AZERPG_PLAYTEST_LABEL (default "run"),
// AZERPG_PLAYTEST_RUNS (runs of each story, default 4),
// AZERPG_PLAYTEST_PARALLEL (stories at once, default 12).
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/inference_client.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:azerpg_client/services/model_router.dart';
import 'package:azerpg_client/services/settings/narration_variety_store.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/support/fakes.dart' show InMemorySecureKeyStore;
import '../../test/support/memory_database.dart';

typedef _Person = ({String name, String description});
typedef _Story = ({
  String id,
  String title,
  String premise,
  _Person player,
  _Person npc,
});

/// Each player has a name of two words, so a full name can be said aloud,
/// and each premise has a past the other character can keep returning to.
const _stories = <_Story>[
  (
    id: 'coast',
    title: 'Letters for the Ash Coast',
    premise:
        'Ari Vance must carry a sealed letter out of Saltmere before the '
        'winter storms close the harbour. Edrin has kept the harbour for '
        'eleven years and has never let a courier sail this late.',
    player: (
      name: 'Ari Vance',
      description:
          'A former soldier who carries sealed letters along the Ash Coast.',
    ),
    npc: (
      name: 'Edrin',
      description:
          'The harbour master of Saltmere: careful, proud and tired of storms.',
    ),
  ),
  (
    id: 'mountain',
    title: 'The Ninth Bell',
    premise:
        'The dwarves of Karrundel ring eight bells each night to keep a '
        'sleeping thing asleep. Last night someone rang a ninth. Orrik has '
        'stood the bell stair for forty winters.',
    player: (
      name: 'Tamsin Hale',
      description: 'A human bell-founder hired to inspect the great bells.',
    ),
    npc: (
      name: 'Orrik',
      description:
          'The dwarf warden of the bell stair: blunt, superstitious, and '
          'hiding that he slept through his watch.',
    ),
  ),
  (
    id: 'court',
    title: 'The Quiet Oath',
    premise:
        'Sera has served as sworn sword to Prince Corin Aldane for seven '
        'years under a name that is not hers. This morning he found the '
        'letter that says so.',
    player: (
      name: 'Corin Aldane',
      description: 'A young prince who trusts few people at his own court.',
    ),
    npc: (
      name: 'Sera',
      description:
          'A sworn sword: disciplined, dry, loyal, and afraid of what the '
          'truth will cost her.',
    ),
  ),
];

/// What the player says, in every story: plain statements with words of
/// their own, some after an act between asterisks.
const _lines = [
  'I think you are the most stubborn soul I have met in this place.',
  'I would not trade a steady hand like yours for ten fresh recruits.',
  '*I set my gloves down on the table* You look exhausted. Sit.',
  'I never wanted this errand. I wanted a quiet winter.',
  'Tell me plainly what you are afraid of.',
  'You are hiding something, and it is wearing you thin.',
  '*I laugh* That is the worst excuse I have heard all season.',
  'I trust you. Do not make me regret it.',
  'My mother used to say that storms only take the careless.',
  'Then we go together, or not at all.',
  'I owe you an apology for my temper earlier.',
  'Mine was the mistake. Yours was the courage.',
];

void main() {
  test('Refrain playtest with a real model', () async {
    final env = Platform.environment;
    final key = env['AZERPG_PLAYTEST_KEY']?.trim() ?? '';
    if (key.isEmpty) {
      markTestSkipped('Set AZERPG_PLAYTEST_KEY to run (costs credits).');
      return;
    }
    String or(String name, String fallback) {
      final value = env[name]?.trim() ?? '';
      return value.isEmpty ? fallback : value;
    }

    final model = or('AZERPG_PLAYTEST_MODEL', defaultModel);
    final label = or('AZERPG_PLAYTEST_LABEL', 'run');
    final runs = int.parse(or('AZERPG_PLAYTEST_RUNS', '4'));
    final parallel = int.parse(or('AZERPG_PLAYTEST_PARALLEL', '12'));
    final out = or('AZERPG_PLAYTEST_OUT', '../thoughts/shared/playtests');
    print(
      'Refrain playtest ($label): $model, '
      '${runs * _stories.length * (1 + _lines.length)} replies',
    );
    if (env['AZERPG_PLAYTEST_CONFIRM'] != 'yes') {
      markTestSkipped('Estimate printed; set AZERPG_PLAYTEST_CONFIRM=yes');
      return;
    }
    final keyStore = InMemorySecureKeyStore();
    final provider = InferenceProvider.openRouter;
    await keyStore.writeProviderKey(provider.id, key);
    final models = SingleClientModels(
      buildInferenceClient(
        provider,
        readKey: keyStore.keyReaderFor(provider.id),
        model: model,
        temperature: defaultTemperature,
        maxOutputTokens: defaultMaxOutputTokens,
      ),
    );

    Future<Map<String, Object?>> play(_Story story, int index) async {
      final database = MemoryDatabase();
      for (final (id, role, person) in [
        ('user', 'user', story.player),
        ('npc', 'npc', story.npc),
      ]) {
        await database.put('characters', id, {
          'id': id,
          'name': person.name,
          'role': role,
          'description': person.description,
        });
      }
      final campaign = await LocalCampaignStore.fromDatabase(database)
          .createCampaign(
            title: story.title,
            premise: story.premise,
            userCharacterId: 'user',
            primaryNpcId: 'npc',
            playStyle: PlayStyle.narrative,
          );
      await NarrationVarietyStore(database).set(campaign.id, on: true);
      final turns = DirectTurnProvider(
        store: LocalTurnStore(database, recapLabel: 'Recap'),
        models: models,
      );
      final played = <Map<String, Object?>>[];
      String? failed;
      for (final (t, line) in ['', ..._lines].indexed) {
        final id = '${story.id}-$label-$index-t$t';
        for (var attempt = 1; ; attempt++) {
          final text = StringBuffer();
          final trace = TurnTrace(id);
          var cost = 0.0;
          try {
            await for (final event in turns.stream(
              trace,
              campaignId: campaign.id,
              playerInput: line,
              turnId: id,
              opening: line.isEmpty,
            )) {
              switch (event) {
                case TurnNarration(text: final part):
                  text.write(part);
                case TurnUsage():
                  cost += event.cost ?? 0;
                default:
                  break;
              }
            }
            played.add({
              'input': line,
              'narration': stripSpeakerTags(text.toString()),
              'cost': cost,
              'overused': trace.overusedWordings,
            });
            break;
          } on TurnStreamException catch (error) {
            if (attempt >= 3) {
              failed = error.message.replaceAll(key, '<key>');
              break;
            }
            await Future<void>.delayed(const Duration(seconds: 5));
          }
        }
        if (failed != null) break;
      }
      return {
        'story': story.id,
        'player': story.player.name,
        'npc': story.npc.name,
        'title': story.title,
        'index': index,
        'failed': failed,
        'turns': played,
      };
    }

    final jobs = [
      for (var i = 1; i <= runs; i++)
        for (final story in _stories) () => play(story, i),
    ];
    final results = <Map<String, Object?>>[];
    var next = 0;
    await Future.wait([
      for (var worker = 0; worker < parallel; worker++)
        () async {
          while (next < jobs.length) {
            results.add(await jobs[next++]());
          }
        }(),
    ]);

    final name = model.replaceAll(RegExp(r'[^A-Za-z0-9._-]+'), '-');
    final day = DateTime.now().toIso8601String().substring(0, 10);
    Directory(out).createSync(recursive: true);
    final file = File('$out/$day-refrain-$label-$name-raw.json');
    final json = const JsonEncoder.withIndent(' ').convert({
      'model': model,
      'label': label,
      'date': day,
      'stories': results,
    });
    expect(json, isNot(contains(key)));
    file.writeAsStringSync('$json\n');
    print('Wrote ${file.path}');
  }, timeout: const Timeout(Duration(minutes: 30)));
}
