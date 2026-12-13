/// Deciding that a player's action needs a narrative check, before the
/// action is narrated: the model says whether a check applies and how hard
/// it is, and the engine sets the target number and rolls.
///
/// The backend has no counterpart (ADR-009: new engine features are built
/// here), so this has no parity fixtures. The roll itself is the ported
/// `NarrativeCheckEngine`'s.
library;

import 'character_sheet.dart';
import 'context.dart';
import 'models.dart';
import 'py_json.dart';
import 'py_text.dart';
import 'schema.dart';
import 'turn_output.dart';

/// The difficulties a model may choose, and the target number the engine
/// gives each. The model never sets the number itself.
const checkDifficulties = <String, int>{
  'easy': 10,
  'moderate': 15,
  'hard': 20,
  'very_hard': 25,
};

/// The abilities a check may use.
const checkAbilities = [
  'strength',
  'dexterity',
  'constitution',
  'intelligence',
  'wisdom',
  'charisma',
];

/// The ability score used for a character with no scores recorded.
const defaultAbilityScore = 10;

/// The most output a check decision needs.
const checkDecisionOutputTokens = 200;

/// The output limit of the one retry of a check decision that was cut off
/// at [checkDecisionOutputTokens] (#517).
///
/// The decision itself is a short JSON object, well inside 200 tokens. A
/// reply is cut off when the model reasons first, as some models do even
/// when asked to reason as little as they can, and reasoning counts toward
/// the limit. 1,000 tokens leaves room for that reasoning to end and the
/// decision to follow, while keeping the retry cheap and quick: it is paid
/// for, and the story waits for it.
const checkDecisionRetryOutputTokens = 1000;

/// How much of the last narration a check decision is given.
const _sceneSoFarLimit = 1500;

/// Tells the model how to say whether an action needs a check.
const checkDecisionInstructions =
    'You are the rules referee of a role-playing campaign. Decide whether the player\'s action needs a dice check before it is narrated. Do not narrate.\n'
    'A check is needed only when the outcome is uncertain and failing would matter. Talking, moving, looking around, and anything sure to work or sure to fail need none.\n'
    'Respond with exactly one JSON object and nothing else: no Markdown and no code fences.\n'
    'When no check is needed: {"check": null}\n'
    'When one is: {"check": {"kind": "<kind>", "ability": "<ability>", "skill": "<skill or save, or null>", "difficulty": "<difficulty>", "reason": "<why, in one sentence>"}}\n'
    '"kind" is "ability", "skill" or "saving_throw".\n'
    '"ability" is "strength", "dexterity", "constitution", "intelligence", "wisdom" or "charisma".\n'
    '"difficulty" is "easy", "moderate", "hard" or "very_hard".\n'
    'The engine sets the target number from the difficulty and rolls the dice. Never state a roll or a result.';

/// A check the model asked for.
class CheckDecision {
  const CheckDecision({
    required this.kind,
    required this.ability,
    required this.difficulty,
    this.skill,
    this.reason = '',
  });

  /// One of `CheckKind.values`.
  final String kind;

  /// One of [checkAbilities].
  final String ability;

  /// The skill or saving throw, when the model named one.
  final String? skill;

  /// A key of [checkDifficulties].
  final String difficulty;

  /// Why the model asked for the check.
  final String reason;
}

/// The messages that ask a model whether [playerInput] needs a check:
/// the instructions as the system message, then what the scene is and the
/// action, as player content.
///
/// [sceneContext] is the scene layer of the turn's prompt and
/// [lastNarration] the narration of the turn before, either of which may
/// be empty. Far smaller than a turn's prompt: it carries no SX-5 text, no
/// character sheets and no history.
List<ChatMessage> checkDecisionMessages({
  required String playerInput,
  String sceneContext = '',
  String lastNarration = '',
}) {
  final before = lastNarration.length > _sceneSoFarLimit
      ? lastNarration.substring(lastNarration.length - _sceneSoFarLimit)
      : lastNarration;
  final context = [
    if (pyStrip(sceneContext).isNotEmpty) sceneContext,
    if (pyStrip(before).isNotEmpty) 'What just happened:\n$before',
  ].join('\n\n');
  return [
    const ChatMessage('system', checkDecisionInstructions),
    if (context.isNotEmpty) ChatMessage('user', context),
    ChatMessage('user', 'Player action: $playerInput'),
  ];
}

/// How a model's reply to [checkDecisionMessages] reads.
class CheckDecisionReply {
  const CheckDecisionReply.none()
      : decision = null,
        readable = true;
  const CheckDecisionReply.check(CheckDecision this.decision) : readable = true;
  const CheckDecisionReply.unreadable()
      : decision = null,
        readable = false;

  /// The check asked for, or null when there is none.
  final CheckDecision? decision;

  /// False when the reply was not in the format. Such a reply asks for no
  /// check: the turn goes on without one.
  final bool readable;
}

/// Reads a model's reply to [checkDecisionMessages]. Nothing in a reply
/// can set a target number, a roll or a result: it names a kind, an
/// ability and a difficulty from fixed lists, and anything else makes the
/// reply unreadable.
CheckDecisionReply parseCheckDecision(String raw) {
  final Object? payload;
  try {
    payload = pyJsonDecode(stripCodeFence(raw));
  } on FormatException {
    return const CheckDecisionReply.unreadable();
  }
  if (payload is! Map<String, dynamic> || !payload.containsKey('check')) {
    return const CheckDecisionReply.unreadable();
  }
  final check = payload['check'];
  if (check == null) return const CheckDecisionReply.none();
  if (check is! Map<String, dynamic>) {
    return const CheckDecisionReply.unreadable();
  }
  final kind = check['kind'];
  final ability = check['ability'];
  final difficulty = check['difficulty'];
  final skill = check['skill'];
  final reason = check['reason'];
  if (kind is! String ||
      !CheckKind.values.contains(kind) ||
      ability is! String ||
      !checkAbilities.contains(ability) ||
      difficulty is! String ||
      !checkDifficulties.containsKey(difficulty) ||
      (skill != null && skill is! String)) {
    return const CheckDecisionReply.unreadable();
  }
  final named = skill is String ? pyStrip(skill) : '';
  return CheckDecisionReply.check(CheckDecision(
    kind: kind,
    ability: ability,
    difficulty: difficulty,
    skill: named.isEmpty
        ? null
        : named.length > 100
            ? named.substring(0, 100)
            : named,
    reason: reason is String ? pyStrip(reason) : '',
  ));
}

/// [name] as a skill key of the SRD data: lower case, with runs of spaces,
/// hyphens and underscores made one hyphen (`Sleight of Hand` is
/// `sleight-of-hand`).
String skillKey(String name) =>
    name.trim().toLowerCase().replaceAll(RegExp(r'[\s_-]+'), '-');

/// Whether a character with [sheet] is proficient in [decision]'s check: a
/// skill the sheet lists, or a saving throw of its class. An ability check
/// never is.
bool sheetProficient(CheckDecision decision, CharacterSheet sheet) =>
    switch (decision.kind) {
      CheckKind.skill => decision.skill != null &&
          sheet.skillProficiencies.contains(skillKey(decision.skill!)),
      CheckKind.savingThrow =>
        sheet.savingThrowProficiencies.contains(decision.ability),
      _ => false,
    };

/// The check to roll for [decision], for a character with [scores] (or
/// with [defaultAbilityScore] in every ability when none are recorded).
///
/// With a fifth edition [sheet] (#406) and the character's
/// [proficiencyBonus], a skill or saving throw the sheet marks proficient
/// adds the bonus. Without them the request is as before.
///
/// With [seed] the roll is always the same, so a turn that is tried again
/// does not roll again.
NarrativeCheckRequest checkRequest(
  CheckDecision decision, {
  AbilityScores? scores,
  int? seed,
  CharacterSheet? sheet,
  int? proficiencyBonus,
  EngineEnv env = const EngineEnv(),
}) =>
    NarrativeCheckRequest.validate({
      'check_kind': decision.kind,
      'ability': decision.ability,
      'skill_or_save': decision.skill,
      'ability_score':
          scores?.json[decision.ability] as int? ?? defaultAbilityScore,
      'dc': checkDifficulties[decision.difficulty],
      'seed': seed,
      if (sheet != null &&
          proficiencyBonus != null &&
          sheetProficient(decision, sheet)) ...{
        'proficient': true,
        'proficiency_bonus': proficiencyBonus,
      },
    }, env);

/// A seed for the check of turn [turnId]: the same for the same turn, so
/// trying a failed turn again cannot change the dice.
int checkSeed(String turnId) {
  // FNV-1a, kept to 31 bits.
  var hash = 0x811c9dc5;
  for (final unit in turnId.codeUnits) {
    hash = ((hash ^ unit) * 0x01000193) & 0x7fffffff;
  }
  return hash;
}

String _signed(int value) => value < 0 ? '$value' : '+$value';

String _capital(String text) =>
    text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);

/// [result] as the player is shown it: what was checked, the dice, each
/// modifier that counted, the total against the target, and the outcome.
String describeCheck(RuleCheckResult result) {
  final roll = result.breakdown;
  final skill = result.skillOrSave;
  final what = [
    _capital(result.ability),
    if (skill != null && skill.isNotEmpty) '($skill)',
    result.checkKind == CheckKind.savingThrow ? 'saving throw' : 'check',
  ].join(' ');
  final dice = roll.rolls.length > 1
      ? 'd20 ${roll.selectedRoll} (rolled ${roll.rolls.join(' and ')})'
      : 'd20 ${roll.selectedRoll}';
  final parts = [
    dice,
    if (roll.abilityModifier != 0) 'ability ${_signed(roll.abilityModifier)}',
    if (roll.proficiencyBonus != 0)
      'proficiency ${_signed(roll.proficiencyBonus)}',
    if (roll.otherModifier != 0) 'other ${_signed(roll.otherModifier)}',
  ].join(', ');
  return '$what: $parts = ${roll.total} against ${roll.dc}. '
      '${roll.success ? 'Success' : 'Failure'}.';
}

/// What a turn's prompt tells the model about [result]: the result is the
/// engine's and the narration must follow it.
String checkResultInstruction(RuleCheckResult result) => '[rules result]\n'
    'The engine rolled a check for this action, and its result is final.\n'
    '${describeCheck(result)}\n'
    'Narrate a ${result.breakdown.success ? 'success' : 'failure'} that fits '
    'the scene. Do not roll again, and do not change or contradict the '
    'result.';
