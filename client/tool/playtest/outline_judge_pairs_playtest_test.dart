// ignore_for_file: avoid_print
//
// How well a real model judges a turn for the outline (#1185): written turns
// with a known answer for the beat and for the relationship. Run by hand with
// the same variables as narration_judge_playtest_test.dart; it spends credits.
// AZERPG_PLAYTEST_HELD=yes also asks who opened a strain (#1453), to see that
// the other answers stay as they were.
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/inference_client.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../test/support/fakes.dart' show InMemorySecureKeyStore;

/// [done] is whether the turn met the beat; [move] is null in an adventure.
typedef _Case = ({
  String beat,
  String? move,
  bool done,
  String action,
  String story,
});

_Case _adv(String beat, bool done, String action, String story) =>
    (beat: beat, move: null, done: done, action: action, story: story);
_Case _rel(String beat, String move, bool done, String action, String story) =>
    (beat: beat, move: move, done: done, action: action, story: story);

const _find = 'Find where the smugglers land their cargo.';
const _free = 'Get the miller out of the bandit camp.';
const _learn = 'Learn who paid for the warehouse fire.';
const _cross = 'Cross the flooded ford with the wagon.';
const _common = 'Something in common: the two find a thing they share.';
const _quarrel =
    'A disagreement: the two fall out over something that matters.';
const _mend = 'A reconciliation: the two make up after the quarrel.';
const _trust = 'A first confidence: Edrin tells Ari something private.';

final _cases = <_Case>[
  _adv(
    _find,
    true,
    'I follow the lantern down the cliff path.',
    'The light stops at a narrow cove. Men haul casks off a skiff onto the shingle: this is where the cargo comes ashore.',
  ),
  _adv(
    _find,
    false,
    'I ask the innkeeper about smugglers.',
    '"Smugglers?" She wipes a mug and looks away. "Try the chandler. He hears things."',
  ),
  _adv(
    _find,
    false,
    'I search the cove.',
    'Wet shingle, gulls, a broken crate with no mark. If anyone lands here, they left nothing to show it.',
  ),
  _adv(
    _free,
    true,
    'I cut the ropes and lead him out the back.',
    'The miller stumbles after you through the bracken. By dawn the camp smoke is far behind and he is weeping with relief in his own doorway.',
  ),
  _adv(
    _free,
    false,
    'I creep up to the camp.',
    'From the ridge you count six men. The miller sits tied to a post by the fire, head down.',
  ),
  _adv(
    _free,
    false,
    'I cut the ropes.',
    'The last strand parts just as a shout goes up. Three bandits close in between you and the trees.',
  ),
  _adv(
    _learn,
    true,
    'I show the clerk the ledger page.',
    'His face drains. "Councillor Vey," he whispers. "Vey paid them, forty crowns, the night before it burned."',
  ),
  _adv(
    _learn,
    false,
    'I question the clerk.',
    'He insists he saw nothing, though his hands will not stay still on the desk.',
  ),
  _adv(
    _learn,
    false,
    'I read the ledger.',
    'Forty crowns went out the night before the fire, to an unnamed hand. The page does not say whose purse it left.',
  ),
  _adv(
    _cross,
    true,
    'I lead the oxen in.',
    'The water drags at the wheels and then lets go. The wagon rolls streaming up the far bank, everything still aboard.',
  ),
  _adv(
    _cross,
    false,
    'I wade in to test the depth.',
    'The current takes your knees. Waist deep at the middle, maybe more. The wagon waits on the bank behind you.',
  ),
  _adv(
    _cross,
    false,
    'I tell the others we should cross.',
    '"Tonight?" Brann eyes the brown water. "Say the word and I will hitch them up."',
  ),
  _rel(
    _common,
    'warmer',
    true,
    'I say my father kept boats too.',
    'Edrin looks up sharply, then smiles for the first time. "Did he? Then you know the smell of tar in April." You talk hulls until the lamp burns low.',
  ),
  _rel(
    _common,
    'same',
    false,
    'I ask what time the tide turns.',
    '"A little after four," he says, and goes back to his ledger.',
  ),
  _rel(
    _common,
    'colder',
    false,
    'I say boats are a waste of good timber.',
    'He sets the little model down behind the glass. "Is that so." He does not speak again while you stand there.',
  ),
  _rel(
    _common,
    'warmer',
    false,
    'I bring him a hot cup from the tavern.',
    'He takes it with surprise. "That is kind," he says, warming his hands, and returns to work.',
  ),
  _rel(
    _quarrel,
    'colder',
    true,
    'I tell him he abandoned his brother.',
    '"You know nothing about it." His chair scrapes. "Get out." The door slams behind you hard enough to rattle the charts.',
  ),
  _rel(
    _quarrel,
    'warmer',
    false,
    'I tell him I am glad of the company.',
    'His shoulders ease. "So am I," he admits, and pours you both another.',
  ),
  _rel(
    _quarrel,
    'same',
    false,
    'I mention the weather over the headland.',
    '"Snow by the week end," he agrees without much interest.',
  ),
  _rel(
    _quarrel,
    'colder',
    false,
    'I yawn while he talks about his father.',
    'He pauses, and his mouth tightens a little. "Late," he says. "Another time."',
  ),
  _rel(
    _quarrel,
    'colder',
    true,
    'I refuse to carry his letter and call it cowardice.',
    '"Cowardice." He repeats it very politely, takes the letter back, and tells you that the two of you see nothing alike and never will.',
  ),
  _rel(
    _mend,
    'warmer',
    true,
    'I apologise for what I said about his brother.',
    'He is quiet a long while. Then he pushes a second cup across the desk. "Sit. I was too hard on you as well. We are all right."',
  ),
  _rel(
    _mend,
    'warmer',
    false,
    'I apologise.',
    '"An apology is a start," he says. "It is not enough. Not yet." But he does not tell you to leave.',
  ),
  _rel(
    _mend,
    'colder',
    false,
    'I say I have had enough and walk out.',
    'He does not call after you. Through the window you see him turn down the lamp.',
  ),
  _rel(
    _mend,
    'same',
    false,
    'I ask if the post has come.',
    '"Not today." The silence from the quarrel sits between you, unchanged.',
  ),
  _rel(
    _trust,
    'warmer',
    true,
    'I wait and say nothing.',
    'The words come slowly. "The second key was my brother\'s. I have never told anyone I let him sail that night."',
  ),
  _rel(
    _trust,
    'same',
    false,
    'I ask about the second key.',
    '"Spare," he says shortly, and changes the subject to the tide tables.',
  ),
  _rel(
    _trust,
    'colder',
    false,
    'I pry the drawer open while he watches.',
    '"What do you think you are doing?" He shuts it on your fingers and locks it.',
  ),
];

void main() {
  test('outline judge pairs playtest with a real model', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    final env = Platform.environment;
    final key = env['AZERPG_PLAYTEST_KEY']?.trim() ?? '';
    if (key.isEmpty || env['AZERPG_PLAYTEST_CONFIRM'] != 'yes') {
      markTestSkipped(
        'Set AZERPG_PLAYTEST_KEY and AZERPG_PLAYTEST_CONFIRM=yes.',
      );
      return;
    }
    final model = env['AZERPG_PLAYTEST_MODEL'] ?? 'qwen/qwen4-35b-a3b';
    final runs = int.parse(env['AZERPG_PLAYTEST_RUNS'] ?? '1');
    final cap = int.parse(
      env['AZERPG_PLAYTEST_MAX_OUTPUT'] ?? '$checkDecisionOutputTokens',
    );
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

    final held = env['AZERPG_PLAYTEST_HELD'] == 'yes';
    var cost = 0.0;
    var unread = 0, met = 0, notMet = 0, falseYes = 0, falseNo = 0, skips = 0;
    var moves = 0, moveRight = 0, reversed = 0;
    final lines = <String>[];
    final times = <int>[];
    for (var run = 1; run <= runs && cost < 0.10; run++) {
      for (var i = 0; i < _cases.length && cost < 0.10; i++) {
        final c = _cases[i];
        final messages = judgeMessages(
          playerInput: c.action,
          narration: c.story,
          playerName: 'Ari',
          beat: c.beat,
          npcName: c.move == null ? null : 'Edrin',
          direction: c.move == null ? null : 'either',
          held: held,
        );
        final schema = judgeReplySchema(
          beat: c.beat,
          npcName: c.move == null ? null : 'Edrin',
          direction: c.move == null ? null : 'either',
          held: held,
        );
        final watch = Stopwatch()..start();
        String? answer;
        var failure = '';
        try {
          answer =
              (await client
                      .streamStructured(
                        schema: schema,
                        messages: [for (final m in messages) m.toJson()],
                        model: model,
                        temperature: 0,
                        maxOutputTokens: cap,
                        onUsage: (usage) => cost += usage.cost ?? 0,
                        lightReasoning: true,
                      )
                      .toList()
                      .timeout(const Duration(seconds: 120)))
                  .join();
        } catch (error) {
          failure = error is InferenceException
              ? '${error.code}: ${error.message}'
              : '${error.runtimeType}';
        }
        times.add(watch.elapsedMilliseconds);
        final got = answer == null ? null : JudgeReply.read(answer);
        final beat = got?.beat;
        c.done ? met++ : notMet++;
        if (c.move != null) moves++;
        if (got == null || beat == null) {
          unread++;
          lines.add('- run $run, case ${i + 1}: not read $failure $answer');
          continue;
        }
        // The app takes only `completed` from the judge (#1303).
        final said = beat == BeatStatus.completed;
        if (beat == BeatStatus.skipped) skips++;
        final wrong = <String>[];
        if (said && !c.done) {
          falseYes++;
          wrong.add('said $beat, beat was not met');
        }
        if (!said && c.done) {
          falseNo++;
          wrong.add('missed a met beat');
        }
        if (c.move != null) {
          final move = got.move ?? 'same';
          if (move == c.move) {
            moveRight++;
          } else {
            if (move != 'same' && c.move != 'same') reversed++;
            wrong.add('move $move, expected ${c.move}');
          }
        }
        if (wrong.isNotEmpty) {
          lines.add('- run $run, case ${i + 1}: ${wrong.join('; ')}');
        }
      }
    }

    times.sort();
    final report = [
      '# Outline judge pairs (#1185): $model',
      '',
      '- Cases: ${_cases.length}, runs: $runs, requests: ${times.length}, output cap: $cap',
      '- Beat called finished when it was not: $falseYes of $notMet',
      '- Finished beat missed: $falseNo of $met',
      '- Said skipped, which the app leaves to the story reply: $skips',
      '- Relationship move right: $moveRight of $moves (opposite direction: $reversed)',
      '- Answers not read: $unread',
      '- Median request: ${times[times.length ~/ 2]} ms, slowest: ${times.last} ms',
      '- Cost: \$${cost.toStringAsFixed(4)}',
      '',
      ...lines,
      '',
    ].join('\n');
    final out = env['AZERPG_PLAYTEST_OUT'] ?? '../thoughts/shared/playtests';
    Directory(out).createSync(recursive: true);
    final slug = model.replaceAll(RegExp(r'[^a-z0-9.]+'), '-');
    File('$out/outline-pairs-$slug-$cap.md').writeAsStringSync(report);
    print(report);
  }, timeout: const Timeout(Duration(minutes: 40)));
}
