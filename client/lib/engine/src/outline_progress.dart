/// Turns move a campaign through its outline: the model may propose that
/// the active beat is finished, and the engine checks the proposal, moves
/// the beat and activates the next one.
///
/// The backend has no counterpart (ADR-009: new engine features are built
/// here), so this has no parity fixtures.
library;

import 'beat_transitions.dart';
import 'errors.dart';
import 'models.dart';
import 'outline_position.dart';
import 'py_text.dart';
import 'schema.dart';

/// The proposal type that finishes the active beat.
const beatTransitionProposal = 'beat_transition';

/// The statuses a model may propose for the active beat. `replaced` needs
/// a new beat to take its place, which a turn cannot supply.
const proposableBeatStatuses = {
  BeatStatus.completed,
  BeatStatus.skipped,
  BeatStatus.invalidated,
};

/// Added to the engine's instructions on a turn that has an active beat,
/// so the model knows how to say the beat is finished.
const beatProgressContract =
    'The scene context names the active beat. Only when this turn\'s narration finishes that beat, add one more proposal:\n'
    '{"type": "beat_transition", "updates": {"status": "<status>"}, "reason": "<what happened in the scene>"}\n'
    'Allowed "status" values:\n'
    '- "completed": the beat\'s objective was met\n'
    '- "skipped": the story moved on without playing the beat\n'
    '- "invalidated": events made the beat impossible\n'
    'Propose at most one beat transition a turn. The engine checks it and moves the story to the next beat. '
    'Leave it out while the beat is still in play.';

/// The source recorded when the engine itself activates the next beat.
const outlineEngineSource = 'engine';

/// The reason recorded on a beat the engine activates after another.
const nextBeatReason = 'The beat before it finished.';

/// The reason recorded for a proposal that gives none.
const defaultBeatReason = 'accepted turn outcome';

/// A beat proposal the engine did not apply, and why.
class RejectedBeatProposal {
  const RejectedBeatProposal(this.proposal, this.problem);

  final TurnProposal proposal;

  /// For logs: it never holds the model's own text.
  final String problem;
}

/// What a turn did to an outline.
class OutlineAdvance {
  const OutlineAdvance({
    required this.outline,
    this.appliedId,
    this.finished,
    this.next,
    this.rejected = const [],
  });

  /// The outline after the turn: the one given when nothing was applied.
  final OutlineDraft outline;

  /// The ID of the proposal that was applied, or null when none was.
  final String? appliedId;

  /// The beat the turn finished, in its new status.
  final Beat? finished;

  /// Where play goes next, or null when the outline has no beat left.
  final OutlinePosition? next;

  final List<RejectedBeatProposal> rejected;

  bool get changed => appliedId != null;
}

/// [outline] after the beat proposals of [turn].
///
/// [offeredBeatId] is the beat the turn's prompt named as active, or null
/// when the prompt did not ask for beat proposals. A proposal is applied
/// only when that beat is still the outline's active one: it finishes the
/// beat, with the proposal's source and reason recorded on the beat and in
/// the outline's change history, and the next planned beat in story order
/// becomes active, in the next scene when the scene's beats are finished.
///
/// At most one proposal is applied. Any other is returned in
/// [OutlineAdvance.rejected]; this never throws for a bad proposal, so the
/// turn can still be saved. Proposals of other types are ignored.
OutlineAdvance advanceOutline(
  OutlineDraft outline,
  Turn turn, {
  required String? offeredBeatId,
  EngineEnv env = const EngineEnv(),
}) {
  var result = OutlineAdvance(outline: outline);
  final rejected = <RejectedBeatProposal>[];
  for (final proposal in turn.proposedUpdates) {
    if (proposal.type != beatTransitionProposal) continue;
    if (result.changed) {
      rejected.add(RejectedBeatProposal(proposal, 'more than one in a turn'));
      continue;
    }
    try {
      result = _apply(outline, proposal, offeredBeatId, env);
    } on _Rejection catch (rejection) {
      rejected.add(RejectedBeatProposal(proposal, rejection.problem));
    } on EngineValueError {
      rejected.add(RejectedBeatProposal(proposal, 'not a valid change'));
    }
  }
  return OutlineAdvance(
    outline: result.outline,
    appliedId: result.appliedId,
    finished: result.finished,
    next: result.next,
    rejected: rejected,
  );
}

class _Rejection implements Exception {
  const _Rejection(this.problem);

  final String problem;
}

OutlineAdvance _apply(
  OutlineDraft outline,
  TurnProposal proposal,
  String? offeredBeatId,
  EngineEnv env,
) {
  if (offeredBeatId == null) {
    throw const _Rejection('the turn was not asked for one');
  }
  final position = outlinePosition(outline);
  if (position == null || position.beat.status != BeatStatus.active) {
    throw const _Rejection('no beat is active');
  }
  if (position.beat.id != offeredBeatId) {
    throw const _Rejection('the active beat changed during the turn');
  }
  final payload = proposal.payload;
  final status = payload['status'];
  if (payload.length != 1 ||
      status is! String ||
      !proposableBeatStatuses.contains(status)) {
    throw const _Rejection('its status is not one a turn may set');
  }
  final reason =
      pyStrip(proposal.reason).isEmpty ? defaultBeatReason : proposal.reason;
  final finished = BeatTransitionEngine(env: env).transition(
    position.beat,
    status,
    source: proposal.source,
    reason: reason,
    outlineVersion: outline.version,
  );
  final moved = outline.withChange(
    source: proposal.source,
    reason: reason,
    changes: {
      'beats': [
        for (final beat in outline.beats)
          beat.id == finished.id ? finished.json : beat.json,
      ],
      // The scene has no active beat until the next one starts.
      'scenes': [
        for (final scene in outline.scenes)
          scene.id == position.scene.id
              ? {...scene.json, 'active_beat_id': null}
              : scene.json,
      ],
    },
    env: env,
  );
  final started = startOutline(
    moved,
    source: outlineEngineSource,
    reason: nextBeatReason,
    env: env,
  );
  // Checked whole, so a stored outline is never left unreadable.
  final checked = OutlineDraft.validate(started.json, env);
  final next = outlinePosition(checked);
  return OutlineAdvance(
    outline: checked,
    appliedId: proposal.id,
    finished: finished,
    next: next,
  );
}
