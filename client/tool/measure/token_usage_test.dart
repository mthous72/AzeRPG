// ignore_for_file: avoid_print

// Token usage of the long campaign's prompt (#985): where the tokens go and
// what a trim could save. Deterministic and free: it replays the long
// campaign fixture through the engine's own save path and builds prompts
// without calling a model, as `test/long_campaign_test.dart` does, then
// writes a Markdown report. It lives outside test/, so `flutter test`,
// tools/check.ps1 and the pre-push hook never run it; run it by path, from
// client/:
//
//   flutter test tool/measure/token_usage_test.dart
//
// Settings (environment variables):
//   AZERPG_MEASURE_OUT    report folder (default ../thoughts/shared/playtests)
//   AZERPG_MEASURE_LABEL  label in the report name (default 985-token-usage)
//   AZERPG_MEASURE_TURNS  the longest campaign to grow, in turns (default 200)
//
// What it measures (the numbers of the ticket's "What to find out"):
//   1  growth: the prompt's size per layer at turns 10, 25, 50, 100 and 200
//   2  a turn's total: the prompt, the reply and the story summary calls,
//      added up over the campaign (the outline and character card tasks are
//      one-off calls the replay does not make, so they are not counted)
//   4  Recent turns: the history budget against what memory it keeps
//   6  caching: how much of the system message is the same on every turn
//   7  settings: what Explicit mode, the NPC rules and starting prompts add
//
// What it cannot measure (needs a real model, see the recall playtest):
//   - the real length of replies and story summaries. Turns past the 40
//     scripted ones reuse the scripted narration, and story summaries past
//     turn 29 reuse the scripted replies, at the length the engine asks for.
//   - which provider caches (item 6), and how good a summary is (item 5).
//
// Tokens are the engine's own estimate (`charsPerToken` = 4), the same the
// play screen's Last prompt view shows. They are not a provider's count.
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart'
    show
        ContextAssembly,
        charsPerToken,
        estimateTokens,
        historyTokenBudget,
        appHistoryTokenBudget,
        historyTurnLimit,
        storySummaryInputBudget,
        storySummaryInterval,
        storySummaryOutputTokens;
import 'package:azerpg_client/engine/engine.dart'
    show maxFactsInPrompt, maxPinnedFacts, maxKnownPlacesInPrompt;
import 'package:azerpg_client/explicit/heat_text.dart' show HeatStyle;
import 'package:azerpg_client/services/turns/device_turn_engine.dart';
import 'package:azerpg_client/services/turns/last_prompt.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/support/app_storage.dart';
import '../../test/support/long_campaign.dart';
import '../../test/support/memory_database.dart';

/// The turns whose prompt is reported (#985, item 1).
const _checkpoints = [10, 25, 50, 100, 200];

/// A campaign script of [turns] turns made from the fixture's 40. Turns past
/// 40 repeat the scripted player input and narration, with no proposals, so
/// the engine accepts every one. With [stretch] above 1, each narration is
/// that many scripted narrations long, to see a model that writes more than
/// the fixture does. Story summary replies past turn 29 repeat the scripted
/// ones (one for each turn a summary can cover).
Map<String, dynamic> _script(
  Map<String, dynamic> base, {
  required int turns,
  int stretch = 1,
  bool filler = false,
  Map<String, dynamic> Function(Map<String, dynamic> campaign)? campaign,
}) {
  final scripted = (base['turns'] as List).cast<Map<String, dynamic>>();
  String narration(int index) => [
    for (var k = 0; k < stretch; k++)
      (scripted[(index + k) % scripted.length]['reply']
              as Map<String, dynamic>)['narration']
          as String,
  ].join('\n\n');

  final built = <Map<String, dynamic>>[];
  for (var n = 1; n <= turns; n++) {
    final source = scripted[(n - 1) % scripted.length];
    final reply = source['reply'] as Map<String, dynamic>;
    built.add({
      'player_input': source['player_input'],
      'reply': {
        'narration': stretch == 1 && n <= scripted.length
            ? reply['narration']
            : narration(n - 1),
        'proposals': n <= scripted.length
            ? reply['proposals']
            : filler
            ? _fillerProposals(n)
            : <Object>[],
      },
    });
  }
  final summaries = (base['story_summaries'] as List)
      .cast<Map<String, dynamic>>();
  return {
    ...base,
    'turns': built,
    'campaign':
        campaign?.call(
          Map<String, dynamic>.of(base['campaign'] as Map<String, dynamic>),
        ) ??
        base['campaign'],
    // A summary covering through turn 9 + 10k is asked for after turn
    // 17 + 10k, so one is due for each through <= turns - 8.
    'story_summaries': [
      for (var through = 9; through <= turns - 8; through += 10)
        {
          'through_turn': through,
          'reply': summaries[((through - 9) ~/ 10) % summaries.length]['reply'],
        },
    ],
    // The recall questions and probes belong to the 40-turn fixture.
    'recall': turns == scripted.length ? base['recall'] : <Object>[],
  };
}

/// New facts for turn [n] of a campaign that keeps adding them (#985, memory
/// loss): a memory every turn and a world fact every other turn, each with
/// its own words, so the lists the prompt draws on fill up and the caps
/// have to choose.
List<Map<String, dynamic>> _fillerProposals(int n) => [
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

/// One prompt's size: per message and layer, as the baseline records it.
class _Size {
  _Size(LastPrompt prompt)
    : total = prompt.tokens,
      layers = {
        for (final message in prompt.messages)
          for (final layer in message.layers)
            '${message.role}/${layer.name ?? 'text'}': layer.tokens,
      },
      scene = _layer(prompt, 'scene'),
      system = prompt.messages.first.tokens,
      user = prompt.messages.last.tokens,
      // The system message up to the per-turn layer (#532): the same on
      // every turn, so a provider can cache it.
      stablePrefix = _stablePrefix(prompt);

  final int total;

  /// The scene layer's text, where the facts the story remembers are.
  final String scene;
  final int system;
  final int user;
  final Map<String, int> layers;
  final String stablePrefix;

  int get stableTokens => estimateTokens(stablePrefix);

  static String _stablePrefix(LastPrompt prompt) {
    final system = prompt.messages.first;
    final text = <String>[];
    for (final layer in system.layers) {
      if (layer.name == ContextAssembly.turnHeading) break;
      text.add('${layer.name}\n${layer.content}');
    }
    return text.join('\n');
  }
}

String _pct(num part, num whole) =>
    whole == 0 ? '-' : '${(100 * part / whole).toStringAsFixed(0)}%';

String _signed(int n) => n > 0 ? '+$n' : '$n';

/// A Markdown table.
String _table(List<String> header, List<List<Object>> rows) => [
  '| ${header.join(' | ')} |',
  '|${header.map((_) => '---').join('|')}|',
  for (final row in rows) '| ${row.join(' | ')} |',
].join('\n');

void main() {
  useIsolatedAppStorage();
  final base = LongCampaign.load().script;
  final turns =
      int.tryParse(Platform.environment['AZERPG_MEASURE_TURNS'] ?? '') ?? 200;
  final report = StringBuffer();

  // Played once and shared by the growth, cost and caching sections.
  final sizes = <int, _Size>{};
  final everyTurn = <int, int>{};
  final cost = <String, num>{};
  var campaign = LongCampaign.fromScript(_script(base, turns: turns));

  // Replays [script] into a new database, measuring the prompt with
  // [historyBudget] after each turn in [at] (or all turns when null).
  Future<MemoryDatabase> replay(
    LongCampaign script, {
    DeviceTurnEngine Function(LocalTurnStore store)? engineFor,
    Future<void> Function(int turn, MemoryDatabase database)? afterTurn,
  }) async {
    final database = MemoryDatabase();
    await script.playInto(
      database,
      engineFor: engineFor,
      afterTurn: afterTurn == null ? null : (n) => afterTurn(n, database),
    );
    return database;
  }

  test('growth, cost and caching over a long campaign', () async {
    final database = await replay(
      campaign,
      afterTurn: (turn, database) async {
        // Every fifth turn, to keep the run short; the cost sums are
        // interpolated between them.
        if (turn % 5 != 0 && !_checkpoints.contains(turn)) return;
        final size = _Size(LastPrompt.of(await campaign.nextPrompt(database)));
        everyTurn[turn] = size.total;
        if (_checkpoints.contains(turn)) sizes[turn] = size;
      },
    );

    // 1. Growth.
    final reached = [
      for (final n in _checkpoints)
        if (sizes[n] != null) n,
    ];
    expect(reached, isNotEmpty);
    final names = <String>{for (final n in reached) ...sizes[n]!.layers.keys}
        .toList();
    report
      ..writeln('## 1. Where the tokens go as the campaign grows')
      ..writeln()
      ..writeln(
        'The prompt for the next turn after turn N, in estimated tokens '
        '(1 token = $charsPerToken characters). A layer that is still '
        'growing at the last column has no cap.',
      )
      ..writeln()
      ..writeln(
        _table(
          ['Layer', for (final n in reached) 'T$n'],
          [
            for (final name in names)
              [name, for (final n in reached) sizes[n]!.layers[name] ?? 0],
            ['**Total**', for (final n in reached) '**${sizes[n]!.total}**'],
          ],
        ),
      )
      ..writeln();
    final last = reached.last;
    final before = reached.length > 1 ? reached[reached.length - 2] : last;
    final growing = [
      for (final name in names)
        if ((sizes[last]!.layers[name] ?? 0) >
            (sizes[before]!.layers[name] ?? 0) * 1.1 + 20)
          name,
    ];
    report.writeln(
      growing.isEmpty
          ? 'No layer grew by more than 10% between turn $before and '
                'turn $last: every layer is capped.'
          : 'Still growing between turn $before and turn $last: '
                '${growing.join(', ')}.',
    );
    report.writeln();

    // Memory in the context (#985): the scene layer split by its lists.
    final parts = <String>[
      'Cast and other text',
      for (final h in _sceneHeadings) h.$2,
    ];
    final split = {for (final n in reached) n: _sceneSections(sizes[n]!.scene)};
    report
      ..writeln('### Memory in the context')
      ..writeln()
      ..writeln(
        'The Last prompt view shows the whole scene layer as one number. '
        'Its lists, split here, are what the story remembers: pinned facts, '
        'memories, relationships and world facts are capped at '
        '$maxPinnedFacts pinned and $maxFactsInPrompt of each kind '
        '(`campaign_facts.dart`), and places at $maxKnownPlacesInPrompt. '
        '"Recap" is the Story so far layer, the older turns rolled into a '
        'summary; "Recent chat" is the latest turns word for word.',
      )
      ..writeln()
      ..writeln(
        _table(
          ['Part', for (final n in reached) 'T$n'],
          [
            for (final part in parts)
              [part, for (final n in reached) split[n]![part] ?? 0],
            [
              '**Facts and places (scene layer)**',
              for (final n in reached)
                '**${sizes[n]!.layers['user/scene'] ?? 0}**',
            ],
            [
              'Recap (Story so far)',
              for (final n in reached)
                sizes[n]!.layers['user/Story so far'] ?? 0,
            ],
            [
              'Recent chat (Recent turns)',
              for (final n in reached)
                sizes[n]!.layers['user/Recent turns'] ?? 0,
            ],
            [
              '**Memory, all (facts + recap)**',
              for (final n in reached)
                '**${(sizes[n]!.layers['user/scene'] ?? 0) + (sizes[n]!.layers['user/Story so far'] ?? 0)}** '
                    '(${_pct((sizes[n]!.layers['user/scene'] ?? 0) + (sizes[n]!.layers['user/Story so far'] ?? 0), sizes[n]!.total)})',
            ],
          ],
        ),
      )
      ..writeln();

    // 2. What a turn costs in total.
    final requests = campaign.summaryRequests(database);
    final summaryIn = requests.fold(0, (sum, r) => sum + r.requestTokens);
    final summaryOut = requests.fold(0, (sum, r) => sum + r.summaryTokens);
    final stored = (database.tables['turns']!.values).toList();
    final replyTokens = stored.fold<int>(
      0,
      (sum, row) => sum + estimateTokens(row['narration'] as String),
    );
    final turnCount = stored.length;
    // The prompt of each turn, interpolated between the measured ones.
    var promptSum = 0.0;
    final measured = everyTurn.keys.toList()..sort();
    for (var n = 1; n <= turns; n++) {
      final after = measured.firstWhere(
        (m) => m >= n - 1,
        orElse: () => measured.last,
      );
      promptSum += everyTurn[after]!;
    }
    cost['prompt'] = promptSum;
    report
      ..writeln('## 2. What a turn costs in total')
      ..writeln()
      ..writeln(
        'Over a $turns-turn campaign: ${requests.length} story summary '
        'requests (one per $storySummaryInterval turns). Input is what '
        'the provider charges as prompt, output what it charges as completion. '
        'The reply is the narration only (the proposals add a little); '
        'the outline and character card tasks are one-off and not replayed.',
      )
      ..writeln()
      ..writeln(
        _table(
          [
            'Part',
            'Tokens, whole campaign',
            'Per turn',
            'Share of input+output',
          ],
          [
            _costRow(
              'Story prompt (input)',
              promptSum,
              turns,
              promptSum + replyTokens + summaryIn + summaryOut,
            ),
            _costRow(
              'Reply (output)',
              replyTokens,
              turnCount,
              promptSum + replyTokens + summaryIn + summaryOut,
            ),
            _costRow(
              'Story summary requests (input)',
              summaryIn,
              turns,
              promptSum + replyTokens + summaryIn + summaryOut,
            ),
            _costRow(
              'Story summaries written (output)',
              summaryOut,
              turns,
              promptSum + replyTokens + summaryIn + summaryOut,
            ),
          ],
        ),
      )
      ..writeln()
      ..writeln(
        _table(
          [
            'Summary request after turn',
            'Covers',
            'Request tokens',
            'Summary tokens',
          ],
          [
            for (final r in requests)
              if (r.afterTurn <= 60 || r.afterTurn % 50 < 10)
                [
                  r.afterTurn,
                  '${r.turns} new turns',
                  r.requestTokens,
                  r.summaryTokens,
                ],
          ],
        ),
      )
      ..writeln();
    // The summary request must stay inside its own input budget.
    for (final r in requests) {
      expect(
        r.requestTokens,
        lessThanOrEqualTo(storySummaryInputBudget + 3000),
        reason: 'summary request after turn ${r.afterTurn}',
      );
    }

    // 6. Caching: the part of the system message that does not change.
    final stable = sizes[reached.first]!.stablePrefix;
    for (final n in reached) {
      expect(
        sizes[n]!.stablePrefix,
        stable,
        reason: 'the cacheable prefix changed by turn $n',
      );
    }
    final final_ = sizes[last]!;
    report
      ..writeln('## 6. What a provider could cache')
      ..writeln()
      ..writeln(
        'The system message before the `[${ContextAssembly.turnHeading}]` '
        'layer is identical at turns ${reached.join(', ')} (checked), so a '
        'provider that caches a request prefix can reuse it. Everything '
        'after it changes each turn.',
      )
      ..writeln()
      ..writeln(
        _table(
          ['', 'Tokens', 'Share of the turn-$last prompt'],
          [
            [
              'Identical every turn',
              final_.stableTokens,
              _pct(final_.stableTokens, final_.total),
            ],
            [
              'Changes each turn',
              final_.total - final_.stableTokens,
              _pct(final_.total - final_.stableTokens, final_.total),
            ],
          ],
        ),
      )
      ..writeln()
      ..writeln(
        'Whether a given provider honours that prefix, and whether the '
        'request layout marks it for providers that need an explicit '
        'cache hint, is a question for the provider docs and a real '
        'request, not for this replay.',
      );
    report.writeln();
  }, timeout: const Timeout(Duration(minutes: 20)));

  test('recent turns: history budget against memory kept', () async {
    // Item 4. The fixture's replies are short (see the report), so the
    // turn limit, not the budget, ends the history. A longer reply makes
    // the budget bind, so each budget is tried at three reply lengths (x3 is about Haiku, x5 about Qwen: #990).
    final rows = <List<Object>>[];
    for (final stretch in [1, 3, 5]) {
      final script = LongCampaign.fromScript(
        _script(base, turns: 40, stretch: stretch),
      );
      final database = MemoryDatabase();
      await script.playInto(database);
      for (final budget in [historyTokenBudget, 2000, 1500, 1000, 500]) {
        final prompt = LastPrompt.of(
          await script.nextPrompt(database, historyBudget: budget),
        );
        final recent = _layer(prompt, 'Recent turns');
        final narrations = [
          for (final row in database.tables['turns']!.values)
            (row['narration'] as String),
        ];
        final inHistory = narrations
            .where((n) => recent.contains(_stripTags(n).substring(0, 40)))
            .length;
        final probes = [
          for (final probe in script.probes)
            if (prompt.messages.any(
              (m) => m.layers.any((l) => l.content.contains(probe.needle)),
            ))
              probe,
        ];
        final recall = <String>[];
        for (final question in script.recall) {
          final asked = LastPrompt.of(
            await script.nextPrompt(
              database,
              action: question.question,
              historyBudget: budget,
            ),
          );
          final needle = script.probes
              .singleWhere((p) => p.id == question.probe)
              .needle;
          if (asked.messages.any(
            (m) => m.layers.any((l) => l.content.contains(needle)),
          )) {
            recall.add(question.probe);
          }
        }
        rows.add([
          'x$stretch',
          budget,
          inHistory,
          estimateTokens(recent),
          prompt.tokens,
          '${probes.length}/${script.probes.length}',
          '${recall.length}/${script.recall.length}',
        ]);
      }
    }
    report
      ..writeln('## 4. Recent turns: budget against memory kept')
      ..writeln()
      ..writeln(
        'Turn 41 of the 40-turn fixture. "Reply length" is how long each '
        'reply is: x1 is the fixture\'s own (about '
        '${_avgReplyTokens(base)} tokens), x3 is three scripted replies '
        'joined, to stand for a model that writes more. The history holds '
        'at most $historyTurnLimit turns within the budget. '
        '"Probes in prompt" counts the early facts found anywhere in the '
        'next prompt, "Recall" the six late questions whose answer is in '
        'their prompt. A saving that drops a probe needs a reason (#985).',
      )
      ..writeln()
      ..writeln(
        _table([
          'Reply length',
          'History budget',
          'Turns in history',
          'Recent turns tokens',
          'Prompt tokens',
          'Probes in prompt',
          'Recall',
        ], rows),
      )
      ..writeln();
  }, timeout: const Timeout(Duration(minutes: 20)));

  test('memory loss: where each early detail leaves the prompt', () async {
    // Every planted detail is looked for in the next prompt after every
    // turn: in which part of it, or not at all, and whether it is still
    // stored. From turn 41 each turn adds a memory (and every other turn a
    // world fact), so the lists fill and the caps choose, as in a campaign
    // whose model keeps proposing facts. The fixture's own details are
    // planted in turns 0 to 9.
    final script = LongCampaign.fromScript(
      _script(base, turns: turns, filler: true),
    );
    final probes = script.probes;
    final timeline = <String, List<_Seen>>{for (final p in probes) p.id: []};
    await replay(
      script,
      afterTurn: (turn, database) async {
        if (turn == 0) return;
        final prompt = LastPrompt.of(await script.nextPrompt(database));
        final scene = _layer(prompt, 'scene');
        final stored = jsonEncode({
          for (final entry in database.tables.entries)
            if (!{'turns', 'snapshots', 'recaps'}.contains(entry.key))
              entry.key: entry.value.values.toList(),
        });
        for (final probe in probes) {
          if (turn < probe.introducedTurn) continue;
          timeline[probe.id]!.add(
            _Seen(
              turn: turn,
              where: _whereInPrompt(prompt, scene, probe.needle),
              stored:
                  stored.contains(probe.needle) ||
                  probe.kind == 'event' && probe.introducedTurn <= turn,
              listSize: _listSize(scene, probe.kind),
            ),
          );
        }
      },
    );

    final rows = <List<Object>>[];
    final detail = <String>[];
    for (final probe in probes) {
      final seen = timeline[probe.id]!;
      if (seen.isEmpty) continue;
      final present = [
        for (final s in seen)
          if (s.where != _absent) s,
      ];
      final first = present.isEmpty ? null : present.first;
      final lastPresent = present.isEmpty ? null : present.last;
      final leftAfter = lastPresent != null && lastPresent.turn < turns
          ? lastPresent.turn
          : null;
      final atEnd = seen.last;
      String cause;
      if (probe.hidden) {
        cause = 'director only';
      } else if (first == null) {
        cause = atEnd.stored
            ? 'stored, never in the prompt'
            : 'never stored (not proposed)';
      } else if (leftAfter != null) {
        final next = seen.firstWhere((s) => s.turn == leftAfter + 1);
        cause = !next.stored
            ? 'dropped from the store'
            : lastPresent!.where == 'Recent turns'
            ? 'left the recent turns; the recap did not keep it'
            : lastPresent.where == 'Story so far'
            ? 'the recap was rewritten without it'
            : 'pushed out of its list (${lastPresent.listSize} listed '
                  'before, cap ${_capFor(probe.kind)})';
      } else {
        cause = 'kept to the end';
      }
      rows.add([
        probe.id,
        probe.kind,
        probe.introducedTurn,
        first == null ? '-' : '${first.turn} (${first.where})',
        leftAfter == null ? '-' : 'after turn $leftAfter',
        atEnd.where,
        atEnd.stored ? 'yes' : 'no',
        cause,
      ]);
      final path = <String>[];
      for (final s in seen) {
        if (path.isEmpty || !path.last.endsWith(s.where)) {
          path.add('T${s.turn} ${s.where}');
        }
      }
      detail.add('- `${probe.id}`: ${path.join(' -> ')}');
    }
    final everKept = rows.where((r) => r[3] != '-').length;
    report
      ..writeln('## 8. Memory loss: where each early detail leaves the prompt')
      ..writeln()
      ..writeln(
        'Each of the fixture\'s planted details, looked for in the next '
        'prompt after every turn up to turn $turns. Turns past 40 add a '
        'new memory each turn and a new world fact every other turn '
        '(filler with its own words), so the lists fill and the caps '
        'choose. "At turn $turns" and "First/Last in prompt" say which '
        'part of the prompt holds the detail: a list of the scene layer, '
        'the recap ("Story so far") or the recent turns. "Still stored" is '
        'whether the campaign still has it. This is a replay: the '
        'narration is scripted, so the recap is the scripted one, not a '
        'model\'s. The caps are $maxPinnedFacts pinned facts, '
        '$maxFactsInPrompt of each other kind and $maxKnownPlacesInPrompt places.',
      )
      ..writeln()
      ..writeln(
        _table([
          'Detail',
          'Kind',
          'Planted (turn)',
          'First in prompt',
          'Last in prompt',
          'At turn $turns',
          'Still stored',
          'What happened',
        ], rows),
      )
      ..writeln()
      ..writeln(
        '$everKept of ${rows.length} details were in the prompt at some '
        'turn. Where each one was, turn by turn:',
      )
      ..writeln()
      ..writeln(detail.join('\n'))
      ..writeln();
    // The planted details must be seen at least once, or the check is blind.
    expect(everKept, greaterThan(0));
  }, timeout: const Timeout(Duration(minutes: 40)));

  test('settings: what each adds to the prompt', () async {
    // Item 7. Each variant replays the 40-turn fixture with one thing
    // changed and compares turn 41's prompt with the unchanged one.
    final variants =
        <
          String,
          ({
            Map<String, dynamic> Function(Map<String, dynamic>)? campaign,
            DeviceTurnEngine Function(LocalTurnStore)? engine,
          })
        >{
          'Unchanged fixture (narrative, NPC rules, starting prompts)': (
            campaign: null,
            engine: null,
          ),
          'NPC behaviour rules off': (
            campaign: null,
            engine: (store) =>
                DeviceTurnEngine(store, env: FixtureEnv(), npcRules: false),
          ),
          'Starting prompts off': (
            campaign: null,
            engine: (store) =>
                DeviceTurnEngine(store, env: FixtureEnv(), dealPrompts: false),
          ),
          'Play style D&D 5e (dice checks) instead of narrative': (
            campaign: (row) => row..remove('play_style'),
            engine: null,
          ),
          'Content limits stored (fade to black)': (
            campaign: (row) => row
              ..['content_limits'] = {
                'romance': true,
                'explicitness': 'fade_to_black',
              },
            engine: null,
          ),
          for (final style in HeatStyle.values)
            'Explicit mode on, heat style $style': (
              campaign: (row) =>
                  row..['content_limits'] = {'explicit_mode': true},
              engine: (store) => DeviceTurnEngine(
                store,
                env: FixtureEnv(),
                explicitModeAllowed: true,
                heatStyle: style,
              ),
            ),
        };
    LastPrompt? unchanged;
    final rows = <List<Object>>[];
    for (final MapEntry(key: name, value: variant) in variants.entries) {
      final script = LongCampaign.fromScript(
        _script(base, turns: 40, campaign: variant.campaign),
      );
      final database = MemoryDatabase();
      await script.playInto(database, engineFor: variant.engine);
      final prompt = LastPrompt.of(await script.nextPrompt(database));
      unchanged ??= prompt;
      rows.add([
        name,
        prompt.messages.first.tokens,
        prompt.tokens,
        _signed(prompt.tokens - unchanged.tokens),
        _layerDeltas(unchanged, prompt),
      ]);
    }
    report
      ..writeln('## 7. What each setting adds')
      ..writeln()
      ..writeln(
        'Turn 41 of the 40-turn fixture with one setting changed. The '
        'campaign\'s own text (story tone, world rules, custom '
        'instructions, house rules) is the player\'s and costs about one '
        'token per $charsPerToken characters, so it is not listed. A '
        'game master story has its own script '
        '(`fixtures/campaigns/game-master`) and is not compared here.',
      )
      ..writeln()
      ..writeln(
        _table([
          'Setting',
          'System tokens',
          'Prompt tokens',
          'Change',
          'By layer',
        ], rows),
      )
      ..writeln();
  }, timeout: const Timeout(Duration(minutes: 20)));

  tearDownAll(() {
    final out = Directory(
      Platform.environment['AZERPG_MEASURE_OUT'] ??
          '../thoughts/shared/playtests',
    )..createSync(recursive: true);
    final label =
        Platform.environment['AZERPG_MEASURE_LABEL'] ?? '985-token-usage';
    final date = DateTime.now().toIso8601String().substring(0, 10);
    final file = File('${out.path}/$date-$label.md');
    final head = StringBuffer()
      ..writeln('# Token usage of the long campaign (#985)')
      ..writeln()
      ..writeln(
        'Written by `client/tool/measure/token_usage_test.dart`. No model '
        'was called. Limits in the engine: history $historyTurnLimit turns '
        'within $appHistoryTokenBudget tokens; story summary every '
        '$storySummaryInterval turns, input up to $storySummaryInputBudget, '
        'output up to $storySummaryOutputTokens tokens.',
      )
      ..writeln();
    file.writeAsStringSync('$head$report');
    print('Report written to ${file.path}');
  });
}

String _layer(LastPrompt prompt, String name) => [
  for (final message in prompt.messages)
    for (final layer in message.layers)
      if (layer.name == name) layer.content,
].join('\n');

/// Hidden speaker tags are not in the shown history (#895); the tags are
/// `[[...]]`-shaped, so take the text as the reader sees it.
String _stripTags(String narration) =>
    narration.replaceAll(RegExp(r'\[\[[^\]]*\]\]'), '');

int _avgReplyTokens(Map<String, dynamic> script) {
  final turns = (script['turns'] as List).cast<Map<String, dynamic>>();
  final total = turns.fold<int>(
    0,
    (sum, t) =>
        sum +
        estimateTokens(
          (t['reply'] as Map<String, dynamic>)['narration'] as String,
        ),
  );
  return total ~/ turns.length;
}

List<Object> _costRow(String part, num tokens, int turns, num whole) => [
  part,
  tokens.round(),
  (tokens / turns).round(),
  _pct(tokens, whole),
];

/// The layers whose size differs between [a] and [b], as "name +n".
String _layerDeltas(LastPrompt a, LastPrompt b) {
  Map<String, int> sizes(LastPrompt p) => {
    for (final message in p.messages)
      for (final layer in message.layers) layer.name ?? 'text': layer.tokens,
  };
  final x = sizes(a);
  final y = sizes(b);
  final changes = [
    for (final name in {...x.keys, ...y.keys})
      if ((y[name] ?? 0) != (x[name] ?? 0))
        '$name ${_signed((y[name] ?? 0) - (x[name] ?? 0))}',
  ];
  return changes.isEmpty ? '-' : changes.join(', ');
}

/// The lists of the scene layer, in the order the engine writes them, with
/// the name each is reported under.
const _sceneHeadings = [
  ('Pinned facts:', 'Pinned facts'),
  ('Known memories:', 'Memories'),
  ('Known relationships:', 'Relationships'),
  ('Known world facts:', 'World facts'),
  ('Current place:', 'Current place'),
  ('Known places:', 'Places'),
];

/// The scene layer's tokens by list; the text before the first list (the
/// cast) and any other text is "Cast and other text".
Map<String, int> _sceneSections(String scene) {
  final totals = <String, int>{};
  var name = 'Cast and other text';
  final buffer = <String>[];
  void flush() {
    if (buffer.isEmpty) return;
    totals[name] = (totals[name] ?? 0) + estimateTokens(buffer.join('\n'));
    buffer.clear();
  }

  for (final line in scene.split('\n')) {
    final heading = _sceneHeadings
        .where((h) => line.startsWith(h.$1))
        .firstOrNull;
    if (heading != null) {
      flush();
      name = heading.$2;
    }
    buffer.add(line);
  }
  flush();
  return totals;
}

const _absent = 'not in the prompt';

/// One turn's look at one planted detail.
class _Seen {
  _Seen({
    required this.turn,
    required this.where,
    required this.stored,
    required this.listSize,
  });

  final int turn;
  final String where;
  final bool stored;

  /// How many entries the detail's list held in the prompt that turn.
  final int listSize;
}

/// Where in [prompt] the [needle] is: the scene layer's list that holds
/// it, the recap, the recent turns or another layer; or [_absent].
String _whereInPrompt(LastPrompt prompt, String scene, String needle) {
  if (scene.contains(needle)) {
    var list = 'Scene (cast and other text)';
    for (final line in scene.split('\n')) {
      final heading = _sceneHeadings
          .where((h) => line.startsWith(h.$1))
          .firstOrNull;
      if (heading != null) list = heading.$2;
      if (line.contains(needle)) return list;
    }
  }
  for (final name in ['Story so far', 'Recent turns']) {
    if (_layer(prompt, name).contains(needle)) return name;
  }
  final elsewhere = [
    for (final message in prompt.messages)
      for (final layer in message.layers)
        if (layer.content.contains(needle)) layer.name ?? 'text',
  ];
  return elsewhere.isEmpty ? _absent : elsewhere.first;
}

/// How many entries the scene layer lists for a detail of [kind].
int _listSize(String scene, String kind) {
  final heading = switch (kind) {
    'memory' => 'Known memories:',
    'relationship' => 'Known relationships:',
    'world_fact' => 'Known world facts:',
    'known_place' => 'Known places:',
    _ => null,
  };
  if (heading == null) return 0;
  var inList = false;
  var count = 0;
  for (final line in scene.split('\n')) {
    if (line.startsWith(heading)) {
      inList = true;
      continue;
    }
    if (inList) {
      if (line.startsWith('- ')) {
        count++;
      } else {
        break;
      }
    }
  }
  return count;
}

/// The cap on the list a detail of [kind] is listed in.
String _capFor(String kind) => switch (kind) {
  'known_place' => '$maxKnownPlacesInPrompt',
  'memory' || 'relationship' || 'world_fact' => '$maxFactsInPrompt',
  _ => 'none',
};
