/// Narrative checks: a port of `backend/app/engine/rules.py`.
library;

import 'dart:math';

import 'models.dart';
import 'py_random.dart';
import 'schema.dart';

String _signed(int value) => value < 0 ? '$value' : '+$value';

class NarrativeCheckEngine {
  const NarrativeCheckEngine({this.env = const EngineEnv()});

  final EngineEnv env;

  /// Rolls [request]'s check. A request with a seed always rolls the same
  /// dice, and the same dice as the backend rolls for that seed.
  RuleCheckResult resolve(NarrativeCheckRequest request) {
    final dice = PyRandom(request.seed);
    final rollCount = request.advantage == AdvantageState.normal ? 1 : 2;
    final rolls = [for (var i = 0; i < rollCount; i++) dice.randint(1, 20)];
    final selected = switch (request.advantage) {
      AdvantageState.advantage => rolls.reduce(max),
      AdvantageState.disadvantage => rolls.reduce(min),
      _ => rolls.first,
    };
    final abilityModifier = ((request.abilityScore - 10) / 2).floor();
    final proficiency = request.proficient ? request.proficiencyBonus : 0;
    final total =
        selected + abilityModifier + proficiency + request.otherModifier;
    return RuleCheckResult.validate({
      'check_kind': request.checkKind,
      'ability': request.ability,
      'skill_or_save': request.skillOrSave,
      'breakdown': {
        'rolls': rolls,
        'selected_roll': selected,
        'ability_modifier': abilityModifier,
        'proficiency_bonus': proficiency,
        'other_modifier': request.otherModifier,
        'total': total,
        'dc': request.dc,
        'success': total >= request.dc,
        'natural_one': selected == 1,
        'natural_twenty': selected == 20,
      },
      'explanation': [
        'd20 $selected',
        'ability ${_signed(abilityModifier)}',
        'proficiency ${_signed(proficiency)}',
        'other ${_signed(request.otherModifier)}',
        'total $total vs DC ${request.dc}',
      ].join('; '),
    }, env);
  }

  /// [request]'s check failed without a roll (#877): a saving throw that a
  /// condition fails automatically. The result has the shape of a roll's and
  /// is valid, but its one die is a placeholder: the check's
  /// `CheckAdvantage.autoFail` says why it failed, and nothing the player or
  /// the model is shown includes a die.
  RuleCheckResult autoFail(NarrativeCheckRequest request, String reason) {
    final abilityModifier = ((request.abilityScore - 10) / 2).floor();
    return RuleCheckResult.validate({
      'check_kind': request.checkKind,
      'ability': request.ability,
      'skill_or_save': request.skillOrSave,
      'breakdown': {
        'rolls': [1],
        'selected_roll': 1,
        'ability_modifier': abilityModifier,
        'proficiency_bonus': request.proficient ? request.proficiencyBonus : 0,
        'other_modifier': request.otherModifier,
        'total': 0,
        'dc': request.dc,
        'success': false,
        'natural_one': false,
        'natural_twenty': false,
      },
      'explanation': 'automatic failure; $reason',
    }, env);
  }
}
