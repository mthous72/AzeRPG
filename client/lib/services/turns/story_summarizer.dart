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
/// (null for [StorySummaryOutcome.notDue], or when it failed before one was
/// made) and the [error] it failed with.
typedef StorySummaryResult = ({
  StorySummaryOutcome outcome,
  StorySummaryRequest? request,
  Object? error,
});

/// Brings a campaign's story summary up to date when one is due (#475).
///
/// The summary covers the turns older than the latest `historyTurnLimit`,
/// at least `storySummaryInterval` at a time (see `storySummaryBatch`).
/// Each request sends the saved summary and the turns since; the reply
/// replaces the saved summary.
class StorySummarizer {
  StorySummarizer(this._store, {this.env = const EngineEnv()});

  final LocalTurnStore _store;
  final EngineEnv env;

  /// Sends a summary request for [campaign] when one is due, through
  /// [complete], which sends the request and returns the whole reply, and
  /// saves the summary it holds.
  ///
  /// Never throws: every failure becomes an outcome.
  Future<StorySummaryResult> update(Campaign campaign,
      {required Future<String> Function(StorySummaryRequest request)
          complete}) async {
    StorySummaryRequest? request;
    try {
      final engine = DeviceTurnEngine(_store, env: env);
      final rows = await _store.listTurns(campaign.id);
      final history = engine.storyTurns(campaign, rows);
      final sequences = _sequences(rows);
      final stored = await _store.engineState.storySummary(campaign.id);
      // A summary is extended only when its last turn is still where it was.
      final previous = stored != null &&
              sequences[stored.throughTurnId] == stored.throughSequence &&
              history.any((turn) => turn.id == stored.throughTurnId)
          ? stored
          : null;
      final batch =
          storySummaryBatch(history, coveredThroughId: previous?.throughTurnId);
      if (batch == null) {
        return (
          outcome: StorySummaryOutcome.notDue,
          request: null,
          error: null
        );
      }
      final last = batch.last;
      final throughSequence = sequences[last.id]!;
      final player = await _store.character(campaign.userCharacterId);
      final playerName = switch (player?['name']) {
        final String name when name.trim().isNotEmpty => name,
        _ => 'the player character',
      };
      request = StorySummaryRequest(
        messages: storySummaryMessages(
          campaignTitle: campaign.title,
          playerName: playerName,
          previous: previous?.summary ?? '',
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
      if (text == null) {
        return (
          outcome: StorySummaryOutcome.unreadable,
          request: request,
          error: null
        );
      }
      // The turns may have changed while the request ran.
      final now = _sequences(await _store.listTurns(campaign.id));
      final latest = await _store.engineState.storySummary(campaign.id);
      if (now[last.id] != throughSequence ||
          (latest != null &&
              now[latest.throughTurnId] == latest.throughSequence &&
              latest.throughSequence >= throughSequence)) {
        return (
          outcome: StorySummaryOutcome.stale,
          request: request,
          error: null
        );
      }
      await _store.engineState.saveStorySummary(
          campaign.id,
          StoredStorySummary(
              summary: text,
              throughSequence: throughSequence,
              throughTurnId: last.id));
      return (
        outcome: StorySummaryOutcome.saved,
        request: request,
        error: null
      );
    } catch (error) {
      return (
        outcome: StorySummaryOutcome.failed,
        request: request,
        error: error
      );
    }
  }

  /// The stored sequence of each turn in [rows], by turn ID.
  static Map<String, int> _sequences(List<Map<String, dynamic>> rows) => {
        for (final row in rows)
          if ((row['id'], row['sequence']) case (final String id, final num n))
            id: n.toInt(),
      };
}
