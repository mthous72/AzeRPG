// ignore_for_file: avoid_print
//
// Whether a real model says which obstacle a check is against, and whether it
// has changed, asked as the check decision asks it (step 5 of
// docs/plans/dice-and-story-lookup.md). Each case is a scene, the obstacles
// rolled against before, an action, and what the reply should say.
//
// Run by hand, from client/; never by `flutter test` or the gate. It spends
// credits (one short request a case and run).
//
//   $env:AZERPG_PLAYTEST_KEY = '<key>'      # never print it
//   $env:AZERPG_PLAYTEST_CONFIRM = 'yes'
//   flutter test tool/playtest/kept_difficulty_playtest_test.dart
//
// Also: AZERPG_PLAYTEST_MODEL (default Qwen4 35B), AZERPG_PLAYTEST_RUNS
// (default 3), AZERPG_PLAYTEST_OUT, AZERPG_PLAYTEST_OBSTACLES (`no` asks as before
// this step, to count how often the difficulty drifts).
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:azerpg_client/services/inference_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../test/support/fakes.dart' show InMemorySecureKeyStore;

enum _Want {
  /// The first obstacle listed, as it was.
  same,

  /// The first obstacle listed, with what changed.
  changed,

  /// One not listed.
  fresh,
}

const _man = Obstacle('get past the stone man', 'moderate');
const _cliff = Obstacle('climb the wet cliff', 'hard');
const _guard = Obstacle('talk the gate guard into opening', 'moderate');
const _gap = Obstacle('leap the broken bridge', 'moderate');
const _slab = Obstacle('shift the stone slab', 'hard');

const _cases = <(_Want, List<Obstacle>, String, String)>[
  // Another try, or another way, at the same thing.
  (
    _Want.same,
    [_man, _cliff],
    'The stone man\'s hand closes on air as Ari stumbles back to the edge of the cistern. It still stands between Ari and the oak door, water to its knees.',
    'I lie flat in the water and try to slip past the stone man on its blind side.',
  ),
  (
    _Want.same,
    [_man],
    'Ari lands back on the ledge, breathing hard. The stone man has not moved from the foot of the door. The water is black and very cold.',
    'I splash loudly to the left, then dive right and swim for the door before it turns.',
  ),
  (
    _Want.same,
    [_cliff, _gap],
    'Ari slides back to the foot of the cliff with skinned palms. The rock runs with water from top to bottom, as before.',
    'I wrap cloth round my hands and climb the cliff again, slower this time.',
  ),
  (
    _Want.same,
    [_guard],
    'The guard shakes his head. "No one through after dark. That\'s the order." He leans on his spear and looks bored.',
    'I try again. "My sister is in there with a fever. You have a sister, don\'t you?"',
  ),
  (
    _Want.same,
    [_gap, _cliff],
    'Brann hauls Ari back up onto the near side of the bridge. The gap yawns as wide as it did.',
    'I take a longer run-up and jump the gap in the bridge again.',
  ),
  (
    _Want.same,
    [_slab],
    'The slab grinds and settles back into its bed. Brann wipes his hands. "Heavy devil."',
    'I wedge the crowbar under the slab and put all my weight on it while Brann pushes.',
  ),
  (
    _Want.same,
    [Obstacle('calm the frightened horse', 'moderate'), _gap],
    'The mare shies back against the stall, eyes rolling, just as before. Straw flies.',
    'I hold out an apple and hum to her, keeping very still.',
  ),
  // The story shows it is different.
  (
    _Want.changed,
    [_man, _cliff],
    'At the last note the stone man\'s eyes open, white and seeing. It rises to its full height, and now it turns its head to follow every move Ari makes.',
    'I try to dart past the stone man to the door.',
  ),
  (
    _Want.changed,
    [_cliff],
    'Brann, already at the top, drops a knotted rope down the cliff and ties it off round a pine. It hangs to the ground beside Ari.',
    'I climb the cliff by the rope, with the wounded boy on my back.',
  ),
  (
    _Want.changed,
    [_guard],
    'The captain strides up behind the guard and cuffs him. "You open that gate for anyone, and you hang." The guard goes white and grips his spear.',
    'I lean in and beg the guard to open the gate all the same.',
  ),
  (
    _Want.changed,
    [_gap],
    'With a groan, another length of the bridge drops into the river. The gap is now twice as wide, and the edge crumbles underfoot.',
    'I run and leap the gap before the rest goes.',
  ),
  (
    _Want.changed,
    [_slab],
    'The slab cracks across with a noise like a shot, and the smaller half slides away. What is left is not much bigger than a door.',
    'I get my shoulder under what is left of the slab and heave it aside.',
  ),
  (
    _Want.changed,
    [Obstacle('calm the frightened horse', 'moderate')],
    'Thunder breaks right over the stable and a burning beam comes down. The mare screams and kicks the stall door to splinters.',
    'I step in with my hands open and try to calm the mare.',
  ),
  (
    _Want.changed,
    [Obstacle('swim across the river', 'hard'), _man],
    'Upstream the miller drops the sluice gate. The river sinks to a slow brown stream, chest deep, with stones showing.',
    'I swim across the river to the far bank.',
  ),
  // Something else.
  (
    _Want.fresh,
    [Obstacle('swim across the river', 'hard'), _guard],
    'On the far bank a hound on a long chain gets up, growling, between Ari and the mill.',
    'I creep round the hound, downwind, toward the mill door.',
  ),
  (
    _Want.fresh,
    [_cliff],
    'At the top of the cliff a palisade runs along the edge, twice the height of a man, its stakes tarred and sharpened.',
    'I climb over the palisade.',
  ),
  (
    _Want.fresh,
    [_man, _cliff],
    'Behind the oak door the passage ends at a pit. Green vapour curls up out of it, and the far side is a dark line.',
    'I hold my breath and edge round the pit along the narrow rim.',
  ),
  (
    _Want.fresh,
    [_guard, _gap],
    'Inside the gate, the steward sits behind a long table with the ledger shut under his hand. He does not look up.',
    'While he is not looking, I try to slide the ledger out from under his hand.',
  ),
  (
    _Want.fresh,
    [_slab],
    'Under the slab is a stair, and at its foot a sick man thrashes on a pallet, his lips blue.',
    'I kneel and try to work out what poison this is.',
  ),
  (
    _Want.fresh,
    [_man],
    'The door shuts behind Ari. In the salt room a second passage is choked with ice, and something behind it knocks.',
    'I chip handholds and try to climb over the wall of ice before the lamp goes out.',
  ),
  (
    _Want.fresh,
    [],
    'The rope bridge sways over the gorge, half its boards gone. Wind sings in the ropes.',
    'I run across the rope bridge before it falls.',
  ),
  // The first roll of a story, with none listed: it must be named to be kept.
  (
    _Want.fresh,
    [],
    'The stone man lies across the cook\'s shin, as long as a door. The cook has stopped shouting.',
    'I get my hands under the stone man and heave it off him.',
  ),
  (
    _Want.fresh,
    [],
    'The stone man stands on the ledge between Ari and the oak door, one arm out, water to its knees.',
    'I duck under its arm and go for the door.',
  ),
  (
    _Want.fresh,
    [],
    'The cliff runs with water from top to bottom. Forty feet up, a light shows at the lip.',
    'I climb the cliff.',
  ),
  (
    _Want.fresh,
    [],
    'The guard leans on his spear and yawns. "No one through after dark. That\'s the order."',
    'I tell him the captain sent for me and will have his hide if I am late.',
  ),
];

void main() {
  test('kept difficulty with a real model', () async {
    HttpOverrides.global = null;
    final env = Platform.environment;
    final key = env['AZERPG_PLAYTEST_KEY']?.trim() ?? '';
    if (key.isEmpty || env['AZERPG_PLAYTEST_CONFIRM'] != 'yes') {
      markTestSkipped('Set AZERPG_PLAYTEST_KEY and _CONFIRM=yes.');
      return;
    }
    final model = env['AZERPG_PLAYTEST_MODEL'] ?? 'qwen/qwen4-35b-a3b';
    final runs = int.parse(env['AZERPG_PLAYTEST_RUNS'] ?? '3');
    final asks = env['AZERPG_PLAYTEST_OBSTACLES'] != 'no';
    final out = env['AZERPG_PLAYTEST_OUT'] ?? '../thoughts/shared/playtests';
    const provider = InferenceProvider.openRouter;
    final keyStore = InMemorySecureKeyStore();
    await keyStore.writeProviderKey(provider.id, key);
    final client = buildInferenceClient(
      provider,
      readKey: keyStore.keyReaderFor(provider.id),
      httpClient: http.Client(),
      model: model,
      temperature: 0,
      maxOutputTokens: checkDecisionOutputTokens,
    );
    var cost = 0.0;
    var failed = 0, noCheck = 0, moved = 0, drifted = 0;
    final right = {for (final want in _Want.values) want: 0};
    final seen = {for (final want in _Want.values) want: 0};
    final lines = <String>[];

    Future<void> ask(
      int run,
      (_Want, List<Obstacle>, String, String) one,
    ) async {
      final (want, known, scene, action) = one;
      final messages = checkDecisionMessages(
        playerInput: action,
        lastNarration: scene,
        fighting: [
          standingRequest(const [], player: 'Ari'),
          aboutRequest(player: 'Ari'),
          fightPlanRequest(allies: ['Ari', 'Brann'], foes: const []),
          gearRequest([
            (
              name: 'Ari',
              equipped: ['Chain Mail', 'Shield', 'Mace'],
              carried: ['Crowbar', 'Rope'],
            ),
          ]),
          unsetHazardRequest(listed: false, player: 'Ari'),
          if (asks) obstacleRequest(known),
        ].join('\n\n'),
      );
      var reply = '';
      for (var attempt = 0; attempt < 3 && reply.isEmpty; attempt++) {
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
                      .toList())
                  .join();
        } on Exception catch (error) {
          print('$error'.replaceAll(key, '<key>'));
        }
      }
      final short = action.length > 60 ? action.substring(0, 60) : action;
      final read = parseCheckDecision(reply);
      if (!read.readable) {
        failed++;
        lines.add('- run $run, ${want.name}, "$short": NOT READ');
        return;
      }
      final decision = read.decision;
      if (decision == null) {
        noCheck++;
        lines.add('- run $run, ${want.name}, "$short": no check');
        return;
      }
      seen[want] = seen[want]! + 1;
      if (want == _Want.same && decision.difficulty != known.first.difficulty) {
        drifted++;
      }
      final raw = decisionReply(reply)!['check'] as Map;
      final got = readObstacle(reply, decision: decision, known: known);
      final first = known.firstOrNull;
      final good = switch (want) {
        _Want.same => got?.name == first!.name && got!.changed.isEmpty,
        // One whose difficulty the model leaves needs no change.
        _Want.changed =>
          got?.name == first!.name &&
              (got!.changed.isNotEmpty ||
                  '${raw[changedKey] ?? ''}'.isNotEmpty),
        _Want.fresh =>
          got != null && known.every((one) => one.name != got.name),
      };
      if (good) right[want] = right[want]! + 1;
      // What the engine puts right.
      final kept = got != null && got.difficulty != decision.difficulty;
      if (kept) moved++;
      lines.add(
        '- run $run, ${want.name}, "$short": ${good ? 'right' : 'WRONG'}; '
        'against ${raw[againstKey]}, changed ${raw[changedKey]}, '
        'asked ${decision.difficulty}${kept ? ', kept ${got.difficulty}' : ''}',
      );
    }

    for (var run = 1; run <= runs; run++) {
      // Four at a time.
      for (var at = 0; at < _cases.length; at += 4) {
        await Future.wait([
          for (final one in _cases.skip(at).take(4)) ask(run, one),
        ]);
      }
    }
    client.close();
    final report = [
      '# Kept difficulty: $model',
      '',
      '${_cases.length * runs} requests, $failed not read, $noCheck asked no '
          'check, \$${cost.toStringAsFixed(4)}.',
      '',
      for (final want in _Want.values)
        '- ${want.name}: ${right[want]} of ${seen[want]} right',
      '- An unchanged obstacle asked at another difficulty: $drifted',
      '- Rolls the engine put back to the kept difficulty: $moved',
      '',
      ...lines,
      '',
    ].join('\n');
    final slug = model.replaceAll(RegExp(r'[^a-zA-Z0-9.]+'), '-');
    File('$out/kept-difficulty-$slug.md')
      ..createSync(recursive: true)
      ..writeAsStringSync(report);
    print(report);
  }, timeout: const Timeout(Duration(minutes: 10)));
}
