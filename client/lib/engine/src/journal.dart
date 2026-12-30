/// The journal entry a turn leaves behind: what the player did, what
/// happened, and where in the outline the campaign was.
///
/// The backend builds journal entries only for a recap and stores none
/// (ADR-009: new engine features are built here), so this has no parity
/// fixtures. An entry's title and summary are worded as
/// `ContinuityGenerator` words them.
library;

import 'models.dart';
import 'outline_position.dart';
import 'py_text.dart';
import 'speaker_tags.dart';
import 'schema.dart';

/// The kinds of journal entry, least to most notable. An entry has the
/// most notable kind that applies to its turn.
abstract final class JournalEventType {
  /// The story went on and nothing else changed.
  static const narrative = 'narrative';

  /// A rule check was resolved.
  static const ruleResolution = 'rule_resolution';

  /// The NPC's state changed.
  static const stateUpdate = 'state_update';

  /// In a relationship campaign, the relationship climbed to a warmer band,
  /// but not to one it never reached before (see `relationshipTurningPoint`).
  static const relationshipRecovery = 'relationship_recovery';

  /// In a relationship campaign, the relationship fell to a colder band.
  static const relationshipSetback = 'relationship_setback';

  /// In a relationship campaign, the relationship reached a warmer band
  /// than it ever had (see `isRelationshipMilestone`).
  static const relationshipMilestone = 'relationship_milestone';

  /// In a relationship campaign with a kind, the story changed what the two
  /// are to each other to [status] (#1146).
  static String relationshipStatus(String status) => '$_status$status';
  static const _status = 'relationship_status:';

  /// The status an entry of [eventType] says they changed to, or null.
  static String? statusOf(String eventType) => eventType.startsWith(_status)
      ? eventType.substring(_status.length)
      : null;

  /// In a relationship campaign, a promise was broken (#1152).
  static const promiseBroken = 'promise_broken';

  /// The turn finished a beat of the outline.
  static const beatFinished = 'beat_finished';
}

/// The summary of a turn that has no narration.
const journalNoNarration = 'The player took an action.';

/// The journal entry of [turn].
///
/// [position] is where the campaign was in its approved outline when the
/// turn was played, or null when it had no outline or the outline was
/// finished: the entry names that act, scene and beat. [relationshipEvent]
/// is the turning point the turn was in a relationship campaign, one of
/// [JournalEventType]'s, or null. [relationshipStatus] is what the turn
/// changed the two to, or null: it is marked over anything else, as nothing
/// else on the page says it. [beatFinished] says the turn finished that beat,
/// and [promiseBroken] that it broke a promise, marked over the beat. A caller
/// that knows only the active beat gives [beatId] instead of a [position].
///
/// The entry holds only what the player wrote and was shown, cut to the
/// lengths a journal entry allows. Its time is the turn's.
JournalEntry turnJournalEntry(
  Turn turn, {
  OutlinePosition? position,
  bool beatFinished = false,
  String? relationshipEvent,
  String? relationshipStatus,
  bool promiseBroken = false,
  String? beatId,
  EngineEnv env = const EngineEnv(),
}) {
  var narration = pyStrip(stripSpeakerTags(turn.narration));
  if (narration.isEmpty) narration = journalNoNarration;
  var eventType = JournalEventType.narrative;
  if ((turn.json['rules_results'] as List).isNotEmpty) {
    eventType = JournalEventType.ruleResolution;
  }
  if ((turn.json['applied_update_ids'] as List).isNotEmpty) {
    eventType = JournalEventType.stateUpdate;
  }
  if (relationshipEvent != null) eventType = relationshipEvent;
  if (beatFinished) eventType = JournalEventType.beatFinished;
  if (promiseBroken) eventType = JournalEventType.promiseBroken;
  if (relationshipStatus != null) {
    eventType = JournalEventType.relationshipStatus(relationshipStatus);
  }
  return JournalEntry.validate({
    'campaign_id': turn.campaignId,
    'turn_id': turn.id,
    'title': pySlice('Turn: ${turn.playerInput}', 0, journalTitleMaxLength),
    'summary': pySlice(narration, 0, journalSummaryMaxLength),
    'event_type': eventType,
    'act_id': position?.act.id,
    'scene_id': position?.scene.id,
    'beat_id': position?.beat.id ?? beatId,
    'created_at': turn.createdAt,
  }, env);
}
