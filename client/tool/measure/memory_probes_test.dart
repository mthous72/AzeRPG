// ignore_for_file: avoid_print

// Memory probes at depth (#994): the recall probes of the long fixture are
// all planted in the first 9 turns and asked at turn 41, so they cannot show
// what a 100, 200 or 300-turn campaign loses. This plants details at four
// depths, turns 1, 50, 100 and 200, one memory, one world fact and one
// relationship at each, and reports for every detail the turn it leaves the
// prompt, and whether it is in the prompt when the player asks about it at
// turns 100, 200 and 300.
//
// Deterministic and free, like token_usage_test.dart: it replays a scripted
// campaign through the engine's own save path and builds each prompt without
// calling a model. From turn 41 each turn adds a memory and every other turn
// a world fact (filler, so the lists fill and the caps choose). The recap is
// the fixture's scripted one, so it never holds a planted detail; a real
// model's recap might. "In the prompt" is the detail's words found in the
// next prompt, not proof that a model used them (the long-run playtest,
// `tool/playtest/`, asks a real model).
//
// Each detail, and the long fixture's six early ones, is also asked about in
// other words (#1012, `test/support/paraphrase_questions.dart`), and the
// report compares the two.
//
// Run by path, from client/ (it is outside test/, so `flutter test` and the
// pre-push hook never run it):
//
//   flutter test tool/measure/memory_probes_test.dart
//
// Settings (environment variables):
//   AZERPG_MEASURE_OUT    report folder (default ../thoughts/shared/playtests)
//   AZERPG_MEASURE_LABEL  label in the report name (default 994-memory-probes)
//   AZERPG_MEASURE_TURNS  the longest campaign, in turns (default 300; the
//                         last checkpoint is the largest of 100, 200, 300
//                         that fits)
//   AZERPG_MEASURE_DUMP   a file to write the search's candidates and each
//                         question to, for embedding_recall.py (#1083)
//   AZERPG_MEASURE_MODEL  a folder with the on-device memory model (#1088),
//                         to build the prompts with it, through the app's
//                         own code
//   AZERPG_MEASURE_ONNX   the ONNX Runtime library to run it with
//
// A change to what the prompt keeps (a cap, a ranking, a search, #998) is
// judged by running this before and after and comparing the tables.
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/memory/meaning_search.dart';
import 'package:azerpg_client/services/memory/onnx_embedder.dart';
import 'package:azerpg_client/services/turns/device_turn_engine.dart';
import 'package:azerpg_client/services/turns/last_prompt.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/support/app_storage.dart';
import '../../test/support/long_campaign.dart';
import '../../test/support/memory_database.dart';
import '../../test/support/paraphrase_questions.dart';

/// The turns the questions are asked at.
const _checkpoints = [100, 200, 300];

/// The turns details are planted at.
const _depths = [1, 50, 100, 200];

/// A cue and a spice word for each depth, unique to it, so a detail's words
/// cannot come from the filler or from another depth's detail.
const _words = {
  1: ('Heron', 'quince'),
  50: ('Cormorant', 'saffron'),
  100: ('Plover', 'juniper'),
  200: ('Kestrel', 'tamarind'),
};

/// One planted detail: what the turn proposes, a text only it holds
/// ([needle]), and the player's action that asks about it.
class ReplayDetail {
  ReplayDetail(
    this.id,
    this.kind,
    this.depth,
    this.proposal,
    this.needle,
    this.ask,
  );

  final String id;
  final String kind;
  final int depth;
  final Map<String, dynamic> proposal;
  final String needle;
  final String ask;
}

List<ReplayDetail> replayDetails() {
  final details = <ReplayDetail>[];
  _words.forEach((depth, words) {
    final (cue, spice) = words;
    details
      ..add(
        ReplayDetail(
          'memory@$depth',
          'memory',
          depth,
          {
            'type': 'memory',
            'updates': {
              'character': 'Ari',
              'content':
                  'Ari hid a tin of $spice under the loose step of the '
                  '$cue loft.',
              'visibility': 'player',
              'importance': 0.5,
            },
            'reason': 'Ari hides it.',
          },
          'tin of $spice',
          'I try to remember what I hid in the $cue loft.',
        ),
      )
      ..add(
        ReplayDetail(
          'world-fact@$depth',
          'world_fact',
          depth,
          {
            'type': 'world_fact',
            'updates': {
              'statement': 'The $cue ferry toll in Saltmere is paid in $spice.',
              'status': 'known',
              'visibility': 'player',
            },
            'reason': 'The ferryman says so.',
          },
          'paid in $spice',
          'I wonder what the toll for the $cue ferry is paid in.',
        ),
      )
      ..add(
        ReplayDetail(
          'relationship@$depth',
          'relationship',
          depth,
          {
            'type': 'relationship',
            'updates': {
              'from': 'Cora',
              'to': 'Ari',
              'value': 0.3,
              'label': 'owes Ari a favour for the $spice harvest at $cue farm',
              'visibility': 'player',
            },
            'reason': 'Cora says so.',
          },
          '$spice harvest',
          'I think about which harvest at $cue farm Cora owes me a favour for.',
        ),
      );
  });
  return details;
}

/// The fixture's 40 turns repeated to [turns]; each turn past 40 adds filler
/// facts; each planting turn adds its details' proposals.
Map<String, dynamic> _script(
  Map<String, dynamic> base,
  int turns,
  List<ReplayDetail> details,
) {
  final scripted = (base['turns'] as List).cast<Map<String, dynamic>>();
  final summaries = (base['story_summaries'] as List)
      .cast<Map<String, dynamic>>();
  final built = <Map<String, dynamic>>[];
  for (var n = 1; n <= turns; n++) {
    final source = scripted[(n - 1) % scripted.length];
    final reply = source['reply'] as Map<String, dynamic>;
    built.add({
      'player_input': source['player_input'],
      'reply': {
        'narration': reply['narration'],
        'proposals': [
          ...(n <= scripted.length ? reply['proposals'] as List : _filler(n)),
          for (final d in details)
            if (d.depth == n) d.proposal,
        ],
      },
    });
  }
  return {
    ...base,
    'turns': built,
    'story_summaries': [
      for (var through = 9; through <= turns - 8; through += 10)
        {
          'through_turn': through,
          'reply': summaries[((through - 9) ~/ 10) % summaries.length]['reply'],
        },
    ],
  };
}

List<Map<String, dynamic>> _filler(int n) => [
  {
    'type': 'memory',
    'updates': {
      'character': 'Ari',
      'content': 'Ari noted that crate $n on the quay smelled of tar and rope.',
      'visibility': 'player',
      'importance': 0.5,
    },
    'reason': 'Ari notices it.',
  },
  if (n.isEven)
    {
      'type': 'world_fact',
      'updates': {
        'statement': 'The ferry log for day $n lists a cargo of grey salt.',
        'status': 'known',
        'visibility': 'player',
      },
      'reason': 'The harbour master says so.',
    },
];

const _absent = 'not in the prompt';

/// The scene's list headings, as the engine writes them.
const _headings = {
  'Pinned facts:': 'Pinned facts',
  'Known memories:': 'Memories',
  'Known relationships:': 'Relationships',
  'Known world facts:': 'World facts',
  'Current place:': 'Current place',
  'Known places:': 'Places',
  searchedMemoryHeading: 'Found by search',
};

/// Where in [prompt] the [needle] is: a list of the scene layer, the recap
/// ("Story so far"), the recent turns, or [_absent].
String _where(LastPrompt prompt, String needle) {
  for (final message in prompt.messages) {
    for (final layer in message.layers) {
      if (!layer.content.contains(needle)) continue;
      if (layer.name != 'scene') return layer.name ?? 'text';
      var list = 'Scene (other)';
      for (final line in layer.content.split('\n')) {
        for (final heading in _headings.entries) {
          if (line.startsWith(heading.key)) list = heading.value;
        }
        if (line.contains(needle)) return list;
      }
    }
  }
  return _absent;
}

/// A detail asked about both ways.
typedef _Pair = ({
  String id,
  String group,
  String kind,
  int depth,
  String needle,
  String ask,
  String other,
});

List<_Pair> _pairs(LongCampaign fixture, List<ReplayDetail> details) => [
  for (final p in earlyParaphrases)
    (
      id: p.detail,
      group: 'early',
      kind: p.kind.name,
      depth: fixture.probes.firstWhere((x) => x.id == p.detail).introducedTurn,
      needle: fixture.probes.firstWhere((x) => x.id == p.detail).needle,
      ask: fixture.recall.firstWhere((x) => x.probe == p.detail).question,
      other: p.question,
    ),
  for (final p in replayParaphrases)
    for (final d in details)
      if (d.id == p.detail)
        (
          id: d.id,
          group: 'depth',
          kind: p.kind.name,
          depth: d.depth,
          needle: d.needle,
          ask: d.ask,
          other: p.question,
        ),
];

/// The app's meaning search over the model in [folder], with no time limit
/// and no isolate.
MeaningScores _meaning(String folder, String? library) {
  final cache = Directory.systemTemp.createTempSync('meaning').path;
  return (campaignId, action, candidates) async => runMeaningJob(
    MeaningJob(
      folder: folder,
      cacheFile: '$cache/vectors.bin',
      action: action,
      texts: candidates,
      open: (folder) => OnnxEmbedder(
        '$folder/model.onnx',
        BertTokenizer(File('$folder/vocab.txt').readAsLinesSync()),
        library: library,
      ),
    ),
  ).scores;
}

/// The turns at the end that the prompt quotes, so the search leaves them out.
const _quoted = 8;

/// What the search of [database]'s campaign has to choose from, and what the
/// keyword search picks for each of [asks], as JSON for embedding_recall.py.
Map<String, dynamic> _dump(
  MemoryDatabase database,
  List<Map<String, dynamic>> asks,
  List<Map<String, dynamic>> cards,
) {
  Iterable<Map<String, dynamic>> rows(String table) =>
      (database.tables[table] ?? const {}).values;
  final facts = [
    for (final row in rows('campaign_facts')) CampaignFact.read(row),
  ];
  final names = {
    for (final row in cards) row['id'] as String: '${row['name']}',
  };
  final stored = [
    for (final row in rows('turns'))
      if ('${row['player_input'] ?? ''}'.isNotEmpty) row,
  ]..sort((a, b) => (a['sequence'] as num).compareTo(b['sequence'] as num));
  final older = [
    for (final row in stored.take(stored.length - _quoted))
      Turn.validate({
        'id': row['id'],
        'campaign_id': row['campaign_id'],
        'player_input': row['player_input'],
        'narration': row['narration'] ?? '',
      }),
  ];
  final candidates = <String>{
    for (final fact in facts)
      if (fact.playerVisible) ?factPromptLine(fact, names),
  };
  // Passages of two sentences, as memory_search.dart makes them.
  final split = RegExp('(?<=[.!?][\'"\u2019\u201d]?)\\s+|\\n+');
  for (final turn in older) {
    final sentences = [
      for (final sentence
          in '${turn.playerInput}\n${stripSpeakerTags(turn.narration)}'.split(
            split,
          ))
        if (sentence.trim().length > 12) sentence.trim(),
    ];
    for (var i = 0; i < sentences.length; i++) {
      if (i + 2 > sentences.length && i > 0) break;
      candidates.add(
        sentences.skip(i).take(2).join(' ').replaceAll(RegExp(r'\s+'), ' '),
      );
    }
  }
  return {
    'candidates': candidates.toList(),
    'asks': [
      for (final ask in asks)
        {
          ...ask,
          'keyword': searchedMemoryText(
            action: ask['action'] as String,
            facts: facts,
            names: names,
            olderTurns: older,
          ).split('\n').skip(1).toList(),
        },
    ],
  };
}

void main() {
  useIsolatedAppStorage();
  final base = LongCampaign.load().script;
  final turns =
      int.tryParse(Platform.environment['AZERPG_MEASURE_TURNS'] ?? '') ?? 300;
  final checkpoints = [
    for (final c in _checkpoints)
      if (c <= turns) c,
  ];
  final details = replayDetails();
  final script = LongCampaign.fromScript(_script(base, turns, details));
  final pairs = _pairs(script, details);

  test('memory probes planted at turns 1, 50, 100 and 200', () async {
    // turn -> detail id -> where it was in the next prompt.
    final timeline = <String, Map<int, String>>{
      for (final d in details) d.id: {},
    };
    // checkpoint -> detail id -> where it was when asked about.
    final asked = <int, Map<String, String>>{};
    // checkpoint -> pair -> where the detail was, asked each way.
    final ways = <int, Map<_Pair, (String, String)>>{};
    final database = MemoryDatabase();
    final dumps = <String, Object>{};
    final cards = (script.script['characters'] as List)
        .cast<Map<String, dynamic>>();
    final answers = {for (final r in script.recall) r.probe: r.keywords};
    final model = Platform.environment['AZERPG_MEASURE_MODEL'];
    final meaning = model == null
        ? null
        : _meaning(model, Platform.environment['AZERPG_MEASURE_ONNX']);
    await script.playInto(
      database,
      engineFor: meaning == null
          ? null
          : (store) =>
                DeviceTurnEngine(store, env: FixtureEnv(), meaning: meaning),
      afterTurn: (turn) async {
        final planted = [
          for (final d in details)
            if (d.depth <= turn) d,
        ];
        if (planted.isEmpty) return;
        final prompt = LastPrompt.of(await script.nextPrompt(database));
        for (final d in planted) {
          timeline[d.id]![turn] = _where(prompt, d.needle);
        }
        if (checkpoints.contains(turn)) {
          for (final d in planted) {
            final askedPrompt = LastPrompt.of(
              await script.nextPrompt(database, action: d.ask),
            );
            (asked[turn] ??= {})[d.id] = _where(askedPrompt, d.needle);
          }
          for (final pair in pairs) {
            if (pair.depth > turn) continue;
            final where = <String>[];
            for (final action in [pair.ask, pair.other]) {
              final prompt = LastPrompt.of(
                await script.nextPrompt(database, action: action),
              );
              where.add(_where(prompt, pair.needle));
            }
            (ways[turn] ??= {})[pair] = (where[0], where[1]);
          }
          dumps['$turn'] = _dump(database, [
            for (final MapEntry(key: pair, value: where) in ways[turn]!.entries)
              for (final (wording, action, found) in [
                ('own', pair.ask, where.$1),
                ('other', pair.other, where.$2),
              ])
                {
                  'id': pair.id,
                  'group': pair.group,
                  'kind': pair.kind,
                  'wording': wording,
                  'action': action,
                  'needle': pair.needle,
                  // A number alone would match the filler's crates.
                  'answers': [
                    for (final k in answers[pair.id] ?? const <String>[])
                      if (int.tryParse(k) == null) k,
                  ],
                  'inPrompt': found != _absent,
                },
          ], cards);
        }
      },
    );

    final dump = Platform.environment['AZERPG_MEASURE_DUMP'];
    if (dump != null) File(dump).writeAsStringSync(jsonEncode(dumps));

    final rows = <List<Object>>[];
    for (final d in details) {
      final seen = timeline[d.id]!;
      if (seen.isEmpty) continue;
      final present = [
        for (final e in seen.entries)
          if (e.value != _absent) e.key,
      ];
      final first = present.isEmpty ? null : present.first;
      // The last turn of the unbroken stretch from planting: the turn it
      // leaves the prompt for the first time.
      var keptThrough = d.depth - 1;
      for (var t = d.depth; t <= turns && seen[t] != _absent; t++) {
        keptThrough = t;
      }
      final leftAfter = keptThrough >= turns ? null : keptThrough;
      final lastAt = seen[turns];
      rows.add([
        d.id,
        d.depth,
        first == null ? 'never' : 'turn $first (${seen[first]})',
        leftAfter == null
            ? 'kept to turn $turns'
            : leftAfter < d.depth
            ? 'not in the next prompt'
            : 'left after turn $leftAfter (${leftAfter - d.depth + 1} turns)',
        leftAfter == null
            ? '-'
            : present.any((t) => t > leftAfter + 1)
            ? 'yes'
            : 'no',
        for (final c in checkpoints)
          if (asked[c]?[d.id] case final where?)
            where == _absent ? 'no' : 'yes ($where)'
          else
            '-',
        lastAt ?? '-',
      ]);
    }

    final counts = <List<Object>>[];
    for (final c in checkpoints) {
      final byDepth = <String>[];
      var kept = 0;
      var total = 0;
      for (final depth in _depths.where((x) => x <= c)) {
        final ofDepth = details.where((d) => d.depth == depth);
        final keptHere = ofDepth
            .where((d) => asked[c]![d.id] != _absent)
            .length;
        kept += keptHere;
        total += ofDepth.length;
        byDepth.add('turn $depth: $keptHere/${ofDepth.length}');
      }
      counts.add([c, '$kept/$total', byDepth.join(', ')]);
    }

    String kept(int checkpoint, String group, bool other) {
      final of = [
        for (final e in ways[checkpoint]!.entries)
          if (e.key.group == group) other ? e.value.$2 : e.value.$1,
      ];
      return '${of.where((w) => w != _absent).length}/${of.length}';
    }

    final wayCounts = <List<Object>>[
      for (final c in checkpoints)
        [
          c,
          for (final group in ['early', 'depth']) ...[
            kept(c, group, false),
            kept(c, group, true),
          ],
        ],
    ];
    final wayRows = <List<Object>>[
      for (final pair in pairs)
        [
          pair.id,
          pair.kind,
          pair.other,
          for (final c in checkpoints)
            if (ways[c]?[pair] case final w?)
              '${w.$1 == _absent ? 'no' : w.$1} / '
                  '${w.$2 == _absent ? 'no' : w.$2}'
            else
              '-',
        ],
    ];

    final report = StringBuffer()
      ..writeln('# Memory probes at depth (#994)')
      ..writeln()
      ..writeln(
        'Written by `client/tool/measure/memory_probes_test.dart`. No model '
        'was called. A scripted campaign of $turns turns; from turn 41 each '
        'turn adds a memory and every other turn a world fact (filler). At '
        'turns ${_depths.join(', ')} the script plants a memory, a world fact '
        'and a relationship, each with words no other fact has. "In the '
        'prompt" is the detail\'s words found in the prompt, in which part: '
        'a list of the scene layer, the recap ("Story so far") or the recent '
        'turns. The recap is the fixture\'s scripted one, so it never holds a '
        'planted detail. The narration repeats the fixture\'s 40 turns, so '
        'the names in play repeat too; a detail that "returns" after '
        'leaving did so because the repeated narration named its owner, '
        'which a real story would not.',
      )
      ..writeln()
      ..writeln('## Kept when the player asks about it')
      ..writeln()
      ..writeln(
        'The prompt for the detail\'s own question (for example "I try to '
        'remember what I hid in the Heron loft"), asked at each checkpoint '
        'on its own copy of the campaign.',
      )
      ..writeln()
      ..writeln(
        _table(['Asked at turn', 'In the prompt', 'By planting turn'], counts),
      )
      ..writeln()
      ..writeln('## Asked in other words (#1012)')
      ..writeln()
      ..writeln(
        'Each detail asked with its own question and with one that shares no '
        'content word with the planting or the stored fact. "Early" are the '
        'long fixture\'s six details (turns 1-5), "depth" the ones above.',
      )
      ..writeln()
      ..writeln(
        _table([
          'Asked at turn',
          'Early, own words',
          'Early, other words',
          'Depth, own words',
          'Depth, other words',
        ], wayCounts),
      )
      ..writeln()
      ..writeln(
        'Each cell: own words / other words, as the part of the prompt.',
      )
      ..writeln()
      ..writeln(
        _table([
          'Detail',
          'Kind',
          'Other-words question',
          for (final c in checkpoints) 'Asked at $c',
        ], wayRows),
      )
      ..writeln()
      ..writeln('## Where each detail is, and when it leaves')
      ..writeln()
      ..writeln(
        'Looked for in the prompt for the normal next action after every '
        'turn from its planting.',
      )
      ..writeln()
      ..writeln(
        _table([
          'Detail',
          'Planted',
          'First in prompt',
          'Left the prompt',
          'Returned later',
          for (final c in checkpoints) 'Asked at $c',
          'Next prompt at turn $turns',
        ], rows),
      );
    final out =
        Platform.environment['AZERPG_MEASURE_OUT'] ??
        '../thoughts/shared/playtests';
    final label =
        Platform.environment['AZERPG_MEASURE_LABEL'] ?? '994-memory-probes';
    final date = DateTime.now().toIso8601String().substring(0, 10);
    Directory(out).createSync(recursive: true);
    File('$out/$date-$label.md').writeAsStringSync(report.toString());
    print(report);

    // Every detail must be in the prompt right after it is planted, or the
    // probe is blind.
    for (final d in details) {
      if (d.depth > turns) continue;
      expect(
        timeline[d.id]![d.depth],
        isNot(_absent),
        reason: '${d.id} is not in the prompt the turn after it is planted',
      );
    }
  }, timeout: const Timeout(Duration(minutes: 60)));
}

String _table(List<String> header, List<List<Object>> rows) => [
  '| ${header.join(' | ')} |',
  '|${header.map((_) => '---').join('|')}|',
  for (final row in rows) '| ${row.join(' | ')} |',
].join('\n');
