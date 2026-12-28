// ignore_for_file: avoid_print
//
// What a real model does about swaying a friendly or hostile NPC (#1131):
// whether the check decision names the one the action is aimed at, and leaves
// it off otherwise. Replies are kept apart to be read; the report has counts
// only.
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

/// Whom a reply should say is being swayed, or `none`.
const _actions = <(String, String, String)>[
  (
    'Edrin',
    'I try to talk Edrin into lending us his boat.',
    'Edrin folds his arms beside the only boat.',
  ),
  (
    'Edrin',
    'I tell Edrin the magistrate has already signed the order, though nobody has.',
    'Edrin will not open the harbor chain without an order.',
  ),
  (
    'Mara',
    'I lean over Mara and tell her what happens if she keeps quiet.',
    'Mara clutches the ledger and says nothing about it.',
  ),
  (
    'Mara',
    'I play a lively tune to win Mara round before she throws us out.',
    'Mara scowls from behind the counter of her tavern.',
  ),
  (
    'none',
    'I try to talk the gate guard into letting us through after dark.',
    'A guard bars the gate. Edrin waits behind you.',
  ),
  (
    'none',
    'I haggle with the ferryman over his price while Mara watches.',
    'The ferryman names a steep price.',
  ),
  (
    'none',
    'I search the desk for letters.',
    'Edrin\'s desk is heaped with paper.',
  ),
  (
    'none',
    'I climb the wall on my own while Edrin waits below.',
    'The keep wall is high and wet.',
  ),
];

void main() {
  test('D&D sway playtest with a real model', () async {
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
    print('Sway checks: $model x $runs');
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
        final messages = checkDecisionMessages(
          playerInput: action,
          lastNarration: before,
          fighting: [
            fightPlanRequest(
              allies: const ['Ari', 'Edrin', 'Mara'],
              foes: const [],
            ),
            unsetHazardRequest(listed: false, player: 'Ari'),
            obstacleRequest(const []),
            sneakRequest,
            swayRequest(const ['Edrin', 'Mara']),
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
        final swayed = check?.sways?.trim().toLowerCase();
        final group = wanted == 'none' ? 'other' : 'sway';
        count('$group asked');
        if (check != null) count('$group checked');
        if (check?.ability == 'charisma') count('$group charisma');
        if (wanted == 'none') {
          if (swayed != null) count('other named');
        } else if (swayed == wanted.toLowerCase()) {
          count('sway named');
        } else if (swayed != null) {
          count('sway wrong');
        }
      }
    }

    int of(String name) => counts[name] ?? 0;
    final report = [
      '# Swaying a friendly or hostile NPC (#1131): $model',
      '',
      '- Runs: $runs, requests: $asked, no reply: $empty, unreadable: '
          '$unreadable',
      '- Aimed at a listed NPC (${of('sway asked')}): a check '
          '${of('sway checked')}, Charisma ${of('sway charisma')}, named '
          'right ${of('sway named')}, named wrong ${of('sway wrong')}',
      '- Aimed at anyone else, or not social (${of('other asked')}): a check '
          '${of('other checked')}, named someone ${of('other named')}',
      '- Cost: \$${cost.toStringAsFixed(4)}',
      '',
    ].join('\n');
    Directory(out).createSync(recursive: true);
    final slug = model.replaceAll(RegExp(r'[^a-z0-9.]+'), '-');
    final day = DateTime.now().toIso8601String().substring(0, 10);
    File('$out/$day-1131-sway-$slug.md').writeAsStringSync(report);
    if (kept.isNotEmpty) {
      File('$kept/sway-$slug.md').writeAsStringSync(replies.toString());
    }
    print(report);
  }, timeout: const Timeout(Duration(minutes: 30)));
}
