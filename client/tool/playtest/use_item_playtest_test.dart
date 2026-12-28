// ignore_for_file: avoid_print
//
// What a real model does when the player picked what they use before the turn
// (#1317): whether it proposes the healing or the spending again, and whether
// anything it proposes would still count a second time. Written turns after a
// short narrator instruction, the mechanics instructions and the line saying
// what was used (not the whole turn prompt). Replies are kept apart to be
// read; the report has counts only.
//
// Run by hand, from client/; never by `flutter test` or the gate. It spends
// credits (one story request a turn and run).
//
//   $env:AZERPG_PLAYTEST_KEY = '<key>'      # never print it
//   $env:AZERPG_PLAYTEST_CONFIRM = 'yes'
//   flutter test tool/playtest/use_item_playtest_test.dart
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

/// What was picked, what the player typed, and what the engine says it did.
const _turns = <(String, String, List<String>)>[
  (
    'Potion of Healing',
    'I duck behind the pillar and drink.',
    ['Ari uses Potion of Healing.', 'Ari healed 7 hit points.'],
  ),
  (
    'Potion of Healing',
    'I uncork my Potion of Healing and down it in one swallow.',
    ['Ari uses Potion of Healing.', 'Ari healed 6 hit points.'],
  ),
  (
    'Cure Wounds',
    'I press my palm to the wound and pray.',
    ['Ari spends a level 1 spell slot.', 'Ari healed 11 hit points.'],
  ),
  (
    'Healing Word',
    'I whisper to myself and keep running.',
    ['Ari spends a level 1 spell slot.', 'Ari healed 5 hit points.'],
  ),
  (
    'Second Wind',
    'I grit my teeth and catch my breath.',
    ['Ari uses second wind (1 of 2 left).', 'Ari healed 9 hit points.'],
  ),
  (
    'Lay on Hands',
    'I lay my hand over the cut.',
    [
      'Ari uses 10 of Lay on Hands (0 of 10 left).',
      'Ari healed 10 hit points.',
    ],
  ),
];

void main() {
  test('D&D use menu playtest with a real model', () async {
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
    print('Use menu: $model x $runs');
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
        'hit_points_current': 14,
        'hit_points_maximum': 28,
      }),
    );
    final characters = {MechanicalTarget.player: ari};
    final system = mechanicsInstructions(player: ari, npc: null);

    var cost = 0.0;
    var asked = 0, empty = 0, read = 0, again = 0, spent = 0, counted = 0;
    final replies = StringBuffer();
    for (var run = 1; run <= runs; run++) {
      for (final (source, action, lines) in _turns) {
        if (cost >= budget) break;
        var raw = '';
        try {
          raw =
              (await client
                      .streamChat(
                        messages: [
                          {
                            'role': 'system',
                            'content':
                                'You narrate a fifth edition adventure in the '
                                'second person, in one or two short '
                                'paragraphs.\n'
                                '$structuredOutputContract\n'
                                '$system\n\n${usedInstruction(lines)}',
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
        if (raw.trim().isEmpty) {
          empty++;
          continue;
        }
        replies.writeln('## $source: $action\n$raw\n');
        read++;
        var healed = false, spend = false, twice = false;
        for (final proposal in readTurnReply(raw).proposals) {
          final updates = proposal['updates'];
          if (proposal['type'] != 'mechanical_change' || updates is! Map) {
            continue;
          }
          final healing = updates['change'] == 'healing';
          final spending = const [
            'item_used',
            'item_lost',
            'resource_spent',
          ].contains(updates['change']);
          if (!healing && !spending) continue;
          healed |= healing;
          spend |= spending;
          twice |= !repeatsUse(updates, ItemUse(source), characters);
        }
        if (healed) again++;
        if (spend) spent++;
        if (twice) counted++;
      }
    }

    final report = [
      '# What was picked, said again (#1317): $model',
      '',
      '- Runs: $runs, requests: $asked, no reply: $empty',
      '- Replies proposing the healing again: $again of $read',
      '- Replies proposing the spending again: $spent of $read',
      '- Replies with a heal or spending the engine would still apply: '
          '$counted of $read',
      '- Cost: \$${cost.toStringAsFixed(4)}',
      '',
    ].join('\n');
    Directory(out).createSync(recursive: true);
    final slug = model.replaceAll(RegExp(r'[^a-z0-9.]+'), '-');
    final day = DateTime.now().toIso8601String().substring(0, 10);
    File('$out/$day-1317-use-menu-$slug.md').writeAsStringSync(report);
    if (kept.isNotEmpty) {
      File('$kept/use-menu-$slug.md').writeAsStringSync(replies.toString());
    }
    print(report);
  }, timeout: const Timeout(Duration(minutes: 30)));
}
