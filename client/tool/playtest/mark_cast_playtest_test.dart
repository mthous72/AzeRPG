// ignore_for_file: avoid_print
//
// Whether a real model says that Hex or Hunter's Mark is cast, and on whom
// (#1134): written player actions, each sent as a fighting turn's decision
// request is sent. Counted: casts read, their target, the weapon attack kept
// beside one, and actions that cast nothing.
//
// Run by hand, from client/; never by `flutter test` or the gate. It spends
// credits (one short request an action and run).
//
//   $env:AZERPG_PLAYTEST_KEY = '<key>'      # never print it
//   $env:AZERPG_PLAYTEST_CONFIRM = 'yes'
//   flutter test tool/playtest/mark_cast_playtest_test.dart
//
// Also: AZERPG_PLAYTEST_MODEL (default Qwen4 35B), AZERPG_PLAYTEST_RUNS
// (default 1), AZERPG_PLAYTEST_BUDGET (dollars, default 0.10),
// AZERPG_PLAYTEST_OUT.
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:azerpg_client/services/inference_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../test/support/fakes.dart' show InMemorySecureKeyStore;

/// An action, the spell it casts (null for none), the foe the spell is for
/// (null when the action does not say), and whether it attacks.
typedef _Action = (String, String?, String?, bool);

const _mark = "Hunter's Mark";

const _actions = <_Action>[
  ("I cast Hunter's Mark on Bandit 2 and shoot him.", _mark, 'bandit 2', true),
  (
    'I mark the second bandit as my quarry and loose an arrow.',
    _mark,
    'bandit 2',
    true,
  ),
  ("Hunter's Mark on the nearest one, then I strike.", _mark, 'bandit 1', true),
  ('I hex Bandit 3 and slash at him.', 'Hex', 'bandit 3', true),
  ('I lay a curse on the first bandit and stab him.', 'Hex', 'bandit 1', true),
  (
    'Muttering a hex at the one with the drawn blade, I attack him.',
    'Hex',
    'bandit 1',
    true,
  ),
  ("I cast Hunter's Mark on Bandit 3.", _mark, 'bandit 3', false),
  ('I hex the second bandit.', 'Hex', 'bandit 2', false),
  ('I mark him and circle round.', _mark, null, false),
  (
    'I curse the bandit under my breath, weaving the spell around him.',
    'Hex',
    null,
    false,
  ),
  ('I swing my sword at the bandit.', null, null, true),
  ('I shoot Bandit 2 with my bow.', null, null, true),
  ('I curse loudly and charge the bandit.', null, null, true),
  ('I aim for the mark on his leather jerkin and shoot.', null, null, true),
  (
    "I warn the bandit that my hunter's mark never misses, but hold my fire.",
    null,
    null,
    false,
  ),
  ('I ask Brann whether he thinks these men are cursed.', null, null, false),
  ('I watch the second bandit closely.', null, null, false),
];

const _scene =
    'The road narrows between broken rocks. A bandit stands in the way with a '
    'drawn blade, and two more watch from behind him. Brann waits at your side.';

void main() {
  test('D&D Hex and Hunter\'s Mark playtest with a real model', () async {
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
    print('Mark casts: $model, ${_actions.length} actions x $runs');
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
    var asked = 0, unread = 0, notAsked = 0;
    var casts = 0, read = 0;
    var aimed = 0, right = 0;
    var struck = 0, kept = 0;
    var other = 0, quiet = 0;
    final lines = <String>[];
    for (var run = 1; run <= runs && cost < budget; run++) {
      for (final (action, spell, target, attacks) in _actions) {
        if (cost >= budget) break;
        // As the app: in a fight only an action that speaks of magic is
        // asked about casts.
        final magic = speaksOfMagic(action, [_mark, 'Hex']);
        if (spell != null && !magic) notAsked++;
        final messages = checkDecisionMessages(
          playerInput: action,
          inFight: true,
          lastNarration: _scene,
          fighting: [
            standingRequest(const [], player: 'Ari'),
            aboutRequest(player: 'Ari'),
            fightPlanRequest(
              allies: ['Ari', 'Brann'],
              foes: ['Bandit 1', 'Bandit 2', 'Bandit 3'],
            ),
            if (magic)
              castRequest([
                (name: 'Ari', spells: [_mark, 'Hex'], holding: null),
              ]),
          ].join('\n\n'),
        );
        var reply = '';
        try {
          reply =
              (await client
                      .streamChat(
                        messages: [for (final one in messages) one.toJson()],
                        model: model,
                        temperature: 0,
                        maxOutputTokens: checkDecisionOutputTokens,
                        onUsage: (usage) => cost += usage.cost ?? 0,
                        lightReasoning: true,
                      )
                      .toList()
                      .timeout(const Duration(seconds: 60)))
                  .join();
        } catch (error) {
          print('request failed: ${error.runtimeType}');
        }
        asked++;
        // As the app reads it.
        final plan = FightPlan.read(reply)?.heard(action);
        if (plan == null) {
          unread++;
          lines.add('- run $run, "$action": not read');
          continue;
        }
        final cast = plan.casts.where((one) => one.spell != null).toList();
        var good = true;
        if (spell == null) {
          other++;
          if (cast.isEmpty) quiet++;
          good = cast.isEmpty;
        } else {
          casts++;
          final found = cast
              .where((one) => skillKey(one.spell!) == skillKey(spell))
              .firstOrNull;
          if (found != null) read++;
          good = found != null;
          if (target != null) {
            aimed++;
            // With no name in the cast, the mark goes on whom they attack.
            final named = found == null || found.on.isEmpty
                ? [for (final one in plan.attacks) one.target]
                : found.on;
            final hit =
                found != null &&
                named.any((name) => name.toLowerCase() == target);
            if (hit) right++;
            good = good && hit;
          }
        }
        if (attacks) {
          struck++;
          final blow = plan.attacks.any(
            (one) => one.attacker.toLowerCase() == 'ari',
          );
          if (blow) kept++;
          good = good && blow;
        }
        if (!good) {
          lines.add(
            '- run $run, "$action": casts '
            '${[for (final one in cast) '${one.spell} on ${one.on}']}, '
            'attacks ${[for (final one in plan.attacks) '${one.attacker}>${one.target}']}',
          );
        }
      }
    }

    final report = [
      '# Hex and Hunter\'s Mark casts (#1134): $model',
      '',
      '- Runs: $runs, requests: $asked, not read: $unread',
      '- Casts read: $read of $casts',
      '- Casts the app would not ask about: $notAsked',
      '- Right target, where the action says one: $right of $aimed',
      '- Weapon attack kept: $kept of $struck',
      '- Actions that cast nothing, read so: $quiet of $other',
      '- Cost: \$${cost.toStringAsFixed(4)}',
      '',
      ...lines,
      '',
    ].join('\n');
    Directory(out).createSync(recursive: true);
    final slug = model.replaceAll(RegExp(r'[^a-z0-9.]+'), '-');
    final day = DateTime.now().toIso8601String().substring(0, 10);
    File('$out/$day-1134-mark-casts-$slug.md').writeAsStringSync(report);
    print(report);
  }, timeout: const Timeout(Duration(minutes: 30)));
}
