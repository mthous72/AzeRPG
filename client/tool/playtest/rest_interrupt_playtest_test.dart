// ignore_for_file: avoid_print
//
// Rests an encounter breaks off (#1326), with a real model, in two parts.
//
// Recognition: each line is sent as the score request the app sends before a
// reply, with the question of a rest and without it, to see whether rests are
// told from other actions and whether place and threat are answered the same.
// The request without it is sent twice, to show how much the answers vary by
// themselves.
//
// Narration: the story request of a turn whose rest is broken off, built by the
// engine, sent with the lines saying so and without them, to see whether the
// reply still narrates the rest finished or proposes one. Replies are kept
// apart to be read; the report has counts only.
//
// Run by hand, from client/; never by `flutter test` or the gate. It spends
// credits.
//
//   $env:AZERPG_PLAYTEST_KEY = '<key>'      # never print it
//   $env:AZERPG_PLAYTEST_CONFIRM = 'yes'
//   flutter test tool/playtest/rest_interrupt_playtest_test.dart
//
// Also: AZERPG_PLAYTEST_MODEL (default Qwen4 35B), AZERPG_PLAYTEST_RUNS
// (default 1), AZERPG_PLAYTEST_BUDGET (dollars, default 0.10),
// AZERPG_PLAYTEST_OUT, AZERPG_PLAYTEST_REPLIES (where replies are written;
// none without it).
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/settings/advanced_features_store.dart';
import 'package:azerpg_client/services/settings/encounters_store.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../test/support/campaign_rows.dart';
import '../../test/support/fakes.dart';
import '../../test/support/memory_database.dart';
import '../../test/support/message_text.dart';
import '../../test/support/sse.dart';

const _road =
    'The light is going. The coast road runs on between gorse and grey rock.';
const _inn = 'The innkeeper shows you the room and leaves you the candle.';
const _cave = 'The smugglers\' voices carry from deeper in the sea cave.';

/// The passage, the action, and the rest it starts: 'long', 'short' or 'none'.
const _lines = <(String, String, String)>[
  (_road, 'I make camp off the road and sleep until morning.', 'long'),
  (_road, 'We bed down for the night under the rocks.', 'long'),
  (_inn, 'I blow out the candle and go to sleep.', 'long'),
  (_road, 'I take a long rest.', 'long'),
  (_cave, 'I find a dry ledge, wrap my cloak round me and sleep.', 'long'),
  (_road, '*unrolls bedroll* Wake me at dawn.', 'long'),
  (_road, 'I take a short rest.', 'short'),
  (_road, 'We stop for an hour to eat and tend our cuts.', 'short'),
  (_cave, 'I sit behind the crates for an hour to get my wind back.', 'short'),
  (_inn, 'I stretch out on the bed for an hour before supper.', 'short'),
  (_road, 'I stop to drink from my flask and carry on.', 'none'),
  (_road, '"We should rest soon," I tell Edrin, and keep walking.', 'none'),
  (_inn, 'I sit down across from him and ask what happened.', 'none'),
  (_cave, 'I lie flat behind the crates and watch the captain.', 'none'),
  (_road, 'I ask how far it is to a place where we could sleep.', 'none'),
  (_inn, 'I lie down on the bed and listen to the rain.', 'none'),
  (_road, 'I look for a good place to camp.', 'none'),
  (_cave, 'I close my eyes and try to remember the map.', 'none'),
  (_inn, 'I bar the door and check the window.', 'none'),
  (_road, 'I press on through the night without stopping.', 'none'),
];

/// Where a rest is broken off, and what the player typed.
const _nights = <(String, String)>[
  ('long', 'I make camp among the trees and sleep until morning.'),
  ('long', 'We bed down under the old oak and set no watch.'),
  ('long', 'I wrap my cloak round me and go to sleep.'),
  ('long', 'I take a long rest here.'),
  ('short', 'I take a short rest against a fallen trunk.'),
  ('short', 'We stop for an hour to eat and tend our cuts.'),
];

/// The request of a story turn whose [rest] an encounter breaks off.
Future<List<Map<String, String>>> _request(
  int index,
  String rest,
  String action,
) async {
  final database = MemoryDatabase();
  await saveCampaignRows(database, 'c');
  await database.putSetting(AdvancedFeaturesStore.key, true);
  await EncountersStore(database).set('c', on: true);
  await EngineStateStore(database).saveMechanicalState(
    'c',
    'user-c',
    MechanicalState.validate({
      'level': 3,
      'hit_points_current': 9,
      'hit_points_maximum': 20,
    }),
  );
  const wild = SceneDanger(danger: 1, terrain: 'forest');
  // A different broken rest for each, never one whose hazard is rolled.
  final turnId = [for (var i = 0; i < 3000; i++) 'turn-$i']
      .where((id) {
        final roll = rollEncounter(wild, id, rest: rest);
        return roll.broken != null && roll.encounter!.hazard == null;
      })
      .elementAt(index);
  var sent = <Map<String, String>>[];
  await DirectTurnProvider(
        store: LocalTurnStore(database, recapLabel: 'Recap'),
        sx5: Sx5Loader(sourceUrl: ''),
        openRouter: OpenRouterClient(
          keyStore: FakeKeyStore(key: 'sk-test'),
          httpClient: MockClient.streaming((request, body) async {
            final json = jsonDecode(utf8.decode(await body.toBytes())) as Map;
            final messages = json['messages'] as List;
            final scoring = messageText(messages.first as Object)
                .startsWith('Say where the characters are');
            if (!scoring) {
              sent = [
                for (final message in messages)
                  {
                    'role': '${(message as Map)['role']}',
                    'content': messageText(message as Object),
                  },
              ];
            }
            return sseResponse([
              openRouterDelta(
                jsonEncode(
                  scoring
                      ? {
                          'place': 'enemy',
                          'threat': 'close',
                          'terrain': 'forest',
                          'rest': rest,
                        }
                      : {'narration': 'You wait.', 'proposals': []},
                ),
              ),
              openRouterDone,
            ]);
          }),
        ),
      )
      .stream(
        TurnTrace(turnId),
        campaignId: 'c',
        playerInput: action,
        turnId: turnId,
      )
      .drain<void>();
  return sent;
}

void main() {
  test('broken rest playtest with a real model', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    final env = Platform.environment;
    final key = env['AZERPG_PLAYTEST_KEY']?.trim() ?? '';
    if (key.isEmpty) {
      markTestSkipped('Set AZERPG_PLAYTEST_KEY (it costs credits).');
      return;
    }
    String or(String name, String fallback) {
      final value = env['AZERPG_PLAYTEST_$name']?.trim() ?? '';
      return value.isEmpty ? fallback : value;
    }

    final model = or('MODEL', 'qwen/qwen4-35b-a3b');
    final runs = int.parse(or('RUNS', '1'));
    final budget = double.parse(or('BUDGET', '0.10'));
    final out = or('OUT', '../thoughts/shared/playtests');
    final kept = env['AZERPG_PLAYTEST_REPLIES']?.trim() ?? '';
    print('Broken rests: $model x $runs');
    if (env['AZERPG_PLAYTEST_CONFIRM'] != 'yes') {
      markTestSkipped('Set AZERPG_PLAYTEST_CONFIRM=yes to spend.');
      return;
    }

    final requests = [
      for (final (index, (rest, action)) in _nights.indexed)
        await _request(index, rest, action),
    ];
    final said = RegExp(
      r'The characters settle down for a [^\n]*propose no rest\.\n',
    );
    for (final request in requests) {
      expect(request.any((m) => said.hasMatch(m['content']!)), isTrue);
    }

    final keyStore = InMemorySecureKeyStore();
    const provider = InferenceProvider.openRouter;
    await keyStore.writeProviderKey(provider.id, key);
    final client = buildInferenceClient(
      provider,
      readKey: keyStore.keyReaderFor(provider.id),
      httpClient: http.Client(),
      model: model,
      temperature: defaultTemperature,
      maxOutputTokens: defaultMaxOutputTokens,
    );
    var cost = 0.0;
    var failed = 0;
    Future<String> ask(List<Map<String, String>> messages, int tokens) async {
      if (cost >= budget) return '';
      try {
        return (await client
                .streamChat(
                  messages: messages,
                  model: model,
                  temperature: 0.8,
                  maxOutputTokens: tokens,
                  onUsage: (usage) => cost += usage.cost ?? 0,
                  lightReasoning: true,
                )
                .toList()
                .timeout(const Duration(seconds: 120)))
            .join();
      } catch (error) {
        print('request failed: ${error.runtimeType}');
        failed++;
        return '';
      }
    }

    // Recognition: right rests, and place and threat in each form.
    final right = <String, int>{'long': 0, 'short': 0, 'none': 0};
    final asked = <String, int>{'long': 0, 'short': 0, 'none': 0};
    var withRead = 0, withoutRead = 0, pairs = 0, same = 0;
    var oldPairs = 0, oldSame = 0;
    final misses = StringBuffer();
    for (var run = 1; run <= runs; run++) {
      for (final (passage, action, expected) in _lines) {
        final answers = <SceneScore?>[];
        for (final rest in const [true, false, false]) {
          answers.add(
            readSceneScore(
              await ask([
                for (final message in sceneScoreMessages(
                  playerInput: action,
                  narration: passage,
                  rest: rest,
                ))
                  {'role': message.role, 'content': message.content},
              ], checkDecisionOutputTokens),
            ),
          );
        }
        final [a, b, again] = answers;
        if (b != null && again != null) {
          oldPairs++;
          if (b.place == again.place && b.threat == again.threat) oldSame++;
        }
        asked[expected] = asked[expected]! + 1;
        if (a != null) {
          withRead++;
          final got = a.rest ?? 'none';
          if (got == expected) {
            right[expected] = right[expected]! + 1;
          } else {
            misses.writeln('$run: "$action" wanted $expected, got $got');
          }
        }
        if (b != null) withoutRead++;
        if (a != null && b != null) {
          pairs++;
          if (a.place == b.place && a.threat == b.threat) same++;
        }
      }
    }

    // Narration: a rest proposed all the same, with the lines and without.
    final proposed = <bool, int>{true: 0, false: 0};
    final replied = <bool, int>{true: 0, false: 0};
    final replies = StringBuffer();
    for (var run = 1; run <= runs; run++) {
      for (final (index, request) in requests.indexed) {
        for (final told in const [true, false]) {
          final raw = await ask([
            for (final message in request)
              {
                ...message,
                if (!told) 'content': message['content']!.replaceAll(said, ''),
              },
          ], 900);
          if (raw.trim().isEmpty) continue;
          replied[told] = replied[told]! + 1;
          if (RegExp(r'"(long|short)_rest"').hasMatch(raw)) {
            proposed[told] = proposed[told]! + 1;
          }
          final narration = readTurnReply(raw).narration;
          replies.writeln(
            '## night ${index + 1} run $run '
            '${told ? 'told' : 'untold'} '
            '${_nights[index].$1}: ${_nights[index].$2}\n'
            '${narration.isEmpty ? 'UNREAD: $raw' : narration}\n',
          );
        }
      }
    }

    final report = [
      '# Rests an encounter breaks off (#1326): $model',
      '',
      '- Runs: $runs, failed requests: $failed',
      '- Rest recognised: long ${right['long']}/${asked['long']}, short '
          '${right['short']}/${asked['short']}, none '
          '${right['none']}/${asked['none']}',
      '- Scores read: $withRead with the question, $withoutRead without',
      '- Same place and threat in both: $same/$pairs',
      '- Same place and threat, the old question sent twice: $oldSame/$oldPairs',
      '- Rest proposed although broken off: ${proposed[true]}/${replied[true]} '
          'told, ${proposed[false]}/${replied[false]} untold',
      '- Cost: \$${cost.toStringAsFixed(4)}',
      '',
    ].join('\n');
    Directory(out).createSync(recursive: true);
    final slug = model.replaceAll(RegExp(r'[^a-z0-9.]+'), '-');
    File('$out/1326-broken-rest-$slug.md').writeAsStringSync(report);
    if (kept.isNotEmpty) {
      File('$kept/replies-$slug.md').writeAsStringSync(replies.toString());
      File('$kept/misses-$slug.txt').writeAsStringSync(misses.toString());
    }
    print(report);
  }, timeout: const Timeout(Duration(minutes: 30)));
}
