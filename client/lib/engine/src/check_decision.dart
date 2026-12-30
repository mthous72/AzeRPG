/// Deciding that a player's action needs a narrative check, before the
/// action is narrated: the model says whether a check applies and how hard
/// it is, and the engine sets the target number and rolls.
///
/// The backend has no counterpart (ADR-009: new engine features are built
/// here), so this has no parity fixtures. The roll itself is the ported
/// `NarrativeCheckEngine`'s.
library;

import 'spell_dice.dart';
import 'check_advantage.dart';
import 'check_stats.dart';
import 'context.dart';
import 'engine_rules.dart';
import 'house_rules.dart';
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

/// The output limit of a check decision. The decision itself, with the
/// attacks of a large fight listed beside it (#1081), fits in 700 tokens; the
/// rest is room for a model that always reasons a little first.
const checkDecisionOutputTokens = 1500;

/// The output limit of the one retry of a check decision that was cut off
/// at [checkDecisionOutputTokens] (#517).
///
/// The decision itself is a short JSON object, well inside that limit. A
/// reply is cut off when the model reasons first, as some models do even
/// when asked to reason as little as they can, and reasoning counts toward
/// the limit. 3,000 tokens leaves room for that reasoning to end and the
/// decision to follow, while keeping the retry cheap and quick: it is paid
/// for, and the story waits for it.
const checkDecisionRetryOutputTokens = 3000;

/// How much of the last narration a check decision is given.
const _sceneSoFarLimit = 1500;

/// When a check is needed. It names the risks and asks for each part of the
/// action, as cheaper models otherwise took an action with some talk in it
/// for talk, and asked for no check.
const checkNeededRule =
    'A check is needed when the outcome is uncertain and failing would matter. Ask for one when the action risks a fall, harm, being caught or noticed, or losing something that matters: sneaking, climbing, swimming, keeping balance, slipping past someone or breaking free, forcing or lifting something heavy, or careful work under pressure.\n'
    'An action often has several parts with talk between them. Look at each part, and ask for the one most likely to go wrong.\n'
    'Talking, moving where it is safe, looking around, and anything sure to work or sure to fail need none.';

/// When a check is needed in a fight. There [checkNeededRule] made a cheap
/// model drop the check beside an attack that happens either way.
const checkNeededRuleInFight =
    'A check is needed only when the outcome is uncertain and failing would matter. Talking, moving, looking around, and anything sure to work or sure to fail need none.';

/// Tells the model how to say whether an action needs a check.
const checkDecisionInstructions =
    'You are the rules referee of a role-playing campaign. Decide whether the player\'s action needs a dice check before it is narrated. Do not narrate.\n'
    '$checkNeededRule\n'
    'Respond with exactly one JSON object and nothing else: no Markdown and no code fences.\n'
    'When no check is needed: {"check": null}\n'
    'When one is: {"check": {"kind": "<kind>", "ability": "<ability>", "skill": "<skill or save, or null>", "difficulty": "<difficulty>", "reason": "<why, in one sentence>"}}\n'
    '"kind" is "ability", "skill" or "saving_throw".\n'
    '"ability" is "strength", "dexterity", "constitution", "intelligence", "wisdom" or "charisma".\n'
    '"difficulty" is "easy", "moderate", "hard" or "very_hard".\n'
    '$situationalAdvantageInstruction\n'
    'The engine sets the target number from the difficulty and rolls the dice. Never state a roll or a result.';

/// Tells the model how to say whether a character's action in a game master
/// story needs a check (#848). Written without the player-story wording, so
/// the game master wording rewrite never touches it; [checkDecisionInstructions]
/// stays as it is for a player story.
const checkDecisionInstructionsGameMaster =
    'You are the rules referee of a role-playing story told by a game master. Decide whether a character\'s action in the game master\'s direction needs a dice check before it is narrated. Do not narrate.\n'
    '$checkNeededRule At most one check is made.\n'
    'Respond with exactly one JSON object and nothing else: no Markdown and no code fences.\n'
    'When no check is needed: {"check": null}\n'
    'When one is: {"check": {"character": "<name>", "kind": "<kind>", "ability": "<ability>", "skill": "<skill or save, or null>", "difficulty": "<difficulty>", "reason": "<why, in one sentence>"}}\n'
    '"character" is the name of the one character who makes the check, exactly as it is written in the Characters line. A character who is down, at 0 hit points, is not in that line and cannot act: never name one.\n'
    '"kind" is "ability", "skill" or "saving_throw".\n'
    '"ability" is "strength", "dexterity", "constitution", "intelligence", "wisdom" or "charisma".\n'
    '"difficulty" is "easy", "moderate", "hard" or "very_hard".\n'
    '$situationalAdvantageInstruction\n'
    'The engine sets the target number from the difficulty and rolls the dice. Never state a roll or a result.';

/// The line of [checkDecisionInstructions] that lets the model ask for
/// advantage or disadvantage (#571).
const situationalAdvantageInstruction =
    'Add "advantage": "advantage" or "disadvantage" only when the situation clearly helps or hinders the action: help from an ally, a fitting tool, a good plan or a clear positional edge usually means advantage, and a clear hindrance disadvantage. The engine applies conditions and armor itself.';

/// [checkDecisionInstructions] under the campaign's engine [rules] (#670):
/// without [situationalAdvantageInstruction] when they give the situation
/// no advantage, so the model is not asked for what is not used. Under
/// the standard rules, exactly [checkDecisionInstructions].
String checkDecisionInstructionsFor(EngineRules rules) =>
    rules.situationalAdvantage
    ? checkDecisionInstructions
    : checkDecisionInstructions.replaceFirst(
        '$situationalAdvantageInstruction\n',
        '',
      );

/// [checkDecisionInstructionsGameMaster] under the campaign's engine [rules],
/// as [checkDecisionInstructionsFor] does for a player story.
String checkDecisionInstructionsGameMasterFor(EngineRules rules) =>
    rules.situationalAdvantage
    ? checkDecisionInstructionsGameMaster
    : checkDecisionInstructionsGameMaster.replaceFirst(
        '$situationalAdvantageInstruction\n',
        '',
      );

/// Words for getting past something.
final _obstacle = RegExp(
  r'\b('
  // Not at or on someone: that is the attack itself.
  r'(leap|leaps|jump|jumps|vault|vaults) (over|across|onto|up|down|the|a|an)'
  r'|(climb|climbs|scramble|scrambles) (up|onto|over|down|the|a|an)'
  r'|(sneak|sneaks|creep|creeps) (up|past|behind|around|through|into)'
  r'|(swing|swings) (across|over)'
  r'|(squeeze|squeezes|slip|slips|crawl|crawls) (through|past|between|under)'
  r'|(run|runs|walk|walks|balance|balances|edge|edges) (along|across)'
  // Themselves or a limb, not a sword pulled free.
  r'|(wrench|wrenches|twist|twists|pull|pulls|tear|tears|break|breaks) '
  r'(myself |(my )?(arms?|hands?|wrists?|legs?|foot) )?free'
  r'|(force|forces|break|breaks|kick|kicks) (open |down )?([a-z]+ ){0,3}'
  r'(door|lock|gate|window|hatch|chains?|bars)'
  r'|swim|swims'
  r')\b',
);

/// Words for attacking.
final _attackWord = RegExp(
  r'\b(attack|attacks|stab|stabs|strike|strikes|swing (at|my)|slash|slashes'
  r'|shoot|shoots|fire|cut|cuts|charge|charges|punch|punches|lunge|lunges'
  r'|loose|looses|drive|slit|thrust|hit|hits|throw|throws|hurl|smash|bash|kick|kicks|knock|knocks|shove|shoves|push|pushes|tackle|tackles|club|hack)\b',
);

/// Whether [action] says someone attacks.
bool namesAttack(String action) => _attackWord.hasMatch(action.toLowerCase());

/// Whether [action] names something to get past before it names an attack,
/// such as leaping a chasm and then stabbing (#1112). Cheap models often ask
/// for that check and leave out whether failing it stops the attack. English
/// only; a miss leaves the check dropped, as before.
bool obstacleBeforeAttack(String action) {
  final text = action.toLowerCase();
  final obstacle = _obstacle.firstMatch(text);
  if (obstacle == null) return false;
  final attack = _attackWord.firstMatch(text);
  // "Kick open the door" begins with both.
  return attack == null || attack.start >= obstacle.start;
}

/// A check the model asked for.
class CheckDecision {
  const CheckDecision({
    required this.kind,
    required this.ability,
    required this.difficulty,
    this.skill,
    this.reason = '',
    this.advantage = AdvantageState.normal,
    this.character,
    this.characterUnknown = false,
    this.unseenBy,
    this.target,
    this.tool,
    this.group = false,
    this.escape = false,
    this.sways,
    this.attitude,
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

  /// Whether the model said the situation gives the check advantage or
  /// disadvantage (#571): one of [AdvantageState.values].
  final String advantage;

  /// The cast member the check is for, as the cast writes the name (#848):
  /// set only by a game master story's reply naming a member of the cast
  /// (see [parseCheckDecision]), null otherwise. A player story's reply may
  /// name a companion too, when it is asked to (#1086).
  final String? character;

  /// Whether the reply named a character who is not in the cast.
  final bool characterUnknown;

  /// What creature a Stealth check gets past, as the model wrote it (#1127).
  final String? unseenBy;

  /// The number to beat instead of the difficulty's: that creature's passive
  /// Perception.
  final int? target;

  /// The tool it is made with (#1127), as the model or the sheet names it.
  final String? tool;

  /// Whether the whole party makes it, and half must succeed (#1127).
  final bool group;

  /// Whether it is to break free of a grapple (#1127).
  final bool escape;

  /// Whom a Charisma check tries to sway, as the model wrote it (#1131).
  final String? sways;

  /// What their attitude gives it.
  final AdvantageSource? attitude;

  /// It with [attitude], that of the one it tries to sway.
  CheckDecision meeting(AdvantageSource attitude) => _with(attitude: attitude);

  /// It with [tool], or with none.
  CheckDecision using(String? tool) => _with(tool: (tool,));

  /// It with [target] to beat.
  CheckDecision beating(int target) => _with(target: target);

  /// It at [difficulty] instead.
  CheckDecision at(String difficulty) => _with(difficulty: difficulty);

  CheckDecision _with({
    String? difficulty,
    int? target,
    (String?,)? tool,
    AdvantageSource? attitude,
  }) => CheckDecision(
    kind: kind,
    ability: ability,
    difficulty: difficulty ?? this.difficulty,
    skill: skill,
    reason: reason,
    advantage: advantage,
    character: character,
    characterUnknown: characterUnknown,
    unseenBy: unseenBy,
    target: target ?? this.target,
    tool: tool == null ? this.tool : tool.$1,
    group: group,
    escape: escape,
    sways: sways,
    attitude: attitude ?? this.attitude,
  );
}

/// Asks the check decision whether the whole party makes the check (#1127).
const groupRequest =
    'When everyone in the party makes the same attempt at once and they succeed or fail together, such as all sneaking past a sentry or all wading a river, also add "group": true inside "check". Otherwise leave it out.';

/// Asks the check decision whether a check breaks a grapple (#1127); [held]
/// are the grappled characters' names.
String escapeRequest(List<String> held) =>
    'Grappled: ${held.join(', ')}. When the check is theirs, to break free, make it a Strength (Athletics) or Dexterity (Acrobatics) check and also add "escape": true inside "check".';

/// Asks the check decision which creature a Stealth check gets past (#1127).
const sneakRequest =
    'When the check is Stealth to get past or hide from a creature, also add "unseen_by" inside "check": what that creature is, in a word or two, such as "goblin warrior" or "guard". Otherwise leave it out.';

/// The messages that ask a model whether [playerInput] needs a check:
/// the instructions as the system message, then what the scene is and the
/// action, as player content.
///
/// [sceneContext] is the scene layer of the turn's prompt and
/// [lastNarration] the narration of the turn before, either of which may
/// be empty. Far smaller than a turn's prompt: it carries no SX-5 text, no
/// character sheets and no history.
///
/// [houseRules], the campaign's house rules (see `houseRulesText`, #670),
/// follow the instructions in the system message, so a rule such as "no
/// rolls in social scenes" is kept when deciding. Empty, the system
/// message is as before.
///
/// [rules], the campaign's engine rules (#670), choose the instructions
/// (see [checkDecisionInstructionsFor]).
///
/// With [gameMaster] (#848) the instructions are
/// [checkDecisionInstructionsGameMaster], the request names the [cast] on a
/// `Characters:` line, and the input is the game master's direction. A
/// player story's messages are exactly as before.
///
/// With [inFight], foes are in the scene, and [checkNeededRuleInFight] says
/// when a check is needed.
///
/// [fighting] (see `fightPlanRequest`, #1081), in a campaign whose fights the
/// engine keeps, asks for the turn's attacks in the same reply.
List<ChatMessage> checkDecisionMessages({
  required String playerInput,
  String sceneContext = '',
  String lastNarration = '',
  String houseRules = '',
  EngineRules rules = EngineRules.standard,
  bool gameMaster = false,
  List<String> cast = const [],
  String fighting = '',
  bool inFight = false,
}) {
  final instructions = gameMaster
      ? checkDecisionInstructionsGameMasterFor(rules)
      : checkDecisionInstructionsFor(rules);
  final before = lastNarration.length > _sceneSoFarLimit
      ? cutTextStart(lastNarration, _sceneSoFarLimit)
      : lastNarration;
  final context = [
    if (pyStrip(sceneContext).isNotEmpty) sceneContext,
    if (pyStrip(before).isNotEmpty) 'What just happened:\n$before',
  ].join('\n\n');
  return [
    ChatMessage(
      'system',
      withHouseRules(
        [
          inFight
              ? instructions.replaceFirst(
                  checkNeededRule,
                  checkNeededRuleInFight,
                )
              : instructions,
          if (fighting.isNotEmpty) fighting,
        ].join('\n\n'),
        houseRules,
      ),
    ),
    if (context.isNotEmpty) ChatMessage('user', context),
    if (gameMaster) ...[
      ChatMessage('user', 'Characters: ${cast.join(', ')}'),
      ChatMessage('user', 'Direction: $playerInput'),
    ] else
      ChatMessage('user', 'Player action: $playerInput'),
  ];
}

/// How a model's reply to [checkDecisionMessages] reads.
class CheckDecisionReply {
  const CheckDecisionReply.none() : decision = null, readable = true;
  const CheckDecisionReply.check(CheckDecision this.decision) : readable = true;
  const CheckDecisionReply.unreadable() : decision = null, readable = false;

  /// The check asked for, or null when there is none.
  final CheckDecision? decision;

  /// False when the reply was not in the format. Such a reply asks for no
  /// check: the turn goes on without one.
  final bool readable;
}

/// What a model writes as the skill when it means a saving throw, as
/// [skillKey] gives it (#1236).
const _saveNames = {'save', 'saving-throw'};

/// Reads a model's reply to [checkDecisionMessages]. Nothing in a reply
/// can set a target number, a roll or a result: it names a kind, an
/// ability and a difficulty from fixed lists, and anything else makes the
/// reply unreadable.
///
/// The optional `advantage` is `advantage` or `disadvantage` (#571). Any
/// other value, or none, is a normal roll: the model's call is a hint, so a
/// bad one is ignored rather than losing the check.
///
/// The skill is made canonical here, once, so the roll, the advantage and
/// the line the player is shown all see the same skill (#686):
///
/// - A 5e skill (see [skillAbilities]), in any case and with any
///   separator, is named as the SRD names it (see [skillNames]):
///   `sleight_of_hand` is `Sleight of Hand`.
/// - A skill check, or an ability check of the skill's own ability, is that
///   skill check, rolled with the skill's ability: `{"kind": "ability",
///   "ability": "strength", "skill": "athletics"}` is a Strength
///   (Athletics) skill check, with proficiency when the character has it.
/// - An ability check of another ability keeps its ability and its kind,
///   and names the skill: 5e's variant rule of a skill with a different
///   ability, such as Strength (Intimidation) (see [checkRequest]).
/// - A skill of `save` or `saving_throw` is a saving throw of the named
///   ability, whatever the kind (#1236).
/// - Any other skill that is not a 5e skill is dropped, and the check is a
///   plain ability check of the named ability.
/// - A saving throw's skill or save is kept as the model wrote it, unless it
///   only says `save` or `saving_throw`, which the line already does.
///
/// With [cast] (#848), the names of a game master story's characters, the
/// reply's optional `character` is matched against them without regard to
/// case and surrounding space, and [CheckDecision.character] is the cast's
/// own spelling. A missing name, one that is not a string and one that is not
/// in the cast leave it null: the reply is still readable, and the caller
/// rolls nothing. Without [cast] (a player story) the field is ignored.
CheckDecisionReply parseCheckDecision(String raw, {List<String>? cast}) {
  final Object? payload;
  try {
    payload = pyJsonDecode(decisionText(raw));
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
  final advantage = check['advantage'];
  final asked = advantage is String ? pyStrip(advantage).toLowerCase() : '';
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
  String? character;
  var characterUnknown = false;
  if (cast != null && check['character'] is String) {
    final wanted = pyStrip(check['character'] as String).toLowerCase();
    characterUnknown = wanted.isNotEmpty;
    for (final name in cast) {
      if (wanted.isNotEmpty && pyStrip(name).toLowerCase() == wanted) {
        character = name;
        characterUnknown = false;
        break;
      }
    }
  }
  var checked = kind;
  var rolled = ability;
  String? shown;
  if (kind == CheckKind.savingThrow) {
    shown = named.isEmpty || _saveNames.contains(skillKey(named))
        ? null
        : named.length > 100
        ? cutText(named, 100)
        : named;
  } else if (named.isNotEmpty) {
    final key = skillKey(named);
    final usual = skillAbilities[key];
    if (usual != null) {
      // A 5e skill, by its SRD name. A skill check, or an ability check of
      // the skill's own ability, is that skill check with the skill's
      // ability; an ability check of another ability keeps it (the variant
      // rule, see [checkRequest]).
      shown = skillNames[key];
      if (kind == CheckKind.skill || ability == usual) {
        checked = CheckKind.skill;
        rolled = usual;
      }
    } else if (_saveNames.contains(key)) {
      // A save written as a skill (#1236).
      checked = CheckKind.savingThrow;
    } else {
      // Not a 5e skill: a plain check of the named ability.
      checked = CheckKind.ability;
    }
  }
  return CheckDecisionReply.check(
    CheckDecision(
      kind: checked,
      ability: rolled,
      difficulty: difficulty,
      skill: shown,
      reason: reason is String ? pyStrip(reason) : '',
      advantage:
          asked == AdvantageState.advantage ||
              asked == AdvantageState.disadvantage
          ? asked
          : AdvantageState.normal,
      character: character,
      characterUnknown: characterUnknown,
      unseenBy:
          skillKey(shown ?? '') == 'stealth' && check['unseen_by'] is String
          ? pyPromptLine(check['unseen_by'] as String, 60)
          : null,
      sways:
          rolled == 'charisma' &&
              checked != CheckKind.savingThrow &&
              check['sways'] is String
          ? pyPromptLine(check['sways'] as String, 100)
          : null,
      tool: kind != CheckKind.savingThrow && check['tool'] is String
          ? pyPromptLine(check['tool'] as String, 60)
          : null,
      group: check['group'] == true,
      escape: check['escape'] == true,
    ),
  );
}

/// The check to roll for [decision], for a character with [stats] (see
/// [CheckStats]; [CheckStats.none] when not given).
///
/// - A skill check uses the skill's own ability, whatever ability the model
///   named, when the skill is one of [skillAbilities]; otherwise the named
///   ability. It adds the skill's total from [stats] (#565): the ability
///   modifier, the proficiency bonus when the sheet marks the skill
///   proficient, and the rest of the total (such as Expertise or an
///   override) as the other modifier. A skill [stats] has no total for adds
///   the modifier, and the proficiency bonus when the sheet marks it.
/// - A saving throw uses the named ability, and its save's total likewise.
/// - An ability check that names a skill of [skillAbilities] (only when
///   the ability is not the skill's own, after [parseCheckDecision]) is 5e's
///   variant rule (#686): it keeps the named ability's modifier and adds the
///   skill's proficiency bonus and the rest of its total, such as
///   Expertise, but not the skill's own ability modifier.
/// - Any other ability check adds the named ability's modifier alone.
///
/// It is rolled with advantage or disadvantage as [checkAdvantageOf] gives
/// for the character's conditions and armor and the model's call, and the
/// penalties it gives, such as exhaustion's, are added to the other
/// modifier (#571).
///
/// The campaign's engine [rules] (#670) may turn those sources off, and
/// add [EngineRules.dcAdjustment] to the target number, which stays at
/// least 1.
///
/// With [seed] the roll is always the same, so a turn that is tried again
/// does not roll again.
NarrativeCheckRequest checkRequest(
  CheckDecision decision, {
  CheckStats stats = CheckStats.none,
  EngineRules rules = EngineRules.standard,
  int? seed,
  EngineEnv env = const EngineEnv(),
}) {
  final basis = _checkBasis(decision, stats);
  final effects = checkAdvantageOf(
    decision,
    stats: stats,
    rules: rules,
    seed: seed,
  );
  final other = (basis.rest + effects.penaltyTotal).clamp(-100, 100);
  return NarrativeCheckRequest.validate({
    'check_kind': decision.kind,
    'ability': basis.ability,
    'skill_or_save': decision.skill,
    'ability_score': stats.score(basis.ability),
    'dc': switch (decision.target) {
      final target? => _adjusted(target, rules),
      null => checkDc(decision.difficulty, rules),
    },
    'seed': seed,
    if (basis.addsProficiency) ...{
      'proficient': true,
      'proficiency_bonus': stats.proficiencyBonus,
    },
    if (other != 0) 'other_modifier': other,
    'advantage': effects.state,
  }, env);
}

/// What [checkRequest] rolls [decision] with, before the effects of the
/// character's state.
({
  String ability,
  bool skilled,
  bool addsProficiency,
  int rest,
  String? restSource,
})
_checkBasis(CheckDecision decision, CheckStats stats) {
  var ability = decision.ability;
  // The ability [total] already holds the modifier of.
  var totalAbility = ability;
  var proficient = false;
  int? total;
  // The sheet's name for the stat [total] is, to see if it is overridden.
  String? stat;
  String? statName;
  switch (decision.kind) {
    case CheckKind.skill:
      final skill = decision.skill;
      if (skill != null) {
        final key = skillKey(skill);
        ability = skillAbilities[key] ?? ability;
        totalAbility = ability;
        proficient = stats.skillProficiencies.contains(key);
        total = stats.skill(key);
        stat = 'skills.$key';
        statName = 'skill';
      }
    case CheckKind.ability:
      final skill = decision.skill;
      final usual = skill == null ? null : skillAbilities[skillKey(skill)];
      if (usual != null) {
        // The variant rule: the named ability, with the skill's proficiency.
        final key = skillKey(skill!);
        totalAbility = usual;
        proficient = stats.skillProficiencies.contains(key);
        total = stats.skill(key);
        stat = 'skills.$key';
        statName = 'skill';
      }
    case CheckKind.savingThrow:
      proficient = stats.savingThrowProficiencies.contains(ability);
      total = stats.save(ability);
      stat = 'saving_throws.${abilityKey(ability)}';
      statName = 'save';
  }
  final proficiencyBonus = stats.proficiencyBonus;
  final addsProficiency = proficient && proficiencyBonus != null;
  final rest = total == null
      ? 0
      : total -
            stats.modifier(totalAbility) -
            (addsProficiency ? proficiencyBonus : 0);
  return (
    ability: ability,
    skilled: proficient,
    // A tool adds it once, whether or not the skill did.
    addsProficiency:
        addsProficiency || decision.tool != null && proficiencyBonus != null,
    rest: rest,
    // What the rest of the total is, as the player is shown it (#879).
    restSource: rest == 0
        ? null
        : stats.overrides.contains(stat)
        ? 'sheet override'
        : '$statName bonus',
  );
}

/// The target number of a check of [difficulty], a key of
/// [checkDifficulties], under the campaign's engine [rules] (#670): with
/// their [EngineRules.dcAdjustment] added, and at least 1.
int checkDc(String difficulty, [EngineRules rules = EngineRules.standard]) =>
    _adjusted(checkDifficulties[difficulty]!, rules);

int _adjusted(int dc, EngineRules rules) =>
    rules.dcAdjustment == 0 ? dc : (dc + rules.dcAdjustment).clamp(1, 100);

/// The advantage and disadvantage of [decision]'s check for a character
/// with [stats] (see `checkAdvantage`, #571): from the character's
/// conditions and worn armor, and the model's own call, under the
/// campaign's engine [rules] (#670).
CheckAdvantage checkAdvantageOf(
  CheckDecision decision, {
  CheckStats stats = CheckStats.none,
  EngineRules rules = EngineRules.standard,
  // The check's seed, for the dice of Bless and Bane (#1134).
  int? seed,
}) {
  final basis = _checkBasis(decision, stats);
  var own = checkAdvantage(
    kind: decision.kind,
    ability: decision.ability,
    skill: decision.skill,
    requested: decision.advantage,
    stats: stats,
    rules: rules,
    adjustment: switch (basis.restSource) {
      final source? => CheckPenalty(source, basis.rest.clamp(-100, 100)),
      null => null,
    },
  );
  if (seed != null && decision.kind == CheckKind.savingThrow) {
    for (final die in spellDice(
      blessed: stats.blessed,
      baned: stats.baned,
      seed: seed,
    )) {
      own = own.withPenalty(die);
    }
  }
  final effects = switch (decision.attitude) {
    final attitude? => own.withSource(attitude),
    null => own,
  };
  return switch (decision.tool) {
    null => effects,
    // Skill and tool together (SRD 5.2.1, Tool Proficiency).
    final tool when basis.skilled => effects.withSource(
      AdvantageSource(AdvantageState.advantage, tool),
    ),
    final tool => effects.withEffect('proficient with $tool'),
  };
}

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

/// [result] as the player is shown it: what was checked, with what gave it
/// advantage or disadvantage ([advantage], #571), the dice, each modifier
/// that counted, the total against the target, and the outcome. Each of
/// [advantage]'s penalties is shown on its own, with its reason, and the
/// rest of the other modifier as `other`. The campaign's engine rules that
/// changed the check (#670) follow the outcome, such as `House rule: no
/// armor disadvantage.`
///
/// With [actor] (#848), a game master story's character, the line starts
/// with their name: `Teo: Dexterity check: ...`. Without, as for a player,
/// it is as it always was.
String describeCheck(
  RuleCheckResult result, {
  CheckAdvantage advantage = CheckAdvantage.none,
  String? actor,
}) {
  final roll = result.breakdown;
  final skill = result.skillOrSave;
  final what = [
    _capital(result.ability),
    if (skill != null && skill.isNotEmpty) '($skill)',
    result.checkKind == CheckKind.savingThrow ? 'saving throw' : 'check',
    if (advantage.autoFail == null) ?advantage.description,
  ].join(' ');
  final dice = roll.rolls.length > 1
      ? 'd20 ${roll.selectedRoll} (rolled ${roll.rolls.join(' and ')})'
      : 'd20 ${roll.selectedRoll}';
  final parts = [
    dice,
    if (roll.abilityModifier != 0) 'ability ${_signed(roll.abilityModifier)}',
    if (roll.proficiencyBonus != 0)
      'proficiency ${_signed(roll.proficiencyBonus)}',
    for (final adjustment in advantage.adjustments)
      '${adjustment.reason} ${_signed(adjustment.amount)}',
    if (roll.otherModifier - advantage.penaltyTotal - advantage.adjustmentTotal
        case final rest when rest != 0)
      'other ${_signed(rest)}',
    for (final penalty in advantage.penalties)
      '${penalty.reason}: ${_signed(penalty.amount)}',
  ].join(', ');
  final who = actor == null || actor.isEmpty ? '' : '$actor: ';
  // A save a condition fails (#877) has no dice to show.
  final outcome = switch (advantage.autoFail) {
    final reason? => '$who$what: $reason. Failure.',
    null =>
      '$who$what: $parts = ${roll.total} against ${roll.dc}. '
          '${roll.success ? 'Success' : 'Failure'}.',
  };
  return [
    outcome,
    ?advantage.effectsDescription,
    ?advantage.houseRulesDescription,
  ].join(' ');
}

/// What a turn's prompt tells the model about [result], rolled with
/// [advantage]: the result is the engine's and the narration must follow
/// it.
///
/// With [actor] (#848) the check is that character's: "The engine rolled a
/// check for Teo's action...".
String checkResultInstruction(
  RuleCheckResult result, {
  CheckAdvantage advantage = CheckAdvantage.none,
  String? actor,
}) =>
    '[rules result]\n'
    'The engine ${advantage.autoFail == null ? 'rolled' : 'resolved'} a check for '
    '${actor == null || actor.isEmpty ? 'this action' : "$actor's action"}, '
    'and its result is final.\n'
    '${describeCheck(result, advantage: advantage, actor: actor)}\n'
    'Narrate a ${result.breakdown.success ? 'success' : 'failure'} that fits '
    'the scene. Do not roll again, and do not change or contradict the '
    'result.'
    '${result.breakdown.success ? '' : '\n$failedCheckGainInstruction'}';

/// The key of a saved roll's payload that keeps a group check's lines.
const groupKey = 'group';

/// As [checkResultInstruction], for a check the whole party made (#1127):
/// [lines] are each roll and then what came of them.
String groupResultInstruction(List<String> lines) =>
    '[rules result]\n'
    'The engine rolled a group check, and its result is final.\n'
    '${lines.join('\n')}\n'
    'Narrate the whole group succeeding or failing together, as the last line '
    'says. Do not roll again, and do not change or contradict the result.'
    '${lines.last.endsWith('fails.') ? '\n$failedCheckGainInstruction' : ''}';

/// Added to [checkResultInstruction] for a failed check (#1210), so that what
/// was tried for is not handed over anyway.
const failedCheckGainInstruction =
    'The failed action gets nothing it was trying for: do not narrate it as '
    'obtained, and add no item_gained or gold for it. What is bought or '
    'freely given on this turn is still received. A failed attempt to get a '
    'better price or a favor does not stop a purchase the player pays the '
    'asking price for.';

/// The name a game master story's check outcome payload records for the
/// character the check was rolled for (#848): the `actor` string, or null
/// for anything that is not a non-empty string.
String? checkActorOf(Object? payload) {
  if (payload is! Map) return null;
  final actor = payload['actor'];
  if (actor is! String) return null;
  final trimmed = pyStrip(actor);
  return trimmed.isEmpty ? null : trimmed;
}
