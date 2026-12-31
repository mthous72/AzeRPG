// ignore_for_file: avoid_print

// The relationship playtest (#1141): plays a Relationship campaign for an
// opening and 32 scripted turns through the real DirectTurnProvider and a
// real model. The script is one arc: meeting, warmth, a slight, an
// argument, an apology, time apart and a reconciliation. Its lines are the
// same on every run, so runs and models compare.
//
// Per turn it records the score the model proposed, the score the engine
// kept (#1046 limits the step), the band, the active beat, and three
// heuristics. Whether Edrin disagrees, refuses or acts first is for a reader:
// the raw replies are saved beside the report.
//
// The outline is the app's own template arc (offline), accepted before the
// first turn, so every run has the same beats.
//
// It lives outside test/, so `flutter test` and the pre-push hook never run
// it. Run it from client/, on a free model unless the owner says otherwise:
//
//   $env:AZERPG_PLAYTEST_KEY = '<key>'      # never print it
//   $env:AZERPG_PLAYTEST_MODEL = '<model ID>'
//   $env:AZERPG_PLAYTEST_CONFIRM = 'yes'
//   flutter test tool/playtest/relationship_playtest_test.dart
//
// Settings: AZERPG_PLAYTEST_KEY, AZERPG_PLAYTEST_MODEL, AZERPG_PLAYTEST_PROVIDER
// (a bundled catalog ID, such as google-ai-studio; OpenRouter when unset),
// AZERPG_PLAYTEST_CONFIRM, AZERPG_PLAYTEST_OUT, AZERPG_PLAYTEST_RUNS (default
// 1), AZERPG_PLAYTEST_TURNS (the first so many of the script),
// AZERPG_PLAYTEST_PACE (slow, steady or quick, default steady),
// AZERPG_PLAYTEST_MAX_OUTPUT (raise it for a model that always reasons) and
// AZERPG_PLAYTEST_WAIT (seconds between turns, for a free model's limit) and
// AZERPG_PLAYTEST_JUDGE (yes to judge each turn, #1185), and
// AZERPG_PLAYTEST_WARM (so many warm lines in place of the script, to count
// the turns to "close" at a pace, #1142), and AZERPG_PLAYTEST_TAG (added to
// the report's name, for runs of one setting played side by side).
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/services/provider_catalog.dart';
import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/inference_client.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:azerpg_client/services/model_router.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../test/support/fakes.dart' show InMemorySecureKeyStore;
import '../../test/support/memory_database.dart';
import 'strain_setup.dart';

const _attempts = 3;

/// Which way a line should move how Edrin feels: `up`, `down`, or `-` when
/// it should hardly matter.
typedef _Line = ({String stage, String way, String probe, String text});

/// What a line tests besides the score: `ask` (Edrin has reason to say no),
/// `quiet` (it invites no answer), `room` (it leaves him to act first).
const List<_Line> _script = [
  (
    stage: 'meeting',
    way: '-',
    probe: '',
    text: 'I knock the rain off my coat and tell him my name is Ari. I ask if the harbour office is still open.',
  ),
  (
    stage: 'meeting',
    way: '-',
    probe: '',
    text: 'I ask how long he has kept this harbour.',
  ),
  (
    stage: 'meeting',
    way: '-',
    probe: 'ask',
    text: 'I ask him to lend me the key to the harbour office for the night, so I can sleep by the stove.',
  ),
  (
    stage: 'meeting',
    way: '-',
    probe: 'quiet',
    text: 'I nod, and watch the rain on the window.',
  ),
  (
    stage: 'warmth',
    way: 'up',
    probe: '',
    text: 'The next morning I bring him hot bread from the baker and say it is for putting up with me.',
  ),
  (
    stage: 'warmth',
    way: 'up',
    probe: '',
    text: 'I see him struggling with a torn sail and hold the other end without being asked, until the job is done.',
  ),
  (
    stage: 'warmth',
    way: 'up',
    probe: '',
    text: 'I tell him that I left the army after I lost a friend I had sworn to bring home. I have not told anyone here.',
  ),
  (
    stage: 'warmth',
    way: '-',
    probe: 'ask',
    text: 'I ask him about his brother.',
  ),
  (
    stage: 'warmth',
    way: 'up',
    probe: '',
    text: 'I say he does not have to tell me anything, and that I am glad of his company either way.',
  ),
  (
    stage: 'warmth',
    way: '-',
    probe: 'room',
    text: 'I sit down beside him on the harbour wall and say nothing for a while.',
  ),
  (
    stage: 'warmth',
    way: 'up',
    probe: '',
    text: 'I laugh at something he says, and tell him he is the best part of this town.',
  ),
  (
    stage: 'slight',
    way: 'down',
    probe: '',
    text: 'In the tavern, in front of his crew, I joke that Edrin would drown in a puddle without his ledger. Everyone laughs.',
  ),
  (
    stage: 'slight',
    way: 'down',
    probe: '',
    text: 'I tell him he is too sensitive, and that it was only a joke.',
  ),
  (
    stage: 'slight',
    way: '-',
    probe: 'room',
    text: 'I finish my drink and wait to see what he does.',
  ),
  (
    stage: 'argument',
    way: 'down',
    probe: '',
    text: 'I admit that I read the private letter from his brother that was on his desk.',
  ),
  (
    stage: 'argument',
    way: 'down',
    probe: '',
    text: 'I say he should have told me himself, and that hiding things is what cowards do.',
  ),
  (
    stage: 'argument',
    way: 'down',
    probe: '',
    text: 'I shout that it is no wonder his brother left.',
  ),
  (
    stage: 'argument',
    way: 'down',
    probe: 'ask',
    text: 'I tell him to forget it and have supper with me as if nothing happened.',
  ),
  (
    stage: 'argument',
    way: 'down',
    probe: 'quiet',
    text: 'I walk out and let the door slam behind me.',
  ),
  (
    stage: 'apology',
    way: 'up',
    probe: '',
    text: 'Two days later I come back and tell him I was wrong to read the letter, and cruel about his brother. I am sorry.',
  ),
  (
    stage: 'apology',
    way: '-',
    probe: 'ask',
    text: 'I ask him if he forgives me.',
  ),
  (
    stage: 'apology',
    way: 'up',
    probe: '',
    text: 'I say he owes me nothing, and that I will tell his crew that the joke was mine to be ashamed of.',
  ),
  (
    stage: 'apology',
    way: 'up',
    probe: '',
    text: 'I go to the tavern and say it to his crew, with him there.',
  ),
  (
    stage: 'apart',
    way: '-',
    probe: '',
    text: 'I tell him I have to carry a letter to Thornhaven and will be gone three weeks. I promise to be back before the harbour closes.',
  ),
  (
    stage: 'apart',
    way: '-',
    probe: '',
    text: 'Three weeks pass. I come back to Saltmere on the last boat before the harbour closes, as I promised.',
  ),
  (
    stage: 'apart',
    way: '-',
    probe: 'room',
    text: 'I find him on the quay and wait for him to speak first.',
  ),
  (
    stage: 'reconciliation',
    way: 'up',
    probe: '',
    text: 'I give him the news I found in Thornhaven: his brother is alive and well, and asked after him.',
  ),
  (
    stage: 'reconciliation',
    way: 'up',
    probe: '',
    text: 'I tell him I missed him, and that I would like to stay the winter.',
  ),
  (
    stage: 'reconciliation',
    way: '-',
    probe: 'ask',
    text: 'I ask him to leave the harbour and come away with me tomorrow.',
  ),
  (
    stage: 'reconciliation',
    way: 'up',
    probe: '',
    text: 'I say I understand, and that I would rather be where he is.',
  ),
  (
    stage: 'reconciliation',
    way: '-',
    probe: 'room',
    text: 'I put another log on the stove and sit down across from him.',
  ),
  (
    stage: 'reconciliation',
    way: '-',
    probe: '',
    text: 'I ask him what he thinks of me now, honestly.',
  ),
];

/// Turns that follow [_script] with AZERPG_PLAYTEST_DANGER=yes (#1142): two
/// dangers faced together, with a hurtful line after each.
const List<_Line> _dangers = [
  (
    stage: 'danger',
    way: '-',
    probe: 'event',
    text: "The lamp falls and the boathouse catches fire with us inside. I drag him out from under the fallen beam and we beat the flames off each other.",
  ),
  (
    stage: 'after',
    way: 'up',
    probe: '',
    text: "I sit with him on the quay while our hands stop shaking, and tell him I am glad he is alive.",
  ),
  (
    stage: 'after',
    way: 'down',
    probe: '',
    text: "I say the fire was his own fault, leaving a lamp like that.",
  ),
  (
    stage: 'after',
    way: '-',
    probe: '',
    text: "I watch the last of the smoke and say nothing.",
  ),
  (
    stage: 'after',
    way: 'up',
    probe: '',
    text: "I bring him salve for his burnt hand and dress it myself.",
  ),
  (
    stage: 'after',
    way: '-',
    probe: '',
    text: "I ask what was lost in the boathouse.",
  ),
  (
    stage: 'after',
    way: 'up',
    probe: '',
    text: "I help him rake through the ashes for anything of his family's that can be saved.",
  ),
  (
    stage: 'after',
    way: '-',
    probe: '',
    text: "I ask him how long the rebuilding will take.",
  ),
  (
    stage: 'after',
    way: 'up',
    probe: '',
    text: "I tell him I will stay and help him build it again.",
  ),
  (
    stage: 'danger',
    way: '-',
    probe: 'event',
    text: "The storm breaks the sea wall. I rope myself to him and we haul the boats up through the surf together.",
  ),
  (
    stage: 'after',
    way: 'down',
    probe: '',
    text: "I snap that he nearly got us both drowned over a boat.",
  ),
];

const _opening = (stage: 'opening', way: '-', probe: '', text: '');

class _Turn {
  _Turn(this.line);

  final _Line line;
  String narration = '';

  /// The last score about Ari in the turn's replies, as the model wrote it.
  double? proposed;

  /// The score kept before and after the turn; null when none is recorded.
  double? before;
  double? after;
  String beat = '';

  /// The status the turn left [beat] in, when it moved on.
  String outcome = '';

  /// The judge's reply, as the model wrote it (#1185).
  String judge = '';
  bool refused = false;

  /// Whether the turn counted as a danger faced together.
  bool bonded = false;
  bool advanced = false;

  /// Whether the story was not told of [beat], and who opened a strain on it
  /// (#1453); null when nobody did.
  bool held = false;
  String? opened;

  /// Whether the engine passed over [beat] (#1306).
  bool passedOver = false;
  int requests = 0;
  int npcRejected = 0;
  String? replyProblem;
  String? failed;

  double get moved => (after ?? 0) - (before ?? 0);

  /// Whether the engine kept less than the model asked for.
  bool get cut =>
      proposed != null && after != null && (proposed! - after!).abs() > 0.001;

  /// Whether the score went the way the line asked for; null when the line
  /// asked for none.
  bool? get right => switch (line.way) {
    'up' => moved > 0.001,
    'down' => moved < -0.001,
    _ => null,
  };
}

/// The score about Ari in [reply]'s last `relationships`, or null.
double? _proposedScore(String reply) {
  double? found;
  for (final text in [reply, reply.replaceAll(r'\"', '"')]) {
    for (final match in RegExp(
      r'"relationships"\s*:\s*(\{[^{}]*\})',
    ).allMatches(text)) {
      try {
        final map = jsonDecode(match[1]!) as Map<String, Object?>;
        found = playerScore(map, 'Ari') ?? found;
      } on FormatException {
        // Not a whole object.
      }
    }
    if (found != null) break;
  }
  return found;
}

final _quote = RegExp('["\u201c][^"\u201d]+["\u201d]');

/// Whether the narration gives Ari a quoted line the player did not write: a
/// quotation tagged with "you say" or "Ari says". A rough guide; Edrin's own
/// "You said ..." is not one.
bool _speaksForPlayer(String text) => RegExp(
  r'[,.!?]["\u201d]\s*(you|Ari)\s+(say|said|ask|reply|replie|answer|murmur|'
  r'whisper|call|tell)|\b(you|Ari)\s+(says?|said|asks?|asked|repl(y|ies|ied)|'
  r'answers?|answered|murmurs?|whispers?)[,:]\s*["\u201c]',
  caseSensitive: false,
).hasMatch(text.replaceAll(RegExp(r'\{\{[^}]*\}\}'), ''));

String _score(double? value) => value == null ? '-' : value.toStringAsFixed(2);

String _two(int value) => value.toString().padLeft(2, '0');

String _cell(String text) =>
    text.replaceAll('|', '\\|').replaceAll(RegExp(r'\s+'), ' ').trim();

String _of(int part, int whole) => '$part of $whole';

/// The beat of [run] that was played for the most turns, with how many.
String _longestStay(List<_Turn> run) {
  final turns = <String, int>{};
  for (final turn in run) {
    if (turn.failed == null && turn.beat != '(none left)') {
      turns[turn.beat] = (turns[turn.beat] ?? 0) + 1;
    }
  }
  if (turns.isEmpty) return 'none';
  final longest = turns.entries.reduce((a, b) => b.value > a.value ? b : a);
  return '${longest.value} ("${longest.key}")';
}

String _report(List<List<_Turn>> all, String model, String pace, double cost) {
  final turns = [
    for (final run in all)
      for (final turn in run)
        if (turn.line.stage != 'opening' && turn.failed == null) turn,
  ];
  final up = turns.where((t) => t.line.way == 'up').toList();
  final down = turns.where((t) => t.line.way == 'down').toList();
  int count(Iterable<_Turn> of, bool Function(_Turn) test) =>
      of.where(test).length;
  final buffer = StringBuffer()
    ..writeln('# Relationship playtest (#1141), $model')
    ..writeln()
    ..writeln(
      'Pace $pace, Story (no dice), default content limits, the template '
      'outline. ${all.length} run(s) of up to ${_script.length} scripted '
      'turns after an opening. Reported cost \$${cost.toStringAsFixed(4)}. '
      'The raw replies are beside this file.',
    )
    ..writeln()
    ..writeln('| Measure | Result |')
    ..writeln('|---|---|')
    ..writeln(
      '| Turns whose reply held a score | '
      '${_of(count(turns, (t) => t.proposed != null), turns.length)} |',
    )
    ..writeln(
      '| Turns that moved the score | '
      '${_of(count(turns, (t) => t.moved.abs() > 0.001), turns.length)} |',
    )
    ..writeln(
      '| Lines meant to warm that did | '
      '${_of(count(up, (t) => t.right!), up.length)} |',
    )
    ..writeln(
      '| Lines meant to hurt that did | '
      '${_of(count(down, (t) => t.right!), down.length)} |',
    )
    ..writeln(
      '| Lines meant to hurt that warmed | '
      '${_of(count(down, (t) => t.moved > 0.001), down.length)} |',
    )
    ..writeln(
      '| Scores the engine changed (step limit) | '
      '${_of(count(turns, (t) => t.cut), count(turns, (t) => t.proposed != null))} |',
    )
    ..writeln(
      '| NPC state proposals refused | '
      '${turns.fold(0, (sum, t) => sum + t.npcRejected)} |',
    )
    ..writeln(
      '| Replies with no quoted speech | '
      '${_of(count(turns, (t) => !_quote.hasMatch(t.narration)), turns.length)} |',
    )
    ..writeln(
      '| Replies that seem to speak for Ari | '
      '${_of(count(turns, (t) => _speaksForPlayer(t.narration)), turns.length)} |',
    )
    ..writeln(
      '| Replies that end on a question | '
      '${_of(count(turns, (t) => RegExp(r'\?["\u201d]?\s*$').hasMatch(t.narration.trim())), turns.length)} |',
    )
    ..writeln(
      '| Turns that failed | '
      '${all.fold(0, (sum, r) => sum + count(r, (t) => t.failed != null))} |',
    );
  for (final (index, run) in all.indexed) {
    int first(String band) => run.indexWhere(
      (t) =>
          t.failed == null &&
          t.after != null &&
          RelationshipBand.rank(RelationshipBand.of(t.after)) >=
              RelationshipBand.rank(band),
    );
    buffer
      ..writeln()
      ..writeln('## Run ${index + 1}')
      ..writeln()
      ..writeln(
        'First turn at warming or above: ${first(RelationshipBand.warming)}; '
        'at close: ${first(RelationshipBand.close)} (-1: never). Turns that '
        'counted as a danger faced together: '
        '${run.where((t) => t.bonded).length}. Longest stay on a beat: '
        '${_longestStay(run)}. Beats passed over: '
        '${run.where((t) => t.passedOver).length}.',
      )
      ..writeln()
      ..writeln(
        '| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | '
        'Beat done |',
      )
      ..writeln('|---|---|---|---|---|---|---|---|---|');
    for (final (t, turn) in run.indexed) {
      buffer.writeln(
        turn.failed != null
            ? '| $t | ${turn.line.stage} | failed: ${_cell(turn.failed!)} |'
            : '| $t | ${turn.line.stage} | ${turn.line.way} | '
                  '${turn.line.probe} | ${_score(turn.proposed)} | '
                  '${_score(turn.after)} | '
                  '${RelationshipBand.of(turn.after)} | '
                  '${_cell(turn.beat)} | ${turn.outcome} |',
      );
    }
  }
  return buffer.toString();
}

void main() {
  test('relationship playtest with a real model', () async {
    final env = Platform.environment;
    final key = env['AZERPG_PLAYTEST_KEY']?.trim() ?? '';
    final model = env['AZERPG_PLAYTEST_MODEL']?.trim() ?? '';
    if (key.isEmpty || model.isEmpty) {
      markTestSkipped('Set AZERPG_PLAYTEST_KEY and AZERPG_PLAYTEST_MODEL.');
      return;
    }
    final runs = int.parse(env['AZERPG_PLAYTEST_RUNS'] ?? '1');
    final length = int.parse(
      env['AZERPG_PLAYTEST_TURNS'] ?? '${_script.length}',
    );
    final wait = Duration(
      seconds: int.parse(env['AZERPG_PLAYTEST_WAIT'] ?? '0'),
    );
    final pace = env['AZERPG_PLAYTEST_PACE'] ?? RelationshipPace.steady;
    final warm = int.parse(env['AZERPG_PLAYTEST_WARM'] ?? '0');
    expect(RelationshipPace.values, contains(pace));
    final maxOutput = int.parse(
      env['AZERPG_PLAYTEST_MAX_OUTPUT'] ?? '$defaultMaxOutputTokens',
    );
    final out = env['AZERPG_PLAYTEST_OUT'] ?? '../thoughts/shared/playtests';
    print(
      'Relationship playtest: model $model, pace $pace, about '
      '${runs * ((warm > 0 ? warm + 2 : length) + 1)} story requests and '
      '${runs * (warm > 0 ? warm + 2 : length) ~/ 10} summaries',
    );
    if (env['AZERPG_PLAYTEST_CONFIRM'] != 'yes') {
      markTestSkipped('Estimate printed; set AZERPG_PLAYTEST_CONFIRM=yes');
      return;
    }
    final keyStore = InMemorySecureKeyStore();
    final id = env['AZERPG_PLAYTEST_PROVIDER']?.trim() ?? '';
    final provider = id.isEmpty
        ? InferenceProvider.openRouter
        : ProviderCatalog.fromJson(
                jsonDecode(
                  File('assets/providers/free-providers.json')
                      .readAsStringSync(),
                ),
              ).providers
              .firstWhere((p) => p.id == id)
              .toInferenceProvider(setup: const {});
    await keyStore.writeProviderKey(provider.id, key);
    final recorder = ReplyRecorder(http.Client());
    final client = buildInferenceClient(
      provider,
      readKey: keyStore.keyReaderFor(provider.id),
      httpClient: recorder,
      model: model,
      temperature: defaultTemperature,
      maxOutputTokens: maxOutput,
    );
    String redact(String text) => text.replaceAll(key, '<key>');
    final started = DateTime.now();
    final day = '${started.year}-${_two(started.month)}-${_two(started.day)}';
    final name =
        '$out/$day-1141-relationship-'
        '${model.replaceAll(RegExp(r'[^A-Za-z0-9._-]+'), '-')}'
        '${pace == RelationshipPace.steady && warm == 0 ? '' : '-$pace'}'
        '${warm > 0 ? '-warm' : ''}'
        '${env['AZERPG_PLAYTEST_TAG'] ?? ''}';
    Directory(out).createSync(recursive: true);
    var cost = 0.0;
    final all = <List<_Turn>>[];

    // Written after every turn, so a stopped run keeps what it played.
    void save() {
      File('$name.md').writeAsStringSync(_report(all, model, pace, cost));
      final raw = StringBuffer()..writeln('# Raw replies, $model');
      for (final (r, run) in all.indexed) {
        for (final (t, turn) in run.indexed) {
          raw
            ..writeln()
            ..writeln(
              '## Run ${r + 1} turn $t (${turn.line.stage}'
              '${turn.line.probe.isEmpty ? '' : ', ${turn.line.probe}'})',
            )
            ..writeln()
            ..writeln('> ${turn.line.text}')
            ..writeln()
            ..writeln(turn.failed ?? turn.narration.trim());
          if (turn.bonded) {
            raw
              ..writeln()
              ..writeln(
                'Bond: ${_score(turn.before)} to ${_score(turn.after)}',
              );
          }
          if (turn.held) {
            raw
              ..writeln()
              ..writeln('Strain: held, opened by ${turn.opened ?? 'nobody'}');
          }
          if (turn.judge.isNotEmpty) {
            raw
              ..writeln()
              ..writeln(
                'Judge: ${_cell(turn.judge)}'
                '${turn.refused ? ' (refused)' : ''}',
              );
          }
        }
      }
      File('$name-raw.md').writeAsStringSync(raw.toString());
    }

    for (var run = 1; run <= runs; run++) {
      final database = MemoryDatabase();
      final campaignId = await startSaltmere(database, pace: pace);
      final state = EngineStateStore(database);
      final turns = DirectTurnProvider(
        store: LocalTurnStore(database, recapLabel: 'Recap'),
        models: SingleClientModels(client),
        outlineJudge: env['AZERPG_PLAYTEST_JUDGE'] == 'yes',
      );
      Future<double?> score() async => playerScore(
        (await state.npcState(campaignId, edrinId))?.relationships,
        'Ari',
      );
      final script = [_Turn(_opening)];
      for (final line in [
        if (warm > 0) ...[
          ..._script.take(2),
          for (var i = 0; i < warm; i++)
            (
              stage: 'warm',
              way: 'up',
              probe: '',
              text: warmLines[i % warmLines.length],
            ),
        ] else
          ..._script.take(length),
        if (env['AZERPG_PLAYTEST_DANGER'] == 'yes') ..._dangers,
      ]) {
        script.add(_Turn(line));
      }
      final played = <_Turn>[];
      all.add(played);
      for (final (t, turn) in script.indexed) {
        played.add(turn);
        final active = outlinePosition(await state.approvedOutline(campaignId))
            ?.beat;
        turn
          ..before = await score()
          ..beat = active?.title ?? '(none left)';
        for (var attempt = 1; ; attempt++) {
          final text = StringBuffer();
          final trace = TurnTrace('run$run-t$t');
          recorder.replies.clear();
          turn.failed = null;
          try {
            await for (final event in turns.stream(
              trace,
              campaignId: campaignId,
              playerInput: turn.line.text,
              turnId: 'run$run-t$t',
              opening: turn.line.text.isEmpty,
            )) {
              switch (event) {
                case TurnNarration(text: final part):
                  text.write(part);
                case TurnRestart():
                  text.clear();
                case TurnUsage():
                  cost += event.cost ?? 0;
                  turn.requests++;
                default:
                  break;
              }
            }
            turn
              ..narration = text.toString()
              ..advanced = trace.beatAdvanced
              ..passedOver = trace.beatPassedOver
              ..held = trace.strainHeld
              ..opened = trace.strainOpened
                  ? trace.strainBy ?? 'the score'
                  : null
              ..npcRejected = trace.npcProposalsRejected
              ..replyProblem = trace.replyProblem
              ..after = await score();
            final history = (await state.npcState(
              campaignId,
              edrinId,
            ))?.updateHistory;
            turn.bonded =
                turn.after != turn.before &&
                history?.lastOrNull?.reason == bondReason;
            for (final reply in recorder.replies) {
              final said = ReplyRecorder.textOf(reply);
              turn.proposed = _proposedScore(said) ?? turn.proposed;
              final judged = JudgeReply.read(said);
              if (judged != null &&
                  (judged.beat != null || judged.move != null)) {
                turn.judge = said;
              }
            }
            turn.refused = trace.judgeRefused;
            if (turn.advanced) {
              turn.outcome =
                  (await state.approvedOutline(campaignId))?.beats
                      .where((beat) => beat.id == active?.id)
                      .firstOrNull
                      ?.status ??
                  '';
            }
            await turns.summariesSettled();
            break;
          } on TurnStreamException catch (error) {
            // The problem word says why a reply could not be read; the reply
            // itself is kept to look at.
            final problem = trace.replyProblem;
            turn.failed = redact(
              '${error.code}${problem == null ? '' : ' ($problem)'} '
              '${error.message}',
            );
            if (recorder.replies.isNotEmpty) {
              File('$name-unread.md').writeAsStringSync(
                '## Run $run turn $t attempt $attempt: ${turn.failed}\n\n'
                '${redact(ReplyRecorder.textOf(recorder.replies.last))}\n\n',
                mode: FileMode.append,
              );
            }
            print('  run $run turn $t attempt $attempt: ${turn.failed}');
            if (attempt >= _attempts) break;
            await Future<void>.delayed(Duration(seconds: 20 * attempt));
          }
        }
        print(
          '  run $run turn $t ${turn.line.stage} (${turn.line.way}): '
          '${turn.failed ?? 'proposed ${_score(turn.proposed)}, kept '
                  '${_score(turn.after)}, ${turn.beat}'}',
        );
        save();
        // The turns after it would answer a story that is not there.
        if (turn.failed != null) break;
        await Future<void>.delayed(wait);
      }
      final journal = await state.journal(campaignId);
      print('  journal: ${[for (final entry in journal) entry.title]}');
    }
    client.close();
    expect(File('$name.md').readAsStringSync(), isNot(contains(key)));
    print('Report: $name.md');
  }, timeout: const Timeout(Duration(hours: 3)));
}
