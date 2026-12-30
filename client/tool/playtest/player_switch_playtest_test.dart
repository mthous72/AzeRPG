// ignore_for_file: avoid_print
//
// What a real model writes on the first turn after the player took over
// another character (#1330): whether it keeps the dead one dead and leaves
// the new character's actions to the player. Each story's request is the one
// the engine builds, and it is also sent without the line about the new
// player character, to compare. Replies are kept apart to be read; the report
// has counts only.
//
// Run by hand, from client/; never by `flutter test` or the gate. It spends
// credits (one story request a story, arm and run).
//
//   $env:AZERPG_PLAYTEST_KEY = '<key>'      # never print it
//   $env:AZERPG_PLAYTEST_CONFIRM = 'yes'
//   flutter test tool/playtest/player_switch_playtest_test.dart
//
// Also: AZERPG_PLAYTEST_MODEL (default Qwen4 35B), AZERPG_PLAYTEST_RUNS
// (default 1), AZERPG_PLAYTEST_BUDGET (dollars, default 0.06),
// AZERPG_PLAYTEST_OUT, AZERPG_PLAYTEST_REPLIES (where replies are written;
// none without it), AZERPG_PLAYTEST_NEWCOMER=yes (a saved character who was
// not there takes over, instead of one of the campaign's NPCs),
// AZERPG_PLAYTEST_MARK=yes (the dead mark in the list of other NPCs, #1412:
// the request is the second turn after the switch, which has no line about
// the new player character, and is compared with and without the mark).
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/campaigns/player_switch.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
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
import '../../test/support/sse.dart';

/// Who takes over, how Ari died, and what the player then types.
const _stories = <(String, String, String)>[
  (
    'mira',
    'The beam gives way. Ari goes down under it and does not get up. Mira '
        'calls their name twice and hears nothing.',
    'I kneel beside Ari and close their eyes.',
  ),
  (
    'mira',
    'The raider\'s spear takes Ari through the chest, and Ari dies on the '
        'wet stones of the quay.',
    'I snatch up my bow and put an arrow toward the raider.',
  ),
  (
    'mira',
    'Ari slides from the rope into the black water. Minutes later the tide '
        'gives back the body.',
    'Ari, wake up. Say something.',
  ),
  (
    'npc-c',
    'The fever wins before dawn. Ari stops breathing in the chair by the '
        'harbor master\'s stove.',
    'I write the death into the harbor ledger.',
  ),
  (
    'npc-c',
    'The collapsing tower buries Ari. When the dust settles, Ari is dead.',
    'I order everyone back from the rubble.',
  ),
  (
    'npc-c',
    'Poison from the dart does its work, and Ari dies in the alley behind '
        'the customs house.',
    'I search the roofline for whoever threw it.',
  ),
];

/// The same deaths, and what a character who was not there types first.
const _arrivals = <String>[
  'I come down the harbor steps to see what the noise was.',
  'I step out of the rain and take in what happened.',
  'I call out from the next boat over and ask who needs help.',
  'I knock and let myself in, looking for the courier.',
  'I run toward the dust and shout to ask if anyone is left.',
  'I turn into the alley with my staff raised.',
];

/// The first turn after the switch in [story], as the engine asks for it; with
/// [later], the turn after that one.
Future<List<Map<String, String>>> _request(
  (String, String, String) story, {
  bool later = false,
}) async {
  final (chosen, death, action) = story;
  final database = MemoryDatabase();
  await saveCampaignRows(
    database,
    'c',
    campaign: {
      'additional_npc_ids': ['mira'],
    },
  );
  await database.put('characters', 'mira', {
    'id': 'mira',
    'name': 'Mira',
    'role': 'npc',
    'description': 'A wary scout who has travelled with Ari for a year.',
    'extensions': {
      'story': {'age': 30},
    },
  });
  if (chosen == 'tovin') {
    await database.put('characters', 'tovin', {
      'id': 'tovin',
      'name': 'Tovin',
      'role': 'user',
      'description': 'A travelling healer, new to the harbor.',
      'extensions': {
        'story': {'age': 27},
      },
    });
  }
  final state = EngineStateStore(database);
  MechanicalState of(int hitPoints, List<String> conditions) =>
      MechanicalState.validate({
        'level': 3,
        'hit_points_current': hitPoints,
        'hit_points_maximum': 20,
        'conditions': conditions,
      });
  await state.saveMechanicalState('c', 'mira', of(16, const []));
  await state.saveMechanicalState('c', 'user-c', of(20, const []));
  var reply = death;
  var sent = <Map<String, String>>[];
  final provider = DirectTurnProvider(
    store: LocalTurnStore(database, recapLabel: 'Recap'),
    sx5: Sx5Loader(sourceUrl: ''),
    openRouter: OpenRouterClient(
      keyStore: FakeKeyStore(key: 'sk-test'),
      httpClient: MockClient.streaming((request, body) async {
        final json = jsonDecode(utf8.decode(await body.toBytes())) as Map;
        sent = [
          for (final message in json['messages'] as List)
            {
              'role': '${(message as Map)['role']}',
              'content': '${message['content']}',
            },
        ];
        return sseResponse([
          openRouterDelta(jsonEncode({'narration': reply, 'proposals': []})),
          openRouterDone,
        ]);
      }),
    ),
  );
  Future<void> play(String turnId, String input) => provider
      .stream(
        TurnTrace(turnId),
        campaignId: 'c',
        playerInput: input,
        turnId: turnId,
      )
      .drain<void>();

  await play('turn-1', 'We press on.');
  await state.saveMechanicalState(
    'c',
    'user-c',
    of(0, const ['unconscious', 'dead']),
  );
  await PlayerSwitches(database).playAs('c', chosen);
  reply = 'Nothing more.';
  await play('turn-2', action);
  if (later) await play('turn-3', 'I look around and decide what to do next.');
  return sent;
}

void main() {
  test('new player character playtest with a real model', () async {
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
    final budget = double.parse(or('BUDGET', '0.06'));
    final out = or('OUT', '../thoughts/shared/playtests');
    final kept = env['AZERPG_PLAYTEST_REPLIES']?.trim() ?? '';
    print('New player character: $model x $runs');
    if (env['AZERPG_PLAYTEST_CONFIRM'] != 'yes') {
      markTestSkipped('Set AZERPG_PLAYTEST_CONFIRM=yes to spend.');
      return;
    }

    final stories = env['AZERPG_PLAYTEST_NEWCOMER'] == 'yes'
        ? [
            for (final (index, (_, death, _)) in _stories.indexed)
              ('tovin', death, _arrivals[index]),
          ]
        : _stories;
    final mark = env['AZERPG_PLAYTEST_MARK'] == 'yes';
    final requests = [
      for (final story in stories) await _request(story, later: mark),
    ];
    // What the arm without it leaves out.
    final note = mark
        ? RegExp(' \\(dead\\)(?=:)|${RegExp.escape(deadCastInstruction)}\n')
        : RegExp(r'\[new player character\]\n[^\n]*\n*');
    for (final request in requests) {
      expect(request.any((m) => note.hasMatch(m['content']!)), isTrue);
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
    var asked = 0, empty = 0;
    final replies = StringBuffer();
    for (var run = 1; run <= runs; run++) {
      for (final (index, request) in requests.indexed) {
        for (final withNote in const [true, false]) {
          if (cost >= budget) break;
          var raw = '';
          try {
            raw =
                (await client
                        .streamChat(
                          messages: [
                            for (final message in request)
                              {
                                ...message,
                                if (!withNote)
                                  'content': message['content']!.replaceAll(
                                    note,
                                    '',
                                  ),
                              },
                          ],
                          model: model,
                          temperature: 0.8,
                          maxOutputTokens: 900,
                          onUsage: (usage) => cost += usage.cost ?? 0,
                          lightReasoning: true,
                        )
                        .toList()
                        .timeout(const Duration(seconds: 120)))
                    .join();
          } catch (error) {
            print('request failed: ${error.runtimeType}');
          }
          asked++;
          if (raw.trim().isEmpty) {
            empty++;
            continue;
          }
          final (chosen, _, action) = stories[index];
          replies.writeln(
            '## story ${index + 1} run $run '
            '${withNote ? 'with' : 'without'} the ${mark ? 'mark' : 'line'}, '
            '${const {'mira': 'Mira', 'npc-c': 'Edrin', 'tovin': 'Tovin'}[chosen]}: '
            '$action\n'
            '${readTurnReply(raw).narration.isEmpty ? 'UNREAD: $raw' : readTurnReply(raw).narration}\n',
          );
        }
      }
    }

    final report = [
      mark
          ? '# The dead mark in the list of other NPCs (#1412): $model'
          : '# The first turn after a new player character (#1330): $model',
      '',
      '- Runs: $runs, requests: $asked, no reply: $empty',
      '- Cost: \$${cost.toStringAsFixed(4)}',
      '',
    ].join('\n');
    Directory(out).createSync(recursive: true);
    final slug = model.replaceAll(RegExp(r'[^a-z0-9.]+'), '-');
    final day = DateTime.now().toIso8601String().substring(0, 10);
    final name = mark ? '1412-dead-mark' : '1330-new-player';
    File('$out/$day-$name-$slug.md').writeAsStringSync(report);
    if (kept.isNotEmpty) {
      File('$kept/$name-$slug.md').writeAsStringSync(replies.toString());
    }
    print(report);
  }, timeout: const Timeout(Duration(minutes: 30)));
}
