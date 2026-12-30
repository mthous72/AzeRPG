/// Hit points and conditions changed by turns: the model proposes damage,
/// healing or a condition for a character, and the engine checks the
/// proposal and applies it with `MechanicalStateEngine`, which records it
/// in the character's audit history.
///
/// The backend applies no mechanical change in a turn (ADR-009: new engine
/// features are built here), so this has no parity fixtures.
library;

import 'dart:convert';

import 'award_limits.dart';
import 'check_decision.dart' show checkAbilities, checkSeed;
import 'concentration.dart' show comesFrom;
import 'condition_timers.dart';
import 'context.dart' show ChatMessage;
import 'conditions.dart';
import 'death_aid.dart';
import 'death_saves.dart';
import 'engine_rules.dart';
import 'experience.dart';
import 'class_powers.dart' show isRaging;
import 'class_resources.dart';
import 'fight_round.dart'
    show
        FighterSheet,
        HealingCost,
        ItemUse,
        UseOption,
        grantsTemporaryHitPoints,
        healingResource,
        healsWithSlot,
        isHealingPotion,
        namesHealing,
        healingCost,
        rollHealing;
import 'held_bonuses.dart';
import 'inventory.dart';
import 'magic_items.dart';
import 'magic_uses.dart';
import 'mechanics.dart';
import 'models.dart';
import 'money_text.dart';
import 'proposal_applier.dart';
import 'py_text.dart';
import 'restores.dart';
import 'rests.dart';
import 'schema.dart';
import 'srd_rules.dart';
import 'scene_danger.dart' show BrokenRest;
import 'sheet_derivation.dart'
    show hitDiceResourcePrefix, pactSlotResourcePrefix, spellSlotResourcePrefix;
import 'world_clock.dart' show longRestMinutes;
import 'worn_gear.dart';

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
    this.shortRestResources = const {},
    this.creature = false,
    this.equipped = const {},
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

  /// The resource keys a short rest restores (#569): a Pact Magic caster's
  /// spell slots.
  final Set<String> shortRestResources;

  /// Whether this is a creature of the fight under way (see `Fight`, #1081),
  /// not a character: it dies at 0 hit points and keeps no items.
  final bool creature;

  /// What the character wore and held as this was read, by `gearKey`.
  final Set<String> equipped;

  /// Whether the character wears or holds [item] now.
  bool wears(String item) =>
      state.gearWorn[gearKey(item)] ?? equipped.contains(gearKey(item));

  MechanicalCharacter withState(MechanicalState state) => MechanicalCharacter(
    characterId: characterId,
    name: name,
    state: state,
    identity: identity,
    sheet: sheet,
    shortRestResources: shortRestResources,
    creature: creature,
    equipped: equipped,
  );

  /// [summary], after [identity] when there is one, then [sheet] on a line
  /// of its own when there is one.
  String get _line {
    final who = identity?.trim() ?? '';
    final line = who.isEmpty
        ? '$summary${_resources()}'
        : '$who; $summary${_resources()}';
    final sheet = this.sheet?.trim() ?? '';
    return sheet.isEmpty ? line : '$line\n  Sheet: $sheet';
  }

  bool get _hasSheet => sheet?.trim().isNotEmpty ?? false;

  /// What is left of the character's resources (#569), for one without a
  /// Sheet line (a Sheet line has its spell slots), and of their hit dice
  /// once any are spent.
  String _resources() {
    final remaining = state.remainingResources;
    final shown = [
      for (final MapEntry(:key, :value) in state.resources.entries)
        if (!key.startsWith(hitDiceResourcePrefix) &&
            !restoreCounterResources.contains(key) &&
            (!_hasSheet || !key.startsWith(spellSlotResourcePrefix)) &&
            (!_hasSheet || !key.startsWith(pactSlotResourcePrefix)))
          '${key.replaceAll('_', ' ')} ${remaining[key]} of $value',
    ];
    final dice = state.hitDiceRemaining;
    final sizes = state.hitDiceBySize;
    final left = state.hitDiceRemainingBySize;
    final several = sizes.length > 1;
    final spent = several
        ? left.entries.any((e) => e.value < sizes[e.key]!)
        : state.hitDiceSpent > 0;
    return [
      if (shown.isNotEmpty) '; resources: ${shown.join(', ')}',
      if (spent && dice != null)
        several
            ? '; hit dice ${[for (final e in left.entries) '${e.value} of ${sizes[e.key]}d${e.key}'].join(', ')}'
            : '; hit dice $dice of ${state.hitDiceTotal}',
      for (final bonus in state.heldBonuses) '; holds ${bonus.words}',
      if (state.concentration case final held?)
        '; concentrating on ${held.spell}',
    ].join();
  }

  /// Whether the character gives or holds dice such as Bardic Inspiration
  /// (#1086).
  bool get _inspires =>
      state.heldBonuses.isNotEmpty ||
      state.resources.containsKey(bardicInspirationResource);

  /// Whether the character has resources or hit dice to spend (#569).
  bool get _spends => state.resources.isNotEmpty || state.hitDiceTotal != null;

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
    final temporary = state.temporaryHitPoints == 0
        ? ''
        : ' and ${state.temporaryHitPoints} temporary';
    final conditions = state.conditions;
    final saves = _deathSaves(state);
    // What the conditions imply, such as incapacitated, and a Speed of 0
    // (#877): shown, not stored.
    final effects = conditionEffects(conditions).descriptions;
    final implied = effects.isEmpty ? '' : '; effects: ${effects.join(', ')}';
    return conditions.isEmpty
        ? '$hitPoints$temporary; no conditions$saves'
        : '$hitPoints$temporary; ${conditions.join(', ')}$saves$implied';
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

/// [deathSaveInstruction] for a game master story (#846), which has no
/// player character: any character at 0 hit points is dying. Used only
/// there, so the player text above stays as it is.
const gameMasterDeathSaveInstruction =
    'A character at 0 hit points is dying: the engine rolls their death saves each turn, and the result is final; never roll or narrate one yourself. '
    '$_stabilizeInstruction'
    'A character who is "dead" comes back only by "healing" with "with": "Revivify" or "Raise Dead" and "by" the caster.';

const _stabilizeInstruction =
    'When someone tries to stabilize a dying character, add a "condition_added" proposal with the condition "stable" for them, "by" who tries, and "with": "medicine", "healer\'s kit" or "spare the dying". The engine rolls the Medicine check, so narrate the attempt and not whether it works. ';

/// Added to [mechanicsInstructions] when a character is at 0 hit points
/// (#568): how the engine keeps dying, stable and dead.
const deathSaveInstruction =
    'The player character at 0 hit points is dying: the engine rolls their death saves each turn, and the result is final; never roll or narrate one yourself. '
    '$_stabilizeInstruction'
    'A character who is "dead" stays dead: never propose healing for them.';

/// Names the conditions the engine has rules for (#918), generated from the
/// conditions table so the two cannot drift. Free text stays legal.
final String conditionInstruction =
    'To put a condition on someone who could resist it, add "save" (the ability) and "difficulty": "easy", "moderate" or "hard". The engine rolls the save and the condition takes hold only if it fails, so narrate the attempt and not whether it works. '
    'Also give "from", who or what causes it; "lasts": "minute", "hour", "day" or "removed"; and "repeats": true when a new save each turn can end it. '
    'Leave "save" out for what nobody resists, such as dropping prone on purpose. '
    'A "condition" is best one of the SRD conditions, in lower case: '
    '${[for (final rule in srdConditions) rule.key].join(', ')} '
    '(exhaustion takes a level, such as "exhaustion 2"). '
    'Another state, such as "stable", "dead" or one the story makes up, is '
    'allowed: the engine keeps it, but it changes no checks.';

/// Added to the engine's instructions so the model knows each character's
/// hit points and conditions, and how to change them. [others] are the
/// campaign's other NPCs, whom a proposal names by name. [npc] is the
/// primary NPC, or null for a campaign that has none (#432): its line and
/// its "npc" target are left out.
///
/// A [player] of null is a game master story (#846): the characters are the
/// NPCs alone, each named by its name, and the text never says "player".
String mechanicsInstructions({
  required MechanicalCharacter? player,
  required MechanicalCharacter? npc,
  List<MechanicalCharacter> others = const [],
  bool experience = false,
}) {
  if (player == null) {
    return _gameMasterMechanicsInstructions([?npc, ...others]);
  }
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
      '${[for (final other in others) '- ${other.name} (another NPC): ${other._line}\n'].join()}'
      'When this turn\'s narration hurts, heals or changes the condition of ${listed == 2 ? 'either' : 'any'} of them, add one proposal for each change:\n'
      '{"type": "mechanical_change", "updates": {"character": $targets, "change": "<change>", "severity": "<severity>", "with": "<source>", "by": "<name>", "condition": "<condition>"}, "reason": "<what happened>"}\n'
      '"change" is "damage" with "severity", "healing" with "with" and "by", or "condition_added" or "condition_removed" with "condition".\n'
      '$conditionInstruction\n'
      '$rolledHarmInstruction\n'
      'Only propose damage or healing for a character whose hit points are recorded. A character at 0 hit points is unconscious until healed.\n'
      'Never state a number of hit points in the narration that the engine has not given; propose the change and let the engine apply it.'
      '${[player, ?npc, ...others].any((character) => character._atZeroHitPoints) ? '\n$deathSaveInstruction' : ''}'
      '${[player, ?npc, ...others].any((character) => character._spends) ? '\n$restInstruction' : ''}'
      '${[player, ?npc, ...others].any((character) => character._inspires) ? '\n$heldBonusInstruction' : ''}'
      '${[player, ?npc, ...others].any((character) => character._hasSheet) ? '\n$sheetSummaryInstruction\n$inventoryInstruction' : ''}'
      '${experience ? '\n${experienceInstruction(player)}' : ''}';
}

/// Added to [mechanicsInstructions]: what the model says of harm and healing,
/// whose dice are the engine's (#1081).
const rolledHarmInstruction =
    'The engine rolls all dice; never give or narrate a roll or an amount of damage or healing. Attacks are rolled for you, so propose damage only for harm that is not an attack, such as a fall, fire or a trap, '
    'with "severity": "minor" (a scrape or a scald), "serious" (it could bring down someone weak) or "deadly" (it could kill). '
    'For healing, "with" is the spell, potion or feature that heals, by its rules name, and "by" is who casts or uses it. '
    'When something in the world heals instead, such as a blessed spring or an herbal remedy, leave "with" out and give "size": "small", "medium" or "large" for how much it restores.';

/// [mechanicsInstructions] for a game master story (#846): [cast] are its
/// NPCs, the primary NPC first, each addressed by name. There is no XP.
String _gameMasterMechanicsInstructions(List<MechanicalCharacter> cast) {
  return 'Current state, kept by the engine:\n'
      '${[for (final character in cast) '- ${character.name} (an NPC): ${character._line}\n'].join()}'
      'When this turn\'s narration hurts, heals or changes the condition of ${cast.length == 2 ? 'either' : 'any'} of them, add one proposal for each change:\n'
      '{"type": "mechanical_change", "updates": {"character": "<the name of a character above>", "change": "<change>", "severity": "<severity>", "with": "<source>", "by": "<name>", "condition": "<condition>"}, "reason": "<what happened>"}\n'
      '"change" is "damage" with "severity", "healing" with "with" and "by", or "condition_added" or "condition_removed" with "condition".\n'
      '$conditionInstruction\n'
      '$rolledHarmInstruction\n'
      'Only propose damage or healing for a character whose hit points are recorded. A character at 0 hit points is dying.\n'
      'Never state a number of hit points in the narration that the engine has not given; propose the change and let the engine apply it.'
      '${cast.any((character) => character._atZeroHitPoints) ? '\n$gameMasterDeathSaveInstruction' : ''}'
      '${cast.any((character) => character._spends) ? '\n$restInstruction' : ''}'
      '${cast.any((character) => character._inspires) ? '\n$heldBonusInstruction' : ''}'
      '${cast.any((character) => character._hasSheet) ? '\n$sheetSummaryInstruction\n$inventoryInstruction' : ''}';
}

/// Added to [mechanicsInstructions] for a campaign that levels up by
/// experience (#801): the player character's XP, and how to award it.
String experienceInstruction(MechanicalCharacter player) {
  final xp = experienceOf(player.state);
  final level = player.state.level ?? levelForExperience(xp);
  final next = level >= 20
      ? 'They are at the highest level.'
      : 'Level ${level + 1} needs ${experienceForLevel(level + 1)} XP.';
  return 'Experience: ${player.name} has $xp XP. $next '
      'When the player character solves a problem, reaches a goal or gets past a threat without a fight, add a "mechanical_change" with "change": "xp_gained" and "amount": the XP earned, a whole number above 0. '
      'The engine pays for fights itself: propose none for one. '
      'Only the player character earns XP. A small success is tens of XP, a major goal hundreds. '
      'The engine keeps the total and offers the level: never state an XP total or a level it has not given.';
}

/// Added to [mechanicsInstructions] when a character has resources or hit
/// dice (#569): how to spend them and how to rest.
const restInstruction =
    'Resources and rests: when a character casts a spell of level 1 or higher or uses a limited resource, add a "mechanical_change" with "change": "resource_spent", "resource": the resource\'s name as listed (a spell slot is "spell_slots_<level>") and "amount". '
    'Use "resource_restored" with "resource" and "amount" when a feature gives some back. '
    'When the characters rest, add "short_rest" with "amount": the hit dice the character spends to heal (0 for none; with dice of several sizes, "hit_die" names the size, such as 6, and the largest left is spent without it), or "long_rest", which restores hit points, hit dice, spell slots and resources. '
    'The engine rolls the hit dice and keeps the counts: never state a number of slots, uses or hit points it has not given.';

/// Added to [mechanicsInstructions] when a character has a Sheet line
/// (#570): how items and money change.
const inventoryInstruction =
    'Items and gold: when a character picks up, buys or is given an item, add a "mechanical_change" with "change": "item_gained", "item" (its name) and, for several, "amount". '
    'When an item is used up, such as a potion, a scroll or ammunition, use "item_used"; when it is given away, sold, dropped or stolen, use "item_lost". Name it as the Sheet line lists it. '
    'When a character puts on or takes in hand an item they carry, use "item_equipped"; when they take one off, put it away or set it down, use "item_unequipped". Add neither for a change listed under [gear]. '
    'For money use "gold_changed" with "amount": a whole number, positive to gain and negative to spend or lose, and "coin": "copper", "silver" or "gold", the coin the story counts it in. '
    'Five silver pieces spent is "amount": -5, "coin": "silver". For a price in two coins, add one change for each. A sale or a purchase is an item change and a gold change. '
    'The engine keeps the items and the money: never state a total it has not given.';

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

/// The change type of a refused [rejected] proposal, for logs (#916): one of
/// the types the engine knows, else `other`. The model's own word is never
/// returned.
String mechanicalChangeWord(RejectedMechanicalProposal rejected) {
  final change = rejected.proposal.payload['change'];
  final known = {
    ...MechanicalChangeType.values,
    ...inventoryChangeTypes,
    ...restChangeTypes,
    bonusEndedChange,
    experienceGainedChange,
  };
  return change is String && known.contains(change) ? change : 'other';
}

/// One change a turn made, in words the player is shown.
class MechanicalOutcome {
  const MechanicalOutcome(this.target, this.summary);

  /// One of [MechanicalTarget.values].
  final String target;
  final String summary;
}

/// The engine's dice for the harm and healing a model proposes (#1081): never
/// an amount of its own, only how bad the harm is or what heals.
class RolledHarm {
  const RolledHarm({
    required this.roll,
    required this.heal,
    this.attacksRolled = false,
    this.slotsSpentBy = const {},
    this.powersSpent = const {},
    this.shooters = const {},
    this.inspiredBy = const {},
    this.ownSpells = const {},
    this.spellsRolled = const {},
    this.foesStand = false,
  });

  /// The damage of a [harmSeverities] word for the proposal at an index.
  final int Function(String severity, int index) roll;

  /// The hit points [using] gives back in the proposal at an index, when
  /// [by] (a key of the characters) casts or uses it, and what that costs
  /// [caster], who is them as they are now (#1124). With [paidLevel], the
  /// slot level of a cast already paid for, nothing more is charged. Throws
  /// a [ProposalRejection] when they cannot pay, or when neither [using]
  /// nor [size] says what heals. [missing] is what the healed one lacks.
  final ({int amount, HealingCost cost}) Function(
    String using,
    String by,
    MechanicalCharacter? caster,
    int index, {
    int? paidLevel,
    Object? size,
    int missing,
  })
  heal;

  /// Whether the engine rolled this turn's attacks: their damage is done, so
  /// a proposal for damage only repeats it and is passed over.
  final bool attacksRolled;

  /// Who fired ammunition the engine counted this turn, by target (#1135).
  final Set<String> shooters;

  /// The class powers the engine paid for this turn, by target (#1132).
  final Map<String, Set<String>> powersSpent;

  /// Who cast a spell in those attacks, by target: their slot is spent.
  final Set<String> slotsSpentBy;

  /// Whose Bardic Inspiration the engine dealt with this turn, by target: the
  /// use is spent, or was refused (#1086).
  final Set<String> inspiredBy;

  /// The spells the characters concentrate on, or did this turn, and who holds
  /// them, by name (#1134). While [foesStand], what such a spell does to hinder
  /// someone is meant for a foe: models at times name a companion or the
  /// caster instead.
  final Set<String> ownSpells;
  final bool foesStand;

  /// The conditions the engine rolled this turn's spells for (#1134): the
  /// story's own proposal of one only repeats it, and is passed over.
  final Set<String> spellsRolled;
}

/// The places in [proposals] of the healing that does not say what heals,
/// with the name of who it heals: only for a healer with a sheet, who is
/// refused without it (#1124).
List<({int index, String name})> unclearHealing(
  List<Map<String, dynamic>> proposals,
  Map<String, MechanicalCharacter> characters,
  Map<String, FighterSheet> sheets,
) {
  final found = <({int index, String name})>[];
  for (final (index, proposal) in proposals.indexed) {
    final updates = proposal['updates'];
    if (proposal['type'] != mechanicalChangeProposal ||
        updates is! Map ||
        updates['change'] != MechanicalChangeType.healing) {
      continue;
    }
    final named = updates['character'];
    final healed = named is String ? _target(characters, named) : null;
    final by = updates['by'];
    final from = (by is String ? _target(characters, by) : null) ?? healed;
    final using = updates['with'];
    if (healed == null || sheets[from]?.sheet == null) continue;
    if (namesHealing(using is String ? using : '', updates['size'])) continue;
    // A kit on the dying is no healing, so nothing to ask about (#1126).
    if (_stabilizingMeans(using) && isDying(characters[healed]!.state)) {
      continue;
    }
    found.add((index: index, name: characters[healed]!.name));
  }
  return found;
}

/// Asks what healed [names], one answer each, after a story that did not
/// say.
List<ChatMessage> healingQuestionMessages({
  required List<String> names,
  required String playerInput,
  required String narration,
}) => [
  const ChatMessage(
    'system',
    'A story healed someone without saying what healed them. Read the player\'s action and the story, and reply with only a JSON object: {"healing": [one answer for each numbered heal, in order]}. '
        'An answer is {"with": "<the spell, potion or feature, by its rules name>"}; or, when something in the world healed them, such as a spring or a remedy, {"size": "small", "medium" or "large"}; or {"nothing": true} when nobody was in fact healed. '
        'Name only what the action or the story shows. When you cannot tell, answer {}.',
  ),
  ChatMessage(
    'user',
    'The player\'s action: $playerInput\n\nThe story:\n$narration\n\n'
        'Healed:\n'
        '${[for (final (i, name) in names.indexed) '${i + 1}. $name'].join('\n')}',
  ),
];

/// [proposals] with what [reply] says healed, for those at [asked] (see
/// [unclearHealing]). A heal the reply takes back is left out; one it does
/// not answer is left as it was, and so refused.
List<Map<String, dynamic>> answeredHealing(
  List<Map<String, dynamic>> proposals,
  List<int> asked,
  String reply,
) {
  Object? answers;
  final start = reply.indexOf('{'), end = reply.lastIndexOf('}');
  if (start >= 0 && end > start) {
    try {
      final read = jsonDecode(reply.substring(start, end + 1));
      if (read is Map) answers = read['healing'];
    } on FormatException {
      // Not answered: refused as it was.
    }
  }
  if (answers is! List) return proposals;
  final result = <Map<String, dynamic>>[];
  for (final (index, proposal) in proposals.indexed) {
    final at = asked.indexOf(index);
    final answer = at >= 0 && at < answers.length ? answers[at] : null;
    if (answer is! Map) {
      result.add(proposal);
      continue;
    }
    if (answer['nothing'] == true) continue;
    final using = answer['with'], size = answer['size'];
    result.add({
      ...proposal,
      'updates': {
        ...proposal['updates'] as Map,
        if (using is String) 'with': using,
        if (using is! String && size is String) 'size': size,
      },
    });
  }
  return result;
}

/// What a healing proposal gives back and costs (see [RolledHarm.heal]),
/// for the turn [turnId] and the healer [by].
({int amount, HealingCost cost}) healingDose(
  String using,
  FighterSheet by,
  MechanicalCharacter? caster,
  int index, {
  required String turnId,
  SrdRules? rules,
  int? paidLevel,
  Object? size,
  int missing = 0,
}) {
  final cost = paidLevel != null || caster == null
      ? HealingCost.none
      : healingCost(using, caster, by, size: size, missing: missing);
  return (
    amount:
        cost.amount ??
        rollHealing(
          // A staff's healing is the spell it casts.
          cost.charge == null ? using : 'Cure Wounds',
          seed: checkSeed('$turnId:heal:$index'),
          by: by,
          rules: rules,
          slotLevel: paidLevel ?? cost.slotLevel,
          size: size,
        ),
    cost: cost,
  );
}

/// The characters after the player uses [use], picked before the turn
/// [turn] was sent (#1317): what it costs is paid and its healing rolled,
/// the same however often the turn is tried.
MechanicalResult applyItemUse(
  ItemUse use,
  Map<String, MechanicalCharacter> characters, {
  required String campaignId,
  required String turnId,
  required FighterSheet by,
  SrdRules? rules,
  EngineEnv env = const EngineEnv(),
  Aid? aid,
}) {
  // Whoever uses it, by key or by name: the main companion is keyed "npc".
  final from = _actor(characters, use.by) ?? MechanicalTarget.player;
  final player = characters[from]!;
  final turn = Turn.validate({
    'campaign_id': campaignId,
    'player_input': '-',
    'narration': '-',
    'proposed_updates': [
      {
        'type': mechanicalChangeProposal,
        'payload': {
          'character': use.target,
          'change': MechanicalChangeType.healing,
          'with': use.source,
          'by': from,
        },
        'reason': '${player.name} uses ${use.source}.',
        'source': engineMechanicalSource,
      },
    ],
  }, env);
  if (isDown(player.state)) {
    return MechanicalResult(
      characters: characters,
      rejected: [
        RejectedMechanicalProposal(
          turn.proposedUpdates.single,
          '${player.name} cannot act',
        ),
      ],
    );
  }
  // Slots and points turned into each other heal nothing (#1376).
  if (isMagicUse(use.source)) {
    try {
      final magic = useMagic(use.source, player.state, by.sheet);
      return MechanicalResult(
        characters: {...characters, from: player.withState(magic.state)},
        changed: {from},
        outcomes: [
          MechanicalOutcome(
            from,
            '${player.name} uses ${use.source} and ${magic.done}.',
          ),
        ],
      );
    } on ProposalRejection catch (refused) {
      return MechanicalResult(
        characters: characters,
        rejected: [
          RejectedMechanicalProposal(
            turn.proposedUpdates.single,
            refused.problem,
          ),
        ],
      );
    }
  }
  return applyMechanicalProposals(
    turn,
    characters,
    env: env,
    aid: aid,
    harm: RolledHarm(
      roll: (_, _) => 0,
      heal: (using, _, caster, index, {paidLevel, size, missing = 0}) =>
          healingDose(
            using,
            by,
            caster,
            index,
            turnId: '$turnId:use',
            rules: rules,
            paidLevel: paidLevel,
            size: size,
            missing: missing,
          ),
    ),
  );
}

/// Whether a proposal's [updates] only say again what [use] did (#1317): its
/// healing, its potion or what it spent.
bool repeatsUse(
  Map<dynamic, dynamic> updates,
  ItemUse use,
  Map<String, MechanicalCharacter> characters,
) {
  String plain(Object? text) =>
      '${text ?? ''}'.trim().toLowerCase().replaceAll(RegExp(r'[\s_-]+'), ' ');
  final named = updates['character'];
  final who = named is String ? _target(characters, named) : null;
  final source = plain(use.source);
  if (isMagicUse(use.source)) {
    return repeatsMagic(updates, use.source) ||
        (updates['change'] == itemUsedChange ||
                updates['change'] == itemLostChange) &&
            plain(updates['item']) == source;
  }
  return switch (updates['change']) {
    MechanicalChangeType.healing =>
      who == _target(characters, use.target) &&
          updates['size'] == null &&
          (plain(updates['with']) == source ||
              !namesHealing('${updates['with'] ?? ''}')),
    itemUsedChange || itemLostChange => plain(updates['item']) == source,
    resourceSpentChange =>
      ((healsWithSlot(use.source) || revivalSpell(use.source) != null) &&
              plain(updates['resource']).contains('slot')) ||
          (healingResource(use.source) != null &&
              plain(updates['resource']) == plain(healingResource(use.source))),
    _ => false,
  };
}

/// The kind of the outcome a turn keeps of what the player used (#1317).
const itemUseOutcomeKind = 'item_use';

/// What the player of the turn saved with [outcomes] used, or null.
ItemUse? savedItemUse(Object? outcomes) {
  final payload = _itemUsePayload(outcomes);
  final by = payload?['by'];
  return switch ((payload?['source'], payload?['target'])) {
    (final String source, final String target) => ItemUse(
      source,
      target,
      by is String ? by : ItemUse.self,
    ),
    _ => null,
  };
}

/// What using it did, in the words the player was shown.
List<String> savedItemUseLines(Object? outcomes) => [
  if (_itemUsePayload(outcomes)?['lines'] case final List lines)
    for (final line in lines)
      if (line is String) line,
];

Map<dynamic, dynamic>? _itemUsePayload(Object? outcomes) {
  if (outcomes is! List) return null;
  for (final outcome in outcomes) {
    if (outcome is Map && outcome['kind'] == itemUseOutcomeKind) {
      final payload = outcome['payload'];
      return payload is Map ? payload : null;
    }
  }
  return null;
}

/// Tells the story what the player used, already done (#1317), by the [done]
/// lines, or why it could not be, by the [refused] ones.
String usedInstruction(List<String> done, [List<String> refused = const []]) =>
    '[used]\n'
    '${[...done, ...refused].join('\n')}\n'
    '${done.isEmpty ? 'It did not happen. Narrate it that way.' : 'This is done: narrate it as it happened. Do not propose this healing, the item or what it spent again, and state no number.'}';

/// What a player can use before a turn, and who else it can be for.
class UseMenu {
  const UseMenu({
    required this.options,
    required this.self,
    this.others = const [],
    this.dead = false,
    this.revivals = const [],
    this.successors = const [],
    this.canBringNew = false,
  });

  /// Whether a saved or new player character can take over (#1330).
  final bool canBringNew;

  /// The characters the player of a dead character can carry on as (#1330).
  final List<({String id, String name})> successors;

  /// Whether the player character is dead, and who could revive them
  /// (#1126).
  final bool dead;
  final List<ItemUse> revivals;

  final List<UseOption> options;

  /// The player character's name.
  final String self;

  /// The campaign's other characters.
  final List<String> others;
}

/// How bad harm outside an attack may be.
const harmSeverities = ['minor', 'serious', 'deadly'];

/// What a turn's mechanical proposals did.
class MechanicalResult {
  const MechanicalResult({
    required this.characters,
    this.changed = const {},
    this.appliedIds = const [],
    this.outcomes = const [],
    this.rejected = const [],
    this.missingConditions = const [],
    this.flags = const [],
    this.unknownConditions = const [],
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

  /// What the engine did not take as the story wrote it (#1122), in words
  /// for the player.
  final List<String> flags;

  /// Each condition the turn added that the conditions table does not know
  /// (#877), by [MechanicalTarget]. It is stored all the same: the story may
  /// need a state of its own, such as `stable`.
  final List<({String target, String condition})> unknownConditions;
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
///
/// [characters] may have no [MechanicalTarget.player] (a game master story,
/// #846): an `xp_gained` proposal is then rejected. With [npcsDie] every
/// character follows the player's dying rules (see [dyingTargets]); without
/// it only the player does, and an NPC at 0 hit points is unconscious until
/// healed.
MechanicalResult applyMechanicalProposals(
  Turn turn,
  Map<String, MechanicalCharacter> characters, {
  EngineEnv env = const EngineEnv(),
  bool experience = false,
  bool npcsDie = false,
  EngineRules rules = EngineRules.standard,
  RolledHarm? harm,
  bool payments = false,
  // The fight pays the XP, or the coin, so the story's own is passed over
  // (#1119).
  bool fightPaysExperience = false,
  bool fightPaysCoin = false,
  // A finished beat pays coin, so the story's gift of it is passed over, and
  // what a sale brings is not (#1345).
  bool questPaysCoin = false,
  // Limit what the story awards, and hold a purchase or sale of one of
  // [priced] to its price (#1122). Off for what the engine itself pays.
  bool limits = false,
  List<SrdItem> priced = const [],
  // What a condition's saving throw is rolled with (#1123); none is rolled
  // without it.
  ConditionSaves? saves,
  // What the player picked to use, already applied: the story's own word of
  // it is passed over (#1317).
  ItemUse? used,
  List<ItemUse> alsoUsed = const [],
  // Whether foes are still standing, so that nobody can rest, and the time
  // in the story in minutes: without it long rests are not limited (#1125).
  bool inFight = false,
  int? clock,
  // The rest an encounter broke off this turn (#1326): no rest the reply
  // proposes is applied, and the engine gives what is still due.
  BrokenRest? brokenRest,
  // What stabilising and revival are judged by (#1126): without it "stable"
  // is taken as given and the dead stay dead.
  Aid? aid,
}) {
  final dying = dyingTargets(characters, npcsDie: npcsDie);
  final current = Map.of(characters);
  // What each feature has given back this turn (#1327).
  final restored = <String, int>{};
  final changed = <String>{};
  final outcomes = <MechanicalOutcome>[];
  final rejected = <RejectedMechanicalProposal>[];
  final missing = <({String target, String condition})>[];
  final unknown = <({String target, String condition})>[];
  // The targets the engine woke this turn: removing their unconsciousness
  // again is no contradiction.
  final woken = <String>{};
  // The money the turn's own words name, which decides a change's coin
  // (#1275).
  final words = moneyNamed('${turn.playerInput}\n${turn.narration}');
  // What the player's action states that they pay or are given (#1275): the
  // app keeps that, and passes over the model's own figure for it. Not on a
  // failed check, which may have stopped it.
  final kept =
      payments &&
      current[MechanicalTarget.player]?.sheet != null &&
      turn.rulesResults.every((result) => result.breakdown.success);
  final paid = kept ? statedPayment(turn.playerInput) : null;
  final received = kept ? statedReceipt(turn.playerInput) : null;
  // What the player is told the engine did not take as written (#1122).
  final flags = <String>[];
  final level =
      current[MechanicalTarget.player]?.state.level ??
      levelForExperience(
        current[MechanicalTarget.player]?.state.experiencePoints ?? 0,
      );
  var goldGiven = 0;
  var experienceGiven = 0;
  final trade = limits
      ? _trade(turn, current, words, priced, paid: paid, received: received)
      : _Trade.none;
  flags.addAll(trade.flags);
  if (brokenRest != null) {
    final resting = [
      for (final MapEntry(:key, :value) in current.entries)
        if (!value.creature && brokenRest.party.contains(value.name)) key,
    ];
    final first = resting.firstOrNull ?? current.keys.firstOrNull;
    if (first != null) {
      outcomes.add(MechanicalOutcome(first, brokenRest.notice));
    }
    for (final target in brokenRest.givesShortRest ? resting : <String>[]) {
      final before = current[target]!;
      try {
        final result = _applyRest(
          before,
          (
            target: target,
            change: shortRestChange,
            resource: null,
            amount: 0,
            dieSize: null,
            source: engineMechanicalSource,
            reason: 'broken long rest',
          ),
          seed: checkSeed('${turn.id}:broken-rest:$target'),
          env: env,
          rules: rules,
        );
        if (result == null) continue;
        current[target] = before.withState(result.state);
        changed.add(target);
        outcomes.add(MechanicalOutcome(target, result.summary));
      } on RestRejection {
        // Dead or at 0 hit points: no rest for them.
      }
    }
  }

  // Ends the dice [targets] hold that last an hour; whether any did.
  bool endBonuses(List<String> targets) {
    var ended = false;
    for (final target in targets) {
      final before = current[target]!;
      final after = endHourBonuses(before.state);
      final gone = before.state.heldBonuses.length - after.heldBonuses.length;
      if (gone < 1) continue;
      ended = true;
      current[target] = before.withState(after);
      changed.add(target);
      outcomes.add(
        MechanicalOutcome(
          target,
          '${before.name} no longer holds '
          '${before.state.heldBonuses.first.words}: its hour is over.',
        ),
      );
    }
    return ended;
  }

  // The slot level of each cast paid for, so that a spell that heals
  // several is paid once (#1124).
  final casts = <String, int>{};
  // Whether [proposal] spends what the engine charges for a healing proposal
  // of this turn: the model's own spending of it is passed over.
  bool paidByHealing(TurnProposal proposal) {
    if (harm == null) return false;
    final kind = proposal.payload['change'];
    final named = proposal.payload['character'];
    if (named is! String) return false;
    final spender = _target(current, named);
    if (spender == null) return false;
    for (final other in turn.proposedUpdates) {
      if (other.type != mechanicalChangeProposal ||
          other.payload['change'] != MechanicalChangeType.healing) {
        continue;
      }
      final by = other.payload['by'] ?? other.payload['character'];
      if (by is! String || _target(current, by) != spender) continue;
      final using = '${other.payload['with'] ?? ''}';
      if (kind == resourceSpentChange &&
          current[spender]!.sheet != null &&
          healsWithSlot(using) &&
          '${proposal.payload['resource']}'.toLowerCase().contains('slot')) {
        return true;
      }
      if (kind == resourceSpentChange &&
          healingResource(using) != null &&
          resourceKey(
                current[spender]!.state,
                '${proposal.payload['resource']}',
              ) ==
              healingResource(using)) {
        return true;
      }
      if (kind == itemUsedChange &&
          isHealingPotion('${proposal.payload['item']}', using)) {
        return true;
      }
    }
    return false;
  }

  // One try a turn to stabilise each character.
  final tried = <String>{};
  final applied = applyProposals(
    turn.proposedUpdates,
    accepts: (proposal) => proposal.type == mechanicalChangeProposal,
    cap: maxMechanicalChanges,
    onRejected: (proposal, rejection) =>
        rejected.add(RejectedMechanicalProposal(proposal, rejection.problem)),
    apply: (proposed, index) {
      var proposal = _withoutUnused(_asStabilizing(proposed, current));
      final kind = proposal.payload['change'];
      // Models often leave the name off an item or gold change: it is the
      // player character's, when the story has one (#1274). Before the
      // checks below, which look for who it names.
      if (inventoryChangeTypes.contains(kind) &&
          proposal.payload['character'] == null &&
          current.containsKey(MechanicalTarget.player)) {
        proposal = TurnProposal.raw({
          ...proposal.json,
          'payload': {
            ...proposal.payload,
            'character': MechanicalTarget.player,
          },
        });
      }
      if (harm != null && kind == MechanicalChangeType.damage) {
        if (harm.attacksRolled) return false;
        final severity = proposal.payload['severity'];
        if (severity is! String || !harmSeverities.contains(severity)) {
          throw const ProposalRejection(
            'the engine rolls damage: it needs a severity',
          );
        }
        proposal = TurnProposal.raw({
          ...proposal.json,
          'payload': {
            for (final MapEntry(:key, :value) in proposal.payload.entries)
              // A trap is often named the way healing is (#1204): the roll
              // needs neither.
              if (!const {'severity', 'with', 'by', 'size'}.contains(key))
                key: value,
            'amount': harm.roll(severity, index),
          },
        });
      }
      void Function()? pay;
      // Revivify and Raise Dead bring the dead back (#1126).
      if (aid != null && kind == MechanicalChangeType.healing) {
        final spell = revivalSpell(proposal.payload['with']);
        final named = proposal.payload['character'];
        final dead = named is String ? _target(current, named) : null;
        if (spell != null && dead != null) {
          if (!isDead(current[dead]!.state)) return false;
          final by = proposal.payload['by'];
          final caster = by is String ? _actor(current, by) : null;
          if (caster == null || caster == dead) {
            throw const ProposalRejection('nobody is there to cast it');
          }
          final done = revive(
            spell,
            current[caster]!,
            aid.sheets[caster] ?? const FighterSheet(),
            current[dead]!,
            clock: aid.clock,
            env: env,
          );
          current[caster] = current[caster]!.withState(done.caster);
          current[dead] = current[dead]!.withState(done.dead);
          changed.addAll([caster, dead]);
          outcomes.add(
            MechanicalOutcome(
              dead,
              '${current[caster]!.name} brings ${current[dead]!.name} back '
              'from death.',
            ),
          );
          return true;
        }
      }
      if ([
        ?used,
        ...alsoUsed,
      ].any((one) => repeatsUse(proposal.payload, one, current))) {
        return false;
      }
      if (paidByHealing(proposal)) return false;
      if (harm != null && kind == MechanicalChangeType.healing) {
        final using = proposal.payload['with'];
        final by = proposal.payload['by'];
        final named = proposal.payload['character'];
        final healed = named is String ? _target(current, named) : null;
        // What is not said is an ordinary draught of their own.
        final source = using is String ? using : '';
        final from =
            (by is String ? _target(current, by) : null) ?? healed ?? '';
        final once = '$from:${source.toLowerCase()}';
        final hurt = current[healed ?? from]?.state;
        final dose = harm.heal(
          source,
          from,
          current[from],
          index,
          paidLevel: casts[once],
          size: proposal.payload['size'],
          missing:
              (hurt?.hitPointsMaximum ?? 0) - (hurt?.hitPointsCurrent ?? 0),
        );
        if (!dose.cost.isFree) {
          pay = () {
            final caster = current[from]!;
            current[from] = caster.withState(
              dose.cost.pay(caster.state, seed: turn.id),
            );
            changed.add(from);
            if (dose.cost.slot != null) casts[once] = dose.cost.slotLevel;
            final state = current[from]!.state;
            outcomes.add(
              MechanicalOutcome(from, switch (dose.cost) {
                HealingCost(:final potion?) => '${caster.name} uses $potion.',
                HealingCost(:final charge?) =>
                  '${caster.name} uses the ${charge.name} '
                      '(${chargesLeft(state, charge)} of ${charge.charges} '
                      'charges left).',
                HealingCost(:final use?, :final points)
                    when use == layOnHandsResource =>
                  '${caster.name} uses $points of Lay on Hands '
                      '(${state.remainingResources[use]} of '
                      '${state.resources[use]} left).',
                HealingCost(:final use?) =>
                  '${caster.name} uses ${resourceWords(use, 1)} '
                      '(${state.remainingResources[use]} of '
                      '${state.resources[use]} left).',
                _ =>
                  '${caster.name} spends a level ${dose.cost.slotLevel} '
                      'spell slot.',
              }),
            );
          };
        }
        // False Life is cast on oneself, and is no healing (#1133).
        if (grantsTemporaryHitPoints(source) && current[from] != null) {
          if (isDead(current[from]!.state)) {
            throw const ProposalRejection('the character is dead');
          }
          pay?.call();
          final caster = current[from]!;
          final held = caster.state.temporaryHitPoints;
          final kept = dose.amount > held ? dose.amount : held;
          current[from] = caster.withState(
            withTemporaryHitPoints(caster.state, kept),
          );
          changed.add(from);
          outcomes.add(
            MechanicalOutcome(
              from,
              kept > held
                  ? '${caster.name} has $kept temporary hit points.'
                  : '${caster.name} keeps $held temporary hit points.',
            ),
          );
          return true;
        }
        proposal = TurnProposal.raw({
          ...proposal.json,
          'payload': {
            for (final MapEntry(:key, :value) in proposal.payload.entries)
              if (!const {'with', 'by', 'size'}.contains(key)) key: value,
            'amount': dose.amount,
          },
        });
      }
      if (harm != null && kind == resourceSpentChange) {
        final named = proposal.payload['character'];
        final spent = '${proposal.payload['resource']}'.toLowerCase();
        if (named is String &&
            spent.replaceAll(RegExp(r'[\s-]+'), '_').contains('slot') &&
            harm.slotsSpentBy.contains(_target(current, named))) {
          return false;
        }
        // Nor is a class power's use spent twice, nor a Rage that goes on
        // (#1132).
        if (named is String) {
          final target = _target(current, named);
          final key = target == null
              ? null
              : resourceKey(current[target]!.state, spent);
          if (key != null &&
              ((harm.powersSpent[target]?.contains(key) ?? false) ||
                  key == rageResource && isRaging(current[target]!.state))) {
            return false;
          }
        }
        if (named is String &&
            harm.inspiredBy.contains(_target(current, named)) &&
            resourceKey(current[_target(current, named)]!.state, spent) ==
                bardicInspirationResource) {
          return false;
        }
      }
      // An hour has passed for one who holds a die (#1086).
      if (kind == bonusEndedChange) {
        final target = _readBonusEnded(proposal, current);
        return endBonuses([target]);
      }
      // XP (#801).
      if (proposal.payload['change'] == experienceGainedChange) {
        if (fightPaysExperience) return false;
        var award = _readExperience(proposal, experience);
        final before = current[MechanicalTarget.player];
        if (before == null) {
          throw const ProposalRejection('the story has no player character');
        }
        if (limits) {
          final most = experienceLimit(level);
          final left = most - experienceGiven;
          if (award > left) {
            flags.add(
              'The story awarded ${before.name} $award XP, above the limit of '
              '$most a turn at level $level: it was cut to the limit.',
            );
            award = left;
          }
          if (award < 1) return false;
          experienceGiven += award;
        }
        final after = awardExperience(before.state, award);
        current[MechanicalTarget.player] = before.withState(after);
        changed.add(MechanicalTarget.player);
        outcomes.add(
          MechanicalOutcome(
            MechanicalTarget.player,
            '${before.name} gains $award XP (${experienceOf(after)} XP).',
          ),
        );
        return true;
      }
      // Items and gold (#570).
      if (inventoryChangeTypes.contains(proposal.payload['change'])) {
        final item = _readInventory(proposal, current);
        if (fightPaysCoin &&
            item.change == goldChangedChange &&
            item.target == MechanicalTarget.player &&
            item.amount > 0) {
          return false;
        }
        if (questPaysCoin &&
            item.change == goldChangedChange &&
            item.target == MechanicalTarget.player &&
            item.amount > 0 &&
            !trade.sale) {
          return false;
        }
        if (item.change == goldChangedChange &&
            item.target == MechanicalTarget.player &&
            (item.amount < 0 ? paid : received) != null) {
          return false;
        }
        final mine = item.target == MechanicalTarget.player;
        // A charge is not the item used up (#1135).
        if (item.change == itemUsedChange &&
            magicItem(item.item!)?.charges != null) {
          return false;
        }
        if (item.change == itemUsedChange &&
            (harm?.shooters.contains(item.target) ?? false) &&
            ammunitionOf(item.item!) != null) {
          return false;
        }
        // Nothing of a purchase that cannot be paid for (#1122).
        if (trade.refused &&
            mine &&
            (item.change == itemGainedChange ||
                item.change == goldChangedChange && item.amount < 0)) {
          return false;
        }
        // The list price is charged, or paid, in place of the story's.
        if (trade.settled != null &&
            mine &&
            item.change == goldChangedChange &&
            (item.amount < 0) == (trade.settled! < 0)) {
          return false;
        }
        final before = current[item.target]!;
        final wear = item.change == itemEquippedChange;
        if (wear || item.change == itemUnequippedChange) {
          if (!before._hasSheet) {
            throw const ProposalRejection('the character has no sheet');
          }
          if (before.wears(carriedName(before.state, item.item!)) == wear) {
            return false;
          }
        }
        var money = item.change == goldChangedChange
            ? (
                target: item.target,
                change: item.change,
                item: null,
                amount: item.amount,
                coin: coinFor(item.amount, item.coin, words),
              )
            : item;
        // What a sale brings is held to the item's price, not to the limit.
        if (limits &&
            item.change == goldChangedChange &&
            item.amount > 0 &&
            !(mine && trade.sale)) {
          final each = money.coin!.copper;
          final most = goldLimitCopper(level);
          final left = most - goldGiven;
          final given = money.amount * each;
          if (given > left) {
            flags.add(
              'The story gave ${before.name} '
              '${moneyEntries(given).join(', ')}, above the limit of '
              '${moneyEntries(most).join(', ')} a turn at level $level: it was '
              'cut to the limit.',
            );
            if (left < 1) return false;
            goldGiven = most;
            final after = changeMoney(before.state, left);
            current[item.target] = before.withState(after);
            changed.add(item.target);
            outcomes.add(
              MechanicalOutcome(
                item.target,
                '${before.name} gains ${moneyEntries(left).join(', ')} '
                '(${_moneyLeft(after)}).',
              ),
            );
            return true;
          }
          goldGiven += given;
        }
        final result = _applyInventory(before, money);
        current[item.target] = before.withState(result.state);
        changed.add(item.target);
        outcomes.add(MechanicalOutcome(item.target, result.summary));
        return true;
      }
      // Resources and rests (#569).
      if (restChangeTypes.contains(proposal.payload['change'])) {
        final rest = _readRest(proposal, current);
        final before = current[rest.target]!;
        if (brokenRest != null &&
            (rest.change == shortRestChange || rest.change == longRestChange)) {
          throw const RestRejection('the rest was broken off');
        }
        if (inFight &&
            (rest.change == shortRestChange || rest.change == longRestChange)) {
          throw const RestRejection('nobody can rest during a fight');
        }
        // Nothing comes back without a feature that gives it (#1327).
        if (rest.change == resourceRestoredChange &&
            ruledResource(rest.resource!)) {
          if (isDead(before.state)) {
            throw const RestRejection('the character is dead');
          }
          final back = featureRestore(
            before,
            rest.resource!,
            rest.amount,
            sheet: aid?.sheets[rest.target]?.sheet,
            action: turn.playerInput,
            shortRest:
                !inFight &&
                brokenRest == null &&
                turn.proposedUpdates.any(
                  (one) => one.payload['change'] == shortRestChange,
                ),
            used: restored,
          );
          if (back == null) return false;
          final left = back.state.remainingResources[rest.resource!];
          final most = back.state.resources[rest.resource!];
          current[rest.target] = before.withState(back.state);
          changed.add(rest.target);
          outcomes.add(
            MechanicalOutcome(
              rest.target,
              '${before.name} regains '
              '${resourceWords(rest.resource!, back.regained)} '
              '($left of $most).',
            ),
          );
          return true;
        }
        final result = _applyRest(
          before,
          rest,
          seed: hitDiceSeed(turn.id, index),
          env: env,
          rules: rules,
          clock: clock,
        );
        // Everyone's hour is over, not only that of the one named (#1086).
        final ended =
            (rest.change == shortRestChange || rest.change == longRestChange) &&
            endBonuses(current.keys.toList());
        if (result == null) return ended;
        current[rest.target] = before.withState(
          ended ? endHourBonuses(result.state) : result.state,
        );
        changed.add(rest.target);
        outcomes.add(MechanicalOutcome(rest.target, result.summary));
        return true;
      }
      // Stabilising is rolled for (#1126).
      if (proposal.payload['change'] == MechanicalChangeType.conditionAdded &&
          _stabilizes(proposal.payload)) {
        final named = proposal.payload['character'];
        final who = named is String ? _target(current, named) : null;
        if (aid != null && who != null && isDying(current[who]!.state)) {
          if (!tried.add(who)) return false;
          final by = proposal.payload['by'];
          final helper = by is String ? _actor(current, by) : null;
          if (helper == who) {
            throw const ProposalRejection('the dying cannot help themselves');
          }
          final attempt = tryStabilize(
            current[who]!.name,
            current[helper],
            aid.sheets[helper] ?? const FighterSheet(),
            using: proposal.payload['with'],
            seed: '${aid.turnId}:medicine:$who',
            rules: aid.rules,
          );
          outcomes.add(MechanicalOutcome(who, attempt.line));
          if (!attempt.stable) return false;
        }
        proposal = TurnProposal.raw({
          ...proposal.json,
          'payload': {
            for (final MapEntry(:key, :value) in proposal.payload.entries)
              if (key != 'with' && key != 'by') key: value,
          },
        });
      }
      // The save, source and duration of a condition (#1123), read apart
      // from the change itself.
      Map<String, dynamic> terms = const {};
      if (proposal.payload['change'] == MechanicalChangeType.conditionAdded) {
        terms = {
          for (final key in _conditionTerms)
            if (proposal.payload[key] case final Object value) key: value,
        };
        proposal = TurnProposal.raw({
          ...proposal.json,
          'payload': {
            for (final MapEntry(:key, :value) in proposal.payload.entries)
              if (!_conditionTerms.contains(key)) key: value,
          },
        });
      }
      var (target, change) = _read(proposal, current);
      final before = current[target]!;
      final player = dying.contains(target);
      final named = change.condition?.toLowerCase();
      // The dead stay dead (#568): Undo is the way back. No condition is
      // removed from them either, so `unconscious` cannot be cleared (#857).
      if (isDead(before.state) &&
          (change.changeType == MechanicalChangeType.healing ||
              change.changeType == MechanicalChangeType.conditionRemoved)) {
        throw const ProposalRejection('the character is dead');
      }
      // Only a dying character can be stabilized.
      if (change.changeType == MechanicalChangeType.conditionAdded &&
          named == stableCondition &&
          !isDying(before.state)) {
        return false;
      }
      // Damage at 0 hit points changes no hit points, but a dying player
      // character fails a death save, and a stable one is dying again.
      if (player &&
          change.changeType == MechanicalChangeType.damage &&
          before.state.hitPointsCurrent == 0) {
        final after = _damageAtZero(before.state, change, env);
        if (after == null) return false;
        current[target] = before.withState(after);
        changed.add(target);
        outcomes.add(
          MechanicalOutcome(
            target,
            _describeAtZero(before.name, change, after),
          ),
        );
        return true;
      }
      // The petrified take half damage, and nothing poisons them (#1123).
      if (_isUnder(before.state, 'petrified')) {
        if (change.changeType == MechanicalChangeType.damage) {
          if (change.amount < 2) return false;
          change = MechanicalChange(
            change.changeType,
            source: change.source,
            reason: change.reason,
            amount: change.amount ~/ 2,
          );
        } else if (change.changeType == MechanicalChangeType.conditionAdded &&
            parseCondition(change.condition!)?.key == 'poisoned') {
          throw const ProposalRejection('the character is immune to it');
        }
      }
      // A save the story names is rolled before the condition takes hold.
      final from = switch (terms['from']) {
        final String text when pyStrip(text).isNotEmpty => cutText(
          pyStrip(text),
          maxConditionLength,
        ),
        _ => null,
      };
      final ability = switch (terms['save']) {
        final String text
            when checkAbilities.contains(pyStrip(text).toLowerCase()) =>
          pyStrip(text).toLowerCase(),
        _ => null,
      };
      if (harm != null &&
          change.changeType == MechanicalChangeType.conditionAdded &&
          harm.spellsRolled.contains(parseCondition(change.condition!)?.key) &&
          (from == null || harm.ownSpells.any((one) => comesFrom(from, one)))) {
        return false;
      }
      if (from != null &&
          !before.creature &&
          change.changeType == MechanicalChangeType.conditionAdded &&
          harm != null &&
          harm.foesStand &&
          harm.ownSpells.any((one) => comesFrom(from, one))) {
        final hinders = parseCondition(change.condition!);
        if (hinders != null && hinders.key != 'invisible') {
          throw const ProposalRejection(
            'a character\'s own spell does not hinder their side in a fight',
          );
        }
      }
      int? dc;
      if (ability != null &&
          saves != null &&
          change.changeType == MechanicalChangeType.conditionAdded &&
          !isDead(before.state) &&
          !before.state.conditions.contains(change.condition)) {
        dc =
            (from == null ? null : saves.spellDc?.call(from, target)) ??
            saveDifficulties['${terms['difficulty']}'.toLowerCase()] ??
            saveDifficulties['moderate']!;
        final rolled = rollConditionSave(
          before.state,
          ability: ability,
          dc: dc,
          bonus: saves.bonus(target, ability),
          seed: '${saves.turnId}:save:$index',
          rules: rules,
        );
        outcomes.add(
          MechanicalOutcome(
            target,
            '${before.name}: ${rolled.roll}, '
            '${rolled.saved ? 'saved: not ${change.condition}' : 'failed'}.',
          ),
        );
        // Rolled and resisted: applied, though nothing changes.
        if (rolled.saved) return true;
      }
      var after = MechanicalStateEngine(env: env).apply(before.state, change);
      if (named == stableCondition) after = clearDeathSaves(after);
      if (saves != null &&
          change.changeType == MechanicalChangeType.conditionAdded) {
        after = _timed(
          after,
          change.condition!,
          from: from,
          save: dc == null ? null : ability,
          dc: dc,
          terms: terms,
          saves: saves,
        );
      }
      // Healing at full health, damage at 0, or a condition already so.
      final unchanged = change.condition == null
          ? after.hitPointsCurrent == before.state.hitPointsCurrent &&
                after.temporaryHitPoints == before.state.temporaryHitPoints
          : identical(_lastAudit(after), _lastAudit(before.state));
      if (unchanged) {
        if (pay != null) {
          pay();
          return true;
        }
        if (change.changeType == MechanicalChangeType.conditionRemoved &&
            !(woken.contains(target) &&
                change.condition!.toLowerCase() == unconsciousCondition)) {
          missing.add((target: target, condition: change.condition!));
        }
        return false;
      }
      // A condition no rule is known for (#877) is kept, and reported, so a
      // typo cannot pass for a harmless condition. The engine's own states
      // are not unknown.
      if (change.changeType == MechanicalChangeType.conditionAdded &&
          named != stableCondition &&
          named != deadCondition &&
          parseCondition(change.condition!) == null) {
        unknown.add((target: target, condition: change.condition!));
      }
      final woke = _wakes(before.state, after);
      after = _atZero(
        before.state,
        after,
        env,
        player: player,
        creature: before.creature,
        // What temporary hit points took is no part of massive damage.
        amount:
            change.amount -
            (before.state.temporaryHitPoints - after.temporaryHitPoints),
      );
      if (woke) woken.add(target);
      // Exhaustion kills at its sixth level (#1123).
      if (!isDead(after) &&
          change.changeType == MechanicalChangeType.conditionAdded &&
          parseCondition(change.condition!)?.level == maxExhaustionLevel) {
        after = killed(after, reason: 'exhaustion', env: env);
      }
      current[target] = before.withState(after);
      changed.add(target);
      outcomes.add(
        MechanicalOutcome(target, _describe(before, after, change, woke)),
      );
      pay?.call();
      return true;
    },
  );
  // Given first, so that it can be spent on the same turn.
  for (final copper in [?received, if (paid != null) -paid, ?trade.settled]) {
    final player = current[MechanicalTarget.player]!;
    try {
      final after = changeMoney(player.state, copper);
      current[MechanicalTarget.player] = player.withState(after);
      changed.add(MechanicalTarget.player);
      outcomes.add(
        MechanicalOutcome(
          MechanicalTarget.player,
          '${player.name} ${copper > 0 ? 'gains' : 'pays'} '
          '${moneyEntries(copper.abs()).join(', ')} '
          '(${_moneyLeft(after)} left).',
        ),
      );
    } on InventoryRejection catch (rejection) {
      rejected.add(
        RejectedMechanicalProposal(
          TurnProposal.raw(const {
            'type': mechanicalChangeProposal,
            'payload': {
              'character': MechanicalTarget.player,
              'change': goldChangedChange,
            },
          }),
          rejection.problem,
        ),
      );
    }
  }
  return MechanicalResult(
    characters: current,
    changed: changed,
    appliedIds: applied,
    outcomes: outcomes,
    rejected: rejected,
    missingConditions: missing,
    unknownConditions: unknown,
    flags: flags,
  );
}

/// The keys of [characters] that fall dying at 0 hit points, take death
/// save failures for damage there and die of massive damage (#568): the
/// player always, and every character when [npcsDie] (#846).
Set<String> dyingTargets(
  Map<String, MechanicalCharacter> characters, {
  required bool npcsDie,
}) => npcsDie
    ? {
        for (final MapEntry(:key, :value) in characters.entries)
          if (!value.creature) key,
      }
    : {
        if (characters.containsKey(MechanicalTarget.player))
          MechanicalTarget.player,
      };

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
  MechanicalState before,
  MechanicalState after,
  EngineEnv env, {
  bool player = false,
  bool creature = false,
  int? amount,
}) {
  final was = before.hitPointsCurrent;
  final now = after.hitPointsCurrent;
  if (was == null || now == null) return after;
  final engine = MechanicalStateEngine(env: env);
  if (was > 0 && now == 0) {
    if (creature) {
      return killed(after, reason: 'fell to 0 hit points', env: env);
    }
    var fallen = _unconscious(after) == null
        ? engine.addCondition(
            after,
            unconsciousCondition,
            source: engineMechanicalSource,
            reason: 'fell to 0 hit points',
          )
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
    var woken = engine.removeCondition(
      after,
      stored,
      source: engineMechanicalSource,
      reason: 'healed from 0 hit points',
    );
    final stable = woken.conditions
        .where((item) => item.toLowerCase() == stableCondition)
        .firstOrNull;
    if (stable != null) {
      woken = engine.removeCondition(
        woken,
        stable,
        source: engineMechanicalSource,
        reason: 'healed from 0 hit points',
      );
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
  MechanicalState before,
  MechanicalChange change,
  EngineEnv env,
) {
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
    state = startDeathSaves(
      MechanicalStateEngine(env: env).removeCondition(
        state,
        stable,
        source: engineMechanicalSource,
        reason: 'damaged while stable',
      ),
    );
  }
  return addDeathSaveFailures(
    state,
    1,
    reason: 'damaged while dying',
    env: env,
  );
}

String _describeAtZero(
  String name,
  MechanicalChange change,
  MechanicalState after,
) {
  if (isDead(after)) return '$name takes ${change.amount} damage and dies.';
  final failures = after.deathSaveFailures ?? 0;
  return '$name takes ${change.amount} damage while dying: a failed death '
      'save ($failures ${failures == 1 ? 'failure' : 'failures'}).';
}

/// [proposal] without the fields its change does not use (#1253). The
/// instructions show the fields of damage, healing and conditions in one
/// template, and models fill it in whole. An empty field says nothing, for any
/// change. A condition named with damage or healing is kept, and so refused:
/// it is a change of its own.
/// Whether [state] has the condition [key], or one that includes it.
bool _isUnder(MechanicalState state, String key) =>
    state.conditions.any((text) {
      final found = parseCondition(text);
      return found != null &&
          (found.key == key || found.rule.implies.contains(key));
    });

/// What a `condition_added` may say beyond the condition (#1123).
const _conditionTerms = {'save', 'difficulty', 'lasts', 'repeats', 'from'};

/// [state] with the timer of [condition], when its terms give it one.
MechanicalState _timed(
  MechanicalState state,
  String condition, {
  required String? from,
  required String? save,
  required int? dc,
  required Map<String, dynamic> terms,
  required ConditionSaves saves,
}) {
  if (!state.conditions.contains(condition)) return state;
  final lasts = '${terms['lasts']}'.toLowerCase();
  final turns = lasts == 'minute' ? minuteTurns : null;
  final minutes = conditionMinutes[lasts];
  final repeats = save != null && terms['repeats'] == true;
  if (from == null && turns == null && minutes == null && !repeats) {
    return state;
  }
  return withTimers(state, [
    for (final timer in state.conditionTimers)
      if (!timesCondition(timer, condition)) timer,
    ConditionTimer.raw({
      'condition': condition,
      'from': ?from,
      'save': ?save,
      'dc': ?dc,
      if (repeats) 'repeats': true,
      if (minutes != null) 'until': saves.clock + minutes,
      'turns': ?turns,
      'since': saves.turnId,
    }),
  ]);
}

TurnProposal _withoutUnused(TurnProposal proposal) {
  final unused = switch (proposal.payload['change']) {
    // Who stabilises, and with what, is rolled for (#1126).
    MechanicalChangeType.conditionAdded when _stabilizes(proposal.payload) =>
      const {'severity'},
    MechanicalChangeType.conditionAdded ||
    MechanicalChangeType.conditionRemoved => const {'severity', 'with', 'by'},
    MechanicalChangeType.healing => const {'severity'},
    // A sale's coin is sometimes put on the item as well (#1275).
    itemGainedChange || itemUsedChange || itemLostChange => const {'coin'},
    itemEquippedChange || itemUnequippedChange => const {'coin', 'amount'},
    _ => const <String>{},
  };
  bool dropped(String key, Object? value) =>
      unused.contains(key) ||
      value == null ||
      (value is String && pyStrip(value).isEmpty);
  final payload = proposal.payload;
  if (!payload.entries.any((entry) => dropped(entry.key, entry.value))) {
    return proposal;
  }
  return TurnProposal.raw({
    ...proposal.json,
    'payload': {
      for (final MapEntry(:key, :value) in payload.entries)
        if (!dropped(key, value)) key: value,
    },
  });
}

bool _stabilizingMeans(Object? using) => const {
  "healer's kit",
  'healers kit',
  'spare the dying',
  'medicine',
}.contains('${using ?? ''}'.trim().toLowerCase().replaceAll('\u2019', "'"));

/// A kit, spell or Medicine on a dying character is sometimes sent as healing
/// (#1126): it is the attempt to stabilise them.
TurnProposal _asStabilizing(
  TurnProposal proposal,
  Map<String, MechanicalCharacter> characters,
) {
  final payload = proposal.payload;
  if (payload['change'] != MechanicalChangeType.healing ||
      !_stabilizingMeans(payload['with'])) {
    return proposal;
  }
  final named = payload['character'];
  final who = named is String ? _target(characters, named) : null;
  if (who == null || !isDying(characters[who]!.state)) return proposal;
  return TurnProposal.raw({
    ...proposal.json,
    'payload': {
      'character': named,
      'change': MechanicalChangeType.conditionAdded,
      'condition': stableCondition,
      'with': payload['with'],
      'by': ?payload['by'],
    },
  });
}

bool _stabilizes(Map<String, dynamic> payload) =>
    '${payload['condition']}'.trim().toLowerCase() == stableCondition;

const _allowedKeys = {'character', 'change', 'amount', 'condition'};

/// An item or gold change (#570), read from a proposal.
typedef _InventoryChange = ({
  String target,
  String change,
  String? item,
  int amount,
  Coin? coin,
});

/// The XP an `xp_gained` proposal awards the player character (#801).
/// What a turn's purchase or sale comes to (#1122): whether it is [refused],
/// whether it is a [sale], and the copper pieces [settled] in place of the
/// story's own figure, negative when the player character pays.
class _Trade {
  const _Trade({
    this.refused = false,
    this.sale = false,
    this.settled,
    this.flags = const [],
  });

  static const none = _Trade();

  final bool refused;
  final bool sale;
  final int? settled;
  final List<String> flags;
}

/// Reads the player character's purchase or sale out of [turn]: items gained
/// with money spent, or lost with money got. A listed item is bought for
/// between half and one and a half times its price, and sold for up to it;
/// the list price, or half of it for a sale, is used in place of a figure
/// outside that. One the character cannot pay for is refused. A price the
/// player's action states ([paid]) stands.
_Trade _trade(
  Turn turn,
  Map<String, MechanicalCharacter> characters,
  List<({int amount, Coin coin})> words,
  List<SrdItem> priced, {
  int? paid,
  int? received,
}) {
  final player = characters[MechanicalTarget.player];
  if (player == null) return _Trade.none;
  final gained = <({String name, int amount})>[];
  final lost = <({String name, int amount})>[];
  var spent = 0;
  var got = 0;
  for (final proposed in turn.proposedUpdates.take(maxMechanicalChanges)) {
    if (proposed.type != mechanicalChangeProposal) continue;
    var proposal = _withoutUnused(proposed);
    if (!inventoryChangeTypes.contains(proposal.payload['change'])) continue;
    if (proposal.payload['character'] == null) {
      proposal = TurnProposal.raw({
        ...proposal.json,
        'payload': {...proposal.payload, 'character': MechanicalTarget.player},
      });
    }
    final _InventoryChange item;
    try {
      item = _readInventory(proposal, characters);
    } on ProposalRejection {
      continue;
    }
    if (item.target != MechanicalTarget.player) continue;
    if (item.change == goldChangedChange) {
      final copper =
          item.amount * coinFor(item.amount, item.coin, words).copper;
      copper < 0 ? spent -= copper : got += copper;
    } else if (item.change == itemGainedChange) {
      gained.add((name: item.item!, amount: item.amount));
    } else if (item.change == itemLostChange) {
      lost.add((name: item.item!, amount: item.amount));
    }
  }
  // The price of all of [items], or null when one is not listed.
  int? listed(List<({String name, int amount})> items) {
    var total = 0;
    for (final (:name, :amount) in items) {
      final price = listPriceCopper(priced, name, amount);
      if (price == null) return null;
      total += price;
    }
    return total;
  }

  String names(List<({String name, int amount})> items) => [
    for (final (:name, :amount) in items)
      amount > 1 ? itemEntry(name, amount) : name,
  ].join(', ');
  String worth(int copper) => moneyEntries(copper).join(', ');

  if (gained.isNotEmpty && (paid != null || spent > 0)) {
    final price = paid == null ? listed(gained) : null;
    // A figure far from the list price is not the price.
    final wrong =
        price != null &&
        price > 0 &&
        (spent * 2 < price || spent * 2 > price * 3);
    final cost = paid ?? (wrong ? price : spent);
    final held = copperOf(player.state) + (received ?? got);
    if (cost > held) {
      return _Trade(
        refused: true,
        flags: [
          '${player.name} could not pay ${worth(cost)} for ${names(gained)}: '
              'nothing was bought.',
        ],
      );
    }
    if (wrong) {
      return _Trade(
        settled: -price,
        flags: [
          '${player.name} paid the list price of ${worth(price)} for '
              '${names(gained)}, not the story\'s ${worth(spent)}.',
        ],
      );
    }
    return _Trade.none;
  }
  if (lost.isNotEmpty && got > 0 && received == null) {
    final price = listed(lost);
    if (price == null || price == 0) return _Trade.none;
    if (got <= price) return const _Trade(sale: true);
    final half = price ~/ 2;
    return _Trade(
      sale: true,
      settled: half,
      flags: [
        'The story paid ${worth(got)} for ${names(lost)}, above the list '
            'price: ${player.name} got half of it, ${worth(half)}.',
      ],
    );
  }
  return _Trade.none;
}

/// Throws a [ProposalRejection] when the campaign does not level up by experience,
/// or the proposal names another character or has an amount out of range.
int _readExperience(TurnProposal proposal, bool experience) {
  if (!experience) {
    throw const ProposalRejection(
      'this campaign levels up by milestones, not XP',
    );
  }
  final payload = proposal.payload;
  if (payload.keys.any(
    (key) => !{'character', 'change', 'amount'}.contains(key),
  )) {
    throw const ProposalRejection('it has fields a change does not have');
  }
  final named = payload['character'];
  if (named != null && named != MechanicalTarget.player) {
    throw const ProposalRejection('only the player character earns XP');
  }
  final amount = payload['amount'];
  if (amount is! int || amount < 1 || amount > maxExperienceChange) {
    throw const ProposalRejection('its amount is not a whole number in range');
  }
  return amount;
}

_InventoryChange _readInventory(
  TurnProposal proposal,
  Map<String, MechanicalCharacter> characters,
) {
  final payload = proposal.payload;
  final change = payload['change'] as String;
  final allowed = change == goldChangedChange
      ? {'character', 'change', 'amount', 'coin'}
      : {'character', 'change', 'item', 'amount'};
  if (payload.keys.any((key) => !allowed.contains(key))) {
    throw const ProposalRejection('it has fields a change does not have');
  }
  final named = payload['character'];
  final target = named is String ? _target(characters, named) : null;
  if (target == null) {
    throw const ProposalRejection('it names no character of the campaign');
  }
  if (characters[target]!.creature) {
    throw const ProposalRejection('a creature keeps no items or resources');
  }
  final amount = payload['amount'];
  if (change == goldChangedChange) {
    if (amount is! int || amount == 0 || amount.abs() > maxCoinChange) {
      throw const ProposalRejection(
        'its amount is not a whole number in range',
      );
    }
    final given = payload['coin'];
    final coin = given == null ? null : coinNamed(given);
    if (given != null && coin == null) {
      throw const ProposalRejection('its coin is not one of the coins');
    }
    return (
      target: target,
      change: change,
      item: null,
      amount: amount,
      coin: coin,
    );
  }
  final item = payload['item'];
  if (item is! String || !isItemName(item)) {
    throw const ProposalRejection(
      'its item is missing, too long or not an item',
    );
  }
  if (amount != null &&
      (amount is! int || amount < 1 || amount > maxItemChange)) {
    throw const ProposalRejection('its amount is not a whole number in range');
  }
  return (
    target: target,
    change: change,
    item: pyStrip(item),
    amount: amount as int? ?? 1,
    coin: null,
  );
}

/// What [item] does to [before], and what the player is told. Throws an
/// [InventoryRejection] when it may not be applied.
({MechanicalState state, String summary}) _applyInventory(
  MechanicalCharacter before,
  _InventoryChange item,
) {
  final state = before.state;
  final name = before.name;
  final many = item.amount > 1 ? '${item.amount} ' : '';
  switch (item.change) {
    case itemGainedChange:
      final after = addItem(state, item.item!, item.amount);
      return (state: after, summary: '$name gets $many${item.item}.');
    case goldChangedChange:
      final coin = item.coin!;
      final after = changeMoney(state, item.amount * coin.copper);
      final money = _moneyLeft(after);
      return (
        state: after,
        summary: item.amount > 0
            ? '$name gains ${item.amount} ${coin.short} ($money).'
            : '$name loses ${-item.amount} ${coin.short} ($money left).',
      );
    case itemEquippedChange || itemUnequippedChange:
      final worn = item.change == itemEquippedChange;
      final carried = carriedName(state, item.item!);
      return (
        state: withGear(state, carried, worn: worn),
        summary: gearLine(name, carried, on: worn),
      );
    default:
      // The item as the character carries it, so the player reads the same
      // name the Sheet line has.
      final carried = carriedName(state, item.item!);
      var after = removeItem(state, item.item!, item.amount);
      // The last of it is gone, so it is not worn either.
      if (before.wears(carried) &&
          !itemsOf(after).any((entry) => parseItem(entry).name == carried)) {
        after = withGear(after, carried, worn: false);
      }
      return (
        state: after,
        summary: item.change == itemUsedChange
            ? '$name uses $many$carried.'
            : '$name loses $many$carried.',
      );
  }
}

/// The money [state] carries, as the player is told it.
String _moneyLeft(MechanicalState state) {
  final held = moneyEntries(copperOf(state));
  return held.isEmpty ? '0 GP' : held.join(', ');
}

/// The target of a `bonus_ended` proposal (#1086).
String _readBonusEnded(
  TurnProposal proposal,
  Map<String, MechanicalCharacter> characters,
) {
  final payload = proposal.payload;
  if (payload.keys.any((key) => !{'character', 'change'}.contains(key))) {
    throw const ProposalRejection('it has fields a change does not have');
  }
  final named = payload['character'];
  final target = named is String ? _target(characters, named) : null;
  if (target == null) {
    throw const ProposalRejection('it names no character of the campaign');
  }
  return target;
}

/// A resource or rest change (#569), read from a proposal.
typedef _RestChange = ({
  String target,
  String change,
  String? resource,
  int amount,
  int? dieSize,
  String source,
  String reason,
});

_RestChange _readRest(
  TurnProposal proposal,
  Map<String, MechanicalCharacter> characters,
) {
  final payload = proposal.payload;
  final change = payload['change'] as String;
  final allowed = switch (change) {
    // An amount of 0 says nothing about a long rest (#1204).
    longRestChange when payload['amount'] == 0 => {
      'character',
      'change',
      'amount',
    },
    resourceSpentChange ||
    resourceRestoredChange => {'character', 'change', 'resource', 'amount'},
    shortRestChange => {'character', 'change', 'amount', 'hit_die'},
    _ => {'character', 'change'},
  };
  if (payload.keys.any((key) => !allowed.contains(key))) {
    throw const ProposalRejection('it has fields a change does not have');
  }
  final named = payload['character'];
  final target = named is String ? _target(characters, named) : null;
  if (target == null) {
    throw const ProposalRejection('it names no character of the campaign');
  }
  if (characters[target]!.creature) {
    throw const ProposalRejection('a creature keeps no items or resources');
  }
  final reason = pyStrip(proposal.reason).isEmpty
      ? defaultMechanicalReason
      : proposal.reason;
  final amount = payload['amount'];
  String? resource;
  int? dieSize;
  int count;
  switch (change) {
    case resourceSpentChange || resourceRestoredChange:
      final name = payload['resource'];
      resource = name is String
          ? resourceKey(characters[target]!.state, name)
          : null;
      if (resource == null) {
        throw const ProposalRejection('the character has no such resource');
      }
      if (amount != null &&
          (amount is! int || amount < 1 || amount > maxResourceChange)) {
        throw const ProposalRejection(
          'its amount is not a whole number in range',
        );
      }
      count = amount as int? ?? 1;
    case shortRestChange:
      if (amount != null &&
          (amount is! int || amount < 0 || amount > maxHitDiceSpent)) {
        throw const ProposalRejection(
          'its amount is not a whole number in range',
        );
      }
      count = amount as int? ?? 0;
      final picked = payload['hit_die'];
      if (picked != null) {
        // A die size the character has (ADR-021 point 7): 8 or "d8". Any
        // other is ignored, so a wrong guess does not lose the rest (#1213).
        final size = picked is int
            ? picked
            : picked is String
            ? int.tryParse(pyStrip(picked).toLowerCase().replaceFirst('d', ''))
            : null;
        if (characters[target]!.state.hitDiceBySize.containsKey(size)) {
          dieSize = size;
        }
      }
    default:
      count = 0;
  }
  return (
    target: target,
    change: change,
    resource: resource,
    amount: count,
    dieSize: dieSize,
    source: proposal.source,
    reason: reason,
  );
}

/// What [rest] does to [before], and what the player is told; null when it
/// changes nothing. Throws a [RestRejection] when it may not be applied.
({MechanicalState state, String summary})? _applyRest(
  MechanicalCharacter before,
  _RestChange rest, {
  required int seed,
  required EngineEnv env,
  EngineRules rules = EngineRules.standard,
  int? clock,
}) {
  final state = before.state;
  final name = before.name;
  if (isDead(state)) throw const RestRejection('the character is dead');
  switch (rest.change) {
    case resourceSpentChange:
      final key = rest.resource!;
      final after = spendResource(state, key, rest.amount);
      return (
        state: after,
        summary:
            '$name spends ${resourceWords(key, rest.amount)} '
            '(${after.remainingResources[key]} of ${after.resources[key]} left).',
      );
    case resourceRestoredChange:
      final key = rest.resource!;
      final after = restoreResource(state, key, rest.amount);
      final regained =
          (state.resourcesSpent[key] ?? 0) - (after.resourcesSpent[key] ?? 0);
      if (regained == 0) return null;
      return (
        state: after,
        summary:
            '$name regains ${resourceWords(key, regained)} '
            '(${after.remainingResources[key]} of ${after.resources[key]}).',
      );
    case shortRestChange:
      final result = shortRest(
        state,
        hitDice: rest.amount,
        seed: seed,
        dieSize: rest.dieSize,
        restores: before.shortRestResources,
        source: rest.source,
        reason: 'short rest',
        env: env,
      );
      if (_same(state, result.state)) return null;
      final hitPoints = result.state.hitPointsCurrent;
      final maximum = result.state.hitPointsMaximum;
      final slots = before.shortRestResources.any(
        (key) =>
            key != bardicInspirationResource &&
            (state.resourcesSpent[key] ?? 0) > 0,
      );
      final features = [
        for (final key in {...shortRestRegainsOne, ...shortRestRegainsAll})
          if ((state.resourcesSpent[key] ?? 0) >
              (result.state.resourcesSpent[key] ?? 0))
            resourceWords(key, 1),
      ];
      final inspiration =
          before.shortRestResources.contains(bardicInspirationResource) &&
          (state.resourcesSpent[bardicInspirationResource] ?? 0) > 0;
      return (
        state: result.state,
        summary: [
          result.dice > 0
              ? '$name takes a short rest and spends ${_diceWords(result)}: '
                    '${result.healed} hit points ($hitPoints/$maximum).'
              : '$name takes a short rest.',
          if (slots)
            before.shortRestResources.any(
                  (key) => key.startsWith(pactSlotResourcePrefix),
                )
                ? 'Pact slots restored.'
                : 'Spell slots restored.',
          if (inspiration) 'Bardic Inspiration restored.',
          if (features.isNotEmpty) 'Regained: ${features.join(', ')}.',
        ].join(' '),
      );
    default:
      final ends = clock == null ? null : clock + longRestMinutes;
      if (ends != null) {
        // The same rest, proposed twice in one turn.
        if (state.longRestEnded == ends) return null;
        // 16 hours must pass after one before the next starts (SRD 5.2.1).
        if (state.longRestEnded case final last?
            when clock! - last < _betweenLongRests) {
          throw const RestRejection(
            'a long rest was finished less than 16 hours ago',
          );
        }
      }
      var after = longRest(
        state,
        exhaustionRecovery: rules.exhaustionRecovery,
        source: rest.source,
        reason: 'long rest',
        env: env,
      );
      after = rechargeItems(after, seed: '$seed');
      final restored = !_same(state, after);
      final from = exhaustionLevelOf(state);
      final to = exhaustionLevelOf(after);
      if (ends != null) {
        after = after.copyWith({'long_rest_ended': ends});
      } else if (!restored && from == to) {
        return null;
      }
      return (
        state: after,
        summary: [
          restored
              ? '$name takes a long rest: hit points, hit dice, spell '
                    'slots and resources restored.'
              : '$name takes a long rest.',
          if (to < from)
            to == 0
                ? 'Exhaustion $from removed.'
                : 'Exhaustion $from down to $to.',
        ].join(' '),
      );
  }
}

const _betweenLongRests = 16 * 60;

/// The hit dice a short rest spent, in words: `2 hit dice`, and with
/// several die sizes `3 hit dice (2d10, 1d6)`.
String _diceWords(ShortRest result) {
  final words = '${result.dice} ${result.dice == 1 ? 'hit die' : 'hit dice'}';
  return result.sizes.length < 2 && result.state.hitDiceBySize.length < 2
      ? words
      : '$words (${[for (final e in result.sizes.entries) '${e.value}d${e.key}'].join(', ')})';
}

/// Whether [a] and [b] hold the same hit points, spent resources and hit
/// dice: a rest that found nothing to restore.
bool _same(MechanicalState a, MechanicalState b) =>
    a.hitPointsCurrent == b.hitPointsCurrent &&
    a.hitDiceSpent == b.hitDiceSpent &&
    a.temporaryHitPoints == b.temporaryHitPoints &&
    _sameSpent(a.resourcesSpent, b.resourcesSpent);

bool _sameSpent(Map<String, int> a, Map<String, int> b) =>
    a.length == b.length &&
    a.entries.every((entry) => b[entry.key] == entry.value);

(String, MechanicalChange) _read(
  TurnProposal proposal,
  Map<String, MechanicalCharacter> characters,
) {
  final payload = proposal.payload;
  if (payload.keys.any((key) => !_allowedKeys.contains(key))) {
    throw const ProposalRejection('it has fields a change does not have');
  }
  final named = payload['character'];
  final target = named is String ? _target(characters, named) : null;
  if (target == null) {
    throw const ProposalRejection('it names no character of the campaign');
  }
  final type = payload['change'];
  if (type is! String || !MechanicalChangeType.values.contains(type)) {
    throw const ProposalRejection('its change is not one the engine knows');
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
        throw const ProposalRejection(
          'its amount is not a whole number in range',
        );
      }
      if (state.hitPointsCurrent == null ||
          (type == MechanicalChangeType.healing &&
              state.hitPointsMaximum == null)) {
        throw const ProposalRejection(
          'the character has no hit points recorded',
        );
      }
      return (
        target,
        MechanicalChange(
          type,
          source: proposal.source,
          reason: reason,
          amount: amount,
        ),
      );
    default:
      final named = payload['condition'];
      if (payload.containsKey('amount') ||
          named is! String ||
          pyStrip(named).isEmpty ||
          pyStrip(named).length > maxConditionLength) {
        throw const ProposalRejection('its condition is missing or too long');
      }
      final condition = pyStrip(named).toLowerCase();
      // A condition is matched without regard to case, and a stored one
      // keeps its own spelling.
      final stored = state.conditions
          .where((item) => item.toLowerCase() == condition)
          .firstOrNull;
      return (
        target,
        MechanicalChange(
          type,
          source: proposal.source,
          reason: reason,
          condition: stored ?? condition,
        ),
      );
  }
}

/// The key of [characters] that [named] names: a [MechanicalTarget] as
/// it is, or another NPC's name without regard to case or surrounding
/// spaces. Null when it names none.
/// The name of the character a refused [rejected] proposal named, or null
/// when it named none of [characters] (#917). The name is the campaign's
/// own, never the model's spelling of it.
String? rejectedCharacterName(
  Map<String, MechanicalCharacter> characters,
  RejectedMechanicalProposal rejected,
) {
  final named = rejected.proposal.payload['character'];
  final target = named is String ? _target(characters, named) : null;
  return target == null ? null : characters[target]?.name;
}

/// [_target], also knowing the main companion by name, who is keyed "npc".
String? _actor(Map<String, MechanicalCharacter> characters, String named) =>
    _target(characters, named) ??
    characters.entries
        .where(
          (entry) =>
              pyStrip(entry.value.name).toLowerCase() ==
              pyStrip(named).toLowerCase(),
        )
        .firstOrNull
        ?.key;

String? _target(Map<String, MechanicalCharacter> characters, String named) {
  if (characters.containsKey(named)) return named;
  final name = pyStrip(named).toLowerCase();
  if (name.isEmpty) return null;
  for (final key in characters.keys) {
    if (MechanicalTarget.values.contains(key)) continue;
    if (pyStrip(key).toLowerCase() == name) return key;
  }
  // One of several creatures, named without its number: the first still up.
  for (final MapEntry(:key, :value) in characters.entries) {
    if (value.creature &&
        !isDead(value.state) &&
        key.toLowerCase().replaceFirst(RegExp(r' \d+$'), '') == name) {
      return key;
    }
  }
  return null;
}

String _describe(
  MechanicalCharacter before,
  MechanicalState after,
  MechanicalChange change,
  bool woke,
) {
  final name = before.name;
  final current = after.hitPointsCurrent;
  final maximum = after.hitPointsMaximum;
  final now = maximum == null ? '$current' : '$current/$maximum';
  final absorbed = before.state.temporaryHitPoints - after.temporaryHitPoints;
  return switch (change.changeType) {
    MechanicalChangeType.damage when absorbed > 0 && current != 0 =>
      absorbed >= change.amount
          ? '$name takes ${change.amount} damage, all on temporary hit points '
                '(${after.temporaryHitPoints} left).'
          : '$name takes ${change.amount} damage, $absorbed of it on temporary '
                'hit points ($now hit points).',
    MechanicalChangeType.damage =>
      current == 0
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

/// The newest entry of [state]'s audit history, or null when it has none.
/// A recorded change makes a new one, so comparing two states' newest
/// entries by identity says whether a change was recorded (the history is
/// capped, #577, so its length no longer does).
Object? _lastAudit(MechanicalState state) {
  final history = state.json['audit_history'] as List;
  return history.isEmpty ? null : history.last;
}
