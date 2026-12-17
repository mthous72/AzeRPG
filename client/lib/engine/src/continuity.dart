/// The session recap and journal: a port of
/// `backend/app/engine/continuity.py`.
library;

import 'errors.dart';
import 'journal.dart';
import 'models.dart';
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
      for (final turn in bounded)
        turnJournalEntry(turn, beatId: activeBeat?.id, env: env),
    ];
    final unfinished =
        activeBeat != null &&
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
}
