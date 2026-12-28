/// Earlier turns for a turn's prompt, within a token budget: a port of
/// `backend/app/engine/turn_history.py`.
///
/// The latest turns are quoted in full, newest first until the budget or
/// [historyTurnLimit] is reached. Older turns are given by the story
/// summary, when there is one (#475), then the recap of the older turns it
/// does not cover, cut to what is left of the budget. With no summary this
/// is the backend's history, byte for byte.
library;

import 'dart:math';

import 'context.dart';
import 'continuity.dart';
import 'models.dart';
import 'py_text.dart';
import 'schema.dart';
import 'story_summary.dart';

/// How many of the latest turns are quoted in full.
const historyTurnLimit = 8;

/// The most tokens the history may add to a turn's prompt.
const historyTokenBudget = 3000;

/// The history budget the app's turns use (#990). The backend's is
/// [historyTokenBudget], which its parity fixtures pin; the app halves it,
/// since the search (#998) and the story summary carry the older turns.
const appHistoryTokenBudget = 1500;

final _ellipsis = String.fromCharCode(0x2026);

/// The recap of older turns and the text of the latest ones.
///
/// Older turns are given by the story summary, when there is one (#475),
/// then the recap of the older turns it does not cover.
class TurnHistory {
  const TurnHistory({
    this.recap = '',
    this.recent = const [],
    this.missing = false,
  });

  /// The history for the next turn; [turns] are oldest first.
  ///
  /// A [summary] whose last turn is in [turns] is kept whole first in the
  /// recap: its room (at most [storySummaryReserve] tokens) is reserved
  /// before the recent turns are fitted. Otherwise it is not used. A line
  /// before it says how long ago it ends (see [storySummaryLabel]).
  factory TurnHistory.fromTurns(
    Campaign campaign,
    List<Turn> turns, {
    int budget = historyTokenBudget,
    int turnLimit = historyTurnLimit,
    EngineEnv env = const EngineEnv(),
    StorySummary? summary,
  }) {
    var text = summary == null ? '' : pyStrip(summary.text);
    final covered = summary == null
        ? 0
        : turns.indexWhere((turn) => turn.id == summary.throughTurnId) + 1;
    if (text.isEmpty || covered == 0) {
      final (:recent, :used) = _recent(
        turns,
        budget,
        turnLimit,
        campaign.isGameMaster,
      );
      final older = turns.sublist(0, turns.length - recent.length);
      var recap = '';
      var missing = older.isNotEmpty;
      if (older.isNotEmpty && used < budget) {
        final summary = pyStrip(
          ContinuityGenerator(env: env).generate(campaign, older).summary,
        );
        if (summary.isNotEmpty) recap = _keepEnd(summary, budget - used);
        missing = recap != summary;
      }
      return TurnHistory(
        recap: recap,
        recent: recent.reversed.toList(),
        missing: missing,
      );
    }
    final label = storySummaryLabel(turns.length - covered);
    text = '$label\n$text';
    final reserve = min(
      min(storySummaryReserve + estimateTokens(label), estimateTokens(text)),
      budget,
    );
    final (:recent, :used) = _recent(
      turns,
      budget - reserve,
      turnLimit,
      campaign.isGameMaster,
    );
    final older = turns.sublist(0, turns.length - recent.length);
    final uncovered = older.sublist(min(covered, older.length));
    final rest = budget - used - estimateTokens(text);
    var since = '';
    var missing = uncovered.isNotEmpty;
    if (uncovered.isNotEmpty && rest > 0) {
      final joined = pyStrip(
        ContinuityGenerator(env: env).generate(campaign, uncovered).summary,
      );
      if (joined.isNotEmpty) since = _keepEnd(joined, rest);
      missing = since != joined;
    }
    // Whole in practice: a saved summary is cut to its reserve.
    final kept = _keepStart(text, budget - used);
    return TurnHistory(
      recap: since.isEmpty ? kept : '$kept\n\n$since',
      recent: recent.reversed.toList(),
      missing: missing,
    );
  }

  /// The latest [turns] that fit [budget], newest first, and their tokens.
  static ({List<String> recent, int used}) _recent(
    List<Turn> turns,
    int budget,
    int turnLimit,
    bool gameMaster,
  ) {
    final recent = <String>[];
    var used = 0;
    // As Python slices `turns[-turnLimit:]`: no limit takes every turn, and
    // one below zero leaves out that many of the oldest.
    final latest = turns.sublist(
      turnLimit > 0
          ? max(0, turns.length - turnLimit)
          : min(turns.length, -turnLimit),
    );
    for (final turn in latest.reversed) {
      final entry = _entry(turn, gameMaster);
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
    return (recent: recent, used: used);
  }

  final String recap;
  final List<String> recent;

  /// Whether narration of a turn no summary covers was left out: a summary
  /// is then due (see `storySummaryBatch`).
  final bool missing;

  /// The history as one user message, or "" when there is none.
  String get text => [
    if (recap.isNotEmpty) '[Story so far]\n$recap',
    if (recent.isNotEmpty) '[Recent turns]\n${recent.join('\n\n')}',
  ].join('\n\n');
}

/// A game master story's turn is the game master's direction and the
/// narration it got (#780).
String _entry(Turn turn, bool gameMaster) =>
    '${gameMaster ? 'Direction' : 'Player'}: ${turn.playerInput}\n'
    'Narrator: ${turn.narration}';

/// The end of [text], cut to about [tokens] tokens.
String _keepEnd(String text, int tokens) {
  final limit = tokens * charsPerToken;
  final length = pyLen(text);
  if (length <= limit) return text;
  return _ellipsis + pySlice(text, length - limit + 1);
}

/// The start of [text], cut to about [tokens] tokens.
String _keepStart(String text, int tokens) {
  final limit = tokens * charsPerToken;
  if (pyLen(text) <= limit) return text;
  return pySlice(text, 0, max(0, limit - 1)) + _ellipsis;
}
