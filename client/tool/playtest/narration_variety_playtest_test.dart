// ignore_for_file: avoid_print

// The narration variety playtest: the same stories played with neither
// switch, the NPC action draw (#835) alone, narration variety alone, and
// both (the default), through the real DirectTurnProvider and a real model.
//
// Two parts per arm:
//   openings  one premise opened many times: how alike playthroughs start
//   runs      three premises, an opening and 12 scripted lines each: how
//             much a story repeats itself
//
// The raw replies are written as JSON for
// `tool/playtest/narration_variety_report.py`, which counts and tabulates
// them. It costs credits, and lives outside test/, so `flutter test` and the
// gate never run it:
//
//   $env:AZERPG_PLAYTEST_KEY = '<key>'      # never print it
//   $env:AZERPG_PLAYTEST_CONFIRM = 'yes'
//   flutter test tool/playtest/narration_variety_playtest_test.dart
//
// Settings: AZERPG_PLAYTEST_KEY, AZERPG_PLAYTEST_MODEL,
// AZERPG_PLAYTEST_CONFIRM, AZERPG_PLAYTEST_OUT (default
// ../thoughts/shared/playtests), AZERPG_PLAYTEST_OPENINGS (default 15),
// AZERPG_PLAYTEST_RUNS (runs of each premise, default 1),
// AZERPG_PLAYTEST_ARMS (such as off,both; default all),
// AZERPG_PLAYTEST_PARALLEL (stories at once, default 12).
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/inference_client.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:azerpg_client/services/model_router.dart';
import 'package:azerpg_client/services/settings/advanced_features_store.dart';
import 'package:azerpg_client/services/settings/narration_variety_store.dart';
import 'package:azerpg_client/services/settings/npc_intent_store.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/support/fakes.dart' show InMemorySecureKeyStore;
import '../../test/support/memory_database.dart';

enum _Arm {
  off(draws: false, varies: false),
  npc(draws: true, varies: false),
  variety(draws: false, varies: true),
  both(draws: true, varies: true);

  const _Arm({required this.draws, required this.varies});
  final bool draws;
  final bool varies;
}

typedef _Person = ({String name, String description});
typedef _Story = ({
  String id,
  String title,
  String premise,
  _Person player,
  _Person npc,
});

const _stories = <_Story>[
  (
    id: 'coast',
    title: 'Letters for the Ash Coast',
    premise:
        'Ari must carry a sealed letter out of Saltmere before the winter '
        'storms close the harbour.',
    player: (
      name: 'Ari',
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
        'sleeping thing asleep. Last night someone rang a ninth.',
    player: (
      name: 'Tamsin',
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
    id: 'forest',
    title: 'What the Hedge Wants',
    premise:
        'In the Tangle, a living hedge maze, a fey court has lost its queen '
        'and will trade a stolen name for her return.',
    player: (
      name: 'Bram',
      description: 'A hedge-witch whose sister no longer knows her own name.',
    ),
    npc: (
      name: 'Vessa',
      description:
          'A fox-faced fey guide who cannot lie and resents every question.',
    ),
  ),
];

/// Player lines that fit any of the stories.
List<String> _lines(String npc) => [
  'I ask $npc what I most need to know before we go any further.',
  'I look over the place carefully for anything out of order.',
  'I tell $npc I do not believe that is the whole truth.',
  'I pick up the nearest thing that does not belong here and examine it.',
  'I head off towards the most dangerous part of the way ahead.',
  'I stop and listen.',
  'I offer $npc something of mine in exchange for help.',
  'I try the way that is blocked.',
  'I ask who else has come this way.',
  'I hide and wait to see who passes.',
  'I tell $npc about someone I lost.',
  'I press on, whatever $npc says.',
];

void main() {
  test('Narration variety playtest with a real model', () async {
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
    final openings = int.parse(or('AZERPG_PLAYTEST_OPENINGS', '15'));
    final runs = int.parse(or('AZERPG_PLAYTEST_RUNS', '1'));
    final parallel = int.parse(or('AZERPG_PLAYTEST_PARALLEL', '12'));
    final out = or('AZERPG_PLAYTEST_OUT', '../thoughts/shared/playtests');
    final turnCount = 1 + _lines('').length;
    // Which arms to play: all of them, or some by name.
    final named = or('AZERPG_PLAYTEST_ARMS', '').split(',');
    final arms = [
      for (final arm in _Arm.values)
        if (named.contains(arm.name) || named.first.isEmpty) arm,
    ];
    final stories = arms.length * runs * _stories.length;
    print(
      'Narration variety playtest: $model, '
      '${arms.length * openings + stories * turnCount} replies, '
      'and up to one more request for each',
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

    Future<Map<String, Object?>> play(
      _Arm arm,
      _Story story,
      String part,
      int index,
      List<String> lines,
    ) async {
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
      await database.putSetting(AdvancedFeaturesStore.key, true);
      await NpcIntentStore(database).set(campaign.id, on: arm.draws);
      await NarrationVarietyStore(database).set(campaign.id, on: arm.varies);
      final turns = DirectTurnProvider(
        store: LocalTurnStore(database, recapLabel: 'Recap'),
        models: models,
      );
      final played = <Map<String, Object?>>[];
      String? failed;
      for (final (t, line) in ['', ...lines].indexed) {
        final id = '$part-${story.id}-${arm.name}-$index-t$t';
        for (var attempt = 1; ; attempt++) {
          final text = StringBuffer();
          final trace = TurnTrace(id);
          final watch = Stopwatch()..start();
          int? firstWords;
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
                  firstWords ??= watch.elapsedMilliseconds;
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
              'first_words_ms': firstWords,
              'ms': watch.elapsedMilliseconds,
              'cost': cost,
              'opening_drawn': trace.openingDrawn,
              'opening_failed': trace.openingIdeaFailed,
              'npc_drawn': trace.npcIntentDrawn,
              'npc_failed': trace.npcIntentFailed,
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
        'arm': arm.name,
        'part': part,
        'story': story.id,
        'index': index,
        'failed': failed,
        'turns': played,
      };
    }

    final jobs = [
      // The long ones first, so they do not wait for the openings.
      for (var i = 1; i <= runs; i++)
        for (final story in _stories)
          for (final arm in arms)
            () => play(arm, story, 'run', i, _lines(story.npc.name)),
      for (var i = 1; i <= openings; i++)
        for (final arm in arms)
          () => play(arm, _stories.first, 'opening', i, const []),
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
    final file = File('$out/$day-narration-variety-$name-raw.json');
    final json = const JsonEncoder.withIndent(' ')
        .convert({'model': model, 'date': day, 'stories': results});
    expect(json, isNot(contains(key)));
    file.writeAsStringSync('$json\n');
    print('Wrote ${file.path}');
  }, timeout: const Timeout(Duration(minutes: 20)));
}
