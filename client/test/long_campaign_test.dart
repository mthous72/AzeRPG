// The long fixture campaign's next prompt against its baseline (#471, epic
// #476). To record a change on purpose, rewrite the baseline and commit the
// diff with the PR. The baseline also records, for each recall question
// (#488), where its answer sits in that question's own turn-41 prompt.
// To rewrite it:
//
//   UPDATE_LONG_CAMPAIGN=1 flutter test test/long_campaign_test.dart
//   (PowerShell: $env:UPDATE_LONG_CAMPAIGN='1'; flutter test test/long_campaign_test.dart; Remove-Item Env:UPDATE_LONG_CAMPAIGN)
//
// That leaves the bundle, long-campaign.azerpg.json, as it is (#1246); set
// UPDATE_LONG_CAMPAIGN_BUNDLE=1 as well to rewrite it.
//
// See fixtures/campaigns/README.md.
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart'
    show
        ContextAssembly,
        estimateTokens,
        hiddenFactsHeading,
        hiddenPinnedFactsHeading,
        npcPrivateNotesHeading,
        pinnedFactsHeading,
        readStorySummary,
        searchedMemoryHeading;
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/portable/campaign_porter.dart';
import 'package:azerpg_client/services/turns/last_prompt.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_storage.dart';
import 'support/long_campaign.dart';
import 'support/memory_database.dart';

const _changed =
    "The long campaign's next prompt changed. If this is "
    'intended, rewrite the baseline with UPDATE_LONG_CAMPAIGN=1 (see the top '
    'of this file) and record the probe and token changes in the PR.';

/// Where the generated files go.
File _file(String name) => File('${LongCampaign.directory.path}/$name');

/// The text of everything the replay stored that a probe may name: the
/// campaign facts, the places and each turn's narration. Not the replies'
/// proposals, so a needle must match what the engine kept.
String _stored(MemoryDatabase database) => [
  for (final MapEntry(key: table, value: rows) in database.tables.entries)
    if (table != 'turns' && table != 'snapshots') jsonEncode(rows),
  for (final row in database.tables['turns']!.values)
    row['narration'] as String,
].join('\n');

/// The prompt's sizes and where each probe is in it, as the baseline
/// records them.
Map<String, Object?> _summary(
  LongCampaign campaign,
  LastPrompt prompt, {
  required Map<String, Object?> recall,
  required List<SummaryRequest> storySummaries,
}) => {
  'next_action': campaign.nextAction,
  'total_tokens': prompt.tokens,
  'messages': [
    for (final message in prompt.messages)
      {
        'role': message.role,
        'tokens': message.tokens,
        'layers': [
          for (final layer in message.layers)
            {'name': layer.name ?? 'text', 'tokens': layer.tokens},
        ],
      },
  ],
  'probes': {
    for (final probe in campaign.probes) probe.id: _where(prompt, probe),
  },
  'recall': recall,
  // The pinned facts the prompt sends (#487): which probes, and the
  // tokens of each section.
  'pinned': {
    'visible': _pinned(campaign, prompt, pinnedFactsHeading),
    'hidden': _pinned(campaign, prompt, hiddenPinnedFactsHeading),
  },
  // The hidden facts the turn names, lore or not (#474, #522): which
  // probes, and the tokens of the section.
  'hidden_facts': _pinned(campaign, prompt, hiddenFactsHeading),
  // The primary NPC's private notes (#522): which probes, and the
  // tokens of the section.
  'private_notes': _pinned(campaign, prompt, npcPrivateNotesHeading),
  // The scripted story summary requests (#475) and their size.
  'story_summaries': [for (final request in storySummaries) request.toJson()],
};

/// The lines under [heading] in [prompt] (#487): the heading's line and
/// the `- ` lines that follow it, or '' when no layer has it.
String _pinnedSection(LastPrompt prompt, String heading) {
  for (final message in prompt.messages) {
    for (final layer in message.layers) {
      final lines = layer.content.split('\n');
      final start = lines.indexOf(heading);
      if (start < 0) continue;
      return [
        heading,
        for (final line
            in lines.skip(start + 1).takeWhile((line) => line.startsWith('- ')))
          line,
      ].join('\n');
    }
  }
  return '';
}

/// The probes whose needle is in [prompt]'s section under [heading], and
/// that section's tokens.
Map<String, Object?> _pinned(
  LongCampaign campaign,
  LastPrompt prompt,
  String heading,
) {
  final section = _pinnedSection(prompt, heading);
  return {
    'probes': [
      for (final probe in campaign.probes)
        if (section.contains(probe.needle)) probe.id,
    ],
    'tokens': section.isEmpty ? 0 : estimateTokens(section),
  };
}

/// The first message and layer of [prompt] that holds [probe]'s needle.
Map<String, Object?> _where(LastPrompt prompt, Probe probe) {
  for (final (index, message) in prompt.messages.indexed) {
    for (final layer in message.layers) {
      if (layer.content.contains(probe.needle)) {
        return {
          'in_prompt': true,
          'message': index,
          'layer': layer.name ?? 'text',
        };
      }
    }
  }
  return {'in_prompt': false};
}

/// A fresh replay of [campaign].
Future<MemoryDatabase> _played(LongCampaign campaign) async {
  final database = MemoryDatabase();
  await campaign.playInto(database);
  return database;
}

/// Each recall question's own turn-41 prompt, built on a fresh replay so
/// the questions cannot affect each other: where its probe's needle is.
Future<Map<String, Object?>> _recall(LongCampaign campaign) async {
  final probeById = {for (final probe in campaign.probes) probe.id: probe};
  final recall = <String, Object?>{};
  for (final question in campaign.recall) {
    final prompt = LastPrompt.of(
      await campaign.nextPrompt(
        await _played(campaign),
        action: question.question,
      ),
    );
    final storySoFar = _storySoFar(prompt);
    recall[question.probe] = {
      'question': question.question,
      ..._where(prompt, probeById[question.probe]!),
      'total_tokens': prompt.tokens,
      // A paraphrase, such as a story summary's (#475), cannot match a
      // needle; its keywords show what reached the prompt.
      'story_so_far_keywords': [
        for (final keyword in question.keywords)
          if (_hasWord(storySoFar, keyword)) keyword,
      ],
    };
  }
  return recall;
}

/// The text of [prompt]'s `Story so far` layer, or "" when it has none.
String _storySoFar(LastPrompt prompt) => [
  for (final message in prompt.messages)
    for (final layer in message.layers)
      if (layer.name == 'Story so far') layer.content,
].join('\n');

/// Whether [word] is in [text] as a whole word, ignoring case.
bool _hasWord(String text, String word) =>
    RegExp('\\b${RegExp.escape(word)}\\b', caseSensitive: false).hasMatch(text);

int _layerTokens(LastPrompt prompt, String name) => [
  for (final message in prompt.messages)
    for (final layer in message.layers)
      if (layer.name == name) layer.tokens,
].fold(0, (sum, tokens) => sum + tokens);

void main() {
  useIsolatedAppStorage();
  final campaign = LongCampaign.load();

  Future<MemoryDatabase> played() => _played(campaign);

  test('the script replays with every proposal accepted', () async {
    expect(campaign.turns, hasLength(40));
    final database = await played();

    final turns = await LocalTurnStore(
      database,
      recapLabel: 'Recap',
    ).listTurns(campaign.id);
    expect(turns, hasLength(41), reason: 'the opening and 40 turns');
    final stored = _stored(database);
    for (final probe in campaign.probes) {
      expect(
        stored,
        contains(probe.needle),
        reason: '${probe.id} must name what the engine stored',
      );
    }
  });

  test('every recall question names a probe and not its answer', () {
    expect(campaign.recall, hasLength(6));
    final probeById = {for (final probe in campaign.probes) probe.id: probe};
    for (final question in campaign.recall) {
      final probe = probeById[question.probe];
      expect(probe, isNotNull, reason: question.probe);
      expect(
        question.question,
        isNot(contains(probe!.needle)),
        reason: question.probe,
      );
      expect(question.keywords, isNotEmpty, reason: question.probe);
      for (final keyword in question.keywords) {
        expect(
          _hasWord(question.question, keyword),
          isFalse,
          reason: '${question.probe}: "$keyword" is in its question',
        );
      }
    }
  });

  test('the story summary through turn 29 opens the story so far', () async {
    final database = await played();

    expect(
      [for (final r in campaign.summaryRequests(database)) r.throughTurn],
      [9, 19, 29],
    );
    final stored = await EngineStateStore(database).storySummary(campaign.id);
    expect(stored?.throughSequence, 30);
    expect(stored?.throughTurnId, campaign.turnId(29));
    final prompt = LastPrompt.of(await campaign.nextPrompt(database));
    final storySoFar = _storySoFar(prompt);
    expect(storySoFar, startsWith('Summary of the story up to '));
    expect(storySoFar, contains(':\n${stored!.summary}'));
    // The scripted reply in a code fence is read without it.
    expect(
      readStorySummary(campaign.storySummaries[19]!),
      isNot(contains('```')),
    );
  });

  test('the next prompt is deterministic', () async {
    final first = await campaign.nextPrompt(await played());
    final second = await campaign.nextPrompt(await played());

    expect(second.text, first.text);
  });

  test('hidden items never reach a player-visible message', () async {
    final prompt = await campaign.nextPrompt(await played());

    final hidden = [
      for (final probe in campaign.probes)
        if (probe.hidden) probe,
    ];
    expect(hidden, isNotEmpty);
    for (final probe in hidden) {
      for (final message in prompt.messages) {
        if (message.role != 'user') continue;
        expect(
          message.content,
          isNot(contains(probe.needle)),
          reason: probe.id,
        );
      }
    }
  });

  test('pinned facts are in the next prompt (#487)', () async {
    final prompt = LastPrompt.of(await campaign.nextPrompt(await played()));
    String layer(String name) => [
      for (final message in prompt.messages)
        for (final layer in message.layers)
          if (layer.name == name) layer.content,
    ].join('\n');
    final probeById = {for (final probe in campaign.probes) probe.id: probe};

    final visible = _pinnedSection(prompt, pinnedFactsHeading);
    expect(layer('scene'), contains(visible));
    for (final id in ['ari-promise', 'edrin-secret']) {
      expect(visible, contains(probeById[id]!.needle), reason: id);
    }
    final hidden = _pinnedSection(prompt, hiddenPinnedFactsHeading);
    // Per-turn engine text, after the fixed text (#532).
    expect(layer(ContextAssembly.turnHeading), contains(hidden));
    expect(hidden, contains(probeById['keeper-tide']!.needle));
    expect(visible, isNot(contains(probeById['keeper-tide']!.needle)));
  });

  test('the search brings back an old turn by the words of the action '
      '(#998)', () async {
    final database = await played();
    final probe = campaign.probes.singleWhere((p) => p.id == 'maren-arrives');

    String sceneOf(LastPrompt prompt) => [
      for (final message in prompt.messages)
        for (final layer in message.layers)
          if (layer.name == 'scene') layer.content,
    ].join('\n');

    // An action with nothing to match adds no section.
    final quiet = sceneOf(
      LastPrompt.of(await campaign.nextPrompt(database, action: 'I wait.')),
    );
    expect(quiet, isNot(contains(searchedMemoryHeading)));

    // A turn's narration no fact holds comes back when the action asks.
    final asked = sceneOf(
      LastPrompt.of(
        await campaign.nextPrompt(
          database,
          action: 'I remember how the smuggler stepped out of the fog.',
        ),
      ),
    );
    expect(asked, contains(searchedMemoryHeading));
    expect(
      asked.substring(asked.indexOf(searchedMemoryHeading)),
      contains('stepped out of the fog'),
    );
    expect(probe.hidden, isFalse);
  });

  test('lore comes through when its keywords come up (#474)', () async {
    final probe = campaign.probes.singleWhere(
      (probe) => probe.id == 'maren-lore',
    );
    expect(probe.hidden, isTrue);
    final question = campaign.recall.singleWhere(
      (question) => question.probe == 'maren-debt',
    );
    for (final action in [campaign.nextAction, question.question]) {
      expect(action, contains('Maren'));
      final prompt = LastPrompt.of(
        await campaign.nextPrompt(await played(), action: action),
      );
      expect(_where(prompt, probe), {
        'in_prompt': true,
        'message': 0,
        'layer': ContextAssembly.turnHeading,
      }, reason: action);
      expect(
        _pinnedSection(prompt, hiddenFactsHeading),
        contains(probe.needle),
        reason: action,
      );
    }
  });

  test('the memory breakdown finds the next prompt\'s facts (#985)', () async {
    final prompt = LastPrompt.of(await campaign.nextPrompt(await played()));

    final memory = prompt.memory;
    final byLabel = {for (final part in memory.parts) part.label: part.tokens};
    // Visible lists the scene sends, and the hidden facts of the engine's
    // per-turn layer (the fixture has all of them).
    for (final label in [
      'Pinned facts',
      'Memories',
      'Relationships',
      'World facts',
      'Director-only facts',
      'Story so far',
    ]) {
      expect(byLabel[label], greaterThan(0), reason: label);
    }
    expect(byLabel['Story so far'], _layerTokens(prompt, 'Story so far'));
    expect(memory.tokens, lessThan(prompt.tokens));
  });

  test('the next prompt matches the baseline', () async {
    final database = await played();
    final prompt = LastPrompt.of(await campaign.nextPrompt(database));
    final actual = _summary(
      campaign,
      prompt,
      recall: await _recall(campaign),
      storySummaries: campaign.summaryRequests(database),
    );

    if (Platform.environment['UPDATE_LONG_CAMPAIGN']?.isNotEmpty ?? false) {
      await _file('baseline.json').writeAsString(
        '${const JsonEncoder.withIndent('  ').convert(actual)}\n',
      );
      await _file('next-prompt.txt').writeAsString('${prompt.text}\n');
      // The bundle is the one written before #552, with a snapshot of every
      // turn, which `campaign_export_size_test.dart` imports; an export
      // today keeps only the latest. A prompt change does not change it,
      // so it is rewritten only when asked for by name (#1246).
      if (Platform.environment['UPDATE_LONG_CAMPAIGN_BUNDLE']?.isNotEmpty ??
          false) {
        var ids = 0;
        final bundle = await CampaignPorter(
          database,
          clock: () => DateTime.utc(2026, 1, 2),
          newId: () => 'bundle-${++ids}',
        ).export([campaign.id]);
        await _file('long-campaign.azerpg.json').writeAsBytes(bundle);
      }
      markTestSkipped('Baseline rewritten in ${LongCampaign.directory.path}');
      return;
    }

    expect(
      actual,
      jsonDecode(await _file('baseline.json').readAsString()),
      reason: _changed,
    );
    final text = (await _file(
      'next-prompt.txt',
    ).readAsString()).replaceAll('\r\n', '\n');
    expect(
      prompt.text,
      text.endsWith('\n') ? text.substring(0, text.length - 1) : text,
      reason: _changed,
    );
  });
}
