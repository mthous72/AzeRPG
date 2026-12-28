/// Continuity warnings: where a turn contradicts what the campaign has
/// established. Play is never blocked; the warnings are saved with the
/// turn and shown after its narration.
///
/// The engine finds some itself, from the state it keeps: a player
/// character the turn took to 0 hit points, who is unconscious until healed
/// (once for each fall, #567), and a condition the story removed from a
/// character who did not have it, and a condition the conditions table has
/// no rule for (#877), and a mechanical change the engine refused (#917), in
/// fixed words with the character's name. The model may
/// report others, such as a player's action that contradicts a world fact,
/// with a `continuity_warning` proposal.
///
/// The backend has no counterpart (ADR-009: new engine features are built
/// here), so this has no parity fixtures.
library;

import 'death_saves.dart';
import 'experience.dart' show experienceGainedChange;
import 'held_bonuses.dart' show bonusEndedChange;
import 'inventory.dart';
import 'models.dart';
import 'py_text.dart';
import 'rests.dart';
import 'schema.dart';
import 'turn_mechanics.dart';

/// The proposal type the model reports a contradiction with.
const continuityWarningProposal = 'continuity_warning';

/// The kind of the turn outcome a warning is saved as.
const continuityOutcomeKind = 'continuity_warning';

/// The most warnings the model may report in a turn.
const maxModelWarnings = 3;

/// The longest warning the model may report, in characters.
const maxWarningLength = 300;

/// The most refused mechanical proposals one turn warns of (#917). The rest
/// are still logged.
const maxRejectedChangeWarnings = 3;

/// Where a warning came from.
abstract final class WarningSource {
  /// Found by the engine in the state it keeps.
  static const engine = 'engine';

  /// Reported by the model.
  static const model = 'model';
}

/// The engine instructions that ask the model to report contradictions.
///
/// Its examples leave out a character at 0 hit points: the engine makes
/// them unconscious and warns on the fall itself (#567, #659).
const continuityContract =
    'If the player\'s action contradicts what is established above, such as an unconscious character acting, '
    'an item a character does not have, or a known world fact, keep the narration true to what is established '
    'and add a proposal: {"type": "continuity_warning", "updates": {"problem": "<one sentence>"}, "reason": "<why>"}. '
    'The player reads the problem, so never put director-only information in it. '
    'Report at most $maxModelWarnings a turn, and only real contradictions.';

/// [continuityContract] for a Narrative campaign, which has no hit points
/// to contradict.
const narrativeContinuityContract =
    'If the player\'s action contradicts what is established above, such as an item a character does not have, '
    'something a character could not know, or a known world fact, keep the narration true to what is established '
    'and add a proposal: {"type": "continuity_warning", "updates": {"problem": "<one sentence>"}, "reason": "<why>"}. '
    'The player reads the problem, so never put director-only information in it. '
    'Report at most $maxModelWarnings a turn, and only real contradictions.';

/// One contradiction, as the player is shown it.
class ContinuityWarning {
  const ContinuityWarning(this.message, {required this.source});

  final String message;

  /// One of [WarningSource]'s values.
  final String source;

  /// The warning as a turn outcome, which is not authoritative: the
  /// engine changes nothing because of it.
  TurnOutcome outcome({EngineEnv env = const EngineEnv()}) =>
      TurnOutcome.validate({
        'kind': continuityOutcomeKind,
        'payload': {'message': message, 'source': source},
        'authoritative': false,
      }, env);

  @override
  bool operator ==(Object other) =>
      other is ContinuityWarning &&
      other.message == message &&
      other.source == source;

  @override
  int get hashCode => Object.hash(message, source);

  @override
  String toString() => 'ContinuityWarning($source: $message)';
}

/// A warning proposal the engine refused, and why.
class RejectedWarning {
  const RejectedWarning(this.proposal, this.problem);

  final TurnProposal proposal;
  final String problem;
}

/// What [continuityWarnings] found.
class ContinuityResult {
  const ContinuityResult({this.warnings = const [], this.rejected = const []});

  final List<ContinuityWarning> warnings;
  final List<RejectedWarning> rejected;
}

/// The contradictions in [turn].
///
/// [player] is the player character as the turn found them, before its
/// changes, and [mechanics] what the turn's mechanical proposals did (see
/// `applyMechanicalProposals`), or null when it made none. A model's
/// warning that cannot be read, repeats another or is one too many is
/// returned in [ContinuityResult.rejected]; this never throws for one.
///
/// [watched] are characters other than the player whose fall to 0 hit
/// points and death are warned of the same way (a game master story's NPCs,
/// #846), as they were before the turn; matched to [mechanics] by ID.
ContinuityResult continuityWarnings(
  Turn turn, {
  MechanicalCharacter? player,
  MechanicalResult? mechanics,
  List<MechanicalCharacter> watched = const [],
}) {
  final warnings = <ContinuityWarning>[];
  final rejected = <RejectedWarning>[];
  // Once for each fall to 0 (#567): on the turn that took the player there.
  // The turns after it say nothing more, as the player's state keeps them
  // unconscious until healed and the status line shows it.
  final before = player?.state.hitPointsCurrent;
  final afterState = mechanics?.characters[MechanicalTarget.player]?.state;
  final after = afterState?.hitPointsCurrent;
  // Once for a death (#568), from a death save or damage; a fall that kills
  // warns of the death alone.
  final died =
      player != null &&
      afterState != null &&
      !isDead(player.state) &&
      isDead(afterState);
  if (died) {
    warnings.add(
      ContinuityWarning(
        '${player.name} has died.',
        source: WarningSource.engine,
      ),
    );
  } else if (player != null && before != null && before > 0 && after == 0) {
    warnings.add(
      ContinuityWarning(
        afterState!.deathSaveFailures != null
            ? '${player.name} is at 0 hit points and dying.'
            : '${player.name} is at 0 hit points and unconscious until healed.',
        source: WarningSource.engine,
      ),
    );
  }
  for (final character in watched) {
    final afterNpc = mechanics?.characters.values
        .where((item) => item.characterId == character.characterId)
        .firstOrNull
        ?.state;
    if (afterNpc == null) continue;
    if (!isDead(character.state) && isDead(afterNpc)) {
      warnings.add(
        ContinuityWarning(
          '${character.name} has died.',
          source: WarningSource.engine,
        ),
      );
    } else if ((character.state.hitPointsCurrent ?? 0) > 0 &&
        afterNpc.hitPointsCurrent == 0) {
      warnings.add(
        ContinuityWarning(
          afterNpc.deathSaveFailures != null
              ? '${character.name} is at 0 hit points and dying.'
              : '${character.name} is at 0 hit points and unconscious until healed.',
          source: WarningSource.engine,
        ),
      );
    }
  }
  for (final missing in mechanics?.missingConditions ?? const []) {
    final name = mechanics!.characters[missing.target]?.name;
    if (name == null) continue;
    warnings.add(
      ContinuityWarning(
        'The story said $name is no longer ${missing.condition}, '
        'but $name was not ${missing.condition}.',
        source: WarningSource.engine,
      ),
    );
  }
  for (final flag in mechanics?.flags ?? const []) {
    warnings.add(ContinuityWarning(flag, source: WarningSource.engine));
  }
  for (final unknown in mechanics?.unknownConditions ?? const []) {
    final name = mechanics!.characters[unknown.target]?.name;
    if (name == null) continue;
    warnings.add(
      ContinuityWarning(
        'No rule for "${unknown.condition}" ($name): the engine kept it '
        'but it changes no checks.',
        source: WarningSource.engine,
      ),
    );
  }
  // A change the story made that the sheet did not take (#917): in the
  // engine's own words, with the character's name and nothing else the
  // model wrote.
  final refused = <String>{};
  for (final rejected in mechanics?.rejected ?? const []) {
    if (refused.length >= maxRejectedChangeWarnings) break;
    final name = rejectedCharacterName(mechanics!.characters, rejected);
    refused.add(
      '${_refusedChange(mechanicalChangeWord(rejected), name)}, '
      'but the engine did not apply it: ${rejected.problem}.',
    );
  }
  for (final message in refused) {
    warnings.add(ContinuityWarning(message, source: WarningSource.engine));
  }
  final reported = <String>{};
  for (final proposal in turn.proposedUpdates) {
    if (proposal.type != continuityWarningProposal) continue;
    final payload = proposal.payload;
    final problem = payload['problem'];
    if (payload.length != 1 || problem is! String) {
      rejected.add(RejectedWarning(proposal, 'it has no problem alone'));
      continue;
    }
    final message = pyStrip(problem);
    if (message.isEmpty || message.length > maxWarningLength) {
      rejected.add(RejectedWarning(proposal, 'its problem is empty or long'));
      continue;
    }
    if (!reported.add(message.toLowerCase())) {
      rejected.add(RejectedWarning(proposal, 'it repeats another warning'));
      continue;
    }
    if (reported.length > maxModelWarnings) {
      rejected.add(RejectedWarning(proposal, 'too many in a turn'));
      continue;
    }
    warnings.add(ContinuityWarning(message, source: WarningSource.model));
  }
  return ContinuityResult(warnings: warnings, rejected: rejected);
}

/// The warnings saved in a turn's [outcomes], as the player is shown
/// them. An outcome that cannot be read is skipped.
List<String> savedWarnings(Object? outcomes) {
  final shown = <String>[];
  if (outcomes is! List) return shown;
  for (final outcome in outcomes) {
    if (outcome is! Map || outcome['kind'] != continuityOutcomeKind) continue;
    final payload = outcome['payload'];
    if (payload is! Map) continue;
    final message = payload['message'];
    if (message is String && pyStrip(message).isNotEmpty) shown.add(message);
  }
  return shown;
}

/// What the story did, in fixed words, for a refused change of [type] to
/// [name] (null when it named no character of the campaign).
String _refusedChange(String type, String? name) {
  final who = name ?? 'a character';
  return switch (type) {
    MechanicalChangeType.damage => 'The story hurt $who',
    MechanicalChangeType.healing => 'The story healed $who',
    MechanicalChangeType.conditionAdded => 'The story gave $who a condition',
    MechanicalChangeType.conditionRemoved =>
      'The story took a condition from $who',
    itemGainedChange => 'The story gave $who an item',
    itemUsedChange => 'The story used up an item of $who',
    itemLostChange => 'The story took an item from $who',
    itemEquippedChange => 'The story had $who put an item on',
    itemUnequippedChange => 'The story had $who take an item off',
    goldChangedChange => 'The story changed the gold of $who',
    resourceSpentChange => 'The story spent a resource of $who',
    resourceRestoredChange => 'The story restored a resource of $who',
    shortRestChange => 'The story had $who take a short rest',
    longRestChange => 'The story had $who take a long rest',
    bonusEndedChange => 'The story ended a bonus of $who',
    experienceGainedChange => 'The story gave $who experience',
    _ => 'The story changed $who',
  };
}
