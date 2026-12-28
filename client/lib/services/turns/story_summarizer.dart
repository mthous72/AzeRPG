import 'dart:math';

import '../../engine/engine.dart';
import '../engine_state_store.dart';
import 'device_turn_engine.dart';
import 'local_turn_store.dart';

/// What one story summary request sends, for the caller that completes it.
class StorySummaryRequest {
  const StorySummaryRequest({
    required this.messages,
    required this.throughSequence,
    required this.throughTurnId,
    required this.turns,
  });

  final List<ChatMessage> messages;

  /// The stored sequence of the last turn the summary will cover.
  final int throughSequence;

  /// The ID of the last turn the summary will cover.
  final String throughTurnId;

  /// How many turns the request covers anew.
  final int turns;
}

/// How bringing a story summary up to date ended.
enum StorySummaryOutcome {
  /// No summary was due: nothing was sent.
  notDue,

  /// A summary was due, but failed attempts before it make it wait (#500,
  /// see `storySummaryWaiting`): nothing was sent.
  waiting,

  /// The new summary was saved.
  saved,

  /// The request, or something before or after it, failed.
  failed,

  /// The reply held no summary (see `readStorySummary`).
  unreadable,

  /// The turns changed while the request ran (a restore or a delete), or
  /// a summary as recent was saved meanwhile: nothing was saved.
  stale,
}

/// What [StorySummarizer.update] did: its [outcome], the [request] it sent
/// (null for [StorySummaryOutcome.notDue] and [StorySummaryOutcome.waiting],
/// or when it failed before one was made), the [error] it failed with, and
/// the campaign's failed attempts in a row after it (#500): 0 once a summary
/// is saved.
typedef StorySummaryResult = ({
  StorySummaryOutcome outcome,
  StorySummaryRequest? request,
  Object? error,
  int failures,
});

/// Brings a campaign's story summary up to date when one is due (#475).
///
/// The summary covers the turns older than the latest `historyTurnLimit`,
/// at least `storySummaryInterval` at a time, or sooner when the prompt has
/// no room for the turns it does not cover (see `storySummaryBatch`).
/// Each request sends the saved summary and the turns since; the reply
/// replaces the saved summary.
///
/// A failed or unreadable attempt is counted with the summary (#500), and
/// the next waits 1, 2, 4, then 8 turns (see `storySummaryRetryWait`); a
/// saved summary resets the count. A stale one counts as nothing.
class StorySummarizer {
  StorySummarizer(this._store, {this.env = const EngineEnv()});

  final LocalTurnStore _store;
  final EngineEnv env;

  /// Sends a summary request for [campaign] when one is due, through
  /// [complete], which sends the request and returns the whole reply, and
  /// saves the summary it holds.
  ///
  /// [historyBudget] and [turnLimit] are what the campaign's prompts give
  /// their earlier turns: a summary is also due when those leave out
  /// narration that no summary covers.
  ///
  /// Never throws: every failure becomes an outcome.
  Future<StorySummaryResult> update(
    Campaign campaign, {
    required Future<String> Function(StorySummaryRequest request) complete,
    int historyBudget = appHistoryTokenBudget,
    int turnLimit = historyTurnLimit,
  }) async {
    StorySummaryRequest? request;
    var attempts = StorySummaryAttempts.none;
    int? latestSequence;
    // Counts a failed or unreadable attempt; a failure to keep the count
    // does not change the outcome.
    Future<StorySummaryResult> failure(
      StorySummaryOutcome outcome, [
      Object? error,
    ]) async {
      final failures = attempts.failures + 1;
      if (latestSequence case final sequence?) {
        try {
          await _store.engineState.saveStorySummaryAttempts(
            campaign.id,
            StorySummaryAttempts(
              failures: failures,
              lastAttemptSequence: sequence,
            ),
          );
        } catch (_) {
          // The next due turn then tries again.
        }
      }
      return (
        outcome: outcome,
        request: request,
        error: error,
        failures: failures,
      );
    }

    try {
      final engine = DeviceTurnEngine(_store, env: env);
      final rows = await _store.listTurns(campaign.id);
      final history = engine.storyTurns(campaign, rows);
      final sequences = _sequences(rows);
      final stored = await _store.engineState.storySummary(campaign.id);
      // A summary is extended only when its last turn is still where it was.
      final previous =
          stored != null &&
              sequences[stored.throughTurnId] == stored.throughSequence &&
              history.any((turn) => turn.id == stored.throughTurnId)
          ? stored
          : null;
      final batch = storySummaryBatch(
        history,
        coveredThroughId: previous?.throughTurnId,
        missing:
            historyBudget > 0 &&
            TurnHistory.fromTurns(
              campaign,
              history,
              budget: historyBudget,
              turnLimit: turnLimit,
              env: env,
              summary: previous == null
                  ? null
                  : StorySummary(
                      previous.summary,
                      throughTurnId: previous.throughTurnId,
                    ),
            ).missing,
      );
      attempts = await _store.engineState.storySummaryAttempts(campaign.id);
      if (batch == null) {
        return (
          outcome: StorySummaryOutcome.notDue,
          request: null,
          error: null,
          failures: attempts.failures,
        );
      }
      final latest = sequences.values.fold(0, max);
      latestSequence = latest;
      if (storySummaryWaiting(
        failures: attempts.failures,
        lastAttemptSequence: attempts.lastAttemptSequence,
        latestSequence: latest,
      )) {
        return (
          outcome: StorySummaryOutcome.waiting,
          request: null,
          error: null,
          failures: attempts.failures,
        );
      }
      final last = batch.last;
      final throughSequence = sequences[last.id]!;
      final player = campaign.isGameMaster
          ? null
          : await _store.character(campaign.id, campaign.userCharacterId);
      final playerName = switch (player?['name']) {
        final String name when name.trim().isNotEmpty => name,
        _ => 'the player character',
      };
      request = StorySummaryRequest(
        messages: storySummaryMessages(
          campaignTitle: campaign.title,
          playerName: playerName,
          gameMaster: campaign.isGameMaster,
          previous: previous?.summary ?? '',
          facts: storySummaryFactsText(
            facts: await _store.engineState.campaignFacts(
              campaign.id,
              env: env,
            ),
            names: await engine.factNames(campaign.id),
            previous: previous?.summary ?? '',
            turns: batch,
          ),
          turns: [
            // The opening is turn 0, as the fixture numbers turns.
            for (final turn in batch)
              (number: sequences[turn.id]! - 1, turn: turn),
          ],
        ),
        throughSequence: throughSequence,
        throughTurnId: last.id,
        turns: batch.length,
      );
      final text = readStorySummary(await complete(request));
      if (text == null) return await failure(StorySummaryOutcome.unreadable);
      // The turns may have changed while the request ran.
      final now = _sequences(await _store.listTurns(campaign.id));
      final saved = await _store.engineState.storySummary(campaign.id);
      if (now[last.id] != throughSequence ||
          (saved != null &&
              now[saved.throughTurnId] == saved.throughSequence &&
              saved.throughSequence >= throughSequence)) {
        return (
          outcome: StorySummaryOutcome.stale,
          request: request,
          error: null,
          failures: attempts.failures,
        );
      }
      await _store.engineState.saveStorySummary(
        campaign.id,
        StoredStorySummary(
          summary: text,
          throughSequence: throughSequence,
          throughTurnId: last.id,
        ),
      );
      // Saved without failed attempts: the count starts again.
      return (
        outcome: StorySummaryOutcome.saved,
        request: request,
        error: null,
        failures: 0,
      );
    } catch (error) {
      return await failure(StorySummaryOutcome.failed, error);
    }
  }

  /// The stored sequence of each turn in [rows], by turn ID.
  static Map<String, int> _sequences(List<Map<String, dynamic>> rows) => {
    for (final row in rows)
      if ((row['id'], row['sequence']) case (final String id, final num n))
        id: n.toInt(),
  };
}
