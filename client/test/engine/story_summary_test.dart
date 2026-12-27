// The story summary of a long campaign (#475): when one is due, the
// request, reading the reply, and the history that uses it.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

final campaign = Campaign.validate({
  'id': 'c',
  'title': 'Ash Coast',
  'premise': 'A storm is coming.',
  'user_character_id': 'u',
  'primary_npc_id': 'n',
});

Turn turn(int number, {String? narration, String? input}) => Turn.validate({
  'id': 'turn-$number',
  'campaign_id': 'c',
  'player_input': input ?? 'Action $number',
  'narration': narration ?? 'Result $number.',
});

List<Turn> turns(int count, {String Function(int)? narration}) => [
  for (var n = 0; n < count; n++) turn(n, narration: narration?.call(n)),
];

List<String> ids(List<Turn>? turns) => [for (final turn in turns!) turn.id];

/// The turns list in a request's user message.
List<dynamic> sent(String text) =>
    jsonDecode(text.substring(text.indexOf('\n[') + 1)) as List<dynamic>;

void main() {
  group('a summary is due', () {
    test('once ten turns outside the latest eight are uncovered', () {
      expect(storySummaryBatch(turns(17)), isNull);
      expect(ids(storySummaryBatch(turns(18))), [
        for (var n = 0; n <= 9; n++) 'turn-$n',
      ]);
    });

    test('again ten turns after the last covered one', () {
      expect(storySummaryBatch(turns(27), coveredThroughId: 'turn-9'), isNull);
      expect(ids(storySummaryBatch(turns(28), coveredThroughId: 'turn-9')), [
        for (var n = 10; n <= 19; n++) 'turn-$n',
      ]);
    });

    test('from the first turn when the covered turn is unknown', () {
      expect(ids(storySummaryBatch(turns(18), coveredThroughId: 'gone')), [
        for (var n = 0; n <= 9; n++) 'turn-$n',
      ]);
    });

    test('with the oldest turns that fit the input budget, at least one', () {
      final long = turns(48, narration: (n) => '$n ${'x' * 1990}');
      final batch = storySummaryBatch(long)!;
      expect(batch.length, inInclusiveRange(1, 39));
      expect(batch.first.id, 'turn-0');
      expect(batch.length, lessThan(40));
      final huge = turns(18, narration: (n) => 'x' * 2000);
      expect(storySummaryBatch(huge), isNotEmpty);
    });

    test('respects the turn limit', () {
      expect(storySummaryBatch(turns(14), turnLimit: 4), hasLength(10));
      expect(storySummaryBatch(turns(13), turnLimit: 4), isNull);
    });
  });

  group('a summary is due sooner when the prompt leaves turns out', () {
    test('and runs up to the latest turn', () {
      expect(ids(storySummaryBatch(turns(5), missing: true)), [
        for (var n = 0; n <= 4; n++) 'turn-$n',
      ]);
      expect(
        ids(
          storySummaryBatch(
            turns(8),
            coveredThroughId: 'turn-3',
            missing: true,
          ),
        ),
        ['turn-4', 'turn-5', 'turn-6', 'turn-7'],
      );
    });

    test('but not when every turn is covered', () {
      expect(
        storySummaryBatch(turns(5), coveredThroughId: 'turn-4', missing: true),
        isNull,
      );
      expect(storySummaryBatch(const [], missing: true), isNull);
    });

    test('so long turns are always quoted or summarized', () {
      // About as long as Opus 5.6's (#1298).
      for (final length in [400, 1000, 1800, 3000, 8000]) {
        final all = turns(40, narration: (n) => '<$n> ${'w' * length}.');
        StorySummary? summary;
        var asked = 0;
        for (var played = 1; played < all.length; played++) {
          final history = all.sublist(0, played);
          final missing = TurnHistory.fromTurns(
            campaign,
            history,
            budget: appHistoryTokenBudget,
            summary: summary,
          ).missing;
          final batch = storySummaryBatch(
            history,
            coveredThroughId: summary?.throughTurnId,
            missing: missing,
          );
          if (batch != null) {
            asked++;
            summary = StorySummary('S' * 2400, throughTurnId: batch.last.id);
          }
          final next = TurnHistory.fromTurns(
            campaign,
            history,
            budget: appHistoryTokenBudget,
            summary: summary,
          );
          expect(next.missing, isFalse, reason: '$length, after $played');
          // The latest turn is always there, even when it is cut.
          expect(next.recent, isNotEmpty);
        }
        expect(asked, lessThanOrEqualTo(20), reason: '$length');
      }
    });
  });

  group('the request', () {
    final batch = [
      (number: 0, turn: turn(0, narration: 'x' * 3000, input: 'Begin')),
      (number: 1, turn: turn(1)),
    ];

    test('is a system and a user message, the turns as JSON', () {
      final messages = storySummaryMessages(
        campaignTitle: 'Ash Coast',
        playerName: 'Ari',
        previous: '',
        turns: batch,
      );
      expect([for (final m in messages) m.role], ['system', 'user']);
      expect(messages.first.content, contains('"Ash Coast"'));
      expect(messages.first.content, contains('character is Ari'));
      expect(messages.first.content, contains('at most 400 words'));
      expect(
        messages.last.content,
        startsWith('The current summary:\n(none yet)\n\n'),
      );
      final items = sent(messages.last.content);
      expect(items.first['turn'], 0);
      expect(items.first['player'], 'Begin');
      expect(
        (items.first['narration'] as String).length,
        journalSummaryMaxLength,
      );
      expect(items.last, {
        'turn': 1,
        'player': 'Action 1',
        'narration': 'Result 1.',
      });
    });

    test('holds the previous summary', () {
      final messages = storySummaryMessages(
        campaignTitle: 'Ash Coast',
        playerName: 'Ari',
        previous: 'Ari came ashore.',
        turns: batch,
      );
      expect(
        messages.last.content,
        startsWith('The current summary:\nAri came ashore.\n\n'),
      );
    });
  });

  group('the reply', () {
    test('is plain text', () {
      expect(readStorySummary('  Ari came ashore.\n'), 'Ari came ashore.');
    });

    test('loses a code fence and a label', () {
      expect(
        readStorySummary('```text\nSummary:\nAri came ashore.\n```'),
        'Ari came ashore.',
      );
      expect(
        readStorySummary('**Story summary:**\nAri came ashore.'),
        'Ari came ashore.',
      );
    });

    test('loses lines that are only a heading', () {
      expect(
        readStorySummary('[Story so far]\nAri came ashore.\n[Recent]\nThen'),
        'Ari came ashore.\nThen',
      );
    });

    test('holds no summary when empty or JSON', () {
      expect(readStorySummary('   '), isNull);
      expect(readStorySummary('Summary:'), isNull);
      expect(readStorySummary('{"narration": "A bell."}'), isNull);
      expect(readStorySummary('```json\n["a"]\n```'), isNull);
    });

    test('is cut at a word when too long', () {
      final text = readStorySummary(List.filled(800, 'word').join(' '))!;
      expect(text.length, lessThanOrEqualTo(storySummaryMaxLength));
      expect(text, endsWith('word…'));
      final solid = readStorySummary('x' * 3000)!;
      expect(solid.length, storySummaryMaxLength);
      expect(solid, endsWith('…'));
    });
  });

  group('the history', () {
    String entry(Turn turn) =>
        'Player: ${turn.playerInput}\nNarrator: ${turn.narration}';

    test('without a usable summary is as before', () {
      final all = turns(20);
      final plain = TurnHistory.fromTurns(campaign, all);
      final unknown = TurnHistory.fromTurns(
        campaign,
        all,
        summary: const StorySummary('Ari came.', throughTurnId: 'gone'),
      );
      final empty = TurnHistory.fromTurns(
        campaign,
        all,
        summary: const StorySummary('  ', throughTurnId: 'turn-3'),
      );
      expect(unknown.text, plain.text);
      expect(empty.text, plain.text);
    });

    test('starts with the summary, then the turns it does not cover', () {
      final all = turns(20);
      final history = TurnHistory.fromTurns(
        campaign,
        all,
        summary: const StorySummary(
          'Ari came ashore.',
          throughTurnId: 'turn-9',
        ),
      );
      expect(history.recent, hasLength(historyTurnLimit));
      expect(
        history.recap,
        '${storySummaryLabel(10)}\nAri came ashore.\n\nResult 10. Result 11.',
      );
      expect(
        history.text,
        startsWith('[Story so far]\nSummary of the story up to 10 turns ago.'),
      );
    });

    test('keeps the summary whole when recent turns are long', () {
      final all = turns(20, narration: (n) => '$n ${'y' * 1600}');
      final summary = 'S ${'z' * 2000}';
      final history = TurnHistory.fromTurns(
        campaign,
        all,
        summary: StorySummary(summary, throughTurnId: 'turn-9'),
      );
      expect(history.recap, startsWith('${storySummaryLabel(10)}\n$summary'));
      final recentTokens = history.recent
          .map(estimateTokens)
          .fold<int>(0, (sum, tokens) => sum + tokens);
      expect(
        recentTokens,
        lessThanOrEqualTo(historyTokenBudget - estimateTokens(summary)),
      );
      // Without the summary, the recent turns take more of the budget.
      final plain = TurnHistory.fromTurns(campaign, all);
      expect(plain.recent.length, greaterThan(history.recent.length));
      expect(history.recent.last, entry(all.last));
    });

    test('keeps the end of the uncovered narration', () {
      final all = turns(
        22,
        narration: (n) => n < 14 ? '$n ${'w' * 1600}.' : 'R$n.',
      );
      final history = TurnHistory.fromTurns(
        campaign,
        all,
        summary: const StorySummary(
          'Ari came ashore.',
          throughTurnId: 'turn-3',
        ),
      );
      expect(
        history.recap,
        startsWith('${storySummaryLabel(18)}\nAri came ashore.\n\n…'),
      );
      expect(history.missing, isTrue);
      expect(history.recap, endsWith('w.'));
      expect(
        estimateTokens(history.text),
        lessThanOrEqualTo(historyTokenBudget + 20),
      );
    });

    test('has no uncovered part when the summary reaches the recent turns', () {
      final all = turns(12);
      final history = TurnHistory.fromTurns(
        campaign,
        all,
        summary: const StorySummary(
          'Ari came ashore.',
          throughTurnId: 'turn-6',
        ),
      );
      expect(history.recap, '${storySummaryLabel(5)}\nAri came ashore.');
      expect(history.missing, isFalse);
      expect(history.recent, hasLength(historyTurnLimit));
    });

    test('cuts a summary stored by hand that is over the budget', () {
      final history = TurnHistory.fromTurns(
        campaign,
        turns(10),
        budget: 100,
        summary: StorySummary('v' * 5000, throughTurnId: 'turn-1'),
      );
      expect(history.recap, endsWith('…'));
      expect(history.recap.length, lessThanOrEqualTo(400));
    });
  });

  group('the wait after failed attempts (#500)', () {
    test('is 1, 2, 4, then 8 turns, and none before a failure', () {
      expect(
        [for (var n = 0; n <= 7; n++) storySummaryRetryWait(n)],
        [0, 1, 2, 4, 8, 8, 8, 8],
      );
      expect(storySummaryRetryWait(1000), storySummaryMaxRetryWait);
    });

    test('holds a due summary until enough turns have passed', () {
      bool waiting(int failures, int latest) => storySummaryWaiting(
        failures: failures,
        lastAttemptSequence: 20,
        latestSequence: latest,
      );

      expect(waiting(0, 20), isFalse, reason: 'no failure');
      expect(waiting(1, 20), isTrue, reason: 'the same turn');
      expect(waiting(1, 21), isFalse);
      expect(waiting(2, 21), isTrue);
      expect(waiting(2, 22), isFalse);
      expect(waiting(3, 23), isTrue);
      expect(waiting(3, 24), isFalse);
      expect(waiting(4, 27), isTrue);
      expect(waiting(4, 28), isFalse);
      expect(waiting(9, 27), isTrue);
      expect(waiting(9, 28), isFalse);
    });
  });
}
