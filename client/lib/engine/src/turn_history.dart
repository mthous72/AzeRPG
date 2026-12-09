/// Earlier turns for a turn's prompt, within a token budget: a port of
/// `backend/app/engine/turn_history.py`.
///
/// The latest turns are quoted in full, newest first until the budget or
/// [historyTurnLimit] is reached. Older turns are summarised by the recap,
/// cut to what is left of the budget.
library;

import 'dart:math';

import 'context.dart';
import 'continuity.dart';
import 'models.dart';
import 'py_text.dart';
import 'schema.dart';

/// How many of the latest turns are quoted in full.
const historyTurnLimit = 8;

/// The most tokens the history may add to a turn's prompt.
const historyTokenBudget = 3000;

final _ellipsis = String.fromCharCode(0x2026);

/// The recap of older turns and the text of the latest ones.
class TurnHistory {
  const TurnHistory({this.recap = '', this.recent = const []});

  /// The history for the next turn; [turns] are oldest first.
  factory TurnHistory.fromTurns(
    Campaign campaign,
    List<Turn> turns, {
    int budget = historyTokenBudget,
    int turnLimit = historyTurnLimit,
    EngineEnv env = const EngineEnv(),
  }) {
    final recent = <String>[];
    var used = 0;
    // As Python slices `turns[-turnLimit:]`: no limit takes every turn, and
    // one below zero leaves out that many of the oldest.
    final latest = turns.sublist(turnLimit > 0
        ? max(0, turns.length - turnLimit)
        : min(turns.length, -turnLimit));
    for (final turn in latest.reversed) {
      final entry = _entry(turn);
      final cost = estimateTokens(entry);
      if (used + cost > budget) {
        if (recent.isEmpty) {
          // The latest turn alone is over budget: keep its end.
          recent.add(_keepEnd(entry, budget));
          used = budget;
        }
        break;
      }
      recent.add(entry);
      used += cost;
    }
    final older = turns.sublist(0, turns.length - recent.length);
    var recap = '';
    if (older.isNotEmpty && used < budget) {
      final summary = pyStrip(
          ContinuityGenerator(env: env).generate(campaign, older).summary);
      if (summary.isNotEmpty) recap = _keepEnd(summary, budget - used);
    }
    return TurnHistory(recap: recap, recent: recent.reversed.toList());
  }

  final String recap;
  final List<String> recent;

  /// The history as one user message, or "" when there is none.
  String get text => [
        if (recap.isNotEmpty) '[Story so far]\n$recap',
        if (recent.isNotEmpty) '[Recent turns]\n${recent.join('\n\n')}',
      ].join('\n\n');
}

String _entry(Turn turn) =>
    'Player: ${turn.playerInput}\nNarrator: ${turn.narration}';

/// The end of [text], cut to about [tokens] tokens.
String _keepEnd(String text, int tokens) {
  final limit = tokens * charsPerToken;
  final length = pyLen(text);
  if (length <= limit) return text;
  return _ellipsis + pySlice(text, length - limit + 1);
}
