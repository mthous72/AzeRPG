/// Hit points and conditions: a port of `backend/app/engine/mechanics.py`.
library;

import 'dart:math';

import 'errors.dart';
import 'history_cap.dart';
import 'models.dart';
import 'py_text.dart';
import 'schema.dart';

/// One requested change: [amount] is for hit points, [condition] for
/// conditions.
class MechanicalChange {
  const MechanicalChange(
    this.changeType, {
    required this.source,
    required this.reason,
    this.amount = 0,
    this.condition,
  });

  /// One of [MechanicalChangeType.values].
  final String changeType;
  final String source;
  final String reason;
  final int amount;
  final String? condition;
}

class MechanicalStateEngine {
  const MechanicalStateEngine({this.env = const EngineEnv()});

  final EngineEnv env;

  /// The state after [change], with the change added to its audit history.
  ///
  /// A condition that is already present, or already absent, leaves the
  /// state unchanged and records nothing.
  MechanicalState apply(MechanicalState state, MechanicalChange change) {
    if (pyStrip(change.source).isEmpty) {
      throw const InvalidInputError('change source is required');
    }
    if (pyStrip(change.reason).isEmpty) {
      throw const InvalidInputError('change reason is required');
    }
    return switch (change.changeType) {
      MechanicalChangeType.damage => _damage(state, change),
      MechanicalChangeType.healing => _heal(state, change),
      MechanicalChangeType.conditionAdded => _addCondition(state, change),
      MechanicalChangeType.conditionRemoved => _removeCondition(state, change),
      _ => throw ArgumentError.value(
        change.changeType,
        'changeType',
        'not a mechanical change type',
      ),
    };
  }

  MechanicalState damage(
    MechanicalState state,
    int amount, {
    required String source,
    required String reason,
  }) => apply(
    state,
    MechanicalChange(
      MechanicalChangeType.damage,
      source: source,
      reason: reason,
      amount: amount,
    ),
  );

  MechanicalState heal(
    MechanicalState state,
    int amount, {
    required String source,
    required String reason,
  }) => apply(
    state,
    MechanicalChange(
      MechanicalChangeType.healing,
      source: source,
      reason: reason,
      amount: amount,
    ),
  );

  MechanicalState addCondition(
    MechanicalState state,
    String condition, {
    required String source,
    required String reason,
  }) => apply(
    state,
    MechanicalChange(
      MechanicalChangeType.conditionAdded,
      source: source,
      reason: reason,
      condition: condition,
    ),
  );

  MechanicalState removeCondition(
    MechanicalState state,
    String condition, {
    required String source,
    required String reason,
  }) => apply(
    state,
    MechanicalChange(
      MechanicalChangeType.conditionRemoved,
      source: source,
      reason: reason,
      condition: condition,
    ),
  );

  MechanicalState _damage(MechanicalState state, MechanicalChange change) {
    final current = state.hitPointsCurrent;
    if (current == null) {
      throw const InvalidInputError('current hit points are required');
    }
    // Temporary hit points are lost first, and the rest carries over (SRD
    // 5.2.1, Temporary Hit Points; #1133).
    final temporary = state.temporaryHitPoints;
    final absorbed = min(temporary, max(0, change.amount));
    final after = _setHitPoints(
      state,
      change,
      max(0, current - (change.amount - absorbed)),
    );
    return absorbed == 0
        ? after
        : withTemporaryHitPoints(after, temporary - absorbed);
  }

  MechanicalState _heal(MechanicalState state, MechanicalChange change) {
    final current = state.hitPointsCurrent;
    final maximum = state.hitPointsMaximum;
    if (current == null || maximum == null) {
      throw const InvalidInputError(
        'current and maximum hit points are required',
      );
    }
    return _setHitPoints(state, change, min(maximum, current + change.amount));
  }

  MechanicalState _addCondition(
    MechanicalState state,
    MechanicalChange change,
  ) {
    final condition = _condition(change);
    final conditions = state.conditions;
    if (conditions.contains(condition)) return state;
    return _record(
      state,
      change,
      {'condition': condition},
      {
        'conditions': [...conditions, condition],
      },
    );
  }

  MechanicalState _removeCondition(
    MechanicalState state,
    MechanicalChange change,
  ) {
    final condition = _condition(change);
    final conditions = state.conditions;
    if (!conditions.contains(condition)) return state;
    return _record(
      state,
      change,
      {'condition': condition},
      {
        'conditions': [
          for (final item in conditions)
            if (item != condition) item,
        ],
      },
    );
  }

  MechanicalState _setHitPoints(
    MechanicalState state,
    MechanicalChange change,
    int resulting,
  ) {
    if (change.amount < 0) {
      throw const InvalidInputError('change amount cannot be negative');
    }
    return _record(
      state,
      change,
      {
        'amount': change.amount,
        'previous_value': state.hitPointsCurrent,
        'resulting_value': resulting,
      },
      {'hit_points_current': resulting},
    );
  }

  String _condition(MechanicalChange change) {
    final condition = pyStrip(change.condition ?? '');
    if (condition.isEmpty) {
      throw const InvalidInputError('condition is required');
    }
    return condition;
  }

  MechanicalState _record(
    MechanicalState state,
    MechanicalChange change,
    Map<String, dynamic> record,
    Map<String, dynamic> updates,
  ) {
    final entry = MechanicalChangeRecord.validate({
      'change_type': change.changeType,
      'source': change.source,
      'reason': change.reason,
      'created_at': env.now(),
      ...record,
    }, env);
    return state.copyWith({
      ...updates,
      'audit_history': capRecent([
        ...state.json['audit_history'] as List,
        entry.json,
      ], maxAuditHistory),
    });
  }
}

/// [state] with [amount] temporary hit points (#1133): they never add up,
/// so the caller keeps the larger of two.
MechanicalState withTemporaryHitPoints(MechanicalState state, int amount) =>
    state.copyWith({'temporary_hit_points': amount > 0 ? amount : null});

/// The keys of a character's mechanical state the story keeps (#515): the
/// engine changes hit points and conditions and records them, and inventory
/// is kept as the story left it, with the items and gold the engine gave and
/// took (#570). Death saves (#568) and what was spent of
/// the resources and hit dice (#569) are the story's too; the resources
/// themselves are the card's maximums, so a sheet change reaches play.
const storyTrackedMechanicalKeys = {
  'hit_points_current',
  'conditions',
  'audit_history',
  'inventory',
  'death_save_successes',
  'death_save_failures',
  'resources_spent',
  'hit_dice_spent',
  'experience_points',
  'current_activity',
  'pursuit',
  'held_bonuses',
  'condition_timers',
  'concentration',
  'long_rest_ended',
  'died_at',
  'dead_turns',
  'temporary_hit_points',
  'gear_worn',
  'attuned',
  'charges_spent',
  'revival_penalty',
};

/// A character's state in a campaign (#515): [card] (the campaign card's
/// `mechanical`) with the [storyTrackedMechanicalKeys] the [story] row has.
/// Current hit points are lowered to the maximum when above it. With no
/// [story] it is [card]; with no [card] it is [story]; with neither, empty.
///
/// So a sheet edit (a new maximum, armor class, ability score, level or
/// proficiency) reaches the next turn, and what the story did to the
/// character is kept.
MechanicalState campaignMechanicalState({
  MechanicalState? card,
  MechanicalState? story,
  EngineEnv env = const EngineEnv(),
}) {
  if (story == null) {
    return card ?? MechanicalState.validate(const <String, dynamic>{}, env);
  }
  if (card == null) return story;
  final json = <String, dynamic>{
    ...card.json,
    for (final key in storyTrackedMechanicalKeys)
      if (story.json.containsKey(key)) key: story.json[key],
  };
  final current = json['hit_points_current'];
  final maximum = json['hit_points_maximum'];
  if (current is int && maximum is int && current > maximum) {
    json['hit_points_current'] = maximum;
  }
  _moveSpentHitDiceToSize(json: json, card: card, story: story);
  return MechanicalState.validate(json, env);
}

/// A character that had one die size when the story last kept its state, and
/// has several on the card now (a class with another die was added in the
/// campaign, ADR-021 point 7), counts its spent dice by size. The story's one
/// `hit_dice_spent` count is the old size's, so it moves to that size's
/// `hit_dice_d<size>` in `resources_spent` and is capped at the dice the card
/// gives it. Without this the dice spent before the change would come back.
void _moveSpentHitDiceToSize({
  required Map<String, dynamic> json,
  required MechanicalState card,
  required MechanicalState story,
}) {
  final spent = story.hitDiceSpent;
  final before = story.hitDiceBySize;
  final now = card.hitDiceBySize;
  if (spent < 1 || before.length != 1 || now.length < 2) return;
  final size = before.keys.single;
  final available = now[size];
  if (available == null) return;
  final key = '$hitDiceKeyPrefix$size';
  final bySize = <String, dynamic>{
    ...?(json['resources_spent'] as Map?)?.cast<String, dynamic>(),
  };
  if (bySize.containsKey(key)) return;
  bySize[key] = spent > available ? available : spent;
  json['resources_spent'] = bySize;
  json['hit_dice_spent'] = null;
}
