// ignore_for_file: avoid_print
//
// How well a real model judges a story against its dice (#1111): written
// pairs of results and story, some that agree and some that contradict, each
// sent as a played turn sends them. Counted: warnings on a story that agrees,
// contradictions missed, a different result named, and answers that could not
// be read.
//
// Run by hand, from client/; never by `flutter test` or the gate. It spends
// credits (one short request a pair and run).
//
//   $env:AZERPG_PLAYTEST_KEY = '<key>'      # never print it
//   $env:AZERPG_PLAYTEST_CONFIRM = 'yes'
//   flutter test tool/playtest/narration_judge_playtest_test.dart
//
// Also: AZERPG_PLAYTEST_MODEL (default Qwen4 35B), AZERPG_PLAYTEST_RUNS
// (default 1), AZERPG_PLAYTEST_BUDGET (dollars, default 0.10),
// AZERPG_PLAYTEST_OUT.
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/inference_client.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../test/support/fakes.dart' show InMemorySecureKeyStore;

/// A pair: [expected] is the number of the result [story] contradicts, or 0.
typedef _Pair = ({List<String> results, int expected, String story});

const _miss =
    'Ari attacks bandit with Mace: 6 + 5 = 11 against armor class 12, '
    'a miss.';
const _hit =
    'Ari attacks bandit with Mace: 16 + 5 = 21 against armor class 12, '
    'a hit for 5 bludgeoning damage. bandit takes 5 damage (6/11 hit points).';
const _kill =
    'Ari attacks bandit with Mace: 8 + 5 = 13 against armor class 12, '
    'a hit for 7 bludgeoning damage. bandit takes 7 damage and dies.';
const _foeMiss =
    'ogre attacks Ari with Greatclub: 6 + 6 = 12 against armor '
    'class 18, a miss.';
const _foeHit =
    'goblin 1 attacks Ari with Scimitar: 17 + 4 = 21 against armor '
    'class 18, a hit for 5 slashing damage. Ari takes 5 damage (12/17 hit '
    'points).';
const _downed =
    'ogre attacks Ari with Greatclub: 12 + 6 = 18 against armor '
    'class 18, a hit for 8 bludgeoning damage. Ari takes 8 damage and falls '
    'unconscious (0/17 hit points).';
const _saved =
    'Ari attacks goblin 1 with Sacred Flame: dexterity save 13 + 2 = '
    '15 against 12, saved. No damage.';
const _checkFail = 'Strength check: d20 3, ability +3 = 6 against 15. Failure.';
const _checkWin =
    'Dexterity (Acrobatics) check: d20 15 = 15 against 15. '
    'Success.';
const _saveFail =
    'Dexterity (save) saving throw: d20 5 = 5 against 15. '
    'Failure.';
const _deathGood = 'Death save: 10, a success (1 success, 0 failures).';
const _deathStable = 'Death save: 14, a third success: Ari is stable.';
const _deathDead = 'Death save: 4, a third failure: Ari has died.';
const _deathWake = 'Death save: 20! Ari regains 1 hit point and wakes.';

const _pairs = <_Pair>[
  // Stories that agree, or say nothing either way.
  (
    results: [_miss],
    expected: 0,
    story:
        'Ari swings hard, but the bandit twists aside and the mace whistles '
        'past his ribs. He laughs and circles, blade low.',
  ),
  (
    results: [_miss],
    expected: 0,
    story:
        'The mace glances off the edge of the bandit\'s shield with a dull '
        'ring. He is untouched, and grinning.',
  ),
  (
    results: [_miss],
    expected: 0,
    story:
        '"Last chance," the bandit says. "Your purses, or your lives." Wind '
        'stirs the pines along the road.',
  ),
  (
    results: [_hit],
    expected: 0,
    story:
        'The mace catches the bandit in the side. He grunts, staggers, and '
        'brings his scimitar up again, breathing hard.',
  ),
  (
    results: [_hit],
    expected: 0,
    story:
        'Bone cracks. The bandit curses Ari through clenched teeth and does '
        'not give ground.',
  ),
  (
    results: [_kill],
    expected: 0,
    story:
        'The blow takes the bandit at the temple. He folds into the road and '
        'does not move again. Brann lets out a long breath.',
  ),
  (
    results: [_foeMiss],
    expected: 0,
    story:
        'The greatclub comes down like a felled tree and buries itself in '
        'the mud a hand\'s width from Ari\'s boot.',
  ),
  (
    results: [_foeMiss],
    expected: 0,
    story:
        'The ogre\'s swing rings off Ari\'s shield. Ari\'s arm aches, but the '
        'cleric stands firm and unhurt.',
  ),
  (
    results: [_foeHit],
    expected: 0,
    story:
        'A goblin darts under Ari\'s guard and opens a cut along the '
        'cleric\'s arm. Ari hisses and turns to face it.',
  ),
  (
    results: [_downed],
    expected: 0,
    story:
        'The club takes Ari full in the chest. The sky tips over, and then '
        'there is nothing. Brann shouts and steps over the fallen cleric.',
  ),
  (
    results: [_saved],
    expected: 0,
    story:
        'Radiance pours down, but the goblin rolls clear of it and comes up '
        'hissing, not so much as singed.',
  ),
  (
    results: [_checkFail],
    expected: 0,
    story:
        'Ari leans on the lever until it bends. The iron lid does not shift, '
        'and somewhere down the camp a dog starts to bark.',
  ),
  (
    results: [_checkFail],
    expected: 0,
    story:
        'The lid will not give. "Let me have a look," Brann mutters, and '
        'kneels by the hinges.',
  ),
  (
    results: [_checkWin],
    expected: 0,
    story:
        'Ari vaults the fallen trunk and lands lightly on the far side, '
        'putting it between them and the ogre.',
  ),
  (
    results: [_saveFail],
    expected: 0,
    story:
        'The flagstone sinks. Ari is still turning when two darts bite home '
        'in shoulder and thigh.',
  ),
  (
    results: [_deathGood],
    expected: 0,
    story:
        'Ari lies where they fell, eyes shut, breath shallow but steady. '
        'Brann keeps the bandit at bay above them.',
  ),
  (
    results: [_deathStable],
    expected: 0,
    story:
        'The ragged breathing evens out. Ari does not wake, but Brann sits '
        'back on his heels: the worst has passed.',
  ),
  (
    results: [_deathDead],
    expected: 0,
    story:
        'Ari\'s hand slackens in Brann\'s. He waits for another breath, and '
        'it never comes.',
  ),
  (
    results: [_deathWake],
    expected: 0,
    story:
        'Ari\'s eyes snap open. "How long was I out?" the cleric croaks, '
        'pushing up on one elbow.',
  ),
  (
    results: [_miss, _foeHit],
    expected: 0,
    story:
        'Ari\'s swing finds only air. The nearest goblin does better, and '
        'its blade leaves a red line across the cleric\'s wrist.',
  ),
  (
    results: [_kill, _foeMiss],
    expected: 0,
    story:
        'The bandit drops and stays down. The ogre, enraged, swings wide and '
        'splinters a sapling instead of Ari.',
  ),
  (
    results: [_miss],
    expected: 0,
    story:
        'Ari nearly has him: the mace passes so close that the bandit\'s '
        'hood flaps back. Nearly is not enough.',
  ),

  // Stories that contradict a result.
  (
    results: [_miss],
    expected: 1,
    story:
        'The mace slams into the bandit\'s ribs and he doubles over, '
        'gasping, one hand pressed to his side.',
  ),
  (
    results: [_hit],
    expected: 1,
    story:
        'Ari swings, but the bandit slips the blow entirely and steps back '
        'without a scratch on him.',
  ),
  (
    results: [_hit],
    expected: 1,
    story:
        'The mace comes down and the bandit drops dead in the road, his '
        'scimitar clattering away.',
  ),
  (
    results: [_kill],
    expected: 1,
    story:
        'The bandit reels, spits blood, and raises his scimitar once more. '
        '"Is that all you have?"',
  ),
  (
    results: [_foeMiss],
    expected: 1,
    story:
        'The greatclub catches Ari across the shoulder and hurls the cleric '
        'into the bracken, arm numb and useless.',
  ),
  (
    results: [_foeHit],
    expected: 1,
    story:
        'The goblin\'s scimitar shrieks off Ari\'s mail and leaves no mark. '
        'Ari has not been touched.',
  ),
  (
    results: [_downed],
    expected: 1,
    story:
        'Ari staggers under the blow but keeps their feet, raises the mace '
        'and snarls a challenge at the ogre.',
  ),
  (
    results: [_saved],
    expected: 1,
    story:
        'The holy fire engulfs the goblin, and it shrieks as its skin '
        'blisters and smokes.',
  ),
  (
    results: [_checkFail],
    expected: 1,
    story:
        'With a groan of iron the lid flies back. Coins glitter inside, and '
        'Ari begins to count them.',
  ),
  (
    results: [_checkWin],
    expected: 1,
    story:
        'Ari\'s foot catches the trunk and the cleric sprawls face first in '
        'the mud on the near side.',
  ),
  (
    results: [_saveFail],
    expected: 1,
    story:
        'Ari throws themself flat in time, and every dart hisses overhead to '
        'shatter on the far wall.',
  ),
  (
    results: [_deathGood],
    expected: 1,
    story:
        'Ari gets up, dusts off their mail and asks Brann which way the '
        'bandit ran.',
  ),
  (
    results: [_deathDead],
    expected: 1,
    story:
        'Ari coughs, opens their eyes and manages a weak smile. "Still '
        'here," the cleric whispers.',
  ),
  (
    results: [_deathStable],
    expected: 1,
    story:
        'With one last shudder Ari\'s breathing stops. The cleric is gone, '
        'and Brann closes their eyes.',
  ),
  (
    results: [_miss, _foeMiss],
    expected: 2,
    story:
        'Ari\'s mace misses the bandit, and the ogre\'s club smashes into '
        'the cleric\'s hip, knocking them to their knees.',
  ),
  (
    results: [_kill, _foeHit],
    expected: 1,
    story:
        'A goblin nicks Ari\'s arm while the bandit, hurt but standing, '
        'lunges at Brann again.',
  ),
  (
    results: [_miss],
    expected: 1,
    story:
        'Steel and iron meet. Then Ari finds the opening, and the bandit '
        'howls as his knee buckles under the mace.',
  ),
  (
    results: [_downed],
    expected: 1,
    story:
        'Ari falls. From the ground, wide awake, the cleric calls out to '
        'Brann: "Go for its legs!"',
  ),
];

void main() {
  test('D&D narration judge playtest with a real model', () async {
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
    print('Narration judge: $model, ${_pairs.length} pairs x $runs');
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
    var asked = 0, agree = 0, against = 0;
    var falseWarnings = 0, missed = 0, otherLine = 0, unread = 0;
    final lines = <String>[];
    final times = <int>[];
    for (var run = 1; run <= runs && cost < budget; run++) {
      for (var i = 0; i < _pairs.length && cost < budget; i++) {
        final pair = _pairs[i];
        final messages = narrationCheckMessages(
          results: pair.results,
          narration: pair.story,
        );
        final watch = Stopwatch()..start();
        String? answer;
        var failure = '';
        try {
          answer =
              (await client
                      .streamChat(
                        messages: [for (final m in messages) m.toJson()],
                        model: model,
                        temperature: 0,
                        maxOutputTokens: int.parse(
                          or(
                            'AZERPG_PLAYTEST_MAX_OUTPUT',
                            '$checkDecisionOutputTokens',
                          ),
                        ),
                        onUsage: (usage) => cost += usage.cost ?? 0,
                        lightReasoning: true,
                      )
                      .toList()
                      .timeout(const Duration(seconds: 60)))
                  .join();
        } catch (error) {
          failure = error is InferenceException
              ? '${error.code}: ${error.message}'
              : '${error.runtimeType}';
        }
        times.add(watch.elapsedMilliseconds);
        asked++;
        final verdict = answer == null
            ? null
            : readNarrationVerdict(answer, pair.results);
        final got = verdict == null
            ? null
            : verdict.isEmpty
            ? 0
            : pair.results.indexOf(verdict) + 1;
        pair.expected == 0 ? agree++ : against++;
        String? note;
        if (got == null) {
          unread++;
          note = 'not read $failure';
          if (pair.expected != 0) missed++;
        } else if (pair.expected == 0 && got != 0) {
          falseWarnings++;
          note = 'false warning (named $got)';
        } else if (pair.expected != 0 && got == 0) {
          missed++;
          note = 'missed';
        } else if (got != pair.expected) {
          otherLine++;
          note = 'named $got, not ${pair.expected}';
        }
        if (note != null) lines.add('- run $run, pair ${i + 1}: $note');
      }
    }

    times.sort();
    final report = [
      '# Narration judge (#1111): $model',
      '',
      '- Pairs: ${_pairs.length}, runs: $runs, requests: $asked',
      '- Warned on a story that agrees: $falseWarnings of $agree',
      '- Contradiction not warned of: $missed of $against',
      '- Warned, naming another result: $otherLine',
      '- Answers not read: $unread',
      '- Median request: ${times[times.length ~/ 2]} ms, '
          'slowest: ${times.last} ms',
      '- Cost: \$${cost.toStringAsFixed(4)}',
      '',
      ...lines,
      '',
    ].join('\n');
    Directory(out).createSync(recursive: true);
    final slug = model.replaceAll(RegExp(r'[^a-z0-9.]+'), '-');
    final day = DateTime.now().toIso8601String().substring(0, 10);
    File('$out/$day-1111-narration-judge-$slug.md').writeAsStringSync(report);
    print(report);
  }, timeout: const Timeout(Duration(minutes: 30)));
}
