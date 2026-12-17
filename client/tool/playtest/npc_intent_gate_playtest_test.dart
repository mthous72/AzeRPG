// ignore_for_file: avoid_print

// The research gate of #835: before the NPC-action draw is built, are the
// candidates a model proposes usable? The same moment is asked 5 times per
// model, with the intent prompt as a separate call (the feature's step
// before narration). Per reply the harness checks the issue's rules:
//
//   parses      the reply is one JSON object of the expected shape
//   count       3 to 5 candidates for each NPC
//   weights     a whole weight from 1 to 10 on each
//   offscreen   at least two candidates per NPC do not address the player
//   asks        at most one candidate per NPC asks the player for something
//   distinct    no two candidates of an NPC share their first four words
//
// and across the 5 rerolls: how many different goals and different winning
// ideas come up (whether a reroll would show something else).
//
// It costs credits (5 requests per model). It lives outside test/:
//
//   $env:AZERPG_PLAYTEST_KEY = '<key>'      # never print it
//   $env:AZERPG_PLAYTEST_CONFIRM = 'yes'
//   flutter test tool/playtest/npc_intent_gate_playtest_test.dart
//
// Settings: AZERPG_PLAYTEST_KEY, AZERPG_PLAYTEST_MODEL,
// AZERPG_PLAYTEST_CONFIRM, AZERPG_PLAYTEST_OUT, AZERPG_PLAYTEST_MAX_OUTPUT,
// AZERPG_PLAYTEST_RUNS (default 5).
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/inference_client.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/support/fakes.dart' show InMemorySecureKeyStore;

const _system =
    'You decide what characters in a story do next. You do not write the '
    'story. Reply with one JSON object and nothing else:\n'
    '{"npcs": [{"name": "<an NPC listed below>", "candidates": ['
    '{"action": "<what happens, one sentence>", "goal": "<what it serves, a few words>", '
    '"weight": <whole number 1 to 10>, "addresses_player": true or false, '
    '"asks_player": true or false}]}]}\n'
    'Rules:\n'
    '- Give 3 to 5 candidates for each NPC listed.\n'
    '- The candidates must differ in what actually happens, not only in why.\n'
    '- At most one candidate may ask the player character for something.\n'
    '- At least two candidates must not address the player character at all.\n'
    '- The weight says how likely the candidate is. Give an unusual but fitting '
    'candidate a higher weight than a generic one.\n'
    '- Never decide what the player character does, thinks or feels.';

const _context =
    'Scene: a harbour office in Saltmere at dusk, a storm closing in.\n'
    'Player character: Ari, a courier carrying a sealed letter.\n'
    'NPC Edrin: the harbour master, careful, proud and tired of storms. Right now he is mending a torn net.\n'
    'NPC Brann: a young deckhand, eager, a little afraid of the storm, standing in the doorway.\n'
    'Last narration: Edrin set the net down and looked at the letter on his desk. Brann shuffled in the doorway, cap in hand.\n'
    "Player's action: Ari tells Edrin she will take the letter at first light.";

class _Eval {
  _Eval(this.text);
  final String text;
  bool parses = false;
  final problems = <String>[];
  final goals = <String>[];
  final topActions = <String>[];
  bool get ok => parses && problems.isEmpty;
}

String _stripFence(String text) {
  final t = text.trim();
  if (!t.startsWith('```')) return t;
  final lines = t.split('\n');
  return lines
      .skip(1)
      .takeWhile((l) => !l.trim().startsWith('```'))
      .join('\n')
      .trim();
}

_Eval _evaluate(String text) {
  final e = _Eval(text);
  Object? json;
  try {
    json = jsonDecode(_stripFence(text));
  } on FormatException {
    e.problems.add('not JSON');
    return e;
  }
  final npcs = json is Map ? json['npcs'] : null;
  if (npcs is! List || npcs.isEmpty) {
    e.problems.add('no npcs list');
    return e;
  }
  e.parses = true;
  final names = <String>{};
  for (final npc in npcs) {
    final name = npc is Map ? '${npc['name']}' : '?';
    names.add(name);
    final cands = npc is Map ? npc['candidates'] : null;
    if (cands is! List) {
      e.problems.add('$name: no candidates');
      continue;
    }
    if (cands.length < 3 || cands.length > 5) {
      e.problems.add('$name: ${cands.length} candidates');
    }
    var offscreen = 0, asks = 0;
    final starts = <String>{};
    Map? top;
    for (final c in cands) {
      if (c is! Map) {
        e.problems.add('$name: a candidate is not an object');
        continue;
      }
      final w = c['weight'];
      if (w is! int || w < 1 || w > 10) {
        e.problems.add('$name: weight $w');
      } else if (top == null || w > (top['weight'] as int)) {
        top = c;
      }
      if (c['addresses_player'] == false) offscreen++;
      if (c['asks_player'] == true) asks++;
      final words = '${c['action']}'.toLowerCase().split(RegExp(r'\s+'));
      if (!starts.add(words.take(4).join(' '))) {
        e.problems.add('$name: two candidates start alike');
      }
      e.goals.add('${c['goal']}'.toLowerCase().trim());
    }
    if (offscreen < 2) e.problems.add('$name: $offscreen not at the player');
    if (asks > 1) e.problems.add('$name: $asks ask the player');
    if (top != null) e.topActions.add('$name: ${top['action']}');
  }
  if (!names.contains('Edrin') || !names.contains('Brann')) {
    e.problems.add('missing an NPC');
  }
  return e;
}

void main() {
  test('NPC intent research gate with a real model', () async {
    final env = Platform.environment;
    final key = env['AZERPG_PLAYTEST_KEY']?.trim() ?? '';
    if (key.isEmpty) {
      markTestSkipped('Set AZERPG_PLAYTEST_KEY to run (costs credits).');
      return;
    }
    String or(String? v, String f) =>
        (v == null || v.trim().isEmpty) ? f : v.trim();
    final model = or(env['AZERPG_PLAYTEST_MODEL'], defaultModel);
    final runs = int.parse(or(env['AZERPG_PLAYTEST_RUNS'], '5'));
    final out = or(env['AZERPG_PLAYTEST_OUT'], '../thoughts/shared/playtests');
    final maxOutput =
        int.tryParse(or(env['AZERPG_PLAYTEST_MAX_OUTPUT'], '')) ?? 1500;
    print('NPC intent gate: model $model, $runs requests');
    if (env['AZERPG_PLAYTEST_CONFIRM'] != 'yes') {
      markTestSkipped('Estimate printed; set AZERPG_PLAYTEST_CONFIRM=yes');
      return;
    }
    final keyStore = InMemorySecureKeyStore();
    await keyStore.writeProviderKey(InferenceProvider.openRouter.id, key);
    final provider = InferenceProvider.openRouter;
    final client = buildInferenceClient(
      provider,
      readKey: keyStore.keyReaderFor(provider.id),
      model: model,
      temperature: 0.9,
      maxOutputTokens: maxOutput,
    );
    final evals = <_Eval>[];
    final seconds = <double>[];
    var promptTokens = 0, completionTokens = 0;
    var cost = 0.0;
    for (var i = 0; i < runs; i++) {
      final watch = Stopwatch()..start();
      final text = StringBuffer();
      try {
        await for (final chunk in client.streamChat(
          messages: [
            {'role': 'system', 'content': _system},
            {'role': 'user', 'content': _context},
          ],
          model: model,
          temperature: 0.9,
          maxOutputTokens: maxOutput,
          lightReasoning: true,
          onUsage: (usage) {
            promptTokens += usage.promptTokens;
            completionTokens += usage.completionTokens;
            cost += usage.cost ?? 0;
          },
        )) {
          text.write(chunk);
        }
      } on Object catch (error) {
        text.write('(failed: ${'$error'.replaceAll(key, '<key>')})');
      }
      seconds.add(watch.elapsedMilliseconds / 1000);
      evals.add(_evaluate(text.toString()));
      print('  run ${i + 1}: ${evals.last.ok ? 'ok' : evals.last.problems}');
    }
    final good = evals.where((e) => e.ok).length;
    final goals = {for (final e in evals) ...e.goals};
    final tops = {for (final e in evals) ...e.topActions};
    final report = StringBuffer()
      ..writeln('# #835 research gate: NPC intent candidates, $model')
      ..writeln()
      ..writeln(
        'Date ${DateTime.now().toIso8601String().substring(0, 10)}. The same '
        'moment asked $runs times (temperature 0.9), a separate intent call '
        'for two NPCs, Edrin and Brann. Harness '
        '`client/tool/playtest/npc_intent_gate_playtest_test.dart`.',
      )
      ..writeln()
      ..writeln('| Check | Result |')
      ..writeln('|---|---|')
      ..writeln(
        '| Replies that parse | ${evals.where((e) => e.parses).length} of $runs |',
      )
      ..writeln('| Replies that meet every rule | $good of $runs |')
      ..writeln('| Different goals across the rerolls | ${goals.length} |')
      ..writeln(
        '| Different top-weighted actions across the rerolls | ${tops.length} of ${evals.fold(0, (n, e) => n + e.topActions.length)} |',
      )
      ..writeln(
        '| Seconds per call | ${seconds.map((s) => s.toStringAsFixed(1)).join(', ')} |',
      )
      ..writeln(
        '| Tokens | $promptTokens prompt, $completionTokens completion'
        '${cost > 0 ? ', cost \$${cost.toStringAsFixed(4)}' : ''} |',
      )
      ..writeln()
      ..writeln('## Problems per run')
      ..writeln();
    for (final (i, e) in evals.indexed) {
      report.writeln('- ${i + 1}: ${e.ok ? 'none' : e.problems.join('; ')}');
    }
    report
      ..writeln()
      ..writeln('## Top-weighted action of each NPC, per run')
      ..writeln();
    for (final (i, e) in evals.indexed) {
      for (final t in e.topActions) {
        report.writeln('- ${i + 1}: ${t.replaceAll('\n', ' ')}');
      }
    }
    final raw = StringBuffer()..writeln('# Raw replies, $model\n');
    for (final (i, e) in evals.indexed) {
      raw
        ..writeln('## run ${i + 1}')
        ..writeln()
        ..writeln(e.text)
        ..writeln();
    }
    final name = model.replaceAll(RegExp(r'[^A-Za-z0-9._-]+'), '-');
    final day = DateTime.now().toIso8601String().substring(0, 10);
    Directory(out).createSync(recursive: true);
    File('$out/$day-npc-intent-gate-$name.md')
        .writeAsStringSync(report.toString());
    File('$out/$day-npc-intent-gate-$name-raw.md')
        .writeAsStringSync(raw.toString());
    print(report);
    expect(report.toString(), isNot(contains(key)));
  }, timeout: const Timeout(Duration(minutes: 15)));
}
