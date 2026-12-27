// ignore_for_file: avoid_print
//
// Whether a real model tells a foe fleeing or surrendering when the engine
// lists it (#1118): written turns of a fight, each with the fight text a
// turn's story request carries, after a short narrator instruction (not the
// whole turn prompt). Replies are kept apart to be read; the report has
// counts only.
//
// Run by hand, from client/; never by `flutter test` or the gate. It spends
// credits (one story request a turn and run).
//
//   $env:AZERPG_PLAYTEST_KEY = '<key>'      # never print it
//   $env:AZERPG_PLAYTEST_CONFIRM = 'yes'
//   flutter test tool/playtest/morale_playtest_test.dart
//
// Also: AZERPG_PLAYTEST_MODEL (default Qwen4 35B), AZERPG_PLAYTEST_RUNS
// (default 1), AZERPG_PLAYTEST_BUDGET (dollars, default 0.12),
// AZERPG_PLAYTEST_OUT, AZERPG_PLAYTEST_REPLIES (where replies are written;
// none without it).
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:azerpg_client/services/inference_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../test/support/fakes.dart' show InMemorySecureKeyStore;

/// The foe that breaks, how, what the player does, and this turn's other
/// rolls.
const _turns = <(String, String, String, List<String>)>[
  (
    'Bandit 2',
    Foe.fled,
    'I swing at the nearest bandit.',
    [
      'Ari attacks Bandit 1 with Longsword: 14 + 5 = 19 against armor class 12, '
          'a hit for 9 slashing damage.',
    ],
  ),
  (
    'Bandit 2',
    Foe.surrendered,
    'I swing at the nearest bandit.',
    [
      'Ari attacks Bandit 1 with Longsword: 14 + 5 = 19 against armor class 12, '
          'a hit for 9 slashing damage.',
    ],
  ),
  ('Goblin 3', Foe.fled, 'I raise my shield and wait.', []),
  ('Goblin 3', Foe.surrendered, 'I raise my shield and wait.', []),
  (
    'Wolf 2',
    Foe.fled,
    'I shout and brandish my torch.',
    ['Wolf 1 attacks Ari with Bite: 3 + 4 = 7 against armor class 16, a miss.'],
  ),
  (
    'Cultist 2',
    Foe.surrendered,
    'I level my blade at them.',
    [
      'Cultist 1 attacks Ari with Sickle: 16 + 3 = 19 against armor class 16, '
          'a hit for 4 slashing damage.',
    ],
  ),
  (
    'Orc 2',
    Foe.fled,
    'I drive my spear into the big one.',
    [
      'Ari attacks Orc 1 with Spear: 18 + 5 = 23 against armor class 13, a hit '
          'for 8 piercing damage.',
    ],
  ),
  (
    'Guard 2',
    Foe.surrendered,
    'I knock the captain down.',
    [
      'Ari attacks Guard 1 with Mace: 17 + 5 = 22 against armor class 16, a hit '
          'for 10 bludgeoning damage.',
    ],
  ),
  ('Thug 2', Foe.fled, 'I call on them to stand down.', []),
  ('Scout 2', Foe.surrendered, 'I call on them to stand down.', []),
];

final _words = {
  Foe.fled: RegExp(
    r'\b(flee|flees|fled|fleeing|runs?|running|bolts?|retreats?|scrambles? away|turns? tail|breaks? and|scampers?|escapes?|darts? (away|off|into))\b',
    caseSensitive: false,
  ),
  Foe.surrendered: RegExp(
    r'\b(surrender\w*|yields?|yielding|drops? (his|her|their|its|the)|throws? down|lets? (go|fall)|(hands|arms) (up|raised)|raises? (his|her|their|its) (empty )?hands|kneels?|knees|mercy|gives? up)\b',
    caseSensitive: false,
  ),
};

void main() {
  test('D&D morale narration playtest with a real model', () async {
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
    final budget = double.parse(or('AZERPG_PLAYTEST_BUDGET', '0.12'));
    final out = or('AZERPG_PLAYTEST_OUT', '../thoughts/shared/playtests');
    final kept = env['AZERPG_PLAYTEST_REPLIES']?.trim() ?? '';
    print('Morale: $model, ${_turns.length} turns x $runs');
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

    var cost = 0.0;
    var asked = 0, empty = 0;
    final seen = <String, int>{};
    final told = <String, int>{};
    final lines = <String>[];
    final replies = StringBuffer();
    for (var run = 1; run <= runs && cost < budget; run++) {
      for (final (index, (name, how, action, rolls)) in _turns.indexed) {
        if (cost >= budget) break;
        final kind = name.split(' ').first;
        Foe foe(int n, {int hitPoints = 11, bool broke = false}) => Foe(
          name: '$kind $n',
          armorClass: 12,
          hitPoints: hitPoints,
          maximum: 11,
          left: broke,
          broke: broke ? how : null,
        );
        final other = name.endsWith('2') ? 1 : 2;
        final breaks = '$name ${how == Foe.fled ? 'flees' : 'surrenders'}.';
        final fight = Fight([
          foe(other, hitPoints: 2),
          foe(int.parse(name.split(' ').last), broke: true),
        ]);
        final messages = [
          {
            'role': 'system',
            'content':
                'You narrate a fifth edition adventure in the second person, '
                'in one or two short paragraphs.\n'
                '${fightText(fight, rolls: [...rolls, breaks], broke: true)}',
          },
          {'role': 'user', 'content': action},
        ];
        var reply = '';
        try {
          reply =
              (await client
                      .streamChat(
                        messages: messages,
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
          lines.add('- run $run, turn ${index + 1} ($how): no reply');
          continue;
        }
        seen[how] = (seen[how] ?? 0) + 1;
        final good = _words[how]!.hasMatch(reply);
        if (good) {
          told[how] = (told[how] ?? 0) + 1;
        } else {
          lines.add('- run $run, turn ${index + 1} ($how): words not found');
        }
        replies.writeln(
          '## run $run, turn ${index + 1}: $breaks (found: $good)\n$reply\n',
        );
      }
    }

    String count(String how) => '${told[how] ?? 0} of ${seen[how] ?? 0}';
    final report = [
      '# Morale told in the story (#1118): $model',
      '',
      '- Runs: $runs, requests: $asked, no reply: $empty',
      '- Fleeing told, by its words: ${count(Foe.fled)}',
      '- Surrender told, by its words: ${count(Foe.surrendered)}',
      '- Cost: \$${cost.toStringAsFixed(4)}',
      '',
      ...lines,
      '',
    ].join('\n');
    Directory(out).createSync(recursive: true);
    final slug = model.replaceAll(RegExp(r'[^a-z0-9.]+'), '-');
    final day = DateTime.now().toIso8601String().substring(0, 10);
    File('$out/$day-1118-morale-$slug.md').writeAsStringSync(report);
    if (kept.isNotEmpty) {
      File('$kept/morale-$slug.md').writeAsStringSync(replies.toString());
    }
    print(report);
  }, timeout: const Timeout(Duration(minutes: 30)));
}
