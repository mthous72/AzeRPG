/// The session recap and journal: a port of
/// `backend/app/engine/continuity.py`.
library;

import 'errors.dart';
import 'models.dart';
import 'py_text.dart';
import 'schema.dart';

/// A recap covers at most this many of the campaign's latest turns.
const recapTurnLimit = 50;

class ContinuityGenerator {
  const ContinuityGenerator({this.env = const EngineEnv()});

  final EngineEnv env;

  /// The recap of [turns], which are oldest first.
  ///
  /// Throws an [InvalidInputError] when one of the turns it covers belongs
  /// to another campaign.
  SessionRecap generate(
    Campaign campaign,
    List<Turn> turns, {
    Beat? activeBeat,
    NpcState? npcState,
  }) {
    final bounded = turns.length > recapTurnLimit
        ? turns.sublist(turns.length - recapTurnLimit)
        : turns;
    if (bounded.any((turn) => turn.campaignId != campaign.id)) {
      throw const InvalidInputError('all turns must belong to the campaign');
    }
    final entries = [
      for (final turn in bounded) _journalEntry(campaign, turn, activeBeat),
    ];
    final unfinished = activeBeat != null &&
        (activeBeat.status == BeatStatus.planned ||
            activeBeat.status == BeatStatus.active);
    return SessionRecap.validate({
      'campaign_id': campaign.id,
      'turn_ids': [for (final turn in bounded) turn.id],
      'summary': entries.map((entry) => entry.summary).join(' '),
      'current_objective': activeBeat?.objective ?? '',
      'unresolved_tensions': [
        if (unfinished) '${activeBeat.title}: ${activeBeat.objective}',
        if (npcState != null)
          for (final goal in npcState.goals) 'NPC goal: $goal',
      ],
      'journal_entries': [for (final entry in entries) entry.json],
    }, env);
  }

  JournalEntry _journalEntry(Campaign campaign, Turn turn, Beat? activeBeat) {
    var narration = pyStrip(turn.narration);
    if (narration.isEmpty) narration = 'The player took an action.';
    var eventType = 'narrative';
    if ((turn.json['rules_results'] as List).isNotEmpty) {
      eventType = 'rule_resolution';
    }
    if ((turn.json['applied_update_ids'] as List).isNotEmpty) {
      eventType = 'state_update';
    }
    return JournalEntry.validate({
      'campaign_id': campaign.id,
      'turn_id': turn.id,
      'title': pySlice('Turn: ${turn.playerInput}', 0, journalTitleMaxLength),
      'summary': pySlice(narration, 0, journalSummaryMaxLength),
      'event_type': eventType,
      'beat_id': activeBeat?.id,
      'created_at': turn.createdAt,
    }, env);
  }
}
