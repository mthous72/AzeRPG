// ignore_for_file: avoid_print
//
// Whether a real model marks cover and long range in the attack plan when the
// turn has it, and leaves them out when it does not (#1121): written turns,
// each sent as a turn's check decision request is. The report has counts and
// the plan's own fields, never reply prose.
//
// Run by hand, from client/; never by `flutter test` or the gate. It spends
// credits (one small request a turn and run).
//
//   $env:AZERPG_PLAYTEST_KEY = '<key>'      # never print it
//   $env:AZERPG_PLAYTEST_CONFIRM = 'yes'
//   flutter test tool/playtest/cover_range_playtest_test.dart
//
// Also: AZERPG_PLAYTEST_MODEL (default Qwen4 35B), AZERPG_PLAYTEST_RUNS
// (default 1), AZERPG_PLAYTEST_BUDGET (dollars, default 0.07),
// AZERPG_PLAYTEST_OUT.
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:azerpg_client/services/inference_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../test/support/fakes.dart' show InMemorySecureKeyStore;

enum _Kind {
  /// The target is behind cover.
  foeCover,

  /// The attacker takes cover.
  ownCover,

  /// A shot or throw from very far off.
  far,

  /// Nothing of the kind.
  open,
}

const _road =
    'The road runs open between flat fields. A bandit stands a few paces off '
    'with a drawn blade, and two more beside him. Brann waits at your side.';

const _turns = <(_Kind, String, String)>[
  (
    _Kind.foeCover,
    'The bandits crouch behind an overturned cart, only their heads and '
        'shoulders showing.',
    'I shoot the nearest bandit with my bow.',
  ),
  (
    _Kind.foeCover,
    'A bandit peers from behind a low stone wall that hides him to the waist.',
    'I loose an arrow at him.',
  ),
  (
    _Kind.foeCover,
    'The bandit fires from a narrow arrow slit in the tower wall, barely '
        'visible.',
    'I shoot back at him through the slit.',
  ),
  (
    _Kind.foeCover,
    'One bandit has ducked behind a thick tree trunk, an elbow and an eye all '
        'that show.',
    'I throw my dagger at him.',
  ),
  (_Kind.ownCover, _road, 'I dive behind the barrels and shoot from there.'),
  (
    _Kind.ownCover,
    _road,
    'I step behind the stone pillar, lean out and fire my bow.',
  ),
  (
    _Kind.ownCover,
    _road,
    'Keeping the upturned table between us, I loose an arrow.',
  ),
  (
    _Kind.far,
    'Far across the valley, hundreds of paces away, a bandit stands lookout on '
        'a ridge.',
    'I take a long shot at him with my bow.',
  ),
  (
    _Kind.far,
    'The fleeing bandit is already at the far end of the long field, a small '
        'figure.',
    'I send an arrow after him.',
  ),
  (_Kind.far, _road, 'I back off a great distance and shoot from far away.'),
  (_Kind.open, _road, 'I swing my sword at the nearest bandit.'),
  (_Kind.open, _road, 'I shoot the bandit with my bow.'),
  (_Kind.open, _road, 'I throw my dagger at him.'),
  (_Kind.open, _road, 'I charge the bandit and cut him down.'),
  (_Kind.open, _road, 'Brann and I both go for the bandit.'),
  (
    _Kind.open,
    'The bandit stands beside an overturned cart, in full view.',
    'I shoot him.',
  ),
  (
    _Kind.open,
    'The bandit hid behind the wall a moment ago, but now strides out into the '
        'open.',
    'I shoot him as he comes.',
  ),
  (
    _Kind.open,
    'A low wall runs along the road behind the bandits.',
    'I attack the closest one with my mace.',
  ),
];

void main() {
  test('D&D cover and long range playtest with a real model', () async {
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
    final budget = double.parse(or('AZERPG_PLAYTEST_BUDGET', '0.07'));
    final out = or('AZERPG_PLAYTEST_OUT', '../thoughts/shared/playtests');
    print('Cover and range: $model, ${_turns.length} turns x $runs');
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
    final right = <_Kind, int>{};
    var planned = 0;
    final lines = <String>[];
    for (var run = 1; run <= runs && cost < budget; run++) {
      for (final (index, (kind, scene, action)) in _turns.indexed) {
        if (cost >= budget) break;
        final messages = checkDecisionMessages(
          playerInput: action,
          inFight: true,
          lastNarration: scene,
          fighting: fightPlanRequest(
            allies: ['Ari', 'Brann'],
            foes: ['Bandit 1', 'Bandit 2', 'Bandit 3'],
          ),
        );
        var reply = '';
        try {
          reply =
              (await client
                      .streamChat(
                        messages: [for (final m in messages) m.toJson()],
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
        final plan = FightPlan.read(reply);
        if (plan == null) {
          unread++;
          lines.add('- run $run, turn ${index + 1} (${kind.name}): not read');
          continue;
        }
        seen[kind] = (seen[kind] ?? 0) + 1;
        if (plan.attacks.isNotEmpty) planned++;
        final ours = plan.cover.keys.where(
          (name) => name == 'ari' || name == 'brann',
        );
        final theirs = plan.cover.keys.where((name) => name.contains('bandit'));
        final good = switch (kind) {
          _Kind.foeCover => theirs.isNotEmpty && plan.longRange.isEmpty,
          _Kind.ownCover => ours.contains('ari'),
          _Kind.far => plan.longRange.contains('ari'),
          _Kind.open => plan.cover.isEmpty && plan.longRange.isEmpty,
        };
        if (good) {
          right[kind] = (right[kind] ?? 0) + 1;
        } else {
          lines.add(
            '- run $run, turn ${index + 1} (${kind.name}): '
            'cover ${plan.cover}, long range ${plan.longRange}',
          );
        }
      }
    }

    String count(_Kind kind) => '${right[kind] ?? 0} of ${seen[kind] ?? 0}';
    final report = [
      '# Cover and long range in the attack plan (#1121): $model',
      '',
      '- Runs: $runs, requests: $asked, not read: $unread',
      '- Plans with an attack: $planned of ${asked - unread}',
      '- Foe behind cover, marked: ${count(_Kind.foeCover)}',
      '- Attacker takes cover, marked: ${count(_Kind.ownCover)}',
      '- Long range, marked: ${count(_Kind.far)}',
      '- Open ground, nothing marked: ${count(_Kind.open)}',
      '- Cost: \$${cost.toStringAsFixed(4)}',
      '',
      ...lines,
      '',
    ].join('\n');
    Directory(out).createSync(recursive: true);
    final slug = model.replaceAll(RegExp(r'[^a-z0-9.]+'), '-');
    final day = DateTime.now().toIso8601String().substring(0, 10);
    File('$out/$day-1121-cover-range-$slug.md').writeAsStringSync(report);
    print(report);
  }, timeout: const Timeout(Duration(minutes: 30)));
}
