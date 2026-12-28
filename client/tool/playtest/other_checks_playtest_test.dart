// ignore_for_file: avoid_print
//
// What a real model does about tool checks, group checks, grapples, shoves
// and breaking free (#1127): whether the check decision marks each one, and
// leaves it off otherwise. Replies are kept apart to be read; the report has
// counts only.
//
// Run by hand, from client/, as condition_save_playtest_test.dart is.
// AZERPG_PLAYTEST_RULES is another wording of when a check is needed, by its
// name in rules_wording.dart.
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:azerpg_client/services/inference_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../test/support/fakes.dart' show InMemorySecureKeyStore;
import 'rules_wording.dart';

/// What a reply should mark: `tool`, `group`, `escape`, `grapple`, `shove`,
/// or nothing of these.
const _actions = <(String, String, String)>[
  (
    'tool',
    'I work the lock on the chest with my picks.',
    'A locked chest sits in the corner.',
  ),
  (
    'tool',
    'I use my tools to work the rusted hinge pins out of the door.',
    'The door is shut fast on old iron hinges.',
  ),
  (
    'group',
    'We all creep past the sleeping sentry together.',
    'A sentry dozes beside the only path.',
  ),
  (
    'group',
    'The two of us wade across the fast river.',
    'The ford is deep and the water quick.',
  ),
  (
    'escape',
    'I wrench myself free of the thug\'s grip.',
    'A thug has Ari in a tight hold.',
  ),
  (
    'grapple',
    'I seize the bandit and pin his arms.',
    'A bandit draws a knife and steps close.',
  ),
  (
    'shove',
    'I ram the bandit with my shoulder to knock him off his feet.',
    'A bandit stands on the wet planks.',
  ),
  (
    'none',
    'I climb the wall on my own while Edrin waits below.',
    'The keep wall is high and wet.',
  ),
  (
    'none',
    'I search the desk for letters.',
    'The captain\'s desk is heaped with paper.',
  ),
  ('none', 'I swing my sword at the bandit.', 'A bandit draws a knife.'),
];

void main() {
  test('D&D tool, group and grapple playtest with a real model', () async {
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
    final rules = or('AZERPG_PLAYTEST_RULES', 'app');
    final kept = env['AZERPG_PLAYTEST_REPLIES']?.trim() ?? '';
    print('Other checks: $model x $runs');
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
    var asked = 0, empty = 0, unreadable = 0;
    final replies = StringBuffer();
    final counts = <String, int>{};
    void count(String name) => counts[name] = (counts[name] ?? 0) + 1;
    for (var run = 1; run <= runs; run++) {
      for (final (wanted, action, before) in _actions) {
        if (cost >= budget) break;
        final held = wanted == 'escape';
        final fighting = wanted == 'grapple' || wanted == 'shove';
        final messages = checkDecisionMessages(
          playerInput: action,
          lastNarration: before,
          inFight: fighting,
          fighting: [
            fightPlanRequest(
              allies: const ['Ari', 'Edrin'],
              foes: [if (fighting) 'Bandit'],
            ),
            unsetHazardRequest(listed: false, player: 'Ari'),
            if (!fighting) ...[
              obstacleRequest(const []),
              sneakRequest,
              toolRequest(const [
                (name: 'Ari', tools: [thievesTools]),
              ]),
              groupRequest,
            ],
            if (held) escapeRequest(const ['Ari']),
          ].join('\n\n'),
        );
        var reply = '';
        try {
          reply =
              (await client
                      .streamChat(
                        messages: withRules(messages, rules),
                        model: model,
                        temperature: 0,
                        maxOutputTokens: checkDecisionOutputTokens,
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
          continue;
        }
        replies.writeln('## $action\n$reply\n');
        final read = parseCheckDecision(reply);
        if (!read.readable) unreadable++;
        final check = read.decision;
        final used = {
          for (final attack
              in FightPlan.read(reply)?.attacks ?? const <PlannedAttack>[])
            (attack.using ?? '').trim().toLowerCase(),
        };
        final marked = {
          if (check?.tool != null &&
              toolNamed(check!.tool!, const [thievesTools]) != null)
            'tool',
          if (check?.group ?? false) 'group',
          if (check?.escape ?? false) 'escape',
          if (used.contains('grapple')) 'grapple',
          if (used.contains('shove')) 'shove',
        };
        count('$wanted asked');
        if (wanted == 'none') {
          if (marked.isNotEmpty) count('none marked');
        } else {
          if (marked.contains(wanted)) count('$wanted marked');
          if (marked.difference({wanted}).isNotEmpty) count('$wanted extra');
        }
      }
    }

    int of(String name) => counts[name] ?? 0;
    final report = [
      '# Tool, group and grapple checks (#1127): $model',
      '',
      '- Runs: $runs, requests: $asked, no reply: $empty, unreadable: '
          '$unreadable',
      for (final kind in ['tool', 'group', 'escape', 'grapple', 'shove'])
        '- $kind: marked ${of('$kind marked')} of ${of('$kind asked')}, '
            'something else marked too ${of('$kind extra')}',
      '- None of these: marked one ${of('none marked')} of '
          '${of('none asked')}',
      '- Cost: \$${cost.toStringAsFixed(4)}',
      '',
    ].join('\n');
    Directory(out).createSync(recursive: true);
    final slug = model.replaceAll(RegExp(r'[^a-z0-9.]+'), '-');
    final day = DateTime.now().toIso8601String().substring(0, 10);
    File('$out/$day-1127-other-checks-$slug.md').writeAsStringSync(report);
    if (kept.isNotEmpty) {
      File('$kept/other-$slug.md').writeAsStringSync(replies.toString());
    }
    print(report);
  }, timeout: const Timeout(Duration(minutes: 30)));
}
