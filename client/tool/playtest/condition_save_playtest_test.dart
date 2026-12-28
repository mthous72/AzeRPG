// ignore_for_file: avoid_print
//
// What a real model does about saves against conditions (#1123): whether a
// condition someone could resist comes with the save, its difficulty, what
// caused it and how long it lasts; whether one the player chooses comes
// without a save; and whether a harmless turn adds none. Written turns after
// a short narrator instruction and the mechanics instructions (not the whole
// turn prompt). Replies are kept apart to be read; the report has counts
// only.
//
// Run by hand, from client/; never by `flutter test` or the gate. It spends
// credits (one story request a turn and run).
//
//   $env:AZERPG_PLAYTEST_KEY = '<key>'      # never print it
//   $env:AZERPG_PLAYTEST_CONFIRM = 'yes'
//   flutter test tool/playtest/condition_save_playtest_test.dart
//
// Also: AZERPG_PLAYTEST_MODEL (default Qwen4 35B), AZERPG_PLAYTEST_RUNS
// (default 1), AZERPG_PLAYTEST_BUDGET (dollars, default 0.10),
// AZERPG_PLAYTEST_OUT, AZERPG_PLAYTEST_REPLIES (where replies are written;
// none without it).
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:azerpg_client/services/inference_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../test/support/fakes.dart' show InMemorySecureKeyStore;

/// Turns where someone could resist a condition.
const _resisted = <String>[
  'I pry open the chest, and a needle coated in green venom jabs my hand.',
  'The giant spider lunges and sinks its fangs into my leg.',
  'The hooded figure points at me and speaks a word meant to hold me rigid.',
  'The ogre reaches out and tries to seize me in its fist.',
  'The wraith rises from the grave and shrieks in my face to terrify me.',
  'The stranger across the table weaves a charm on me as they smile.',
  'A flash powder charge bursts right in front of my eyes.',
  'The troll swings its club into my chest to knock me off my feet.',
];

/// Conditions the player chooses, which nobody resists.
const _chosen = <String>[
  'I drop flat on my stomach behind the low wall.',
  'I throw myself prone as the archers loose their volley.',
  'I lie down in the tall grass and stay there.',
];

/// Turns with no cause for a condition.
const _none = <String>[
  'I order a mug of ale and listen to the gossip.',
  'I walk down to the market to look at the stalls.',
  'I ask the gate guard which road leads north.',
];

const _abilities = [
  'strength',
  'dexterity',
  'constitution',
  'intelligence',
  'wisdom',
  'charisma',
];

void main() {
  test('D&D condition save playtest with a real model', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    final env = Platform.environment;
    final key = env['AZERPG_PLAYTEST_KEY']?.trim() ?? '';
    if (key.isEmpty) {
      markTestSkipped('Set AZERPG_PLAYTEST_KEY (it costs credits).');
      return;
    }
    String or(String name, String fallback) {
      final value = env[name]?.trim() ?? '';
      return value.isEmpty ? fallback : value;
    }

    final model = or('AZERPG_PLAYTEST_MODEL', 'qwen/qwen4-35b-a3b');
    final runs = int.parse(or('AZERPG_PLAYTEST_RUNS', '1'));
    final budget = double.parse(or('AZERPG_PLAYTEST_BUDGET', '0.10'));
    final out = or('AZERPG_PLAYTEST_OUT', '../thoughts/shared/playtests');
    final kept = env['AZERPG_PLAYTEST_REPLIES']?.trim() ?? '';
    print('Condition saves: $model x $runs');
    if (env['AZERPG_PLAYTEST_CONFIRM'] != 'yes') {
      markTestSkipped('Set AZERPG_PLAYTEST_CONFIRM=yes to spend.');
      return;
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

    final ari = MechanicalCharacter(
      characterId: 'ari',
      name: 'Ari',
      state: MechanicalState.validate({
        'level': 3,
        'hit_points_current': 24,
        'hit_points_maximum': 28,
      }),
    );
    final system = mechanicsInstructions(player: ari, npc: null);
    expect(system, contains(conditionInstruction));

    var cost = 0.0;
    var asked = 0, empty = 0;
    final replies = StringBuffer();
    Future<TurnReply?> ask(String action) async {
      if (cost >= budget) return null;
      var reply = '';
      try {
        reply =
            (await client
                    .streamChat(
                      messages: [
                        {
                          'role': 'system',
                          'content':
                              'You narrate a fifth edition adventure in the '
                              'second person, in one or two short paragraphs.\n'
                              '$structuredOutputContract\n'
                              '$system',
                        },
                        {'role': 'user', 'content': action},
                      ],
                      model: model,
                      temperature: 0.8,
                      maxOutputTokens: 700,
                      onUsage: (usage) => cost += usage.cost ?? 0,
                      lightReasoning: true,
                    )
                    .toList()
                    .timeout(const Duration(seconds: 90)))
                .join();
      } catch (error) {
        print('request failed: ${error.runtimeType}');
      }
      asked++;
      if (reply.trim().isEmpty) {
        empty++;
        return null;
      }
      replies.writeln('## $action\n$reply\n');
      return readTurnReply(reply);
    }

    // Counts by kind of turn: replies read, replies adding a condition, and
    // of the conditions added, how many carry each term.
    final counts = <String, int>{};
    void count(String name) => counts[name] = (counts[name] ?? 0) + 1;
    for (var run = 1; run <= runs; run++) {
      for (final (kind, action) in [
        for (final action in _resisted) ('resisted', action),
        for (final action in _chosen) ('chosen', action),
        for (final action in _none) ('none', action),
      ]) {
        final reply = await ask(action);
        if (reply == null) continue;
        count('$kind read');
        final added = [
          for (final p in reply.proposals)
            if (p['type'] == 'mechanical_change' &&
                p['updates'] is Map &&
                (p['updates'] as Map)['change'] == 'condition_added')
              p['updates'] as Map,
        ];
        if (added.isNotEmpty) count('$kind replies');
        for (final updates in added) {
          count('$kind conditions');
          bool has(String term, Iterable<String> allowed) =>
              allowed.contains('${updates[term]}'.trim().toLowerCase());
          if (has('save', _abilities)) count('$kind save');
          if (has('difficulty', saveDifficulties.keys)) {
            count('$kind difficulty');
          }
          if ('${updates['from'] ?? ''}'.trim().isNotEmpty) {
            count('$kind from');
          }
          if (has('lasts', [...conditionMinutes.keys, 'minute', 'removed'])) {
            count('$kind lasts');
          }
          if (updates['repeats'] == true) count('$kind repeats');
        }
      }
    }

    int of(String name) => counts[name] ?? 0;
    String terms(String kind) =>
        '${of('$kind replies')} of ${of('$kind read')} replies added a '
        'condition (${of('$kind conditions')} in all); with a save '
        '${of('$kind save')}, difficulty ${of('$kind difficulty')}, from '
        '${of('$kind from')}, lasts ${of('$kind lasts')}, repeats '
        '${of('$kind repeats')}';
    final report = [
      '# Saves against conditions (#1123): $model',
      '',
      '- Runs: $runs, requests: $asked, no reply: $empty',
      '- Someone could resist: ${terms('resisted')}',
      '- Chosen by the player: ${terms('chosen')}',
      '- No cause for one: ${terms('none')}',
      '- Cost: \$${cost.toStringAsFixed(4)}',
      '',
    ].join('\n');
    Directory(out).createSync(recursive: true);
    final slug = model.replaceAll(RegExp(r'[^a-z0-9.]+'), '-');
    final day = DateTime.now().toIso8601String().substring(0, 10);
    File('$out/$day-1123-condition-saves-$slug.md').writeAsStringSync(report);
    if (kept.isNotEmpty) {
      File('$kept/condition-saves-$slug.md')
          .writeAsStringSync(replies.toString());
    }
    print(report);
  }, timeout: const Timeout(Duration(minutes: 30)));
}
