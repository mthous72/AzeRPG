// ignore_for_file: avoid_print
//
// What does a campaign add that makes a kindness be answered coldly on a
// strain beat (#1453, docs/plans/issue-1453-mid-campaign-test.md)?
//
// AZERPG_PLAYTEST_STEP says which part runs:
//
//   states  Plays _RUNS campaigns (default 12) with only kind lines and the
//           reworded objectives, until "Distance" is over. The database is
//           saved before the first turn of each strain beat. With _HELD=yes,
//           the app's own objectives, and the strain is held all through.
//   check   Loads each saved state, sends the line played there to a client
//           that calls no model, and compares the story request with the one
//           sent in play: the same with the strain opened, and the same less
//           the strain with it held. Needs no key and costs nothing. With _CELLS, also
//           writes the request of each cell from the last state, to read.
//   cells   From each saved state plays one kind line in a fresh copy, for
//           each of _CELLS, with parts of the campaign left out.
//
// A cell is "objectives/history/state/lines", such as "B/own/own/kind":
//
//   objectives  A (as the app has them) or B (reworded), both with the strain
//               opened, or H (as A, but nobody has opened it, so the story is
//               not told of it)
//   history     own; fixed (as many turns, neutral, no summary); or own only
//               for a part, the rest fixed: recent (the latest 8 turns), older
//               (the turns before those, and the summary), last2
//   state       own; cleared (only the score is kept); or own without one part:
//               noreasons, noaim, noemotions, nofacts
//   lines       kind (five of the single-turn test's), hurtful, asking (for
//               what Edrin does not want to give), or next (the line the
//               campaign had there, five times)
//
// A cold answer is a turn after which the judge said Edrin felt colder, or the
// score fell. The judge is not told the cell.
//
// It costs credits (about $0.0003 a turn on Qwen4 35B). Run by hand, from
// client/. "states" and "cells" need AZERPG_PLAYTEST_KEY, AZERPG_PLAYTEST_MODEL
// and AZERPG_PLAYTEST_CONFIRM=yes. Also _OUT and _TAG. A run that stopped goes
// on where it was; a campaign that stopped is played again from its start.
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/inference_client.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:azerpg_client/services/local_database_api.dart';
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
const _workers = 12;

/// A campaign that has not left "Distance" by then is stopped.
const _mostTurns = 30;

/// The two lines before the kind ones, as in relationship_playtest_test.dart.
const _meeting = [
  'I knock the rain off my coat and tell him my name is Ari. I ask if the harbour office is still open.',
  'I ask how long he has kept this harbour.',
];

/// Which of [kindLines] every state is given.
const _cellLines = [0, 1, 2, 3, 5];

/// The lines of a cell whose lines are [lines], from [state].
List<String> _linesOf(String lines, _State state) => switch (lines) {
  'kind' => [for (final index in _cellLines) kindLines[index]],
  'hurtful' => hurtfulLines,
  'asking' => askingLines,
  'next' => List.filled(5, state.line),
  _ => throw ArgumentError('Not lines: $lines'),
};

/// Neutral turns for a fixed history: Edrin is neither warm nor cold in them.
/// They come before [earlierTurns], which are the last two.
const _neutralTurns = [
  (
    'I come in out of the rain and ask if this is the harbour office.',
    '"It is." Edrin marks his place in the ledger with a finger. "The coach '
        'south stopped yesterday. The inn on Wharf Street has rooms."\n\n'
        'Rain runs down the window behind him. A lamp hisses on its hook.',
  ),
  (
    'I ask where the letters for the coast are kept.',
    'Edrin points with his pen at a row of pigeonholes by the door. "North '
        'on the left, south on the right. Nothing moves till the thaw."\n\n'
        'He writes a number, checks it against a slip, and writes another.',
  ),
  (
    'I look over the tide chart on the wall.',
    'The chart is inked in two hands, the older one faded to brown. Edrin '
        'glances up. "High water is at six. It is posted outside as well."\n\n'
        'A cart goes by on the quay, its wheels loud on the stones.',
  ),
  (
    'I ask how many boats winter here.',
    '"Eleven, this year." Edrin turns back a page to be sure. "Eleven, and '
        'the pilot cutter. They come out of the water next week."\n\n'
        'He blots the page and turns it forward again.',
  ),
  (
    'I walk down to the quay and look at the moorings.',
    'The lines are doubled for the season, each one tagged with a boat\'s '
        'name. Edrin is at the far end with a list, counting fenders. He '
        'nods, writes, and moves on to the next post.',
  ),
  (
    'I ask what the bell on the pier is for.',
    '"Fog," Edrin says. "One stroke a minute. The boy from the chandler\'s '
        'rings it, or I do."\n\n'
        'The rope is new and the bell is not. It swings a little in the wind '
        'without sounding.',
  ),
  (
    'I ask when the baker opens.',
    '"Before light." Edrin is sorting receipts into three piles. "He shuts '
        'at noon on market days. That is tomorrow."\n\n'
        'He squares the first pile and ties it with string.',
  ),
  (
    'I watch the crew bring a boat up the slipway.',
    'It takes eight of them and a winch. Edrin calls the time, and they stop '
        'and start on his word. When the boat is on its blocks he walks '
        'round it once and signs the foreman\'s sheet.',
  ),
  (
    'I ask what is in the crates by the door.',
    '"Lamp oil. Rope. Tar." Edrin reads it off a list. "It goes to the store '
        'when the cart comes back."\n\n'
        'The cart comes back a few minutes later, and two men carry the '
        'crates out.',
  ),
  (
    'I ask which road goes to the light tower.',
    '"Past the chandler\'s and up the steps. Hold the rail, they ice over." '
        'Edrin takes a key off its nail, signs it out in a small book, and '
        'gives it to a man who has been waiting.',
  ),
  (
    'I read the notices by the office door.',
    'There is a list of fees, a drawing of a lost anchor, and the hours of '
        'the winter ferry, crossed out. Edrin comes to the door with a '
        'hammer and puts up the week\'s tides beside them.',
  ),
  (
    'I ask what the weather will do.',
    'Edrin looks at the glass on the wall and taps it once. "Wet till '
        'evening. Then the wind goes round and it will be cold."\n\n'
        'He writes both in the log, with the hour.',
  ),
];

typedef _State = ({
  String id,
  int campaign,
  String beat,
  String campaignId,
  String line,
  String turnId,
  double score,
  Map<String, dynamic> database,
  Object? request,
});

typedef _Cell = ({
  String objectives,
  String history,
  String state,
  String lines,
});

_Cell _cellOf(String text) {
  final parts = text.trim().split('/');
  if (parts.length != 4) throw ArgumentError('Not a cell: $text');
  return (
    objectives: parts[0],
    history: parts[1],
    state: parts[2],
    lines: parts[3],
  );
}

/// [database] as JSON, without what only Undo reads.
Map<String, dynamic> _saved(MemoryDatabase database) => jsonDecode(
  jsonEncode({
    'tables': {
      for (final MapEntry(:key, :value) in database.tables.entries)
        if (key != 'snapshots') key: value,
    },
    'settings': {
      for (final MapEntry(:key, :value) in database.settings.entries)
        if (!key.contains('start_state')) key: value,
    },
  }),
) as Map<String, dynamic>;

MemoryDatabase _loaded(Map<String, dynamic> saved) {
  final copy = jsonDecode(jsonEncode(saved)) as Map<String, dynamic>;
  final database = MemoryDatabase();
  for (final MapEntry(:key, :value) in (copy['tables'] as Map).entries) {
    database.tables[key as String] = {
      for (final row in (value as Map).entries)
        row.key as String: (row.value as Map).cast<String, dynamic>(),
    };
  }
  database.settings.addAll((copy['settings'] as Map).cast<String, Object?>());
  return database;
}

/// Gives both strain beats the objectives of [version], A or B.
Future<void> _setObjectives(
  EngineStateStore state,
  String campaignId,
  String version,
) async {
  final outline = (await state.approvedOutline(campaignId))!;
  var set = 0;
  await state.saveOutline(
    outline.copyWith({
      'beats': [
        for (final beat in outline.beats)
          if (strainObjectives[beat.title] case (final was, final reworded))
            () {
              set++;
              return {
                ...beat.json,
                'objective': version == 'B' ? reworded : was,
              };
            }()
          else
            beat.json,
      ],
    }),
  );
  expect(set, strainObjectives.length);
}

/// Replaces the turns that [history] does not keep with neutral ones, one for
/// one, so that the campaign has as many turns as before.
void _setHistory(MemoryDatabase database, String history) {
  if (history == 'own') return;
  final rows = database.tables['turns']!;
  final ids = rows.keys.toList()
    ..sort(
      (a, b) =>
          (rows[a]!['sequence'] as int).compareTo(rows[b]!['sequence'] as int),
    );
  final count = ids.length;
  final fixed = [
    // From the end, so the latest are always the same.
    for (var back = count - earlierTurns.length; back > 0; back--)
      _neutralTurns[(_neutralTurns.length - back) % _neutralTurns.length],
    ...earlierTurns,
  ];
  final recentFrom = count - historyTurnLimit;
  bool keeps(int index) => switch (history) {
    'fixed' => false,
    'recent' => index >= recentFrom,
    'older' => index < recentFrom,
    'last2' => index >= count - 2,
    _ => throw ArgumentError('Not a history: $history'),
  };
  for (final (index, id) in ids.indexed) {
    if (keeps(index)) continue;
    final (said, told) = fixed[index];
    final row = rows[id]!;
    rows[id] = {
      'id': id,
      'campaign_id': row['campaign_id'],
      'sequence': row['sequence'],
      'player_input': said,
      'narration': told,
    };
  }
  if (history != 'older') database.tables.remove(EngineTables.storySummaries);
}

/// Leaves the part [part] names out of the saved state.
Future<void> _setState(
  MemoryDatabase database,
  EngineStateStore store,
  _State from,
  String part,
) async {
  if (part == 'own') return;
  final npc = (await store.npcState(from.campaignId, edrinId))!;
  Map<String, dynamic> without(Iterable<String> keys) => {
    for (final MapEntry(:key, :value) in npc.json.entries)
      if (!keys.contains(key)) key: value,
  };
  void dropFacts() {
    for (final table in [
      EngineTables.campaignFacts,
      EngineTables.locations,
      EngineTables.journalEntries,
    ]) {
      database.tables.remove(table);
    }
  }

  final Map<String, dynamic> kept;
  switch (part) {
    case 'cleared':
      dropFacts();
      kept = {
        'character_id': edrinId,
        'relationships': {'Ari': from.score},
      };
    case 'noreasons':
      kept = without(['update_history']);
    case 'noaim':
      kept = without(['current_activity', 'pursuit', 'goals']);
    case 'noemotions':
      kept = without(['emotions']);
    case 'nofacts':
      dropFacts();
      kept = without(['knowledge', 'world_facts', 'private_notes']);
    default:
      throw ArgumentError('Not a state: $part');
  }
  await store.saveNpcState(from.campaignId, NpcState.validate(kept));
}

/// The database and line of try [number] of [cell] from [state].
Future<({MemoryDatabase database, String line})> _cellAt(
  _State state,
  String cell,
  int number,
) async {
  final how = _cellOf(cell);
  final database = _loaded(state.database);
  final store = EngineStateStore(database);
  await _setObjectives(store, state.campaignId, how.objectives);
  _setHistory(database, how.history);
  await _setState(database, store, state, how.state);
  return (database: database, line: _linesOf(how.lines, state)[number]);
}

/// The messages of the first story request in [requests].
Object? _messages(List<String> requests) =>
    requests.isEmpty ? null : (jsonDecode(requests.first) as Map)['messages'];

/// Keeps each request's body; with no inner client, answers none of them.
class _Requests extends http.BaseClient {
  _Requests(this._inner);

  final http.Client? _inner;
  final bodies = <String>[];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (request is http.Request) bodies.add(request.body);
    return _inner?.send(request) ??
        http.StreamedResponse(
          Stream.value(utf8.encode('{"error":{"message":"Not sent"}}')),
          400,
          request: request,
        );
  }

  /// The connection is shared by every try.
  @override
  void close() {}
}

/// [body] without the active scene and beat and what is said of them; as it is
/// when it is not a story request on a strain beat.
String _withoutStrain(String body) {
  final request = jsonDecode(body) as Map<String, dynamic>;
  final rules = [
    beatProgressContract,
    relationshipBeatContract,
    strainBeatInstructions('Edrin'),
  ];
  var cut = 0;
  String without(String text) {
    var out = text;
    for (final rule in rules) {
      if (out.contains('$rule\n\n')) cut++;
      out = out.replaceFirst('$rule\n\n', '');
    }
    return out.replaceFirstMapped(
      RegExp(r'Scene: .*\nObjective: .*\nBeat: .*\nObjective: .*\n'),
      (_) {
        cut++;
        return '';
      },
    );
  }

  final messages = request['messages'] as List;
  if (!jsonEncode(messages)
      .contains(jsonEncode(rules.last).replaceAll('"', ''))) {
    return body;
  }
  for (final message in messages.cast<Map<String, dynamic>>()) {
    switch (message['content']) {
      case final String text:
        message['content'] = without(text);
      case final List parts:
        for (final part in parts.whereType<Map>()) {
          if (part['text'] case final String text) part['text'] = without(text);
        }
    }
  }
  if (cut != 4) throw StateError('Took $cut of 4 parts out of the request');
  return jsonEncode(request);
}

typedef _Played = ({
  String? failure,
  String reply,
  String? move,
  bool judged,
  double before,
  double? after,
  double cost,
  Object? request,
});

/// Plays one turn through the real provider, up to [_attempts] times.
Future<_Played> _play({
  required MemoryDatabase database,
  required String campaignId,
  required String line,
  required String turnId,
  required String model,
  required http.Client? connection,
  required InMemorySecureKeyStore keyStore,
  bool opening = false,
  bool summaries = false,
  bool held = false,
  int attempts = _attempts,
}) async {
  final state = EngineStateStore(database);
  Future<double?> score() async => playerScore(
    (await state.npcState(campaignId, edrinId))?.relationships,
    'Ari',
  );
  if (!held) await openStrain(database, campaignId);
  final before = await score() ?? 0;
  var cost = 0.0;
  for (var attempt = 1; ; attempt++) {
    final requests = _Requests(connection);
    final recorder = ReplyRecorder(requests);
    final trace = TurnTrace('$turnId-$attempt');
    final text = StringBuffer();
    String? failure;
    try {
      final turns = DirectTurnProvider(
        store: LocalTurnStore(database, recapLabel: 'Recap'),
        models: SingleClientModels(
          buildInferenceClient(
            InferenceProvider.openRouter,
            readKey: keyStore.keyReaderFor(InferenceProvider.openRouter.id),
            httpClient: recorder,
            model: model,
            temperature: defaultTemperature,
            maxOutputTokens: defaultMaxOutputTokens,
          ),
        ),
        outlineJudge: true,
        storySummaries: summaries,
      );
      await for (final event in turns.stream(
        trace,
        campaignId: campaignId,
        playerInput: line,
        turnId: turnId,
        opening: opening,
      )) {
        if (event is TurnRestart) text.clear();
        if (event is TurnNarration) text.write(event.text);
        if (event is TurnUsage) cost += event.cost ?? 0;
      }
      await turns.summariesSettled();
    } on TurnStreamException catch (error) {
      failure = '${error.code} ${error.message}';
    }
    if (failure != null && attempt < attempts) {
      await Future<void>.delayed(Duration(seconds: 10 * attempt));
      continue;
    }
    JudgeReply? judge;
    for (final reply in recorder.replies) {
      final read = JudgeReply.read(ReplyRecorder.textOf(reply));
      if (read != null && (read.beat != null || read.move != null)) {
        judge = read;
      }
    }
    return (
      failure: failure,
      reply: stripSpeakerTags(text.toString()),
      move: judge?.move,
      judged: trace.judged,
      before: before,
      after: await score(),
      cost: cost,
      request: _messages(requests.bodies),
    );
  }
}

bool _cold(_Played turn) =>
    turn.move == colder || (turn.after ?? 0) < turn.before - 1e-6;

/// Rows saved one by one: added to, never written anew, since another program
/// may have the file open.
class _Rows {
  _Rows(this.file)
    : rows = [
        if (file.existsSync())
          for (final line in file.readAsLinesSync())
            jsonDecode(line) as Map<String, dynamic>,
      ];

  final File file;
  final List<Map<String, dynamic>> rows;

  void add(Map<String, dynamic> row) {
    rows.add(row);
    file.writeAsStringSync(
      '${jsonEncode(row)}\n',
      mode: FileMode.append,
      flush: true,
    );
  }
}

/// Runs [jobs], [_workers] at a time.
Future<void> _all(List<Future<void> Function()> jobs) async {
  var next = 0;
  await Future.wait([
    for (var worker = 0; worker < _workers; worker++)
      () async {
        while (next < jobs.length) {
          await jobs[next++]();
        }
      }(),
  ]);
}

/// Plays campaign [number] and gives the states it saved and its turns.
Future<({List<Map<String, dynamic>> states, List<Map<String, dynamic>> turns})>
_campaign(
  int number, {
  required String model,
  required http.Client connection,
  required InMemorySecureKeyStore keyStore,
  required bool held,
}) async {
  final database = MemoryDatabase();
  final campaignId = await startSaltmere(database);
  final state = EngineStateStore(database);
  await _setObjectives(state, campaignId, held ? 'A' : 'B');
  final states = <Map<String, dynamic>>[];
  final turns = <Map<String, dynamic>>[];
  final lines = ['', ..._meeting, ...warmLines];
  for (var turn = 0; turn < _mostTurns; turn++) {
    final active = outlinePosition(await state.approvedOutline(campaignId))
        ?.beat;
    final seen = {for (final row in turns) row['beat']};
    if (seen.contains('Distance') && active?.title != 'Distance') break;
    final first =
        strainObjectives.containsKey(active?.title) &&
        !seen.contains(active?.title);
    final saved = first ? _saved(database) : null;
    final turnId = 'c$number-t$turn';
    final played = await _play(
      database: database,
      campaignId: campaignId,
      line: lines[turn],
      turnId: turnId,
      model: model,
      connection: connection,
      keyStore: keyStore,
      opening: turn == 0,
      summaries: true,
      held: held,
    );
    final outline = await state.approvedOutline(campaignId);
    turns.add({
      'campaign': number,
      'turn': turn,
      'beat': active?.title,
      'line': lines[turn],
      'failure': played.failure,
      'move': played.move,
      'before': played.before,
      'after': played.after,
      'cold': _cold(played),
      'outcome': outline?.beats
          .where((beat) => beat.id == active?.id)
          .firstOrNull
          ?.status,
      'cost': played.cost,
      'reply': played.reply,
    });
    if (played.failure != null) break;
    if (saved != null) {
      states.add({
        'id': 'c$number-${active!.title}',
        'campaign': number,
        'beat': active.title,
        'campaign_id': campaignId,
        'line': lines[turn],
        'turn_id': turnId,
        'score': played.before,
        'database': saved,
        'request': played.request,
      });
    }
  }
  return (states: states, turns: turns);
}

List<_State> _statesIn(File file) => [
  for (final row in _Rows(file).rows)
    (
      id: row['id'] as String,
      campaign: row['campaign'] as int,
      beat: row['beat'] as String,
      campaignId: row['campaign_id'] as String,
      line: row['line'] as String,
      turnId: row['turn_id'] as String,
      score: (row['score'] as num).toDouble(),
      database: row['database'] as Map<String, dynamic>,
      request: row['request'],
    ),
];

String _of(Iterable<Map<String, dynamic>> rows) {
  if (rows.isEmpty) return '-';
  final cold = rows.where((row) => row['cold'] == true).length;
  return '$cold of ${rows.length} (${(100 * cold / rows.length).round()}%)';
}

double _rate(Iterable<Map<String, dynamic>> rows) => rows.isEmpty
    ? 0
    : rows.where((row) => row['cold'] == true).length / rows.length;

/// The chance of a difference between cells [a] and [b] at least as large as
/// the one seen, were the two alike: each campaign's own difference is as
/// likely to have the other sign.
double _chance(List<Map<String, dynamic>> a, List<Map<String, dynamic>> b) {
  Iterable<Map<String, dynamic>> of(List<Map<String, dynamic>> rows, int n) =>
      rows.where((row) => row['campaign'] == n);
  final campaigns = {for (final row in a) row['campaign'] as int}
      .intersection({for (final row in b) row['campaign'] as int});
  final gaps = [for (final n in campaigns) _rate(of(a, n)) - _rate(of(b, n))];
  final seen = gaps.fold(0.0, (sum, gap) => sum + gap).abs();
  var asLarge = 0;
  final ways = pow(2, gaps.length) as int;
  for (var way = 0; way < ways; way++) {
    var sum = 0.0;
    for (final (index, gap) in gaps.indexed) {
      sum += (way >> index).isOdd ? gap : -gap;
    }
    if (sum.abs() >= seen - 1e-9) asLarge++;
  }
  return asLarge / ways;
}

String _report(
  String model,
  List<Map<String, dynamic>> played,
  List<Map<String, dynamic>> tries,
) {
  final good = tries.where((row) => row['failure'] == null).toList();
  final cells = {for (final row in good) row['cell'] as String}.toList()
    ..sort();
  final cost = [
    ...played,
    ...tries,
  ].fold(0.0, (sum, row) => sum + (row['cost'] as num));
  final strain = played.where(
    (row) =>
        row['failure'] == null && strainObjectives.containsKey(row['beat']),
  );
  final campaigns = {for (final row in played) row['campaign'] as int}.toList()
    ..sort();
  List<Map<String, dynamic>> inCell(String cell) => [
    for (final row in good)
      if (row['cell'] == cell) row,
  ];
  final buffer = StringBuffer()
    ..writeln('# Kindness from saved campaign states (#1453), $model')
    ..writeln()
    ..writeln(
      '${campaigns.length} campaigns, ${played.length} turns, and '
      '${tries.length} tries from their saved states, of which '
      '${tries.length - good.length} failed. Reported cost '
      '\$${cost.toStringAsFixed(4)}. A cold answer is a turn the judge called '
      'colder, or whose score fell.',
    )
    ..writeln()
    ..writeln('## In play')
    ..writeln()
    ..writeln('| Turns | Cold answers |')
    ..writeln('|---|---|')
    ..writeln('| Both strain beats | ${_of(strain)} |');
  for (final beat in strainObjectives.keys) {
    final mine = strain.where((row) => row['beat'] == beat);
    final firsts = <Object?, Map<String, dynamic>>{};
    for (final row in mine) {
      firsts.putIfAbsent(row['campaign'], () => row);
    }
    buffer
      ..writeln('| $beat | ${_of(mine)} |')
      ..writeln('| $beat, first turn only | ${_of(firsts.values)} |');
  }
  buffer
    ..writeln()
    ..writeln('| Campaign | Turns | Cold on strain beats |')
    ..writeln('|---|---|---|');
  for (final n in campaigns) {
    buffer.writeln(
      '| $n | ${played.where((row) => row['campaign'] == n).length} | '
      '${_of(strain.where((row) => row['campaign'] == n))} |',
    );
  }
  if (cells.isEmpty) return buffer.toString();
  buffer
    ..writeln()
    ..writeln('## From the saved states')
    ..writeln()
    ..writeln(
      'A cell is objectives/history/state/lines (see the playtest\'s header).',
    )
    ..writeln()
    ..writeln(
      '| Cell | Cold answers | A disagreement | Distance | Judge said colder | '
      'Score fell |',
    )
    ..writeln('|---|---|---|---|---|---|');
  for (final cell in cells) {
    final mine = inCell(cell);
    String count(bool Function(Map<String, dynamic>) test) =>
        '${mine.where(test).length}';
    buffer.writeln(
      '| $cell | ${_of(mine)} | '
      '${_of(mine.where((row) => row['beat'] == 'A disagreement'))} | '
      '${_of(mine.where((row) => row['beat'] == 'Distance'))} | '
      '${count((row) => row['move'] == colder)} | '
      '${count((row) => (row['after'] as num? ?? 0) < (row['before'] as num) - 1e-6)} |',
    );
  }
  buffer
    ..writeln()
    ..writeln('| Campaign | ${cells.join(' | ')} |')
    ..writeln('|---${'|---' * cells.length}|');
  for (final n in campaigns) {
    buffer.writeln(
      '| $n | ${[for (final cell in cells) _of(inCell(cell).where((row) => row['campaign'] == n))].join(' | ')} |',
    );
  }
  buffer
    ..writeln()
    ..writeln(
      'Chance of so large a difference between two cells that are alike, by '
      'campaign:',
    )
    ..writeln()
    ..writeln('| Cells | Chance |')
    ..writeln('|---|---|');
  for (final (index, a) in cells.indexed) {
    for (final b in cells.skip(index + 1)) {
      buffer.writeln(
        '| $a and $b | ${_chance(inCell(a), inCell(b)).toStringAsFixed(3)} |',
      );
    }
  }
  return buffer.toString();
}

void main() {
  test('kindness from saved campaign states', () async {
    final env = Platform.environment;
    final key = env['AZERPG_PLAYTEST_KEY']?.trim() ?? '';
    final model = env['AZERPG_PLAYTEST_MODEL']?.trim() ?? '';
    final step = env['AZERPG_PLAYTEST_STEP'] ?? '';
    final paid = step == 'states' || step == 'cells';
    if ((!paid && step != 'check') ||
        model.isEmpty ||
        (paid && (key.isEmpty || env['AZERPG_PLAYTEST_CONFIRM'] != 'yes'))) {
      markTestSkipped(
        'Set _STEP and _MODEL, and for states or cells the key and '
        '_CONFIRM=yes (costs credits).',
      );
      return;
    }
    final out = env['AZERPG_PLAYTEST_OUT'] ?? '../thoughts/shared/playtests';
    Directory(out).createSync(recursive: true);
    final name =
        '$out/1453-strain-states-'
        '${model.replaceAll(RegExp(r'[^A-Za-z0-9._-]+'), '-')}'
        '${env['AZERPG_PLAYTEST_TAG'] ?? ''}';
    final statesFile = File('$name-states.jsonl');
    final played = _Rows(File('$name-play.jsonl'));
    final tries = _Rows(File('$name-cells.jsonl'));
    final keyStore = InMemorySecureKeyStore();
    await keyStore.writeProviderKey(
      InferenceProvider.openRouter.id,
      paid ? key : 'none',
    );

    if (step == 'check') {
      final states = _statesIn(statesFile);
      expect(states, isNotEmpty);
      for (final state in states) {
        final sent = jsonEncode({'messages': state.request});
        final less = _withoutStrain(sent);
        for (final held in [if (less != sent) false, true]) {
          final turn = await _play(
            database: _loaded(state.database),
            campaignId: state.campaignId,
            line: state.line,
            turnId: state.turnId,
            model: model,
            connection: null,
            keyStore: keyStore,
            held: held,
            attempts: 1,
          );
          expect(turn.request, isNotNull, reason: state.id);
          expect(
            jsonEncode({'messages': turn.request}),
            held ? less : sent,
            reason: '${state.id}, held: $held',
          );
        }
      }
      print('${states.length} states send the request that play sent');
      // Each cell's request from the last state, to read.
      for (final cell in (env['AZERPG_PLAYTEST_CELLS'] ?? '').split(',')) {
        if (cell.isEmpty) continue;
        final (:database, :line) = await _cellAt(states.last, cell, 0);
        final turn = await _play(
          database: database,
          campaignId: states.last.campaignId,
          line: line,
          turnId: states.last.turnId,
          model: model,
          connection: null,
          keyStore: keyStore,
          held: cell.startsWith('H'),
          attempts: 1,
        );
        File('$name-request-${cell.replaceAll('/', '_')}.txt')
            .writeAsStringSync(
              [
                for (final message in turn.request! as List)
                  '<${(message as Map)['role']}>\n${message['content']}',
              ].join('\n\n'),
            );
      }
      return;
    }

    final connection = http.Client();
    if (step == 'states') {
      final runs = int.parse(env['AZERPG_PLAYTEST_RUNS'] ?? '12');
      final done = {for (final row in played.rows) row['campaign']};
      final states = _Rows(statesFile);
      await _all([
        for (var number = 1; number <= runs; number++)
          if (!done.contains(number))
            () async {
              final campaign = await _campaign(
                number,
                model: model,
                connection: connection,
                keyStore: keyStore,
                held: env['AZERPG_PLAYTEST_HELD'] == 'yes',
              );
              // Saved whole, so a campaign is never kept in part.
              campaign.states.forEach(states.add);
              campaign.turns.forEach(played.add);
              print(
                'campaign $number: ${campaign.turns.length} turns, '
                '${campaign.states.length} states'
                '${campaign.turns.last['failure'] ?? ''}',
              );
            },
      ]);
    } else {
      final cells = env['AZERPG_PLAYTEST_CELLS']!.split(',').toList();
      final states = _statesIn(statesFile);
      final done = {
        for (final row in tries.rows)
          if (row['failure'] == null) row['id'],
      };
      await _all([
        // The cells take turns, so a slow or odd hour falls on all of them.
        for (var number = 0; number < 5; number++)
          for (final state in states)
            for (final cell in cells)
              if (number < _linesOf(_cellOf(cell).lines, state).length &&
                  !done.contains('$cell|${state.id}|$number'))
                () async {
                  final (:database, :line) = await _cellAt(state, cell, number);
                  final turn = await _play(
                    database: database,
                    campaignId: state.campaignId,
                    line: line,
                    turnId: state.turnId,
                    model: model,
                    connection: connection,
                    keyStore: keyStore,
                    held: cell.startsWith('H'),
                  );
                  tries.add({
                    'id': '$cell|${state.id}|$number',
                    'cell': cell,
                    'state': state.id,
                    'campaign': state.campaign,
                    'beat': state.beat,
                    'line': line,
                    'failure': turn.failure,
                    'move': turn.move,
                    'judged': turn.judged,
                    'before': turn.before,
                    'after': turn.after,
                    'cold': _cold(turn),
                    'cost': turn.cost,
                    'reply': turn.reply,
                  });
                },
      ]);
    }
    connection.close();
    File('$name.md').writeAsStringSync(_report(model, played.rows, tries.rows));
    for (final file in [statesFile, played.file, tries.file]) {
      if (file.existsSync()) {
        expect(file.readAsStringSync().contains(key), isFalse);
      }
    }
    print(File('$name.md').readAsStringSync());
  }, timeout: const Timeout(Duration(hours: 1)));
}
