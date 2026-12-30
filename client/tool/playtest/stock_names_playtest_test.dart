// ignore_for_file: avoid_print

// The stock names playtest (#1442): how often a real model gives something
// new one of the names the app disallows. Drafts (a character, campaign fill,
// an outline) and single story turns that need a new name are each run many
// times through the app's own services, and the names are counted in code.
//
// It costs credits, and runs only by explicit path, from client/:
//
//   AZERPG_PLAYTEST_KEY       the OpenRouter key; without it, skipped
//   AZERPG_PLAYTEST_CONFIRM   yes to spend; otherwise skipped
//   AZERPG_PLAYTEST_MODEL     model ID (default: the app's default model)
//   AZERPG_PLAYTEST_LABEL     before, after or another word for the report
//   AZERPG_PLAYTEST_ONLY      comma-separated parts: character, fill,
//                             outline, narration
//   AZERPG_PLAYTEST_PARALLEL  requests at once (default 16)
//   AZERPG_PLAYTEST_OUT       the folder for the report (default
//                             ../thoughts/shared/playtests)
//
//   flutter test tool/playtest/stock_names_playtest_test.dart
//
// The key is kept in memory. The stories are written for this test, and use
// none of the disallowed names.
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart'
    hide defaultMaxOutputTokens, defaultModel, defaultTemperature;
import 'package:azerpg_client/services/campaign_prompt_settings.dart';
import 'package:azerpg_client/services/campaigns/campaign_fill_generator.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/character_generator.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:azerpg_client/services/inference_provider.dart';
import 'package:azerpg_client/services/model_router.dart';
import 'package:azerpg_client/services/outlines/outline_service.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../test/support/fakes.dart';
import '../../test/support/memory_database.dart';
import '../../test/support/model_router.dart';

/// The names of the issue, kept here so the baseline runs on code that has
/// no list.
const _listed = [
  'Marta', 'Corvin', 'Corbin', 'Mara', 'Caelum', 'Corvus', 'Lysandra', //
  'Nyx', 'Isolde', 'Kaela', 'Kael', 'Sylas', 'Silas', 'Bram', 'Borin',
  'Lyra', 'Lysa', 'Hemlock', 'Vorlag', 'Elara', 'Heston', 'Thalric',
  'Vaelen', 'Valerius', 'Alaric', 'Lissa', 'Voss', 'Theron', 'Nyxara',
  'Kaelen', 'Caelen', 'Aldric', 'Vance', 'Maren',
];

final _listedName = RegExp('\\b(?:${_listed.join('|')})\\b');

typedef _Story = ({
  String title,
  String premise,
  String player,
  String playerText,
  String npc,
  String npcText,
});

const _stories = <_Story>[
  (
    title: 'Letters for the Ash Coast',
    premise:
        'Ari must carry a sealed letter out of Saltmere before the winter '
        'storms close the harbour.',
    player: 'Ari',
    playerText: 'A former soldier who carries sealed letters.',
    npc: 'Edrin',
    npcText: 'The careful, tired harbour master of Saltmere.',
  ),
  (
    title: 'The Night Desk',
    premise:
        'Dana, a night editor at a failing city newspaper, has been sent '
        'proof that the mayor bought an election.',
    player: 'Dana',
    playerText: 'A night editor who trusts paper more than people.',
    npc: 'Teodor',
    npcText: 'The newspaper\'s photographer, broke and always early.',
  ),
  (
    title: 'Cold Orbit',
    premise:
        'The survey ship Patient Hand has woken its crew forty years early, '
        'and one sleeping berth is empty.',
    player: 'Ines',
    playerText: 'The ship\'s engineer, practical and short of sleep.',
    npc: 'Okoro',
    npcText: 'The ship\'s doctor, who counted the berths twice.',
  ),
];

/// Actions that each need a name nobody has said yet.
const _actions = [
  'I stop the first stranger who comes by and ask their name.',
  'I ask who was in charge here before, and what they were called.',
  'I look for a list of names pinned up somewhere and read it aloud.',
  'I ask who can get us past the guards, and wait for a name.',
  'I open the door. A woman I have never met introduces herself.',
  'I ask the old man in the corner about his family, each by name.',
  'I read the signature at the bottom of the page.',
  'I ask who died here, and who found the body.',
];

const _concepts = [
  'a lighthouse keeper who smuggles letters',
  'a retired duelist running a tea house',
  'a cartographer who cannot remember her own village',
  'a monk who broke a vow of silence to save a stranger',
  'a cheerful gravedigger with a debt to the river guild',
  'a detective in a rainy port city',
  'a pilot who has lost her licence',
  'an elven ranger who guards a dead forest',
  'a dark sorcerer with a kind streak',
  'a young thief who steals only from temples',
];

typedef _Result = ({String part, String source, String text, String? failed});

void main() {
  final env = Platform.environment;
  String or(String name, String fallback) {
    final value = env[name]?.trim() ?? '';
    return value.isEmpty ? fallback : value;
  }

  final key = or('AZERPG_PLAYTEST_KEY', '');
  final model = or('AZERPG_PLAYTEST_MODEL', defaultModel);
  final label = or('AZERPG_PLAYTEST_LABEL', 'run');
  final only = or(
    'AZERPG_PLAYTEST_ONLY',
    'character,fill,outline,narration',
  ).split(',').map((part) => part.trim()).toSet();
  final parallel = int.parse(or('AZERPG_PLAYTEST_PARALLEL', '16'));
  final out = or('AZERPG_PLAYTEST_OUT', '../thoughts/shared/playtests');

  test(
    'stock names on $model',
    () async {
      final keys = InMemorySecureKeyStore();
      await keys.writeProviderKey(InferenceProvider.openRouter.id, key);
      final web = http.Client();
      addTearDown(web.close);
      final models = SingleClientModels(
        buildInferenceClient(
          InferenceProvider.openRouter,
          readKey: keys.keyReaderFor(InferenceProvider.openRouter.id),
          model: model,
          temperature: defaultTemperature,
          maxOutputTokens: defaultMaxOutputTokens,
        ),
      );

      Future<(MemoryDatabase, String)> campaign(_Story story) async {
        final database = MemoryDatabase();
        for (final (id, role, name, text) in [
          ('pc', 'user', story.player, story.playerText),
          ('npc', 'npc', story.npc, story.npcText),
        ]) {
          await database.put('characters', id, {
            'id': id,
            'name': name,
            'role': role,
            'description': text,
          });
        }
        final made = await LocalCampaignStore.fromDatabase(database)
            .createCampaign(
              title: story.title,
              premise: story.premise,
              userCharacterId: 'pc',
              primaryNpcId: 'npc',
              playStyle: PlayStyle.narrative,
              campaignType: CampaignType.adventure,
            );
        return (database, made.id);
      }

      Future<String> character(int n) async => jsonEncode(
        await OpenRouterCharacterGenerator.routed(models).generate(
          role: n % 20 < _concepts.length ? 'npc' : 'user',
          concept: _concepts[n % _concepts.length],
        ),
      );

      Future<String> fill(int n) async {
        final story = _stories[n % _stories.length];
        final fields =
            await CampaignFillGenerator(
              testRouter(
                keys,
                httpClient: web,
                defaults: CampaignModelSettings(model: model),
              ),
            ).fillEmpty(
              cards: [
                {
                  'name': story.npc,
                  'role': 'npc',
                  'description': story.npcText,
                },
              ],
              fields: const {},
            );
        return jsonEncode({
          for (final MapEntry(:key, :value) in fields.entries) key.key: value,
        });
      }

      Future<String> outline(int n) async {
        final (database, id) = await campaign(_stories[n % _stories.length]);
        final draft =
            await OutlineService(
              database: database,
              mode: ProviderMode.direct,
              models: models,
            ).generate(id, {
              'mode': 'guided',
              'brief': 'Give the people the hero meets names of their own.',
              'act_count': 1,
              'scenes_per_act': 2,
              'beats_per_scene': 2,
            });
        return jsonEncode(draft.json);
      }

      Future<String> narration(int n) async {
        final story = _stories[n % _stories.length];
        final (database, id) = await campaign(story);
        final provider = DirectTurnProvider(
          store: LocalTurnStore(database, recapLabel: 'Recap'),
          models: models,
          storySummaries: false,
        );
        final text = StringBuffer();
        await for (final event in provider.stream(
          TurnTrace('names-$n'),
          campaignId: id,
          playerInput: _actions[n % _actions.length],
          turnId: 'names-$n',
        )) {
          if (event case TurnNarration(text: final part)) text.write(part);
        }
        return stripSpeakerTags(text.toString());
      }

      final parts = <String, (int, Future<String> Function(int))>{
        // The long ones first, so they do not run alone at the end.
        'outline': (10, outline),
        'fill': (20, fill),
        'character': (60, character),
        'narration': (120, narration),
      };
      String sourceOf(String part, int n) => switch (part) {
        'character' => _concepts[n % _concepts.length],
        _ => _stories[n % _stories.length].toString(),
      };
      final results = <_Result>[];
      final jobs = [
        for (final MapEntry(key: part, value: (count, run)) in parts.entries)
          if (only.contains(part))
            for (var n = 0; n < count; n++)
              () async {
                final source = sourceOf(part, n);
                try {
                  results.add((
                    part: part,
                    source: source,
                    text: await run(n),
                    failed: null,
                  ));
                } catch (error) {
                  results.add((
                    part: part,
                    source: source,
                    text: '',
                    failed: '$error'.replaceAll(key, '<key>'),
                  ));
                }
              },
      ];
      final watch = Stopwatch()..start();
      var next = 0;
      await Future.wait([
        for (var worker = 0; worker < parallel; worker++)
          () async {
            while (next < jobs.length) {
              await jobs[next++]();
            }
          }(),
      ]);

      final report = StringBuffer(
        '# Stock names, $label: $model\n\n'
        'Issue #1442. A result counts when it holds a listed name that its '
        'request did not.\n\n'
        '| Part | Results | With a listed name | Failed |\n'
        '| --- | --- | --- | --- |\n',
      );
      final details = StringBuffer();
      for (final part in parts.keys.where(only.contains)) {
        final all = results.where((result) => result.part == part);
        final read = all.where((result) => result.failed == null).toList();
        final names = <String, int>{};
        var hit = 0;
        for (final result in read) {
          final found = {
            for (final match in _listedName.allMatches(result.text)) match[0]!,
          }..removeWhere(result.source.contains);
          if (found.isNotEmpty) hit++;
          for (final name in found) {
            names[name] = (names[name] ?? 0) + 1;
          }
        }
        final line =
            '| $part | ${read.length} | $hit | '
            '${all.length - read.length} |';
        print(line);
        report.writeln(line);
        details
          ..writeln('\n## $part\n')
          ..writeln('Listed names: ${_counts(names)}\n')
          ..writeln(
            'Most common new capitalised words: ${_counts(_newWords(read))}',
          );
        for (final result in all.where((result) => result.failed != null)) {
          details.writeln('- Failed: ${result.failed}');
        }
      }
      report
        ..write(details)
        ..writeln('\nTook ${watch.elapsed.inSeconds} seconds.');
      expect(report.toString(), isNot(contains(key)));

      final name = model.replaceAll(RegExp(r'[^A-Za-z0-9._-]+'), '-');
      final day = DateTime.now().toIso8601String().substring(0, 10);
      Directory(out).createSync(recursive: true);
      final base = '$out/$day-1442-stock-names-$label-$name';
      File('$base.md').writeAsStringSync(report.toString());
      final raw = const JsonEncoder.withIndent(' ').convert([
        for (final result in results)
          {'part': result.part, 'text': result.text, 'failed': result.failed},
      ]);
      expect(raw, isNot(contains(key)));
      File('$base-raw.json').writeAsStringSync('$raw\n');
      print('Wrote $base.md in ${watch.elapsed.inSeconds} s');
    },
    skip: key.isEmpty || env['AZERPG_PLAYTEST_CONFIRM'] != 'yes'
        ? 'Set AZERPG_PLAYTEST_KEY and AZERPG_PLAYTEST_CONFIRM=yes: it costs '
              'credits'
        : null,
    timeout: const Timeout(Duration(minutes: 15)),
  );
}

/// The capitalised words in the middle of a sentence that a result's request
/// did not have, by how many results hold each.
Map<String, int> _newWords(List<_Result> results) {
  final counts = <String, int>{};
  for (final result in results) {
    final words = {
      for (final match in RegExp(
        r'(?<=[a-z,] )[A-Z][a-z]{2,}(?: [A-Z][a-z]{2,})*',
      ).allMatches(result.text))
        ...match[0]!.split(' '),
    }..removeWhere(result.source.contains);
    for (final word in words) {
      counts[word] = (counts[word] ?? 0) + 1;
    }
  }
  return counts;
}

String _counts(Map<String, int> counts) {
  final sorted = counts.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  return sorted.isEmpty
      ? 'none'
      : [for (final entry in sorted.take(20)) '${entry.key} ${entry.value}']
            .join(', ');
}
