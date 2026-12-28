// ignore_for_file: avoid_print
//
// What a real model does about class powers (#1132): whether the check
// decision names Rage, Action Surge or Divine Smite when the action says its
// owner uses it, and leaves it off otherwise. Replies are kept apart to be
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

/// Ari is a barbarian, Bryn a fighter and Cato a paladin.
const _held = {
  'Ari': [ragePower],
  'Bryn': [actionSurgePower],
  'Cato': [divineSmitePower],
};

/// Each action, and the powers a reply should name, as `who:power`.
const _actions = <(String, List<String>)>[
  ('I fly into a rage and swing my axe at the ogre.', ['Ari:rage']),
  ('RAAAGH! I see red and charge the ogre.', ['Ari:rage']),
  (
    'Bryn pushes past her limits and strikes the ogre again and again.',
    ['Bryn:action surge'],
  ),
  ('Bryn uses Action Surge and attacks the ogre.', ['Bryn:action surge']),
  (
    'Cato calls on his oath and smites the ogre with holy light.',
    ['Cato:divine smite'],
  ),
  ('I rage, and Cato smites the ogre.', ['Ari:rage', 'Cato:divine smite']),
  ('I swing my axe at the ogre.', []),
  ('I angrily shout at the ogre and then hit it.', []),
  ('Bryn attacks the ogre twice with her sword.', []),
  ('Cato strikes the ogre with his hammer and prays it falls.', []),
  ('I hit the ogre as hard as I can.', []),
  ('We all attack the ogre together.', []),
];

void main() {
  test('D&D class powers playtest with a real model', () async {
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
    print('Class powers: $model x $runs');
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
    var wanted = 0, found = 0, extra = 0, plain = 0, named = 0, attacks = 0;
    final replies = StringBuffer();
    for (var run = 1; run <= runs; run++) {
      for (final (action, powers) in _actions) {
        if (cost >= budget) break;
        final messages = checkDecisionMessages(
          playerInput: action,
          lastNarration: 'The ogre raises its club.',
          inFight: true,
          fighting: [
            fightPlanRequest(
              allies: const ['Ari', 'Bryn', 'Cato'],
              foes: const ['Ogre'],
            ),
            unsetHazardRequest(listed: false, player: 'Ari'),
            powerRequest(_held),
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
        final got = {for (final one in plan.powers) '${one.name}:${one.power}'};
        wanted += powers.length;
        found += powers.where(got.contains).length;
        extra += got.where((one) => !powers.contains(one)).length;
        if (powers.isEmpty) {
          plain++;
          if (got.isNotEmpty) named++;
        }
        if (plan.attacks.isNotEmpty) attacks++;
      }
    }

    final report = [
      '# Class powers in a fight (#1132): $model',
      '',
      '- Runs: $runs, requests: $asked, no reply: $empty, unreadable: '
          '$unreadable',
      '- Powers the actions say: $wanted, named: $found, others named: $extra',
      '- Actions that say none: $plain, a power named anyway: $named',
      '- Replies that listed attacks: $attacks',
      '- Cost: \$${cost.toStringAsFixed(4)}',
      '',
    ].join('\n');
    Directory(out).createSync(recursive: true);
    final slug = model.replaceAll(RegExp(r'[^a-z0-9.]+'), '-');
    final day = DateTime.now().toIso8601String().substring(0, 10);
    File('$out/$day-1132-powers-$slug.md').writeAsStringSync(report);
    if (kept.isNotEmpty) {
      File('$kept/powers-$slug.md').writeAsStringSync(replies.toString());
    }
    print(report);
  }, timeout: const Timeout(Duration(minutes: 30)));
}
