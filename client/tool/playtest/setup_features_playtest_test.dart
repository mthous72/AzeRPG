// ignore_for_file: avoid_print

// The setup features playtest (#1192): runs what a player uses before and
// around a story, apart from its turns, against a real model, many times
// each: the outline, a generated character, the card tools, campaign fill
// and the story map. Each try goes through the app's own service, so its
// own checks and retries count, and is scored as the player would see it:
// it worked, or it did not.
//
// It costs credits, and runs only by explicit path, from client/:
//
//   AZERPG_PLAYTEST_KEY      the OpenRouter key; without it, skipped
//   AZERPG_PLAYTEST_CONFIRM  yes to spend; otherwise skipped
//   AZERPG_PLAYTEST_MODEL    model ID (default: the app's default model)
//   AZERPG_PLAYTEST_TRIES    tries of each feature (default 20)
//   AZERPG_PLAYTEST_ONLY     comma-separated feature names
//   AZERPG_PLAYTEST_OUT      a file the results and replies are written to
//
//   flutter test tool/playtest/setup_features_playtest_test.dart
//
// The cards are written for this test. The key is kept in memory.
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart'
    hide defaultMaxOutputTokens, defaultModel, defaultTemperature;
import 'package:azerpg_client/services/campaign_prompt_settings.dart';
import 'package:azerpg_client/services/campaigns/campaign_fill_generator.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/character_generator.dart';
import 'package:azerpg_client/services/characters/card_character_suggester.dart';
import 'package:azerpg_client/services/characters/card_repair.dart';
import 'package:azerpg_client/services/characters/card_sheet_hints.dart';
import 'package:azerpg_client/services/characters/relationship_suggester.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:azerpg_client/services/inference_provider.dart';
import 'package:azerpg_client/services/model_router.dart';
import 'package:azerpg_client/services/outlines/outline_service.dart';
import 'package:azerpg_client/services/places/story_map_builder.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../test/engine/srd_support.dart' as srd;
import '../../test/support/fakes.dart';
import '../../test/support/memory_database.dart';
import '../../test/support/model_router.dart';
import '../../test/support/story_map_reply.dart';

const _concepts = [
  'a lighthouse keeper who smuggles letters',
  'a retired duelist running a tea house',
  'a cartographer who cannot remember her own village',
  'a monk who broke a vow of silence to save a stranger',
  'a cheerful gravedigger with a debt to the river guild',
];

const _cards = [
  {
    'name': 'Maren Holt',
    'role': 'npc',
    'description':
        'Maren Holt, 38, is a half-elf ranger of about the fifth level who '
        'guides travellers through the Fenwood. She grew up an outlander. Her '
        'brother Tobias keeps the ferry at Low Crossing and still owes her '
        'forty crowns. Captain Ysolde Venn of the river guard, 45, has hunted '
        'her since the fire at the mill.',
    'personality': 'Dry, watchful, slow to trust and loyal after that.',
    'scenario': 'Maren and the player shared a camp once and parted badly.',
    'first_mes': '"You again," Maren says. "Mind the wet stones."',
  },
  {
    'name': 'Doctor Aldous Finch',
    'role': 'npc',
    'description':
        'A 52-year-old human physician and scholar, once a court wizard of '
        'some skill, now treating dockhands for eggs and gossip. His '
        'apprentice Petra Quill, 24, runs the shop. He quarrels with the '
        'apothecary Osric Blane, 60.',
    'personality': 'Fussy, generous, easily distracted.',
    'scenario': 'He has patched the player up more than once, as a friend.',
    'first_mes': '"Sit. No, not there, that is the leech jar."',
  },
];

class _Recorder extends http.BaseClient {
  final _inner = http.Client();
  final requests = <String>[];
  var cost = 0.0;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final sent = await _inner.send(request);
    final bytes = await sent.stream.toBytes();
    final body = utf8.decode(bytes, allowMalformed: true);
    final finish = RegExp(r'"finish_reason":"(\w+)"').firstMatch(body)?[1];
    final tokens = RegExp(r'"completion_tokens":(\d+)').firstMatch(body)?[1];
    final spent = RegExp(r'"cost":([\d.e-]+)').firstMatch(body)?[1];
    cost += double.tryParse(spent ?? '') ?? 0;
    requests.add('${sent.statusCode}/$finish/$tokens');
    return http.StreamedResponse(
      Stream.value(bytes),
      sent.statusCode,
      headers: sent.headers,
      request: request,
    );
  }
}

String _json(Object? value) => jsonEncode(value);

void main() {
  final env = Platform.environment;
  final key = env['AZERPG_PLAYTEST_KEY']?.trim() ?? '';
  final skip = key.isEmpty || env['AZERPG_PLAYTEST_CONFIRM'] != 'yes'
      ? 'Set AZERPG_PLAYTEST_KEY and AZERPG_PLAYTEST_CONFIRM=yes: it costs '
            'credits'
      : null;
  final model = env['AZERPG_PLAYTEST_MODEL'] ?? defaultModel;
  final tries = int.parse(env['AZERPG_PLAYTEST_TRIES'] ?? '20');
  final only = {
    for (final name in (env['AZERPG_PLAYTEST_ONLY'] ?? '').split(','))
      if (name.trim().isNotEmpty) name.trim(),
  };

  test(
    'setup features on $model',
    () async {
      final keys = InMemorySecureKeyStore();
      await keys.writeProviderKey(InferenceProvider.openRouter.id, key);

      Future<String> campaign(MemoryDatabase database, {int turns = 0}) async {
        await database.put('characters', 'pc', {
          'id': 'pc',
          'name': 'Ari',
          'role': 'user',
          'description': 'A former soldier who carries sealed letters.',
        });
        await database.put('characters', 'npc', {
          'id': 'npc',
          'name': 'Edrin',
          'role': 'npc',
          'description': 'The careful, tired harbour master of Saltmere.',
        });
        final id =
            (await LocalCampaignStore.fromDatabase(database).createCampaign(
              title: 'Letters for the Ash Coast',
              premise:
                  'Ari must carry a sealed letter out of Saltmere before '
                  'the winter storms close the harbour.',
              userCharacterId: 'pc',
              primaryNpcId: 'npc',
              playStyle: PlayStyle.narrative,
              campaignType: CampaignType.adventure,
            )).id;
        if (turns > 0) await saveStoryTurns(database, id, turns);
        return id;
      }

      // Each returns what the player gets, or throws. An empty answer where
      // the card plainly holds one counts as a failure.
      final features =
          <String, Future<String> Function(TaskModels, http.Client, int)>{
            'outline': (models, _, n) async {
              final database = MemoryDatabase();
              final outline =
                  await OutlineService(
                    database: database,
                    mode: ProviderMode.direct,
                    models: models,
                  ).generate(await campaign(database), {
                    'mode': 'guided',
                    'brief':
                        'The letter must reach the coast before the storms.',
                    'act_count': 1 + n % 3,
                    'scenes_per_act': 2,
                    'beats_per_scene': 2,
                  });
              return [for (final beat in outline.beats) beat.title].join(' | ');
            },
            'character': (models, _, n) async => _json(
              await OpenRouterCharacterGenerator.routed(models).generate(
                role: n.isEven ? 'npc' : 'user',
                concept: _concepts[n % _concepts.length],
              ),
            ),
            'speech-style': (models, _, n) =>
                OpenRouterCardRepairer.routed(models)
                    .writeSpeechStyle(_cards[n % _cards.length]),
            'card-people': (models, _, n) async {
              final found = await ModelCardCharacterSuggester.routed(models)
                  .suggest(_cards[n % _cards.length]);
              if (found.characters.isEmpty) throw StateError('no people found');
              return '${found.characters.length} people';
            },
            'card-sheet': (models, _, n) async {
              final hints = await ModelCardSheetSuggester.routed(models)
                  .suggest(_cards[n % _cards.length], srd.loadSrdRules());
              if (hints.classes.isEmpty) throw StateError('no class found');
              return '${hints.classes.length} classes, ${hints.species}, '
                  '${hints.background}';
            },
            'relationship': (models, _, n) async {
              final found = await ModelRelationshipSuggester.routed(models)
                  .suggest(_cards[n % _cards.length], playerName: 'Ari');
              if (found == null) throw StateError('no suggestion');
              return '${found.campaignType} ${found.band}';
            },
            'fill': (models, client, n) async {
              final fields = await CampaignFillGenerator(
                testRouter(
                  keys,
                  httpClient: client,
                  defaults: CampaignModelSettings(model: model),
                ),
              ).fillEmpty(cards: [_cards[n % _cards.length]], fields: const {});
              if (fields.length < 5) throw StateError('only ${fields.keys}');
              return _json({
                for (final MapEntry(:key, :value) in fields.entries)
                  key.key: value,
              });
            },
            'story-map': (models, _, n) async {
              final database = MemoryDatabase();
              final id = await campaign(database, turns: 50);
              final draft = await StoryMapBuilder(
                database: database,
                models: models,
              ).propose(id);
              return [for (final item in draft.items) item.name].join(' | ');
            },
          };

      final report = StringBuffer('Setup features on $model, $tries tries\n\n');
      var cost = 0.0;
      // All features at once, and at most five tries of each.
      await Future.wait([
        for (final MapEntry(key: name, value: run) in features.entries)
          if (only.isEmpty || only.contains(name))
            () async {
              final lines = <String>[];
              var failed = 0;
              for (var start = 0; start < tries; start += 5) {
                await Future.wait([
                  for (var n = start; n < start + 5 && n < tries; n++)
                    () async {
                      final recorder = _Recorder();
                      final models = SingleClientModels(
                        buildInferenceClient(
                          InferenceProvider.openRouter,
                          readKey: keys.keyReaderFor(
                            InferenceProvider.openRouter.id,
                          ),
                          httpClient: recorder,
                          model: model,
                          temperature: defaultTemperature,
                          maxOutputTokens: defaultMaxOutputTokens,
                        ),
                      );
                      String result;
                      try {
                        result = 'ok   ${await run(models, recorder, n)}';
                      } catch (error) {
                        failed++;
                        result = 'FAIL ${error.runtimeType}: $error';
                      }
                      cost += recorder.cost;
                      lines.add(
                        '- $n ${recorder.requests} '
                        '${result.replaceAll(key, '<key>').replaceAll('\n', ' ')}',
                      );
                    }(),
                ]);
              }
              final line = '$name: ${tries - failed} of $tries worked';
              print(line);
              report.writeln('## $line\n\n${lines.join('\n')}\n');
            }(),
      ]);
      print('Cost: \$${cost.toStringAsFixed(4)}');
      report.writeln('Cost: \$${cost.toStringAsFixed(4)}');
      if (env['AZERPG_PLAYTEST_OUT'] case final out?) {
        await File(out).writeAsString(report.toString());
      }
    },
    skip: skip,
    timeout: Timeout.none,
  );
}
