/// Hit points and conditions changed by turns: the model proposes damage,
/// healing or a condition for a character, and the engine checks the
/// proposal and applies it with `MechanicalStateEngine`, which records it
/// in the character's audit history.
///
/// The backend applies no mechanical change in a turn (ADR-009: new engine
/// features are built here), so this has no parity fixtures.
library;

import 'death_saves.dart';
import 'errors.dart';
import 'mechanics.dart';
import 'models.dart';
import 'py_text.dart';
import 'schema.dart';

/// The proposal type that changes a character's hit points or conditions.
const mechanicalChangeProposal = 'mechanical_change';

/// Who a mechanical proposal names: the player's character or the
/// campaign's primary NPC. One of the campaign's other NPCs is named by
/// name (see `mechanicsInstructions`).
abstract final class MechanicalTarget {
  static const player = 'player';
  static const npc = 'npc';
  static const values = [player, npc];
}

/// The most hit points one proposal may take or give.
const maxHitPointChange = 1000;

/// The longest condition a proposal may name.
const maxConditionLength = 100;

/// The most mechanical proposals one turn may apply. Any after them are
/// left out.
const maxMechanicalChanges = 8;

/// The reason recorded for a proposal that gives none.
const defaultMechanicalReason = 'accepted turn outcome';

/// The condition of a character at 0 hit points (#567): the engine adds it
/// when damage takes a character from above 0 to 0 hit points, and removes
/// it when healing brings them back above 0.
const unconsciousCondition = 'unconscious';

/// The source the engine records [unconsciousCondition] changes with.
const engineMechanicalSource = 'engine';

/// Whether [state] has [condition], without regard to case.
bool hasCondition(MechanicalState state, String condition) =>
    state.conditions.any((item) => item.toLowerCase() == condition);

/// One character's mechanical state as a turn sees it.
class MechanicalCharacter {
  const MechanicalCharacter({
    required this.characterId,
    required this.name,
    required this.state,
    this.identity,
    this.sheet,
  });

  final String characterId;
  final String name;
  final MechanicalState state;

  /// Who the character is in the rules, from a fifth edition character
  /// sheet (#406), such as `level 3 elf wizard (Evoker)`; null without one.
  final String? identity;

  /// A compact summary of the character's fifth edition sheet (see
  /// `sheetSummary`, #566), such as `AC 12; spells Fire Bolt; 10 GP;
  /// carries Spellbook`; null without a sheet.
  final String? sheet;

  MechanicalCharacter withState(MechanicalState state) => MechanicalCharacter(
      characterId: characterId,
      name: name,
      state: state,
      identity: identity,
      sheet: sheet);

  /// [summary], after [identity] when there is one, then [sheet] on a line
  /// of its own when there is one.
  String get _line {
    final who = identity?.trim() ?? '';
    final line = who.isEmpty ? summary : '$who; $summary';
    final sheet = this.sheet?.trim() ?? '';
    return sheet.isEmpty ? line : '$line\n  Sheet: $sheet';
  }

  bool get _hasSheet => sheet?.trim().isNotEmpty ?? false;

  /// The character's hit points and conditions in a few words, such as
  /// `7 of 10 hit points; poisoned`, or `no hit points recorded`.
  String get summary {
    final current = state.hitPointsCurrent;
    final maximum = state.hitPointsMaximum;
    final hitPoints = current == null
        ? 'no hit points recorded'
        : maximum == null
            ? '$current hit points'
            : '$current of $maximum hit points';
    final conditions = state.conditions;
    final saves = _deathSaves(state);
    return conditions.isEmpty
        ? '$hitPoints; no conditions$saves'
        : '$hitPoints; ${conditions.join(', ')}$saves';
  }

  /// At 0 hit points, whether the character is at 0 (#568).
  bool get _atZeroHitPoints => state.hitPointsCurrent == 0;
}

/// A dying character's saves for [MechanicalCharacter.summary], such as
/// `; dying (death saves: 1 success, 2 failures)`, or '' (#568).
String _deathSaves(MechanicalState state) {
  final successes = state.deathSaveSuccesses;
  final failures = state.deathSaveFailures;
  if (successes == null || failures == null) return '';
  return '; dying (death saves: $successes '
      '${successes == 1 ? 'success' : 'successes'}, $failures '
      '${failures == 1 ? 'failure' : 'failures'})';
}

/// Added to [mechanicsInstructions] when a character is at 0 hit points
/// (#568): how the engine keeps dying, stable and dead.
const deathSaveInstruction =
    'The player character at 0 hit points is dying: the engine rolls their death saves each turn, and the result is final; never roll or narrate one yourself. '
    'When someone stabilizes a dying character, such as with a DC 10 Medicine check, a healer\'s kit or spare the dying, add a "condition_added" proposal with the condition "stable" for them. '
    'A character who is "dead" stays dead: never propose healing for them.';

/// Added to the engine's instructions so the model knows each character's
/// hit points and conditions, and how to change them. [others] are the
/// campaign's other NPCs, whom a proposal names by name. [npc] is the
/// primary NPC, or null for a campaign that has none (#432): its line and
/// its "npc" target are left out.
String mechanicsInstructions({
  required MechanicalCharacter player,
  required MechanicalCharacter? npc,
  List<MechanicalCharacter> others = const [],
}) {
  final listed = 1 + (npc == null ? 0 : 1) + others.length;
  final targets = switch ((npc != null, others.isNotEmpty)) {
    (true, false) => '"player" or "npc"',
    (true, true) => '"player", "npc" or the name of another NPC',
    (false, false) => '"player"',
    (false, true) => '"player" or the name of another NPC',
  };
  return 'Current state, kept by the engine:\n'
      '- ${player.name} (the player character): ${player._line}\n'
      '${npc == null ? '' : '- ${npc.name} (the NPC): ${npc._line}\n'}'
      '${[
    for (final other in others)
      '- ${other.name} (another NPC): ${other._line}\n'
  ].join()}'
      'When this turn\'s narration hurts, heals or changes the condition of ${listed == 2 ? 'either' : 'any'} of them, add one proposal for each change:\n'
      '{"type": "mechanical_change", "updates": {"character": $targets, "change": "<change>", "amount": <whole number>, "condition": "<condition>"}, "reason": "<what happened>"}\n'
      '"change" is "damage" or "healing" with "amount", or "condition_added" or "condition_removed" with "condition", such as "poisoned", "prone" or "frightened".\n'
      'Only propose damage or healing for a character whose hit points are recorded. A character at 0 hit points is unconscious until healed.\n'
      'Never state a number of hit points in the narration that the engine has not given; propose the change and let the engine apply it.'
      '${[
    player,
    if (npc != null) npc,
    ...others
  ].any((character) => character._atZeroHitPoints) ? '\n$deathSaveInstruction' : ''}'
      '${[
    player,
    if (npc != null) npc,
    ...others
  ].any((character) => character._hasSheet) ? '\n$sheetSummaryInstruction' : ''}';
}

/// Added to [mechanicsInstructions] when a character has a Sheet line
/// (#566): what the line is for.
const sheetSummaryInstruction =
    'A Sheet line is what that character has now: a spell, spell slot or item it does not list is one they do not have. '
    'When the player\'s action uses one, keep the narration true to the sheet and add a "continuity_warning" proposal.';

/// A mechanical proposal the engine did not apply, and why.
class RejectedMechanicalProposal {
  const RejectedMechanicalProposal(this.proposal, this.problem);

  final TurnProposal proposal;

  /// For logs: it never holds the model's own text.
  final String problem;
}

/// One change a turn made, in words the player is shown.
class MechanicalOutcome {
  const MechanicalOutcome(this.target, this.summary);

  /// One of [MechanicalTarget.values].
  final String target;
  final String summary;
}

/// What a turn's mechanical proposals did.
class MechanicalResult {
  const MechanicalResult({
    required this.characters,
    this.changed = const {},
    this.appliedIds = const [],
    this.outcomes = const [],
    this.rejected = const [],
    this.missingConditions = const [],
  });

  /// Each character after the turn, by [MechanicalTarget].
  final Map<String, MechanicalCharacter> characters;

  /// The targets whose state the turn changed.
  final Set<String> changed;

  /// The IDs of the proposals that changed a state, in order.
  final List<String> appliedIds;

  final List<MechanicalOutcome> outcomes;
  final List<RejectedMechanicalProposal> rejected;

  /// Each condition the turn removed from a character who did not have
  /// it, by [MechanicalTarget]: a contradiction, not a change.
  final List<({String target, String condition})> missingConditions;
}

/// The characters after [turn]'s mechanical proposals.
///
/// [characters] holds each character by [MechanicalTarget]. Each proposal
/// is checked and applied in order, recorded in the character's audit
/// history with its source and reason. A proposal that may not be applied
/// is returned in [MechanicalResult.rejected] and the others still apply:
/// this never throws for a bad proposal, so the turn can still be saved.
/// A proposal that changes nothing, such as adding a condition the
/// character already has, is neither applied nor rejected. Proposals of
/// other types are ignored.
MechanicalResult applyMechanicalProposals(
  Turn turn,
  Map<String, MechanicalCharacter> characters, {
  EngineEnv env = const EngineEnv(),
}) {
  final current = Map.of(characters);
  final changed = <String>{};
  final applied = <String>[];
  final outcomes = <MechanicalOutcome>[];
  final rejected = <RejectedMechanicalProposal>[];
  final missing = <({String target, String condition})>[];
  // The targets the engine woke this turn: removing their unconsciousness
  // again is no contradiction.
  final woken = <String>{};
  for (final proposal in turn.proposedUpdates) {
    if (proposal.type != mechanicalChangeProposal) continue;
    if (applied.length >= maxMechanicalChanges) {
      rejected.add(RejectedMechanicalProposal(proposal, 'too many in a turn'));
      continue;
    }
    try {
      final (target, change) = _read(proposal, current);
      final before = current[target]!;
      final player = target == MechanicalTarget.player;
      final named = change.condition?.toLowerCase();
      // The dead stay dead (#568): Undo is the way back.
      if (isDead(before.state) &&
          (change.changeType == MechanicalChangeType.healing ||
              (change.changeType == MechanicalChangeType.conditionRemoved &&
                  named == deadCondition))) {
        throw const _Rejection('the character is dead');
      }
      // Only a dying character can be stabilized.
      if (change.changeType == MechanicalChangeType.conditionAdded &&
          named == stableCondition &&
          !isDying(before.state)) {
        continue;
      }
      // Damage at 0 hit points changes no hit points, but a dying player
      // character fails a death save, and a stable one is dying again.
      if (player &&
          change.changeType == MechanicalChangeType.damage &&
          before.state.hitPointsCurrent == 0) {
        final after = _damageAtZero(before.state, change, env);
        if (after != null) {
          current[target] = before.withState(after);
          changed.add(target);
          applied.add(proposal.id);
          outcomes.add(MechanicalOutcome(
              target, _describeAtZero(before.name, change, after)));
        }
        continue;
      }
      var after = MechanicalStateEngine(env: env).apply(before.state, change);
      if (named == stableCondition) after = clearDeathSaves(after);
      // Healing at full health, damage at 0, or a condition already so.
      final unchanged = change.condition == null
          ? after.hitPointsCurrent == before.state.hitPointsCurrent
          : (after.json['audit_history'] as List).length ==
              (before.state.json['audit_history'] as List).length;
      if (unchanged) {
        if (change.changeType == MechanicalChangeType.conditionRemoved &&
            !(woken.contains(target) &&
                change.condition!.toLowerCase() == unconsciousCondition)) {
          missing.add((target: target, condition: change.condition!));
        }
        continue;
      }
      final woke = _wakes(before.state, after);
      after = _atZero(before.state, after, env,
          player: player, amount: change.amount);
      if (woke) woken.add(target);
      current[target] = before.withState(after);
      changed.add(target);
      applied.add(proposal.id);
      outcomes.add(
          MechanicalOutcome(target, _describe(before, after, change, woke)));
    } on _Rejection catch (rejection) {
      rejected.add(RejectedMechanicalProposal(proposal, rejection.problem));
    } on EngineValueError {
      rejected.add(RejectedMechanicalProposal(proposal, 'not a valid change'));
    }
  }
  return MechanicalResult(
    characters: current,
    changed: changed,
    appliedIds: applied,
    outcomes: outcomes,
    rejected: rejected,
    missingConditions: missing,
  );
}

/// The stored spelling of [unconsciousCondition] in [state], or null when
/// the character is not unconscious.
String? _unconscious(MechanicalState state) => state.conditions
    .where((item) => item.toLowerCase() == unconsciousCondition)
    .firstOrNull;

/// Whether the change from [before] to [after] heals an unconscious
/// character from 0 hit points.
bool _wakes(MechanicalState before, MechanicalState after) =>
    before.hitPointsCurrent == 0 &&
    (after.hitPointsCurrent ?? 0) > 0 &&
    _unconscious(after) != null;

/// [after] with [unconsciousCondition] added when the change from [before]
/// took the character to 0 hit points, or removed when it healed them from
/// 0 (#567), recorded in the audit history like any other change.
///
/// Healing from 0 removes the condition whoever added it: at 0 hit points
/// a character is unconscious because of their hit points, so the model's
/// own "unconscious" for the fall is the same condition, and keeping it
/// would leave the character down after healing.
///
/// The [player] character who falls is dying (#568): their death saves
/// start, unless the damage left over after 0 is at least their maximum
/// hit points, which kills them. Healing from 0 also clears the saves and
/// [stableCondition].
MechanicalState _atZero(
    MechanicalState before, MechanicalState after, EngineEnv env,
    {bool player = false, int? amount}) {
  final was = before.hitPointsCurrent;
  final now = after.hitPointsCurrent;
  if (was == null || now == null) return after;
  final engine = MechanicalStateEngine(env: env);
  if (was > 0 && now == 0) {
    var fallen = _unconscious(after) == null
        ? engine.addCondition(after, unconsciousCondition,
            source: engineMechanicalSource, reason: 'fell to 0 hit points')
        : after;
    if (!player) return fallen;
    final maximum = before.hitPointsMaximum;
    if (amount != null && maximum != null && amount - was >= maximum) {
      return killed(fallen, reason: 'massive damage', env: env);
    }
    if (!isDead(fallen)) fallen = startDeathSaves(fallen);
    return fallen;
  }
  final stored = _unconscious(after);
  if (was == 0 && now > 0 && stored != null) {
    var woken = engine.removeCondition(after, stored,
        source: engineMechanicalSource, reason: 'healed from 0 hit points');
    final stable = woken.conditions
        .where((item) => item.toLowerCase() == stableCondition)
        .firstOrNull;
    if (stable != null) {
      woken = engine.removeCondition(woken, stable,
          source: engineMechanicalSource, reason: 'healed from 0 hit points');
    }
    return clearDeathSaves(woken);
  }
  return after;
}

/// The player character's state after [change], damage taken at 0 hit
/// points (#568), or null when it changes nothing: damage at least their
/// maximum hit points kills them; otherwise a dying character fails a
/// death save, and a stable one is dying again with one failure. The dead
/// and the conscious are unchanged.
MechanicalState? _damageAtZero(
    MechanicalState before, MechanicalChange change, EngineEnv env) {
  if (isDead(before) || !hasCondition(before, unconsciousCondition)) {
    return null;
  }
  final maximum = before.hitPointsMaximum;
  if (maximum != null && change.amount >= maximum) {
    return killed(before, reason: 'massive damage', env: env);
  }
  var state = before;
  final stable = state.conditions
      .where((item) => item.toLowerCase() == stableCondition)
      .firstOrNull;
  if (stable != null) {
    state = startDeathSaves(MechanicalStateEngine(env: env).removeCondition(
        state, stable,
        source: engineMechanicalSource, reason: 'damaged while stable'));
  }
  return addDeathSaveFailures(state, 1,
      reason: 'damaged while dying', env: env);
}

String _describeAtZero(
    String name, MechanicalChange change, MechanicalState after) {
  if (isDead(after)) return '$name takes ${change.amount} damage and dies.';
  final failures = after.deathSaveFailures ?? 0;
  return '$name takes ${change.amount} damage while dying: a failed death '
      'save ($failures ${failures == 1 ? 'failure' : 'failures'}).';
}

class _Rejection implements Exception {
  const _Rejection(this.problem);

  final String problem;
}

const _allowedKeys = {'character', 'change', 'amount', 'condition'};

(String, MechanicalChange) _read(
    TurnProposal proposal, Map<String, MechanicalCharacter> characters) {
  final payload = proposal.payload;
  if (payload.keys.any((key) => !_allowedKeys.contains(key))) {
    throw const _Rejection('it has fields a change does not have');
  }
  final named = payload['character'];
  final target = named is String ? _target(characters, named) : null;
  if (target == null) {
    throw const _Rejection('it names no character of the campaign');
  }
  final type = payload['change'];
  if (type is! String || !MechanicalChangeType.values.contains(type)) {
    throw const _Rejection('its change is not one the engine knows');
  }
  final reason = pyStrip(proposal.reason).isEmpty
      ? defaultMechanicalReason
      : proposal.reason;
  final state = characters[target]!.state;
  switch (type) {
    case MechanicalChangeType.damage || MechanicalChangeType.healing:
      final amount = payload['amount'];
      if (payload.containsKey('condition') ||
          amount is! int ||
          amount < 1 ||
          amount > maxHitPointChange) {
        throw const _Rejection('its amount is not a whole number in range');
      }
      if (state.hitPointsCurrent == null ||
          (type == MechanicalChangeType.healing &&
              state.hitPointsMaximum == null)) {
        throw const _Rejection('the character has no hit points recorded');
      }
      return (
        target,
        MechanicalChange(type,
            source: proposal.source, reason: reason, amount: amount)
      );
    default:
      final named = payload['condition'];
      if (payload.containsKey('amount') ||
          named is! String ||
          pyStrip(named).isEmpty ||
          pyStrip(named).length > maxConditionLength) {
        throw const _Rejection('its condition is missing or too long');
      }
      final condition = pyStrip(named).toLowerCase();
      // A condition is matched without regard to case, and a stored one
      // keeps its own spelling.
      final stored = state.conditions
          .where((item) => item.toLowerCase() == condition)
          .firstOrNull;
      return (
        target,
        MechanicalChange(type,
            source: proposal.source,
            reason: reason,
            condition: stored ?? condition)
      );
  }
}

/// The key of [characters] that [named] names: a [MechanicalTarget] as
/// it is, or another NPC's name without regard to case or surrounding
/// spaces. Null when it names none.
String? _target(Map<String, MechanicalCharacter> characters, String named) {
  if (characters.containsKey(named)) return named;
  final name = pyStrip(named).toLowerCase();
  if (name.isEmpty) return null;
  for (final key in characters.keys) {
    if (MechanicalTarget.values.contains(key)) continue;
    if (pyStrip(key).toLowerCase() == name) return key;
  }
  return null;
}

String _describe(MechanicalCharacter before, MechanicalState after,
    MechanicalChange change, bool woke) {
  final name = before.name;
  final current = after.hitPointsCurrent;
  final maximum = after.hitPointsMaximum;
  final now = maximum == null ? '$current' : '$current/$maximum';
  return switch (change.changeType) {
    MechanicalChangeType.damage => current == 0
        ? isDead(after)
            ? '$name takes ${change.amount} damage and dies.'
            : '$name takes ${change.amount} damage and falls unconscious (0/${maximum ?? 0} hit points)${after.deathSaveFailures != null ? ', dying' : ''}.'
        : '$name takes ${change.amount} damage ($now hit points).',
    MechanicalChangeType.healing =>
      '$name recovers ${(current ?? 0) - (before.state.hitPointsCurrent ?? 0)} hit points ($now)'
          '${woke ? ' and is no longer unconscious' : ''}.',
    MechanicalChangeType.conditionAdded => '$name is now ${change.condition}.',
    _ => '$name is no longer ${change.condition}.',
  };
}
