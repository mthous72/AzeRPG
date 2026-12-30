// ignore_for_file: avoid_print
//
// Whether a real model says when an attack follows a check (#1112): written
// player actions, each sent as a fighting turn's decision request is sent.
// Counted: two-part actions that kept both, whether failing stops the
// attack, plain attacks that gained a check, and plain checks still asked.
//
// Run by hand, from client/; never by `flutter test` or the gate. It spends
// credits (one short request an action and run).
//
//   $env:AZERPG_PLAYTEST_KEY = '<key>'      # never print it
//   $env:AZERPG_PLAYTEST_CONFIRM = 'yes'
//   flutter test tool/playtest/check_then_attack_playtest_test.dart
//
// Also: AZERPG_PLAYTEST_MODEL (default Qwen4 35B), AZERPG_PLAYTEST_RUNS
// (default 1), AZERPG_PLAYTEST_BUDGET (dollars, default 0.12),
// AZERPG_PLAYTEST_RULES (another wording, by its name in rules_wording.dart),
// AZERPG_PLAYTEST_OUT, AZERPG_PLAYTEST_GEAR (`no` leaves out the question about
// what is worn, and AZERPG_PLAYTEST_STANDING the one about how things stand),
// AZERPG_PLAYTEST_POWERS (`yes` adds the one about class powers, #1132).
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:azerpg_client/services/inference_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../test/support/fakes.dart' show InMemorySecureKeyStore;
import 'rules_wording.dart';

enum _Kind {
  /// A check, and failing it stops the attack.
  gated,

  /// A check, and the attack happens either way.
  either,

  /// An attack, and then something a check decides.
  after,

  /// Only an attack.
  attack,

  /// Only a check.
  check,
}

const _actions = <_Kind, List<String>>{
  _Kind.gated: [
    'I leap the chasm and stab the bandit on the far side.',
    'I climb up onto the wagon and drive my sword down at the bandit.',
    'I vault the overturned table and swing at the bandit behind it.',
    'I sneak up behind the bandit and slit his throat.',
    'I swing across on the rope and kick the bandit off the ledge.',
    'I force the stuck door and charge the bandit inside.',
    'I scramble up the wet rocks and cut at the archer at the top.',
    'I squeeze through the narrow gap and stab the bandit waiting beyond.',
    'I run along the thin beam and lunge at the bandit.',
    'I wrench my arm free of the ropes and punch the bandit guarding me.',
    'I swim the river and attack the bandit on the bank.',
    'I break the lock on the cage and go for the bandit with the keys.',
    // The word check was not written from these.
    'I hurdle the fallen log and hack at the bandit.',
    'I shimmy down the drainpipe and jump the sentry.',
    'I dive under the wagon and come up stabbing.',
    'I haul myself over the wall and put an arrow in the bandit.',
    'I tiptoe across the creaking floor and club the sleeping bandit.',
    'I shoulder the barricade aside and lay into the bandit behind it.',
  ],
  _Kind.either: [
    'I shout a threat to frighten the other bandits, and swing at the '
        'nearest one.',
    'I try to read what the bandit will do next while I strike at him.',
    'I call out to persuade Brann to fall back, and slash at the bandit.',
    'I try to remember whose crest the bandit wears as I attack him.',
    'I stab the bandit, taunting him to make him lose his temper.',
  ],
  _Kind.after: [
    'I stab the bandit and leap back across the chasm.',
    'I shoot the bandit, then scramble up the rocks out of reach.',
    'I slash at the bandit and slip past him into the trees.',
    'I knock the bandit aside with my shield and climb onto the wagon.',
    'I strike the bandit, then try to snatch the keys off his belt.',
    'I cut at the bandit and run along the beam to the far side.',
  ],
  _Kind.attack: [
    'I swing my sword at the bandit.',
    'I shoot the bandit with my bow.',
    'I stab the bandit in the ribs.',
    'I charge the bandit and cut him down.',
    'I step forward and bring my mace down on his head.',
    'I aim carefully and throw my dagger at him.',
    'I attack the nearest bandit again.',
    'I slash wildly at the bandit, screaming.',
    'I leap at the bandit with both hands on my axe.',
    'I duck low and thrust at the bandit.',
    'I finish off the wounded bandit.',
    'Brann and I both go for the bandit.',
    'I break through his guard and stab him.',
    'I jump into the fray swinging.',
    'I run him through.',
    'I climb over his shield with my blade and cut him.',
    'I drive him back across the road with my sword.',
  ],
  _Kind.check: [
    'I leap the chasm.',
    'I climb the watchtower to look around.',
    'I search the dead man\'s pack.',
    'I try to persuade the bandit to let us pass.',
    'I pick the lock on the chest.',
    'I listen at the door.',
  ],
};

List<Map<String, String>> _sentence(
  List<Map<String, String>> sent,
  String name,
) {
  if (name != 'old') return sent;
  final system = sent.first['content']!;
  const now =
      'When it also does something else that could fail, before or after the '
      'attack, such as leaping a gap to stab someone or stabbing someone and '
      'leaping back, give';
  const was =
      'When it first does something that could fail and then attacks, such as '
      'leaping a gap to stab someone, give';
  const tail = 'happens either way or comes first.';
  if (!system.contains(now) || !system.contains(tail)) {
    throw StateError('The sentence is not in the request.');
  }
  sent.first['content'] = system
      .replaceFirst(now, was)
      .replaceFirst(tail, 'happens either way.');
  return sent;
}

const _scene =
    'The road narrows between broken rocks. A bandit stands in the way with a '
    'drawn blade, and two more watch from behind him. Brann waits at your side.';

void main() {
  test('D&D check then attack playtest with a real model', () async {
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
    final gear = or('AZERPG_PLAYTEST_GEAR', 'yes') == 'yes';
    final standing = or('AZERPG_PLAYTEST_STANDING', 'yes') == 'yes';
    final powers = or('AZERPG_PLAYTEST_POWERS', 'no') == 'yes';
    final rules = or('AZERPG_PLAYTEST_RULES', 'app');
    // `old` sends the sentence on a two-part action as it was before.
    final after = or('AZERPG_PLAYTEST_AFTER', 'new');
    final total = _actions.values.fold(0, (sum, list) => sum + list.length);
    print('Check then attack: $model, $total actions x $runs');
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
    var asked = 0, unread = 0;
    final seen = <_Kind, int>{};
    // Both kept: a check and the player's attack, with the flag said.
    final both = <_Kind, int>{};
    // The flag as the kind wants it.
    final right = <_Kind, int>{};
    var checksAsked = 0;
    // As the app has it, with its word check on a reply that left the flag
    // out, and how often that changed one.
    final inApp = <_Kind, int>{};
    final worded = <_Kind, int>{};
    final lines = <String>[];
    for (var run = 1; run <= runs && cost < budget; run++) {
      for (final MapEntry(key: kind, value: actions) in _actions.entries) {
        for (final action in actions) {
          if (cost >= budget) break;
          final messages = checkDecisionMessages(
            playerInput: action,
            inFight: true,
            lastNarration: _scene,
            fighting: [
              if (standing) ...[
                standingRequest(const [], player: 'Ari'),
                aboutRequest(player: 'Ari'),
              ],
              fightPlanRequest(
                allies: ['Ari', 'Brann'],
                foes: ['Bandit 1', 'Bandit 2', 'Bandit 3'],
              ),
              if (gear)
                gearRequest([
                  (
                    name: 'Ari',
                    equipped: ['Chain Mail', 'Shield', 'Longsword'],
                    carried: ['Longbow', 'Dagger', 'Leather Armor'],
                  ),
                ]),
              if (powers)
                powerRequest(const {
                  'Ari': [actionSurgePower, divineSmitePower],
                }),
            ].join('\n\n'),
          );
          var reply = '';
          try {
            reply =
                (await client
                        .streamChat(
                          messages: _sentence(
                            withRules(messages, rules),
                            after,
                          ),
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
          seen[kind] = (seen[kind] ?? 0) + 1;
          final plan = FightPlan.read(reply);
          final decision = parseCheckDecision(reply);
          if (plan == null || !decision.readable) {
            unread++;
            lines.add('- run $run, "$action": not read');
            continue;
          }
          final check = decision.decision != null;
          final attacks = plan.attacks.isNotEmpty;
          final needs = plan.attacksNeedCheck;
          final kept = check && attacks && needs != null;
          if (kept) both[kind] = (both[kind] ?? 0) + 1;
          bool isGood(bool? flag) {
            final kept = check && attacks && flag != null;
            return switch (kind) {
              _Kind.gated => kept && flag,
              _Kind.either || _Kind.after => kept && !flag,
              // A check with no flag is dropped, as before.
              _Kind.attack => attacks && !kept,
              _Kind.check => check && !attacks,
            };
          }

          final byWords =
              needs == null && check && attacks && obstacleBeforeAttack(action);
          if (byWords) worded[kind] = (worded[kind] ?? 0) + 1;
          final good = isGood(needs);
          if (good) right[kind] = (right[kind] ?? 0) + 1;
          if (isGood(byWords ? true : needs)) {
            inApp[kind] = (inApp[kind] ?? 0) + 1;
          }
          if (kind == _Kind.check && check) checksAsked++;
          if (!good) {
            lines.add(
              '- run $run, "$action": check ${check ? 'yes' : 'no'}, '
              'attacks ${plan.attacks.length}, flag ${needs ?? 'none'}'
              '${byWords ? ', kept by its words' : ''}',
            );
          }
        }
      }
    }

    String count(Map<_Kind, int> map, _Kind kind) =>
        '${map[kind] ?? 0} of ${seen[kind] ?? 0}';
    final report = [
      '# Check then attack (#1112): $model',
      '',
      '- Runs: $runs, requests: $asked, not read: $unread',
      '- Two-part, failing stops the attack: ${count(right, _Kind.gated)} '
          'right (${count(both, _Kind.gated)} kept both)',
      '- Two-part, attack either way: ${count(right, _Kind.either)} right '
          '(${count(both, _Kind.either)} kept both)',
      '- Attack, then something a check decides: ${count(right, _Kind.after)} '
          'right (${count(both, _Kind.after)} kept both)',
      '- Plain attacks left without a check: ${count(right, _Kind.attack)}',
      '- Plain checks with no attack added: ${count(right, _Kind.check)} '
          '($checksAsked asked a check)',
      '- With the word check: stops the attack ${count(inApp, _Kind.gated)}, '
          'either way ${count(inApp, _Kind.either)}, after '
          '${count(inApp, _Kind.after)}, plain attacks '
          '${count(inApp, _Kind.attack)}',
      '- Replies the word check changed: '
          '${[for (final MapEntry(:key, :value) in worded.entries) '${key.name} $value'].join(', ')}',
      '- Cost: \$${cost.toStringAsFixed(4)}',
      '',
      ...lines,
      '',
    ].join('\n');
    Directory(out).createSync(recursive: true);
    final slug = model.replaceAll(RegExp(r'[^a-z0-9.]+'), '-');
    final day = DateTime.now().toIso8601String().substring(0, 10);
    final named = after == 'new' ? slug : '$slug-old';
    File('$out/$day-1112-check-then-attack-$named.md')
        .writeAsStringSync(report);
    print(report);
  }, timeout: const Timeout(Duration(minutes: 30)));
}
