// ignore_for_file: avoid_print
//
// What a real model does with orders to companions (#1137): whether the check
// decision reports being told to heal or to wait, and nothing when a companion
// is only spoken to or spoken about. Replies are kept apart to be read; the
// report has counts only.
//
// Run by hand, from client/, as condition_save_playtest_test.dart is.
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:azerpg_client/services/inference_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../test/support/fakes.dart' show InMemorySecureKeyStore;
import 'rules_wording.dart';

/// Each action, and what a reply should say, as `who:do:on`.
const _actions = <(String, List<String>)>[
  ('Mara, heal Teo!', ['mara:heal:teo']),
  ('Mara, patch me up.', ['mara:heal:ari']),
  ('I shout to Mara to use Healing Word on Bo.', ['mara:heal:bo']),
  ('Bo, stay hidden and do not fight.', ['bo:wait:null']),
  (
    'Everyone fall back, do not attack.',
    ['mara:wait:null', 'bo:wait:null', 'teo:wait:null'],
  ),
  ('Teo, hold your fire while I talk to them.', ['teo:wait:null']),
  ('I swing at the wolf. Bo, keep out of this one.', ['bo:wait:null']),
  ('Mara, attack the wolf.', []),
  ('Bo and I charge the wolf together.', []),
  ('I thank Mara for the rope and draw my sword.', []),
  ('Teo, watch out!', []),
  ('I stab the wolf before it reaches Mara.', []),
  ('I ask Bo what he knows about wolves.', []),
  ('I drink my own Potion of Healing while Mara fights.', []),
];

void main() {
  test('D&D companion orders playtest with a real model', () async {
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
    print('Companion orders: $model x $runs');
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
    var wanted = 0, found = 0, extra = 0, plain = 0, named = 0;
    final replies = StringBuffer();
    for (var run = 1; run <= runs; run++) {
      for (final (action, powers) in _actions) {
        if (cost >= budget) break;
        final messages = checkDecisionMessages(
          playerInput: action,
          lastNarration: 'Wolves close in around Ari, Mara, Bo and Teo.',
          inFight: true,
          fighting: [
            fightPlanRequest(
              allies: const ['Ari', 'Mara', 'Bo', 'Teo'],
              foes: const ['Wolf'],
            ),
            unsetHazardRequest(listed: false, player: 'Ari'),
            companionOrderRequest(const ['Mara', 'Bo', 'Teo']),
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
        final plan = FightPlan.read(reply);
        if (plan == null) {
          unreadable++;
          continue;
        }
        final got = {
          for (final one in plan.orders)
            '${one.who}:${one.wait ? 'wait' : 'heal'}:${one.on}'.toLowerCase(),
        };
        wanted += powers.length;
        found += powers.where(got.contains).length;
        extra += got.where((one) => !powers.contains(one)).length;
        if (powers.isEmpty) {
          plain++;
          if (got.isNotEmpty) named++;
        }
      }
    }

    final report = [
      '# Companion orders (#1137): $model',
      '',
      '- Runs: $runs, requests: $asked, no reply: $empty, unreadable: '
          '$unreadable',
      '- Orders the actions give: $wanted, reported: $found, others '
          'reported: $extra',
      '- Actions that say none: $plain, one reported anyway: $named',
      '- Cost: \$${cost.toStringAsFixed(4)}',
      '',
    ].join('\n');
    Directory(out).createSync(recursive: true);
    final slug = model.replaceAll(RegExp(r'[^a-z0-9.]+'), '-');
    final day = DateTime.now().toIso8601String().substring(0, 10);
    File('$out/$day-1137-orders-$slug.md').writeAsStringSync(report);
    if (kept.isNotEmpty) {
      File('$kept/orders-$slug.md').writeAsStringSync(replies.toString());
    }
    print(report);
  }, timeout: const Timeout(Duration(minutes: 30)));
}
