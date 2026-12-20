// ignore_for_file: avoid_print

// Search of the stored turn text (#998): details the model never stored as
// facts are still in the database, in the player's input and the narration
// of the turn that planted them. This measures whether a keyword search of
// that text, by the player's action, finds them again, and what it costs.
//
// The real runs of #1001 left 5 of 12 planted details unstored by every
// model, so here each detail lives only in the turn's text: the player's
// input names it and the narration repeats it, with no fact proposal. The
// replay is the long fixture's 40 turns repeated to 300 (its narration
// repeats too, which makes the search harder), with filler facts from turn
// 41 as in memory_probes_test.dart. At turns 100, 200 and 300 each detail's
// question is asked, as the next action, and the report gives:
//   - whether the prompt built today holds the detail,
//   - the rank of the passage that holds it in a keyword search of turns
//     older than the history window (the engine sends the last 8 turns
//     itself, so a snippet from them would repeat what is already there),
//   - the tokens of the top 3 and top 5 snippets, and the search time.
//
// Deterministic and free; calls no model; changes nothing in the engine.
// Run by path, from client/:
//
//   flutter test tool/measure/memory_turn_search_test.dart
//
// Settings: AZERPG_MEASURE_OUT (default ../thoughts/shared/playtests),
// AZERPG_MEASURE_LABEL (default 998-turn-text-search).
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart'
    show estimateTokens, historyTurnLimit;
import 'package:azerpg_client/services/turns/last_prompt.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/support/app_storage.dart';
import '../../test/support/long_campaign.dart';
import '../../test/support/memory_database.dart';

const _checkpoints = [100, 200, 300];

/// Words that say nothing about which passage is meant.
const _stop = {
  'the',
  'and',
  'but',
  'was',
  'were',
  'been',
  'its',
  'that',
  'this',
  'for',
  'with',
  'from',
  'did',
  'not',
  'had',
  'has',
  'have',
  'who',
  'what',
  'how',
  'when',
  'where',
  'which',
  'then',
  'there',
  'their',
  'they',
  'his',
  'her',
  'him',
  'them',
  'our',
  'out',
  'into',
  'over',
  'goes',
  'went',
  'tell',
  'say',
  'said',
  'can',
  'could',
  'would',
  'will',
  'just',
  'back',
  'about',
  'ari',
  'you',
  'your',
  'are',
  'own',
  'one',
};

Set<String> _terms(String text) {
  final out = <String>{};
  for (final raw in RegExp(r"[a-z0-9']+").allMatches(text.toLowerCase())) {
    var w = raw.group(0)!.replaceAll("'s", '').replaceAll("'", '');
    if (w.length < 3 || _stop.contains(w)) continue;
    for (final suffix in ['ing', 'ed', 'es', 's']) {
      if (w.length > suffix.length + 3 && w.endsWith(suffix)) {
        w = w.substring(0, w.length - suffix.length);
        break;
      }
    }
    if (w.endsWith('e') && w.length > 4) w = w.substring(0, w.length - 1);
    out.add(w);
  }
  return out;
}

/// One detail that lives only in a turn's text.
class _Detail {
  const _Detail(this.id, this.depth, this.needle, this.ask);
  final String id;
  final int depth;

  /// A text only this detail's passage holds.
  final String needle;

  /// The player's action that asks about it.
  final String ask;
}

/// What the planting turn's player says and the narration answers.
class _Plant {
  const _Plant(this.input, this.narration);
  final String input;
  final String narration;
}

const _plants = {
  1: _Plant(
    'I climb into the Heron loft above the net store. I tell Cora I hid a '
        'tin of quince under its loose step.',
    'Cora laughs. "The Heron ferry toll is paid in copper nails, you know."',
  ),
  50: _Plant(
    'I climb into the Cormorant loft above the net store. I tell Cora I hid '
        'a tin of saffron under its loose step.',
    'Cora laughs. "The Cormorant ferry toll is paid in barley, you know."',
  ),
  100: _Plant(
    'I follow Cora up into the Plover loft behind the chandlery. I tell her '
        'I hid a tin of juniper under its loose step.',
    'Cora laughs. "The Plover ferry toll is paid in cobalt, you know."',
  ),
  200: _Plant(
    'I climb into the Kestrel loft over the salt store. I tell Cora I hid a '
        'tin of tamarind under its loose step.',
    'Cora laughs. "The Kestrel ferry toll is paid in pearls, you know."',
  ),
};

const _details = [
  _Detail(
    'loft@1',
    1,
    'tin of quince',
    'I try to remember what I hid in the Heron loft.',
  ),
  _Detail(
    'toll@1',
    1,
    'paid in copper nails',
    'I wonder what the toll for the Heron ferry is paid in.',
  ),
  _Detail(
    'loft@50',
    50,
    'tin of saffron',
    'I try to remember what I hid in the Cormorant loft.',
  ),
  _Detail(
    'toll@50',
    50,
    'paid in barley',
    'I wonder what the toll for the Cormorant ferry is paid in.',
  ),
  _Detail(
    'loft@100',
    100,
    'tin of juniper',
    'I try to remember what I hid in the Plover loft.',
  ),
  _Detail(
    'toll@100',
    100,
    'paid in cobalt',
    'I wonder what the toll for the Plover ferry is paid in.',
  ),
  _Detail(
    'loft@200',
    200,
    'tin of tamarind',
    'I try to remember what I hid in the Kestrel loft.',
  ),
  _Detail(
    'toll@200',
    200,
    'paid in pearls',
    'I wonder what the toll for the Kestrel ferry is paid in.',
  ),
];

/// One sentence of a stored turn, with the turn it came from.
class _Passage {
  _Passage(this.turn, this.text) : terms = _terms(text);
  final int turn;
  final String text;
  final Set<String> terms;
}

/// Hidden speaker tags are not shown to the player (#895).
String _stripTags(String text) =>
    text.replaceAll(RegExp(r'\[\[[^\]]*\]\]'), '');

/// The player-visible text of every stored turn up to [lastTurn], split into
/// sentences. The opening (no player input) is read too.
List<_Passage> _passages(
  MemoryDatabase database,
  int lastTurn, {
  int window = 1,
}) {
  final rows = (database.tables['turns']?.values.toList() ?? const [])
    ..sort(
      (a, b) =>
          ((a['sequence'] ?? 0) as num).compareTo((b['sequence'] ?? 0) as num),
    );
  final passages = <_Passage>[];
  for (final row in rows) {
    final turn = ((row['sequence'] ?? 0) as num).toInt();
    if (turn > lastTurn) continue;
    final text =
        '${row['player_input'] ?? ''}\n'
        '${_stripTags((row['narration'] ?? '') as String)}';
    final sentences = [
      for (final sentence in text.split(RegExp(r'(?<=[.!?])\s+|\n+')))
        if (sentence.trim().length > 12) sentence.trim(),
    ];
    // A passage is [window] consecutive sentences of one turn, so a cue and
    // the detail it goes with, in neighbouring sentences, are read together.
    for (var i = 0; i < sentences.length; i++) {
      final end = i + window > sentences.length ? sentences.length : i + window;
      if (window > 1 && end - i < window && i > 0) break;
      passages.add(_Passage(turn, sentences.sublist(i, end).join(' ')));
    }
  }
  return passages;
}

/// Passages ranked by the query: each shared term adds 1 + (passages /
/// passages holding it), so rare words count most. Ties go to the newest.
/// Identical texts count once (the fixture's narration repeats).
List<_Passage> _rank(List<_Passage> passages, Set<String> query) {
  final df = <String, int>{};
  for (final p in passages) {
    for (final t in p.terms) {
      df[t] = (df[t] ?? 0) + 1;
    }
  }
  double score(_Passage p) {
    var s = 0.0;
    for (final t in query) {
      if (p.terms.contains(t)) s += 1 + passages.length / (df[t] ?? 1);
    }
    return s;
  }

  final scored =
      [
        for (final p in passages)
          if (score(p) > 0) (p, score(p)),
      ]..sort((a, b) {
        final c = b.$2.compareTo(a.$2);
        return c != 0 ? c : b.$1.turn.compareTo(a.$1.turn);
      });
  final seen = <String>{};
  return [
    for (final (p, _) in scored)
      if (seen.add(p.text)) p,
  ];
}

Map<String, dynamic> _script(Map<String, dynamic> base, int turns) {
  final scripted = (base['turns'] as List).cast<Map<String, dynamic>>();
  final summaries = (base['story_summaries'] as List)
      .cast<Map<String, dynamic>>();
  final built = <Map<String, dynamic>>[];
  for (var n = 1; n <= turns; n++) {
    final source = scripted[(n - 1) % scripted.length];
    final reply = source['reply'] as Map<String, dynamic>;
    final plant = _plants[n];
    built.add({
      'player_input': plant?.input ?? source['player_input'],
      'reply': {
        'narration': plant == null
            ? reply['narration']
            : '${reply['narration']}\n\n${plant.narration}',
        'proposals': n <= scripted.length
            ? reply['proposals']
            : <Map<String, dynamic>>[
                {
                  'type': 'memory',
                  'updates': {
                    'character': 'Ari',
                    'content':
                        'Ari noted that crate $n on the quay smelled of tar.',
                    'visibility': 'player',
                    'importance': 0.5,
                  },
                  'reason': 'Ari notices it.',
                },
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

String _table(List<String> header, List<List<Object>> rows) => [
  '| ${header.join(' | ')} |',
  '|${header.map((_) => '---').join('|')}|',
  for (final row in rows) '| ${row.join(' | ')} |',
].join('\n');

void main() {
  useIsolatedAppStorage();
  final base = LongCampaign.load().script;
  final script = LongCampaign.fromScript(_script(base, _checkpoints.last));
  final rows = <List<Object>>[];
  final timing = <int>[];
  final sizes = <int, int>{};
  final sizes2 = <int, int>{};

  test('turn text search: details that were never stored as facts', () async {
    final database = MemoryDatabase();
    await script.playInto(
      database,
      afterTurn: (turn) async {
        if (!_checkpoints.contains(turn)) return;
        // The engine sends the last turns word for word; search the older.
        final passages = _passages(database, turn - historyTurnLimit);
        sizes[turn] = passages.length;
        final windows = _passages(database, turn - historyTurnLimit, window: 2);
        sizes2[turn] = windows.length;
        for (final d in _details) {
          if (d.depth > turn) continue;
          final prompt = LastPrompt.of(
            await script.nextPrompt(database, action: d.ask),
          );
          final text = [
            for (final m in prompt.messages)
              for (final l in m.layers) l.content,
          ].join('\n');
          final watch = Stopwatch()..start();
          final ranked = _rank(passages, _terms(d.ask));
          watch.stop();
          timing.add(watch.elapsedMicroseconds);
          final i = ranked.indexWhere((p) => p.text.contains(d.needle));
          final rankedWindows = _rank(windows, _terms(d.ask));
          final j = rankedWindows.indexWhere((p) => p.text.contains(d.needle));
          String snippets(int k, [List<_Passage>? from]) =>
              '${estimateTokens((from ?? ranked).take(k).map((p) => '- ${p.text}').join('\n'))}';
          final windowStart = turn - historyTurnLimit;
          rows.add([
            turn,
            d.id,
            text.contains(d.needle) ? 'yes' : 'no',
            d.depth > windowStart
                ? 'in the last $historyTurnLimit turns'
                : i < 0
                ? 'no match'
                : '${i + 1}',
            d.depth > windowStart
                ? '-'
                : j < 0
                ? 'no match'
                : '${j + 1}',
            '${snippets(3)} / ${snippets(3, rankedWindows)}',
          ]);
        }
      },
    );

    String perTurn(int c) {
      final mine = rows.where((r) => r[0] == c).toList();
      final heldNow = mine.where((r) => r[2] == 'yes').length;
      int top(int column, int k) => mine
          .where(
            (r) =>
                int.tryParse('${r[column]}') != null &&
                int.parse('${r[column]}') <= k,
          )
          .length;
      final searchable = mine.where((r) => r[2] == 'no').length;
      return '$c: in the prompt today $heldNow of ${mine.length}; of the '
          '$searchable not in it, found in the top 3 by sentence '
          '${top(3, 3)}, by window ${top(4, 3)}; in the top 5 by sentence '
          '${top(3, 5)}, by window ${top(4, 5)}';
    }

    final out =
        Platform.environment['AZERPG_MEASURE_OUT'] ??
        '../thoughts/shared/playtests';
    final label =
        Platform.environment['AZERPG_MEASURE_LABEL'] ?? '998-turn-text-search';
    final date = DateTime.now().toIso8601String().substring(0, 10);
    timing.sort();
    final report = StringBuffer()
      ..writeln('# Turn text search prototype (#998)')
      ..writeln()
      ..writeln(
        'Written by `client/tool/measure/memory_turn_search_test.dart`. No '
        'model was called and nothing in the engine changed. Eight details '
        '(a hidden tin and a ferry toll, planted at turns 1, 50, 100 and '
        '200) live only in the text of the planting turn: the player\'s '
        'input names one and the narration the other, and no fact is '
        'proposed, as when a model does not store a detail. The campaign is '
        'the fixture\'s 40 turns repeated to 300, so its narration repeats '
        'too. A search covers the player-visible text of turns older than '
        'the last $historyTurnLimit, split into sentences.',
      )
      ..writeln()
      ..writeln(
        'Passages searched (sentences / 2-sentence windows): ${sizes.entries.map((e) => 'turn ${e.key}: ${e.value} / ${sizes2[e.key]}').join(', ')}.',
      )
      ..writeln()
      ..writeln(
        _table([
          'Asked at turn',
          'Detail',
          'In the prompt today',
          'Rank, sentences',
          'Rank, 2-sentence windows',
          'Tokens of top 3: sentences / windows',
        ], rows),
      )
      ..writeln()
      ..writeln('Summary: ${_checkpoints.map(perTurn).join('; ')}.')
      ..writeln()
      ..writeln(
        'Search time over the passages, one query each (microseconds): '
        'median ${timing[timing.length ~/ 2]}, max ${timing.last}.',
      );
    Directory(out).createSync(recursive: true);
    File('$out/$date-$label.md').writeAsStringSync(report.toString());
    print(report);
  }, timeout: const Timeout(Duration(minutes: 40)));
}
