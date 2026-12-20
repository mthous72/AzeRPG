// ignore_for_file: avoid_print

// Memory search (#996): would a keyword search of the stored facts, by the
// player's action and the recent text, bring back the planted details that
// the caps push out of the prompt? A prototype in the measurement harness:
// it changes nothing in the engine and calls no model. It replays the long
// campaign with filler facts (as token_usage_test.dart's memory-loss check
// does), asks each recall question of the fixture as the next action at
// turns 100, 200 and 300, and for each reports:
//   - whether the prompt built today holds the detail (baseline),
//   - the detail's recency rank among the stored visible facts of its kind
//     (the cap that "just raise the caps" would need),
//   - its rank under keyword search, by the action alone and by the action
//     plus the last two turns, and what a top-k result costs in tokens,
//   - how long the search takes.
// Run by path, from client/:
//
//   flutter test tool/measure/memory_search_test.dart
//
// Settings: AZERPG_MEASURE_OUT (default ../thoughts/shared/playtests),
// AZERPG_MEASURE_LABEL (default 996-memory-search).
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart' show estimateTokens;
import 'package:azerpg_client/services/turns/last_prompt.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/support/app_storage.dart';
import '../../test/support/long_campaign.dart';
import '../../test/support/memory_database.dart';

const _checkpoints = [100, 200, 300];

/// Words that say nothing about which fact is meant.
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

/// Lower-case terms of [text] without stop words, lightly stemmed (plural,
/// -ed, -ing) so "promised" and "promise" meet.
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

class _Fact {
  _Fact(this.id, this.kind, this.text, this.order, this.visible);
  final String id;
  final String kind;
  final String text;
  final int order; // larger is newer
  final bool visible;
  late final Set<String> terms = _terms(text);
}

Map<String, dynamic> _record(Map<String, dynamic> row) {
  final record = row['record'];
  return ((record is String ? jsonDecode(record) : record) as Map)
      .cast<String, dynamic>();
}

List<_Fact> _facts(MemoryDatabase database) {
  final rows = database.tables['campaign_facts']?.values.toList() ?? const [];
  return [
    for (var i = 0; i < rows.length; i++)
      _Fact(
        (rows[i]['id'] ?? '$i') as String,
        rows[i]['kind'] as String,
        (_record(rows[i])['content'] ??
                _record(rows[i])['statement'] ??
                _record(rows[i])['label'] ??
                '')
            as String,
        i,
        (_record(rows[i])['visibility'] ?? 'player') == 'player',
      ),
  ];
}

/// Visible facts ranked by search: each query term a fact shares adds
/// 1 + (facts / facts holding the term), so rare words count most; ties go to
/// the newest. Hidden facts are never candidates.
List<_Fact> _rankBySearch(List<_Fact> facts, Set<String> query) {
  final visible = [
    for (final f in facts)
      if (f.visible) f,
  ];
  final df = <String, int>{};
  for (final f in visible) {
    for (final t in f.terms) {
      df[t] = (df[t] ?? 0) + 1;
    }
  }
  double score(_Fact f) {
    var s = 0.0;
    for (final t in query) {
      if (f.terms.contains(t)) s += 1 + (visible.length / (df[t] ?? 1));
    }
    return s;
  }

  final scored =
      [
        for (final f in visible)
          if (score(f) > 0) (f, score(f)),
      ]..sort((a, b) {
        final c = b.$2.compareTo(a.$2);
        return c != 0 ? c : b.$1.order.compareTo(a.$1.order);
      });
  return [for (final s in scored) s.$1];
}

void main() {
  useIsolatedAppStorage();
  final base = LongCampaign.load().script;
  final script = LongCampaign.fromScript(_script(base, _checkpoints.last));
  final probes = {for (final p in script.probes) p.id: p};
  final rows = <List<Object>>[];
  final timing = <int>[];
  final stored = <int, int>{};

  test('memory search: recall questions at 100, 200 and 300', () async {
    final database = MemoryDatabase();
    await script.playInto(
      database,
      afterTurn: (turn) async {
        if (!_checkpoints.contains(turn)) return;
        final facts = _facts(database);
        stored[turn] = facts.where((f) => f.visible).length;
        final recent = _recentText(database);
        for (final q in script.recall) {
          final probe = probes[q.probe]!;
          final prompt = LastPrompt.of(
            await script.nextPrompt(database, action: q.question),
          );
          final promptText = [
            for (final m in prompt.messages)
              for (final l in m.layers) l.content,
          ].join('\n');
          final inPrompt = promptText.contains(probe.needle) ? 'yes' : 'no';
          final target = facts.where((f) => f.text.contains(probe.needle));
          if (target.isEmpty) {
            rows.add([turn, q.probe, inPrompt, 'not stored', '-', '-', '-']);
            continue;
          }
          final t = target.first;
          final sameKind = [
            for (final f in facts)
              if (f.visible && f.kind == t.kind) f,
          ]..sort((a, b) => b.order.compareTo(a.order));
          final recency = sameKind.indexWhere((f) => f.id == t.id) + 1;
          final watch = Stopwatch()..start();
          final both = _rankBySearch(facts, _terms('${q.question} $recent'));
          watch.stop();
          timing.add(watch.elapsedMicroseconds);
          final action = _rankBySearch(facts, _terms(q.question));
          String rank(List<_Fact> list) {
            if (!t.visible) return 'never searched (hidden)';
            final i = list.indexWhere((f) => f.id == t.id);
            return i < 0 ? 'no match' : '${i + 1}';
          }

          rows.add([
            turn,
            q.probe,
            inPrompt,
            t.visible ? '$recency of ${sameKind.length}' : 'hidden',
            rank(action),
            rank(both),
            [
              for (final k in [3, 5])
                '$k: ${estimateTokens(both.take(k).map((f) => '- ${f.text}').join('\n'))}',
            ].join(', '),
          ]);
        }
      },
    );
    final out =
        Platform.environment['AZERPG_MEASURE_OUT'] ??
        '../thoughts/shared/playtests';
    final label =
        Platform.environment['AZERPG_MEASURE_LABEL'] ?? '996-memory-search';
    final date = DateTime.now().toIso8601String().substring(0, 10);
    final report = StringBuffer()
      ..writeln('# Memory search prototype (#996)')
      ..writeln()
      ..writeln(
        'Written by `client/tool/measure/memory_search_test.dart`. No model '
        'was called and nothing in the engine changed.',
      )
      ..writeln()
      ..writeln(
        'Visible stored facts: '
        '${stored.entries.map((e) => 'turn ${e.key}: ${e.value}').join(', ')}.',
      )
      ..writeln()
      ..writeln(
        '| Turn | Recall question | In the prompt today | Recency rank '
        '(newest = 1) | Search rank, action only | Search rank, action + '
        'last 2 turns | Tokens, top 3 / top 5 |',
      )
      ..writeln('|---|---|---|---|---|---|---|');
    for (final r in rows) {
      report.writeln('| ${r.join(' | ')} |');
    }
    timing.sort();
    report
      ..writeln()
      ..writeln(
        'Search time over the stored facts, one query each (microseconds): '
        'median ${timing[timing.length ~/ 2]}, max ${timing.last}.',
      );
    Directory(out).createSync(recursive: true);
    File('$out/$date-$label.md').writeAsStringSync(report.toString());
    print(report);
  }, timeout: const Timeout(Duration(minutes: 40)));
}

/// The text of the last two stored turns, as the search's recent text.
String _recentText(MemoryDatabase db) {
  final all = db.tables['turns']?.values.toList() ?? const [];
  all.sort(
    (a, b) => ((a['turn_number'] ?? a['number'] ?? 0) as num).compareTo(
      (b['turn_number'] ?? b['number'] ?? 0) as num,
    ),
  );
  final last = all.length > 2 ? all.sublist(all.length - 2) : all;
  return last.map((t) => jsonEncode(t)).join(' ');
}

/// The fixture's 40 turns repeated to [turns], each turn past 40 adding a
/// memory (and every other turn a world fact), as token_usage_test.dart.
Map<String, dynamic> _script(Map<String, dynamic> base, int turns) {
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
        'proposals': n <= scripted.length ? reply['proposals'] : _filler(n),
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
