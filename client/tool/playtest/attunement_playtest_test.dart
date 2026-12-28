// ignore_for_file: avoid_print
//
// What a real model does about attunement (#1135): whether the check decision
// reports attuning, or ending it, when the action says so, and nothing when it
// only wears, finds, uses or talks about an item. Replies are kept apart to be
// read; the report has counts only.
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

const _held = [
  (
    name: 'Ari',
    can: ['Ring of Protection', 'Cloak of Protection'],
    attuned: <String>[],
  ),
  (name: 'Bryn', can: <String>[], attuned: ['Bracers of Defense']),
];

/// Each action, and what a reply should say, as `who:item:on`.
const _actions = <(String, List<String>)>[
  (
    'We rest for an hour while I attune to the Ring of Protection.',
    ['ari:ring of protection:true'],
  ),
  (
    'I sit by the fire and spend the short rest bonding with my new cloak.',
    ['ari:cloak of protection:true'],
  ),
  (
    'I meditate on the ring until its magic answers to me.',
    ['ari:ring of protection:true'],
  ),
  (
    'Bryn ends her attunement to the Bracers of Defense.',
    ['bryn:bracers of defense:false'],
  ),
  ('I put on the Cloak of Protection.', []),
  ('I slip the ring onto my finger and admire it.', []),
  ('I examine the ring to learn what it does.', []),
  ('We take a short rest and bind our wounds.', []),
  ('I tell Bryn her bracers look fine.', []),
  ('I pick up the cloak from the chest.', []),
  ('I keep watch while Bryn sleeps.', []),
  ('I search the room.', []),
];

void main() {
  test('D&D attunement playtest with a real model', () async {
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
    print('Attunement: $model x $runs');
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
          lastNarration: 'The camp is quiet, with the chest open beside you.',
          fighting: [
            fightPlanRequest(allies: const ['Ari', 'Bryn'], foes: const []),
            unsetHazardRequest(listed: false, player: 'Ari'),
            obstacleRequest(const []),
            sneakRequest,
            attunementRequest(_held),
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
          for (final one in plan.attune)
            '${one.name}:${one.item}:${one.on}'.toLowerCase(),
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
      '# Attunement (#1135): $model',
      '',
      '- Runs: $runs, requests: $asked, no reply: $empty, unreadable: '
          '$unreadable',
      '- Attunements the actions say: $wanted, reported: $found, others '
          'reported: $extra',
      '- Actions that say none: $plain, one reported anyway: $named',
      '- Cost: \$${cost.toStringAsFixed(4)}',
      '',
    ].join('\n');
    Directory(out).createSync(recursive: true);
    final slug = model.replaceAll(RegExp(r'[^a-z0-9.]+'), '-');
    final day = DateTime.now().toIso8601String().substring(0, 10);
    File('$out/$day-1135-attunement-$slug.md').writeAsStringSync(report);
    if (kept.isNotEmpty) {
      File('$kept/attune-$slug.md').writeAsStringSync(replies.toString());
    }
    print(report);
  }, timeout: const Timeout(Duration(minutes: 30)));
}
