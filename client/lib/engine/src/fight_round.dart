/// The attacks of one turn of a fight, rolled by the engine (#1081).
///
/// Before the narration a model says who attacks whom and with what
/// ([FightPlan]), and nothing more. The engine rolls to hit against the
/// armor class, or the target's saving throw, rolls the damage, and applies
/// it (`applyMechanicalProposals`). The narration is then given the results.
/// No model text ever sets a roll, a bonus, a hit or an amount.
///
/// The numbers are the SRD 5.2.1's: a character's from their sheet, weapon
/// and spell, a foe's from its listed attack. The dice depend on the turn's
/// ID alone, so a turn tried again rolls the same.
library;

import 'dart:math' as math;

import 'ability_generation.dart' show finalScores;
import 'character_sheet.dart';
import 'check_advantage.dart' show CheckPenalty;
import 'class_resources.dart';
import 'check_decision.dart' show checkAbilities, checkSeed, namesAttack;
import 'check_stats.dart';
import 'class_powers.dart';
import 'concentration.dart';
import 'condition_timers.dart';
import 'conditions.dart';
import 'death_aid.dart' show revivalSpells;
import 'death_saves.dart' show isDead;
import 'engine_rules.dart';
import 'feats.dart';
import 'fight.dart';
import 'held_bonuses.dart';
import 'spell_armor.dart';
import 'spell_dice.dart';
import 'spell_marks.dart';
import 'magic_uses.dart';
import 'inventory.dart'
    show
        ammunitionLeft,
        fireAmmunition,
        isMoneyEntry,
        itemsOf,
        parseItem,
        removeItem;
import 'magic_items.dart';
import 'models.dart';
import 'proposal_applier.dart';
import 'py_json.dart';
import 'py_random.dart';
import 'py_text.dart';
import 'rests.dart' show resourceKey, spendResource;
import 'scene_danger.dart' show DamageDefenses;
import 'schema.dart';
import 'sheet_derivation.dart'
    show listedItem, pactSlotResourcePrefix, spellSlotResourcePrefix;
import 'srd_rules.dart';
import 'turn_mechanics.dart';
import 'turn_output.dart' show decisionText;
import 'worn_gear.dart';

/// The most attacks one turn may have.
const maxAttacks = 24;

/// What each degree of cover adds (SRD 5.2.1, `playing-the-game.md`, Cover).
/// Total cover cannot be targeted, so no attack is planned on it.
const _coverBonus = {'half': 2, 'three-quarters': 5};

/// One attack the model says is made.
typedef PlannedAttack = ({String attacker, String target, String? using});

/// The JSON object of a reply to `checkDecisionMessages`, or null when it cannot
/// be read.
Map<Object?, Object?>? decisionReply(String raw) {
  try {
    final reply = pyJsonDecode(decisionText(raw));
    return reply is Map ? reply : null;
  } on FormatException {
    return null;
  }
}

/// What the action asks of a companion (#1137): to heal [on], with [using]
/// when it names what, or to wait and do nothing of their own.
typedef PlannedOrder = ({String who, bool wait, String? on, String? using});

final _everyone = RegExp(
  r'\b(everyone|everybody|companions?|party|all of you|you two|you both)\b',
  caseSensitive: false,
);

/// Whether [action] may be asking something of one of [companions]: the
/// only turns the model is asked about orders.
bool speaksToCompanions(String action, List<String> companions) =>
    companions.isNotEmpty &&
    (_everyone.hasMatch(action) ||
        companions.any((name) => _names(action, name)));

/// Whether [action] says [name], or its first word.
bool _names(String action, String name) => [name, name.split(' ').first].any(
  (one) => RegExp(
    '\\b${RegExp.escape(one)}\\b',
    caseSensitive: false,
  ).hasMatch(action),
);

/// Added to a check decision in a fight whose action speaks to a
/// companion (#1137).
String companionOrderRequest(List<String> companions) =>
    'Companions: also add to the same JSON object "orders": [{"who": "<companion>", "do": "heal", "on": "<name>", "with": "<spell, potion or feature, or null>"}] or [{"who": "<companion>", "do": "wait"}], one for each companion the action asks to heal someone, or to hold back, hide, stay out or stop fighting. An order to heal is no "check". An order to attack goes in "attacks" as before. Use [] when the action asks neither: talking to one, or about one, is no order. '
    'Companions: ${companions.join(', ')}.';

/// Who attacks whom this turn, as a model said before the narration.
class FightPlan {
  const FightPlan({
    this.attacks = const [],
    this.foes = const [],
    this.holding = const {},
    this.inspire = const [],
    this.attacksNeedCheck,
    this.cover = const {},
    this.longRange = const {},
    this.gear = const [],
    this.powers = const [],
    this.attune = const [],
    this.casts = const [],
    this.orders = const [],
  });

  static const none = FightPlan();

  /// What the action asks of companions (#1137).
  final List<PlannedOrder> orders;

  /// The items the action has someone attune to, or stop (#1135).
  final List<PlannedAttunement> attune;

  /// Who uses a class power this turn (#1132).
  final List<PlannedPower> powers;

  /// This plan without the attunements [action] does not say (see
  /// [saysAttuning]). Ending one needs no such word.
  ///
  /// An attack given as made with Hex or Hunter's Mark is one with a weapon,
  /// when [action] says they attack, and else only the cast (#1134).
  FightPlan heard(String action) {
    final struck = namesAttack(action);
    final attuning = saysAttuning(action);
    return FightPlan(
      attacks: [
        for (final attack in attacks)
          if (!isMarkSpell(attack.using))
            attack
          else if (struck)
            (attacker: attack.attacker, target: attack.target, using: null),
      ],
      foes: foes,
      holding: holding,
      inspire: inspire,
      attacksNeedCheck: attacksNeedCheck,
      cover: cover,
      longRange: longRange,
      gear: gear,
      casts: casts,
      orders: orders,
      powers: powers,
      attune: [
        for (final one in attune)
          if (attuning || !one.on) one,
      ],
    );
  }

  /// This plan with its attacks waiting on the check (#1112).
  FightPlan needingCheck() => FightPlan(
    attacks: attacks,
    foes: foes,
    holding: holding,
    inspire: inspire,
    attacksNeedCheck: true,
    cover: cover,
    longRange: longRange,
    gear: gear,
    casts: casts,
    orders: orders,
    attune: attune,
    powers: powers,
  );

  /// This plan with [name] using [power] too, as the player picked it.
  FightPlan using(String name, String power) => FightPlan(
    attacks: attacks,
    foes: foes,
    holding: holding,
    inspire: inspire,
    attacksNeedCheck: attacksNeedCheck,
    cover: cover,
    longRange: longRange,
    gear: gear,
    casts: casts,
    orders: orders,
    attune: attune,
    powers: [
      for (final one in powers)
        if (one.name != name || one.power != power) one,
      (name: name, power: power),
    ],
  );

  final List<PlannedAttack> attacks;

  /// Those the player's action turns on who were not in the fight.
  final List<PlannedFoe> foes;

  /// The foes that do not attack this turn, in lower case.
  final Set<String> holding;

  /// Who gives whom Bardic Inspiration (#1086).
  final List<PlannedInspiration> inspire;

  /// Who is behind cover this turn (#1121), by name in lower case: what it
  /// adds to their armor class and Dexterity saves.
  final Map<String, int> cover;

  /// Who shoots or throws at long range this turn (#1121), in lower case.
  final Set<String> longRange;

  /// What the action has characters put on or take off.
  final List<PlannedGear> gear;

  /// The concentration spells the action has characters cast or let go of
  /// (#1134).
  final List<PlannedCast> casts;

  /// Set when the action attacks and also does something a check decides
  /// (#1112): whether failing the check stops the attack. Null when
  /// the reply says neither.
  final bool? attacksNeedCheck;

  static bool _sameCast(PlannedAttack attack, PlannedCast cast) =>
      skillKey(attack.using ?? '') == skillKey(cast.spell ?? '') &&
      attack.attacker.toLowerCase() == cast.by.toLowerCase();

  /// The plan in a reply to `checkDecisionMessages`, or null when the reply
  /// cannot be read. A part that cannot be used is left out.
  ///
  /// [ending] are the held spells the action says to let go of (`lettingGo`).
  static FightPlan? read(String raw, {Set<String> ending = const {}}) {
    final reply = decisionReply(raw);
    if (reply == null) return null;
    String? text(Object? value) {
      final plain = value is String ? pyStrip(value) : '';
      return plain.isEmpty ? null : plain;
    }

    final foes = <PlannedFoe>[];
    if (reply['foes'] case final List listed) {
      for (final foe in listed.take(6)) {
        try {
          foes.add(readFoe(foe));
        } on ProposalRejection {
          // Left out.
        }
      }
    }
    final needs = reply['attacks_need_check'];
    final cover = <String, int>{};
    if (reply['cover'] case final Map listed) {
      for (final MapEntry(:key, :value) in listed.entries) {
        final degree = text(value)
            ?.toLowerCase()
            .replaceAll(RegExp('[_ ]'), '-');
        final bonus = _coverBonus[degree];
        if (text(key) case final name? when bonus != null) {
          cover[name.toLowerCase()] = bonus;
        }
      }
    }
    final attacks = <PlannedAttack>[
      if (reply['attacks'] case final List listed)
        for (final attack in listed.take(maxAttacks))
          if (attack is Map)
            if ((text(attack['attacker']), text(attack['target'])) case (
              final attacker?,
              final target?,
            ))
              (attacker: attacker, target: target, using: text(attack['with'])),
    ];
    final casts = <PlannedCast>[
      if (reply['casts'] case final List listed)
        for (final one in listed.take(maxPlannedCasts))
          if (one is Map)
            if (text(one['by']) case final by?)
              // Only a plain null lets a spell go.
              if (one.containsKey('spell') &&
                  (one['spell'] == null || text(one['spell']) != null))
                (
                  by: by,
                  spell: text(one['spell']),
                  on: [
                    for (final name in switch (one['on']) {
                      final List names => names,
                      final Object name => [name],
                      null => const [],
                    }.take(maxCastTargets))
                      ?text(name),
                  ],
                ),
    ];
    return FightPlan(
      orders: [
        if (reply['orders'] case final List listed)
          for (final order in listed.take(6))
            if (order is Map)
              if ((text(order['who']), text(order['do'])?.toLowerCase())
                  case (final who?, final does?)
                  when does == 'wait' || does == 'heal')
                (
                  who: who,
                  wait: does == 'wait',
                  on: text(order['on']),
                  using: text(order['with']),
                ),
      ],
      attune: [
        if (reply['attune'] case final List listed)
          for (final one in listed.take(maxPlannedGear))
            if (one is Map && one['on'] is bool)
              if ((text(one['name'] ?? one['who']), text(one['item'])) case (
                final name?,
                final item?,
              ))
                (name: name, item: item, on: one['on'] as bool),
      ],
      powers: [
        if (reply['powers'] case final List listed)
          for (final one in listed.take(maxAttacks))
            if (one is Map)
              if ((text(one['who']), text(one['power'])?.toLowerCase())
                  case (final name?, final power?)
                  when classPowers.contains(power))
                (name: name, power: power),
      ],
      foes: foes,
      cover: cover,
      longRange: {
        if (reply['long_range'] case final List listed)
          for (final name in listed) ?text(name)?.toLowerCase(),
      },
      attacksNeedCheck: needs is bool ? needs : null,
      attacks: [
        // A mark's is settled by the action's words, in [heard].
        for (final attack in attacks)
          if (!isHoldingSpell(attack.using) || isMarkSpell(attack.using))
            attack,
      ],
      holding: {
        if (reply['holding'] case final List listed)
          for (final name in listed) ?text(name)?.toLowerCase(),
      },
      gear: [
        if (reply['gear'] case final List listed)
          for (final one in listed.take(maxPlannedGear))
            if (one is Map)
              if ((text(one['name']), text(one['item']), one['on']) case (
                final name?,
                final item?,
                final bool on,
              ))
                (name: name, item: item, on: on),
      ],
      casts: [
        for (final cast in casts)
          if (cast.on.isEmpty &&
              ending.contains(skillKey(cast.spell ?? '')) &&
              casts.every((other) => other.spell != null))
            (by: cast.by, spell: null, on: const [])
          else if (cast.on.isEmpty && isHoldingSpell(cast.spell))
            (
              by: cast.by,
              spell: cast.spell,
              on: [
                for (final attack in attacks)
                  if (_sameCast(attack, cast)) attack.target,
              ],
            )
          else
            cast,
        // Hold Person given as an attack is a cast, and no blow with a weapon.
        for (final attack in attacks)
          if (isHoldingSpell(attack.using) &&
              !casts.any((cast) => _sameCast(attack, cast)))
            (by: attack.attacker, spell: attack.using, on: [attack.target]),
      ],
      inspire: [
        if (reply['inspire'] case final List listed)
          for (final gift in listed.take(6))
            if (gift is Map)
              if ((text(gift['by']), text(gift['to'])) case (
                final by?,
                final to?,
              ))
                (by: by, to: to),
      ],
    );
  }
}

/// Added to a check decision's request in a campaign whose fights the engine
/// keeps: how to say who attacks. [allies] are the characters who can act,
/// the player's first, and [foes] those still up.
String fightPlanRequest({
  required List<String> allies,
  required List<String> foes,
}) =>
    'Attacks are not checks: the engine rolls them. Add these to the same JSON object, beside "check":\n'
    '"attacks": [{"attacker": "<name>", "target": "<name>", "with": "<weapon or spell, or null>"}], one for each attack made this turn: the action\'s own, and those of companions who would join in. '
    '"with" is "grapple" to seize and hold someone, and "shove" to knock them down. '
    'A spell that catches several targets has one entry for each. Use [] when nobody attacks. When the action is only an attack, "check" is null. '
    'When it also does something else that could fail, before or after the attack, such as leaping a gap to stab someone or stabbing someone and leaping back, give that "check" too, with "attacks_need_check": true when failing it stops the attack and false when the attack happens either way or comes first.\n'
    '"foes": [{"name": "<short name>", "like": "<the closest D&D monster>", "count": <number>}], only when the action attacks someone who is not listed below; use the same name in "attacks".\n'
    '"holding": ["<foe>"], the foes that would not attack this turn, such as one that talks, hides, flees or cannot reach anyone. Every other foe attacks.\n'
    '"cover": {"<name>": "half" or "three-quarters"}, only the characters and foes the story has behind cover from their attackers: half behind a creature or something that hides half of them, three-quarters behind something that hides most of them.\n'
    '"long_range": [] on almost every turn. Name someone only when they shoot or throw at a target the story puts very far off, such as across a field or a valley: their name, not the target\'s. A target nearby or behind cover is not far off.\n'
    'Never state a roll, a hit or damage.\n'
    'Characters: ${allies.join(', ')}.\n'
    'Foes: ${foes.isEmpty ? 'none' : foes.join(', ')}.';

/// Dice such as `2d6+3`, or a flat number.
class Dice {
  const Dice(this.count, this.size, [this.bonus = 0]);

  final int count;
  final int size;
  final int bonus;

  static final _form = RegExp(r'^(\d+)d(\d+)(?:([+-])(\d+))?$');

  /// The dice [text] is, or null.
  static Dice? parse(String text) {
    final plain = text.replaceAll(' ', '').toLowerCase();
    final flat = int.tryParse(plain);
    if (flat != null) return Dice(0, 1, flat);
    final found = _form.firstMatch(plain);
    if (found == null) return null;
    final bonus = int.parse(found[4] ?? '0');
    final count = int.parse(found[1]!);
    final size = int.parse(found[2]!);
    if (count < 1 || count > 100 || size < 1 || size > 100) return null;
    return Dice(count, size, found[3] == '-' ? -bonus : bonus);
  }

  Dice plus(int more) => Dice(count, size, bonus + more);

  /// A roll, never below 0. A [critical] hit rolls the dice twice.
  int roll(PyRandom random, {bool critical = false, int least = 1}) {
    var total = bonus;
    for (var die = 0; die < (critical ? 2 * count : count); die++) {
      total += math.max(random.randint(1, size), least);
    }
    return math.max(total, 0);
  }
}

/// A spell that does damage at once (`spell_damage.json`).
class SpellDamage {
  SpellDamage.fromJson(Map<String, dynamic> json)
    : name = json['name'] as String,
      level = json['level'] as int,
      damage = Dice.parse(json['damage'] as String)!,
      type = json['type'] as String,
      attack = json['attack'] == true,
      save = json['save'] as String?,
      half = json['half'] == true,
      count = json['count'] as int? ?? 1,
      upcast = json['upcast'] as int? ?? 0,
      more = json['more'] as int? ?? 0,
      grows = [
        for (final step in json['grows'] as List? ?? const [])
          Dice.parse(step as String)!,
      ],
      beams = (json['beams'] as List? ?? const []).cast<int>();

  final String name;
  final int level;
  final Dice damage;
  final String type;

  /// Whether it is an attack roll. With no [save] either, it always hits.
  final bool attack;

  /// The ability of the saving throw against it.
  final String? save;

  /// Whether a successful save still takes half.
  final bool half;

  /// How many rays or darts it has.
  final int count;

  /// The dice, and the rays or darts, each slot level above its own adds.
  final int upcast;
  final int more;

  /// A cantrip's dice, or its number of beams, at levels 5, 11 and 17.
  final List<Dice> grows;
  final List<int> beams;

  static int _step(int level) => level >= 17
      ? 3
      : level >= 11
      ? 2
      : level >= 5
      ? 1
      : 0;

  /// The dice at character level [level], from a slot [above] levels higher
  /// than the spell.
  Dice damageAt(int level, {int above = 0}) {
    final step = _step(level);
    final dice = step == 0 || grows.isEmpty ? damage : grows[step - 1];
    return above <= 0 || upcast == 0
        ? dice
        : Dice(dice.count + upcast * above, dice.size, dice.bonus);
  }

  int countAt(int level, {int above = 0}) {
    final step = _step(level);
    final shots = step == 0 || beams.isEmpty ? count : beams[step - 1];
    return shots + more * math.max(above, 0);
  }
}

/// What the engine knows of a character's attacks besides their state.
class FighterSheet {
  const FighterSheet({this.sheet, this.stats = CheckStats.none});

  final CharacterSheet? sheet;
  final CheckStats stats;
}

/// What [fighter] adds to initiative: Dexterity, and with Alert their
/// proficiency bonus (#1136).
int initiativeBonusOf(FighterSheet fighter, SrdRules? rules) {
  final dexterity =
      fighter.stats.modifier('dexterity') - fighter.stats.revivalPenalty;
  final sheet = fighter.sheet;
  if (sheet == null || !hasFeat(sheet, alertFeat, rules)) return dexterity;
  final first = rules?.classNamed(sheet.classKey);
  return dexterity + (first?.level(sheet.level).proficiencyBonus ?? 0);
}

/// The mark of one whose next attack a mastery hinders (#1348).
const _sapped = 'sapped';

/// How one attack is made.
class _Form {
  const _Form({
    this.contest,
    required this.name,
    required this.damage,
    required this.type,
    this.toHit,
    this.save,
    this.dc = 0,
    this.half = false,
    this.count = 1,
    this.ranged = false,
    this.precise = false,
    this.slot,
    this.extra,
    this.extraType = '',
    this.weapon = false,
    this.thrownOrShot = false,
    this.untrained = false,
    this.strength = false,
    this.ammunition,
    this.note,
    this.charge,
    this.least = 1,
    this.style = '',
    this.mastery,
    this.ability = 0,
    this.masteryDc = 0,
  });

  /// The weapon's mastery property in use (#1348).
  final String? mastery;

  /// The ability modifier of the attack, and the save its mastery asks.
  final int ability;
  final int masteryDc;

  /// What a lower damage die counts as (Great Weapon Fighting, #1348).
  final int least;

  /// What the roll's line says of a Fighting Style.
  final String style;

  /// The item a charge of which pays for it, if one does.
  final MagicItem? charge;

  /// The kind of ammunition each attack takes, where it is counted.
  final String? ammunition;

  /// What the player is told of how it was chosen.
  final String? note;

  /// It, with [note] to tell.
  _Form noted(String note) => _Form(
    contest: contest,
    name: name,
    damage: damage,
    type: type,
    toHit: toHit,
    save: save,
    dc: dc,
    half: half,
    count: count,
    ranged: ranged,
    precise: precise,
    slot: slot,
    extra: extra,
    extraType: extraType,
    weapon: weapon,
    thrownOrShot: thrownOrShot,
    untrained: untrained,
    strength: strength,
    ammunition: ammunition,
    note: note,
    charge: charge,
    least: least,
    style: style,
    mastery: mastery,
    ability: ability,
    masteryDc: masteryDc,
  );

  /// Whether it is an attack using Strength, which a Rage adds to (#1132).
  final bool strength;

  /// It, made twice as often (Action Surge).
  _Form doubled() => _Form(
    contest: contest,
    name: name,
    damage: damage,
    type: type,
    toHit: toHit,
    save: save,
    dc: dc,
    half: half,
    count: count * 2,
    ammunition: ammunition,
    note: note,
    charge: charge,
    least: least,
    style: style,
    mastery: mastery,
    ability: ability,
    masteryDc: masteryDc,
    ranged: ranged,
    precise: precise,
    slot: slot,
    extra: extra,
    extraType: extraType,
    weapon: weapon,
    thrownOrShot: thrownOrShot,
    untrained: untrained,
    strength: strength,
  );

  final String name;
  final Dice damage;
  final String type;

  /// The bonus to the attack roll, or null for one that needs none.
  final int? toHit;
  final String? save;
  final int dc;
  final bool half;
  final int count;
  final bool ranged;

  /// Whether Sneak Attack can go with it: a finesse or ranged weapon.
  final bool precise;

  /// The resource a cast spends.
  final String? slot;

  /// Damage of another type a hit adds, such as a dragon's acid (#1115).
  final Dice? extra;
  final String extraType;

  /// A character's weapon or unarmed strike, which can make an opportunity
  /// attack (#1121).
  final bool weapon;

  /// A weapon with ammunition or the Thrown property, which has a long range.
  final bool thrownOrShot;

  /// A weapon used without proficiency, which adds no bonus (#1121).
  final bool untrained;

  /// The condition a grapple or a shove gives (#1127), or null for an attack.
  final String? contest;
}

/// What a morale roll must reach for a foe to stay (#1118).
const moraleDc = 10;

/// What the turn's attacks did.
class FightRound {
  const FightRound({
    required this.characters,
    this.uses = const [],
    this.changed = const {},
    this.rolls = const [],
    this.casters = const {},
    this.powersSpent = const {},
    this.fired = const {},
    this.shooters = const {},
    this.bonusesRolled = 0,
    this.attacked = false,
    this.spent = const {},
    this.targets = const {},
    this.allies = const {},
    this.broke = const {},
    this.tried = const {},
    this.tested = const {},
    this.morale = const [],
  });

  /// The foes that broke this round, by name: [Foe.fled] or
  /// [Foe.surrendered].
  final Map<String, String> broke;

  /// The foes that tested their nerve for their own wounds.
  final Set<String> tried;

  /// What the side has tested its nerve for (see [Fight.tested]).
  final Set<String> tested;

  /// Each morale roll, with its numbers, for the director.
  final List<String> morale;

  /// Whom each foe that attacked is fighting, by the foe's name.
  final Map<String, String> targets;

  /// The healing companions did of their own accord (#1137): the story does
  /// not do it again.
  final List<ItemUse> uses;

  /// The companions in the fight after this round, by name.
  final Set<String> allies;

  /// The foes whose recharging attack was used or came back, by name: whether
  /// it is now used.
  final Map<String, bool> spent;

  /// Whether a character attacked a foe (#1237).
  final bool attacked;

  /// Everyone after the attacks, by their key.
  final Map<String, MechanicalCharacter> characters;
  final Set<String> changed;

  /// Each attack as the player is shown it.
  final List<String> rolls;

  /// The ammunition fired in the fight so far, this round's included (see
  /// [Fight.fired]).
  final Map<String, Map<String, int>> fired;

  /// Those who fired ammunition this round, by key: the story does not use it
  /// up again (#1135).
  final Set<String> shooters;

  /// The resources the engine spent on class powers, by who (#1132).
  final Map<String, Set<String>> powersSpent;

  /// Those who spent a spell slot.
  final Set<String> casters;

  /// How many held dice, such as Bardic Inspiration, were rolled (#1086).
  final int bonusesRolled;
}

/// Rolls [plan]'s attacks among [characters], and those of every foe in
/// [ready] that does not hold.
///
/// [characters] are the campaign's, by their `MechanicalTarget` or name, and
/// the foes of [fight] by name. [sheets] has what the engine knows of each
/// character, by the same keys. A foe the plan gives no target attacks the
/// player character, or in a game master story anyone still up.
///
/// Everyone takes their turn in the order of [fight]'s initiative (#1116), so
/// one who falls before their turn does not attack. A tie goes to the
/// characters, the player's before the others, which is also the order when
/// nobody has rolled. One attack action each: a character's Extra Attack and
/// a rogue's Sneak Attack are counted. A foe makes every attack of its turn
/// (#1115), and those left when its target falls go on to another character.
/// A foe's resistances, immunities and vulnerabilities change what it takes,
/// and the roll line says why. A foe's recharging attack, such as a breath
/// weapon, takes the place of its other attacks whenever it is ready, and
/// catches every character still up when it covers an area. Who stands where
/// is not tracked, so that is AzeRPG's own.
///
/// A foe the plan gives no target keeps to one of those it can reach until
/// they drop, chosen with the turn's dice (#1117): the player character and
/// the companions in the fight (see [Fight.allies]), or anyone in a game
/// master story, which has no player character. The SRD leaves a monster's
/// target to the game master, so this is AzeRPG's own.
///
/// A foe tests its nerve in its turn (#1118): a d20 and its Wisdom save
/// against [moraleDc], once for its side when half of it is gone or its leader
/// (the one with clearly the most hit points) is, and once for itself below
/// half its hit points. Failing by 5 or more it surrenders, otherwise it
/// flees, in place of its attack. The SRD has no morale rule: AzeRPG's own.
///
/// A trap the plan has attack (see [isTrapName], #1237) rolls one ordinary
/// attack at the end of the round, unless [trapsAttack] is false. It is no foe:
/// nothing of it is kept.
///
/// An attack given to a companion with a weapon or spell that only the player
/// character has is the player's, when the plan gives the player none (#1209).
///
/// Cover the plan gives adds to armor class and Dexterity saves, and a shot or
/// throw it puts at long range has disadvantage (#1121). A character adds the
/// proficiency bonus only with a weapon their sheet makes them proficient
/// with. A foe that flees gives each character who made a melee attack on it
/// this round one opportunity attack; who else is in reach is not tracked, and
/// no other reaction or bonus action is rolled.
///
/// A character who misses or fails a save by no more than the die they hold
/// (see `rollHeldBonus`, #1086) rolls it and adds it.
FightRound rollRound(
  FightPlan plan, {
  required Fight? fight,
  required Set<String> ready,
  required Map<String, MechanicalCharacter> characters,
  required Map<String, FighterSheet> sheets,
  required String turnId,
  SrdRules? rules,
  List<SpellDamage> spells = const [],
  EngineEnv env = const EngineEnv(),
  bool npcsDie = false,
  EngineRules engineRules = EngineRules.standard,
  bool trapsAttack = true,
  // Who failed the check their attack needed (#1112), by key: it is not made.
  String? stopped,
  // The companions who act of their own accord (#1137), by name, and the
  // player's action: one it names does what the plan says.
  Set<String> companions = const {},
  String action = '',
}) {
  final random = PyRandom(checkSeed('$turnId:fight'));
  final now = Map.of(characters);
  final foes = {for (final foe in fight?.foes ?? const <Foe>[]) foe.name: foe};
  final changed = <String>{};
  final rolls = <String>[];
  final casters = <String>{};
  var bonusesRolled = 0;
  final powersSpent = <String, Set<String>>{};
  final fired = {
    for (final MapEntry(:key, :value)
        in (fight?.fired ?? const <String, Map<String, int>>{}).entries)
      key: {...value},
  };
  final shooters = <String>{};
  // Who takes a second action, and whose next melee hit is a smite (#1132).
  final surging = <String>{};
  final smiting = <String>{};
  // Sneak Attack is once a turn, and a spell's damage is rolled once for all
  // it catches.
  final sneaked = <String>{};
  // Savage Attacker is once a turn too (#1136).
  final savaged = <String>{};
  // The dice Bless and Bane give each d20 roll here (#1134).
  var spellRolls = 0;
  List<CheckPenalty> diceOf(MechanicalCharacter who) => spellDice(
    blessed: isBlessed(who.state),
    baned: isBaned(who.state),
    seed: '$turnId:fight:${spellRolls++}',
  );
  // Those whose Grappler has punched and grabbed this turn (#1364).
  final grabbed = <String>{};
  // Peerless Aim is once a turn (#1364).
  final aimedTrue = <String>{};
  final spent = <String, bool>{};
  final aimed = <String, String>{};
  final allies = {...?fight?.allies};
  final broke = <String, String>{};
  final tried = <String>{};
  final tested = {...?fight?.tested};
  final morale = <String>[];
  // Who made a melee attack on each foe, and with what (#1121).
  final swung = <String, Map<String, _Form>>{};

  String? find(String named) {
    final wanted = named.toLowerCase();
    for (final MapEntry(:key, :value) in now.entries) {
      if (key.toLowerCase() == wanted || value.name.toLowerCase() == wanted) {
        return key;
      }
    }
    for (final MapEntry(:key, :value) in now.entries) {
      if (value.creature &&
          !isDead(value.state) &&
          key.toLowerCase().replaceFirst(RegExp(r' \d+$'), '') == wanted) {
        return key;
      }
    }
    return null;
  }

  bool up(String key) => now[key]!.state.hitPointsCurrent != 0;
  bool acts(String key) => up(key) && !_has(now[key]!, 'incapacitated');

  // The die [key] holds, rolled for a roll that failed by [shortBy].
  CheckPenalty? help(String key, int shortBy) {
    final one = now[key]!;
    final rolled = rollHeldBonus(
      one.state,
      shortBy: shortBy,
      turnId: turnId,
      characterId: one.characterId,
    );
    if (rolled == null) return null;
    now[key] = one.withState(rolled.state);
    changed.add(key);
    bonusesRolled++;
    return rolled.bonus;
  }

  void harm(String key, int amount, String line) {
    final result = engineDamage(
      key,
      amount,
      characters: now,
      reason: 'an attack in a fight',
      npcsDie: npcsDie,
      engineRules: engineRules,
      env: env,
    );
    if (result == null) {
      rolls.add(line);
      return;
    }
    now.addAll(result.characters);
    changed.addAll(result.changed);
    rolls.add(
      [line, for (final outcome in result.outcomes) outcome.summary].join(' '),
    );
  }

  // Pays [who] for a power with a use of [resource], where it is counted.
  void pay(String key, String resource) {
    final one = now[key]!;
    final counted = resourceKey(one.state, resource);
    (powersSpent[key] ??= {}).add(resource);
    if (counted == null) return;
    now[key] = one.withState(spendResource(one.state, counted, 1));
    changed.add(key);
  }

  // What the foe or raging character [to] takes of [amount], and the words
  // that say why.
  (int, String) taken(
    String to,
    int amount,
    String type, {
    // Irresistible Offense (#1364).
    bool unresisted = false,
  }) {
    final through =
        unresisted &&
        const {
          'bludgeoning',
          'piercing',
          'slashing',
        }.contains(type.toLowerCase());
    if (!through &&
        amount > 0 &&
        !foes.containsKey(to) &&
        isRaging(now[to]!.state) &&
        const {
          'bludgeoning',
          'piercing',
          'slashing',
        }.contains(type.toLowerCase())) {
      return (
        amount ~/ 2,
        ' ${now[to]!.name} is raging: ${amount ~/ 2} damage taken.',
      );
    }
    var defenses = foes[to]?.defenses;
    if (through && defenses != null) {
      defenses = DamageDefenses(
        immune: defenses.immune,
        vulnerable: defenses.vulnerable,
      );
    }
    final met = defenses?.meet(amount, type);
    if (met?.why case final why?) {
      final left = met!.amount;
      return (
        left,
        ' ${now[to]!.name} $why: ${left == 0 ? 'no damage' : '$left damage taken'}.',
      );
    }
    return (amount, '');
  }

  // What the plan says of [key], by its name or its kind.
  bool named(Iterable<String> listed, String key) => listed.any((name) {
    final found = key.toLowerCase();
    return name == found ||
        name == now[key]!.name.toLowerCase() ||
        now[key]!.creature && name == found.replaceFirst(RegExp(r' \d+$'), '');
  });
  int coverOf(String key) => plan.cover.entries.fold(
    0,
    (most, one) => named([one.key], key) ? math.max(most, one.value) : most,
  );
  String covered(int bonus) => switch (bonus) {
    2 => ', behind half cover',
    5 => ', behind three-quarters cover',
    _ => '',
  };

  // A grapple or a shove (#1127, SRD 5.2.1 Unarmed Strike): the target saves
  // with the better of Strength and Dexterity, or has the condition.
  void contest(String from, String to, _Form form) {
    final who = now[from]!;
    final target = now[to]!;
    final condition = form.contest!;
    final does = condition == 'grappled' ? 'grapple' : 'shove';
    if (_has(target, condition)) {
      rolls.add('${target.name} is already $condition.');
      return;
    }
    int bonusOf(String save) => switch (foes[to]) {
      final foe? =>
        foe.saves.elementAtOrNull(checkAbilities.indexOf(save)) ?? 0,
      null => switch (sheets[to]?.stats) {
        final stats? => stats.save(save) ?? stats.modifier(save),
        null => 0,
      },
    };
    final save = bonusOf('dexterity') > bonusOf('strength')
        ? 'dexterity'
        : 'strength';
    final fails = target.state.conditions.any(
      (one) => parseCondition(one)?.rule.autoFailSaves.contains(save) ?? false,
    );
    var die = random.randint(1, 20);
    if (save == 'strength' && isRaging(target.state)) {
      die = math.max(die, random.randint(1, 20));
    }
    final blessing = diceOf(target);
    final bonus =
        bonusOf(save) - 2 * _exhaustion(target) - target.state.revivalPenalty;
    final total = die + bonus + spellDiceTotal(blessing);
    final saved = !fails && total >= form.dc;
    rolls.add(
      '${who.name} tries to $does ${target.name}: '
      '${fails ? '$save save failed' : '$save save $die ${_plus(bonus)}${spellDiceText(blessing)} = $total against ${form.dc}'}. '
      '${saved ? '${target.name} holds firm.' : '${target.name} is $condition.'}',
    );
    if (saved) return;
    final state = target.state.copyWith({
      'conditions': [...target.state.conditions, condition],
    });
    now[to] = target.withState(
      condition == 'grappled'
          ? withTimers(state, [
              ...state.conditionTimers,
              ConditionTimer.raw({
                'condition': condition,
                'from': who.name,
                'dc': form.dc,
              }),
            ])
          : state,
    );
    changed.add(to);
  }

  // [key] without [condition], and what timed it.
  void shed(String key, String condition) {
    final one = now[key]!;
    bool is_(String text) =>
        parseCondition(text)?.key == condition ||
        text.trim().toLowerCase() == condition;
    now[key] = one.withState(
      withTimers(
        one.state.copyWith({
          'conditions': [
            for (final text in one.state.conditions)
              if (!is_(text)) text,
          ],
        }),
        [
          for (final timer in one.state.conditionTimers)
            if (!is_(timer.condition)) timer,
        ],
      ),
    );
    changed.add(key);
  }

  void mark(String key, String condition) {
    final one = now[key]!;
    if (one.state.conditions.contains(condition)) return;
    now[key] = one.withState(
      one.state.copyWith({
        'conditions': [...one.state.conditions, condition],
      }),
    );
    changed.add(key);
  }

  // What a hit does with the weapon's mastery (#1348).
  void mastered(String from, String to, _Form form, {required bool hurt}) {
    if (form.mastery == null || !up(to)) return;
    final who = now[from]!;
    final target = now[to]!;
    switch (form.mastery) {
      case 'sap':
        mark(to, _sapped);
        rolls.add('Sap: ${target.name} attacks next with disadvantage.');
      case 'vex' when hurt:
        mark(to, 'vexed by ${who.name}');
        rolls.add(
          'Vex: ${who.name} attacks ${target.name} next with advantage.',
        );
      case 'topple' when !_has(target, 'prone'):
        final save = switch (foes[to]) {
          final foe? =>
            foe.saves.elementAtOrNull(checkAbilities.indexOf('constitution')) ??
                0,
          null => switch (sheets[to]?.stats) {
            final stats? =>
              stats.save('constitution') ?? stats.modifier('constitution'),
            null => 0,
          },
        };
        final die = random.randint(1, 20);
        final blessing = diceOf(target);
        final total = die + save + spellDiceTotal(blessing);
        final saved = total >= form.masteryDc;
        rolls.add(
          'Topple: ${target.name} rolls $die ${_plus(save)}'
          '${spellDiceText(blessing)} = $total '
          'against ${form.masteryDc} and '
          '${saved ? 'stays up' : 'falls prone'}.',
        );
        if (!saved) mark(to, 'prone');
    }
  }

  // One reaction each a round.
  final reacted = <String>{};

  // Casts Shield for [key], when they have it, a slot and their reaction.
  bool raiseShield(String key) {
    final one = now[key]!;
    if (!acts(key) || isRaging(one.state) || reacted.contains(key)) {
      return false;
    }
    final has =
        sheets[key]?.sheet?.castableSpells.any(
          (spell) => skillKey(spell.spell) == 'shield',
        ) ??
        false;
    final slot = has ? slotFor(one.state, 1, 'Shield') : null;
    if (slot == null) return false;
    reacted.add(key);
    casters.add(key);
    changed.add(key);
    final state = spendResource(one.state, slot, 1);
    now[key] = one.withState(
      withTimers(
        state.copyWith({
          'conditions': [...state.conditions, shieldRaisedCondition],
        }),
        [
          ...state.conditionTimers,
          ConditionTimer.raw({
            'condition': shieldRaisedCondition,
            'from': 'Shield',
            'turns': 2,
            'since': turnId,
          }),
        ],
      ),
    );
    rolls.add(
      '${one.name} casts Shield with a level ${slot.split('_').last} spell '
      'slot: +$shieldSpellBonus armor class.',
    );
    return true;
  }

  void attack(
    String from,
    List<String> targets,
    _Form form, {
    bool opportunity = false,
  }) {
    final who = now[from]!;
    if (form.contest != null) {
      contest(from, targets.first, form);
      return;
    }
    if (form.charge case final item?) {
      final paid = spendCharge(who.state, item, seed: turnId);
      now[from] = who.withState(paid.state);
      changed.add(from);
      shooters.add(from);
      rolls.add(
        paid.destroyed
            ? '${who.name}\'s ${item.name} spends its last charge and is destroyed.'
            : '${who.name}\'s ${item.name} has ${chargesLeft(paid.state, item)} of ${item.charges} charges left.',
      );
    }
    if (form.slot case final slot?) {
      now[from] = who.withState(spendResource(who.state, slot, 1));
      changed.add(from);
      casters.add(from);
    }
    String using(String to) => '${who.name} attacks $to with ${form.name}';
    if (form.save case final save?) {
      final full = form.damage.roll(random);
      for (final to in targets) {
        if (!up(to)) continue;
        final target = now[to]!;
        final bonus = switch (foes[to]) {
          final foe? =>
            foe.saves.elementAtOrNull(checkAbilities.indexOf(save)) ?? 0,
          null => switch (sheets[to]?.stats) {
            final stats? => stats.save(save) ?? stats.modifier(save),
            null => 0,
          },
        };
        final fails = [
          for (final condition in target.state.conditions)
            if (parseCondition(condition)?.rule.autoFailSaves.contains(save) ??
                false)
              condition,
        ];
        final cover = save == 'dexterity' ? coverOf(to) : 0;
        // Restrained: the lower of two on a Dexterity save (#1123).
        final held = save == 'dexterity' && _has(target, 'restrained');
        final strong = save == 'strength' && isRaging(target.state);
        final first = random.randint(1, 20);
        final die = held
            ? math.min(first, random.randint(1, 20))
            : strong
            ? math.max(first, random.randint(1, 20))
            : first;
        final tired = engineRules.exhaustionPenalty
            ? 2 * _exhaustion(target)
            : 0;
        final blessing = diceOf(target);
        final added =
            bonus +
            cover -
            tired -
            target.state.revivalPenalty +
            spellDiceTotal(blessing);
        final helped = fails.isEmpty ? help(to, form.dc - die - added) : null;
        final total = die + added + (helped?.amount ?? 0);
        final saved = fails.isEmpty && total >= form.dc;
        final amount = !saved
            ? full
            : form.half
            ? full ~/ 2
            : 0;
        final (left, why) = taken(to, amount, form.type);
        harm(
          to,
          left,
          '${using(target.name)}: $save save '
          '${fails.isEmpty ? '$die ${_plus(added)}${_helped(helped)} = $total against ${form.dc}, ${saved ? 'saved' : 'failed'}${held ? ', with disadvantage' : ''}' : 'failed (${fails.first})'}. '
          '${amount == 0 ? 'No damage.' : '$amount ${form.type} damage.$why'}',
        );
      }
      return;
    }
    var to = targets.first;
    for (var shot = 0; shot < (opportunity ? 1 : form.count); shot++) {
      // The next one still up, when the target has fallen.
      if (!up(to)) {
        final next = targets.where(up).firstOrNull;
        if (next == null) return;
        to = next;
      }
      // Each shot takes a piece of ammunition (SRD 5.2.1, `equipment.md`,
      // Ammunition), and there is no shot without one.
      if (form.ammunition case final kind?) {
        final loosed = fireAmmunition(now[from]!.state, kind);
        if (loosed == null) {
          rolls.add('${who.name} has no ${kind}s left.');
          return;
        }
        now[from] = now[from]!.withState(loosed.state);
        changed.add(from);
        shooters.add(from);
        final mine = fired[who.name] ??= {};
        mine[loosed.name] = (mine[loosed.name] ?? 0) + 1;
      }
      // Hex or Hunter's Mark moves to this target when it is on nobody
      // still up (#1134).
      final held = now[from]!.state.concentration;
      final mark = markSpell(held);
      if (mark != null &&
          form.toHit != null &&
          !now.values.any(
            (one) =>
                one.state.hitPointsCurrent != 0 &&
                !broke.containsKey(one.name) &&
                bearsMark(one.state, mark, who.name),
          )) {
        now[to] = now[to]!.withState(
          marked(now[to]!.state, mark, who.name, held!),
        );
        changed.add(to);
        rolls.add('${now[to]!.name} is ${mark.condition} by ${who.name}.');
      }
      final target = now[to]!;
      if (form.toHit == null) {
        // Such as Magic Missile: every dart hits.
        final amount = form.damage.roll(random);
        final (left, why) = taken(to, amount, form.type);
        harm(
          to,
          left,
          '${using(target.name)}: $amount ${form.type} damage.$why',
        );
        continue;
      }
      final far = form.thrownOrShot && named(plan.longRange, from);
      // What a mastery left on the attacker or the target (#1348).
      final vexed = 'vexed by ${who.name}';
      final sapped = now[from]!.state.conditions.contains(_sapped);
      final opened = target.state.conditions.contains(vexed);
      final edge = _edge(
        who,
        target,
        helped: opened,
        hindered: sapped,
        ranged: form.ranged || far,
        far: far,
        grappler: hasFeat(sheets[from]?.sheet, grapplerFeat, rules),
      );
      if (form.weapon && !form.ranged && !far && target.creature) {
        (swung[to] ??= {})[from] = form;
      }
      if (sapped) shed(from, _sapped);
      if (opened) shed(to, vexed.toLowerCase());
      final first = random.randint(1, 20);
      final second = edge == 0 ? first : random.randint(1, 20);
      final die = edge > 0 ? math.max(first, second) : math.min(first, second);
      final blessing = diceOf(who);
      final bonus =
          form.toHit! -
          2 * _exhaustion(who) -
          who.state.revivalPenalty +
          spellDiceTotal(blessing);
      final cover = coverOf(to);
      var armor = _armorClass(now[to]!, foes[to], sheets[to]) + cover;
      final natural = die == 20;
      // A natural 1 misses whatever is added.
      final helped = natural || die == 1
          ? null
          : help(from, armor - die - bonus);
      final total = die + bonus + (helped?.amount ?? 0);
      var hit = natural || (die != 1 && total >= armor);
      var peerless = '';
      if (!hit &&
          !aimedTrue.contains(from) &&
          hasFeat(sheets[from]?.sheet, combatProwessBoon, rules)) {
        aimedTrue.add(from);
        hit = true;
        peerless = ', Peerless Aim';
      }
      // Shield, where its 5 more would turn this hit into a miss (#1134).
      if (hit &&
          !natural &&
          who.creature &&
          total < armor + shieldSpellBonus &&
          raiseShield(to)) {
        armor += shieldSpellBonus;
        hit = false;
      }
      // Any hit from within reach on one who is paralyzed or unconscious is
      // a critical hit (#1123); a melee attack is taken to be within it.
      final critical =
          natural ||
          hit &&
              !form.ranged &&
              !far &&
              (_has(target, 'paralyzed') || _has(target, 'unconscious'));
      final roll =
          '${using(target.name)}${opportunity ? ' as it flees' : ''}${far ? ' at long range' : ''}: $die ${_plus(bonus)}${_helped(helped)} = $total against armor class $armor${covered(cover)}'
          '${form.untrained ? ', not proficient' : ''}${form.style}$peerless'
          '${edge == 0
              ? ''
              : edge > 0
              ? ', with advantage'
              : ', with disadvantage'}';
      if (!hit) {
        harm(to, 0, '$roll, a miss.');
        // Graze: the ability modifier all the same.
        if (form.mastery == 'graze' && form.ability > 0) {
          final (grazed, why) = taken(to, form.ability, form.type);
          harm(to, grazed, 'Graze: $grazed ${form.type} damage.$why');
        }
        continue;
      }
      var amount = form.damage.roll(
        random,
        critical: critical,
        least: form.least,
      );
      // Savage Attacker: a weapon's dice rolled twice, the better kept
      // (SRD 5.2.1, `feats.md`). An unarmed strike is no weapon.
      var savage = '';
      if (form.weapon &&
          form.name != _unarmedName &&
          !savaged.contains(from) &&
          hasFeat(sheets[from]?.sheet, savageAttackerFeat, rules)) {
        savaged.add(from);
        amount = math.max(
          amount,
          form.damage.roll(random, critical: critical, least: form.least),
        );
        savage = ', Savage Attacker';
      }
      var added = form.extra?.roll(random, critical: critical) ?? 0;
      var addedType = form.extraType;
      var rage = '';
      if (form.strength && isRaging(who.state)) {
        final more = rageDamage(classLevel(sheets[from]?.sheet, 'barbarian'));
        amount += more;
        rage = ', Rage +$more included';
      }
      var sneak = '';
      final dice = _sneakAttack(sheets[from]?.sheet);
      if (form.precise && dice > 0 && edge >= 0 && !sneaked.contains(from)) {
        // Advantage, or an ally on the same target.
        final flanked = plan.attacks.any((other) {
          final by = find(other.attacker);
          return by != null &&
              by != from &&
              by != stopped &&
              !now[by]!.creature &&
              acts(by) &&
              find(other.target) == to;
        });
        if (edge > 0 || flanked) {
          sneaked.add(from);
          amount += Dice(dice, 6).roll(random, critical: critical);
          sneak = ', Sneak Attack included';
        }
      }
      // Divine Smite follows the first melee hit (SRD 5.2.1, `spells.md`).
      var smite = '';
      if (smiting.contains(from) && form.weapon && !form.ranged && !far) {
        if (smiteCost(now[from]!.state) case final cost?) {
          smiting.remove(from);
          final level =
              cost == resourceKey(now[from]!.state, divineSmiteResource)
              ? 1
              : int.parse(cost.substring(cost.lastIndexOf('_') + 1));
          now[from] = now[from]!.withState(
            spendResource(now[from]!.state, cost, 1),
          );
          changed.add(from);
          // Whether it was free or a slot, the story must not spend one.
          casters.add(from);
          (powersSpent[from] ??= {}).add(divineSmiteResource);
          final dice = 1 + level + (foes[to]?.unholy ?? false ? 1 : 0);
          added = Dice(dice, 8).roll(random, critical: critical);
          addedType = 'radiant';
          smite = ', Divine Smite';
        }
      }
      // Overwhelming Strike: a 20 adds the score the boon raised.
      final irresistible = sheets[from]?.sheet?.feats
          .where((one) => one.feat == irresistibleBoon)
          .firstOrNull;
      var overwhelming = '';
      if (natural && irresistible?.ability != null) {
        final more = finalScores(sheets[from]!.sheet!)[irresistible!.ability]!;
        amount += more;
        overwhelming = ', Overwhelming Strike +$more included';
      }
      final extra = mark != null && bearsMark(target.state, mark, who.name)
          ? const Dice(1, 6).roll(random, critical: critical)
          : 0;
      final dealt = [
        '$amount ${form.type}',
        if (added > 0) '$added $addedType',
        if (extra > 0) '$extra ${mark!.type}',
      ].join(' and ');
      // What each kind of damage meets: a foe's defenses, or a Rage.
      final unresisted = irresistible != null;
      final (left, why) = taken(to, amount, form.type, unresisted: unresisted);
      final (more, also) = added > 0
          ? taken(to, added, addedType, unresisted: unresisted)
          : (0, '');
      final (cursed, met) = extra > 0
          ? taken(to, extra, mark!.type, unresisted: unresisted)
          : (0, '');
      harm(
        to,
        left + more + cursed,
        '$roll, ${critical ? 'a critical hit' : 'a hit'} for $dealt damage$savage$sneak$rage$smite$overwhelming.$why$also$met',
      );
      mastered(from, to, form, hurt: left + more > 0);
      // Punch and Grab: the damage and the grapple on one Unarmed Strike,
      // once a turn (SRD 5.2.1, `feats.md`).
      if (form.name == _unarmedName &&
          up(to) &&
          !_has(now[to]!, 'grappled') &&
          hasFeat(sheets[from]?.sheet, grapplerFeat, rules) &&
          grabbed.add(from)) {
        contest(
          from,
          to,
          _Form(
            name: 'grapple',
            damage: const Dice(0, 1),
            type: '',
            contest: 'grappled',
            dc: 8 + form.toHit!,
          ),
        );
      }
    }
  }

  // Whether the player's attack was named as this companion's (#1209).
  bool playersOwn(String from, String? using) {
    const player = MechanicalTarget.player;
    final wanted = pyStrip(using ?? '').toLowerCase();
    if (from == player || wanted.isEmpty || !now.containsKey(player)) {
      return false;
    }
    bool has(String key) =>
        _hasSpell(sheets[key]?.sheet, wanted) ||
        now[key]!.state.inventory.any((entry) {
          if (isMoneyEntry(entry)) return false;
          final item = parseItem(entry).name;
          return _weapon(item, rules) != null && _isNamed(item, wanted);
        });
    // With nothing recorded for the companion, the story may have armed them.
    final recorded =
        now[from]!.state.inventory.isNotEmpty ||
        (sheets[from]?.sheet?.knownSpells.isNotEmpty ?? false);
    return !now[from]!.creature && recorded && !has(from) && has(player);
  }

  final playerAttacks = plan.attacks.any(
    (planned) => find(planned.attacker) == MechanicalTarget.player,
  );

  // The characters: the player's first, then in the plan's order.
  final byAttacker = <String, List<({String to, String? using})>>{};
  for (final planned in plan.attacks) {
    var from = find(planned.attacker);
    final to = find(planned.target);
    if (from == null || to == null) continue;
    if (!playerAttacks && playersOwn(from, planned.using)) {
      from = MechanicalTarget.player;
    }
    if (from == to) continue;
    if (now[from]!.creature && now[to]!.creature) continue;
    (byAttacker[from] ??= []).add((to: to, using: planned.using));
  }
  final order = [
    if (byAttacker.containsKey(MechanicalTarget.player))
      MechanicalTarget.player,
    for (final key in byAttacker.keys)
      if (key != MechanicalTarget.player && !now[key]!.creature) key,
  ];
  var attacked = false;

  // Companions with a sheet act for themselves (#1137).
  final own = [
    for (final MapEntry(:key, :value) in now.entries)
      if (key != MechanicalTarget.player &&
          !value.creature &&
          sheets[key]?.sheet != null &&
          (companions.contains(value.name) || allies.contains(value.name)) &&
          // One who is turned on is no companion.
          !plan.attacks.any(
            (one) =>
                find(one.target) == key &&
                find(one.attacker) == MechanicalTarget.player,
          ))
        key,
  ];
  final uses = <ItemUse>[];
  // Those whose turn the plan already gives to something else.
  final busy = {
    for (final cast in plan.casts) ?find(cast.by),
    for (final power in plan.powers) ?find(power.name),
  };
  bool directed(String key) => RegExp(
    '\\b${RegExp.escape(now[key]!.name)}\\b',
    caseSensitive: false,
  ).hasMatch(action);

  // What the action asks of each.
  final orders = {
    for (final order in plan.orders)
      if (find(order.who) case final key? when own.contains(key)) key: order,
  };

  // Heals [wanted], or else one of the party who is down, if [key] can:
  // its turn then. [using] is what the action says to use.
  bool heals(String key, {String? wanted, String? using}) {
    final fallen =
        wanted ??
        [
          for (final other in [MechanicalTarget.player, ...own])
            if (other != key &&
                now.containsKey(other) &&
                !up(other) &&
                !isDead(now[other]!.state))
              other,
        ].firstOrNull;
    if (fallen == null) return false;
    final by = sheets[key]!;
    final options = useOptions(now[key]!, by).where(
      (one) =>
          one.enabled &&
          one.group != UseGroup.magic &&
          one.name.toLowerCase() != 'second wind',
    );
    // What was asked for, else a spell before what is carried or counted.
    final asked = using?.toLowerCase();
    bool isAsked(UseOption one) =>
        asked != null && one.name.toLowerCase().contains(asked);
    final ordered = [
      ...options.where(isAsked),
      for (final group in const [
        UseGroup.spell,
        UseGroup.feature,
        UseGroup.potion,
      ])
        ...options.where((one) => one.group == group && !isAsked(one)),
    ];
    {
      for (final option in ordered) {
        final use = ItemUse(option.name, fallen, key);
        final result = applyItemUse(
          use,
          now,
          campaignId: 'fight',
          turnId: '$turnId:$key',
          by: by,
          rules: rules,
          env: env,
        );
        if (result.rejected.isNotEmpty ||
            result.characters[fallen]!.state.hitPointsCurrent == 0) {
          continue;
        }
        now.addAll(result.characters);
        changed.addAll(result.changed);
        uses.add(use);
        if (option.group == UseGroup.spell) casters.add(key);
        if (healingResource(option.name) case final resource?) {
          (powersSpent[key] ??= {}).add(resource);
        }
        rolls.add(
          [
            '${now[key]!.name} uses ${option.name} on ${now[fallen]!.name}.',
            for (final outcome in result.outcomes) outcome.summary,
          ].join(' '),
        );
        return true;
      }
    }
    return false;
  }

  // Does what [key] was asked, which is its turn.
  bool obeys(String key) {
    final order = orders[key];
    if (order == null) return false;
    if (order.wait) return true;
    final wanted = order.on == null ? null : find(order.on!);
    if (!heals(key, wanted: wanted, using: order.using)) {
      rolls.add('${now[key]!.name} has nothing to heal with.');
    }
    return true;
  }

  void characterTurn(String from) {
    if (!acts(from)) return;
    if (from == stopped) return;
    if (obeys(from)) return;
    // Unless the action says what they do, the fallen come first.
    if (own.contains(from) && !directed(from) && heals(from)) return;
    final wanted = byAttacker[from]!;
    final form = _formOf(
      now[from]!,
      sheets[from] ?? const FighterSheet(),
      wanted.first.using,
      rules: rules,
      spells: spells,
      asked: from == MechanicalTarget.player ? askedSlotLevel(action) : 0,
    );
    final targets = {for (final one in wanted) one.to}
        .where(up)
        // Nobody attacks who has charmed them (#1123).
        .where((to) => !isCharmedBy(now[from]!.state, now[to]!.name))
        .toList();
    if (targets.isNotEmpty) {
      attacked = attacked || targets.any((to) => now[to]!.creature);
      if (form.note case final note?) rolls.add(note);
      var swings = form;
      // A second Attack action; not the Magic action.
      if (surging.remove(from) && form.weapon) {
        pay(from, actionSurgeResource);
        rolls.add('${now[from]!.name} surges into a second action.');
        swings = form.doubled();
      }
      attack(from, targets, swings);
    }
  }

  // Rolls [die] against the nerve of [foe], which breaks when it falls short.
  void nerve(Foe foe, int die) {
    final wisdom =
        foe.saves.elementAtOrNull(checkAbilities.indexOf('wisdom')) ?? 0;
    final total = die + wisdom;
    // One held cannot run (#1127): its Speed is 0.
    final how = total >= moraleDc
        ? null
        : total <= moraleDc - 5 || _has(now[foe.name]!, 'grappled')
        ? Foe.surrendered
        : Foe.fled;
    final does = switch (how) {
      Foe.surrendered => 'surrenders',
      Foe.fled => 'flees',
      _ => 'stays',
    };
    morale.add(
      'Morale: ${foe.name} $die ${_plus(wisdom)} = $total against $moraleDc, $does.',
    );
    if (how == null) return;
    broke[foe.name] = how;
    rolls.add('${foe.name} $does.');
    if (how != Foe.fled) return;
    for (final MapEntry(key: from, value: form)
        in (swung[foe.name] ?? const <String, _Form>{}).entries) {
      if (!up(foe.name) || !acts(from) || !reacted.add(from)) continue;
      // Its turn, not theirs, so Sneak Attack can come again.
      sneaked.remove(from);
      savaged.remove(from);
      attack(from, [foe.name], form, opportunity: true);
    }
    // One cut down as it ran did not get away.
    if (!up(foe.name)) broke.remove(foe.name);
  }

  // Whether anything has turned against [foe]'s side, or against [foe].
  void testNerve(Foe foe) {
    final all = fight!.foes;
    bool stands(Foe one) =>
        now.containsKey(one.name) &&
        up(one.name) &&
        !broke.containsKey(one.name);
    final standing = all.where(stands).toList();
    final most = all.map((one) => one.maximum).reduce(math.max);
    final leaders = all.where((one) => one.maximum == most).toList();
    final turned = {
      if (all.length > 1 && standing.length * 2 <= all.length) Fight.halved,
      if (all.length > 1 && leaders.length == 1 && !stands(leaders.single))
        Fight.leaderless,
    }.difference(tested);
    if (turned.isNotEmpty) {
      // One roll covers everyone left.
      tested.addAll(turned);
      final die = random.randint(1, 20);
      for (final one in standing) {
        if (!one.steady && acts(one.name)) nerve(one, die);
      }
      return;
    }
    final hitPoints = now[foe.name]!.state.hitPointsCurrent ?? foe.hitPoints;
    if (foe.steady || foe.tried || hitPoints * 2 >= foe.maximum) return;
    tried.add(foe.name);
    nerve(foe, random.randint(1, 20));
  }

  void foeTurn(Foe foe) {
    final key = foe.name;
    if (!now.containsKey(key) || !up(key)) return;
    // A used attack may come back at the start of the foe's turn.
    var charged = !foe.spent;
    if (foe.special case final special? when foe.spent) {
      if (random.randint(1, 6) >= special.recharge) {
        charged = true;
        spent[key] = false;
      }
    }
    if (!acts(key) || broke.containsKey(key)) return;
    // A grapple ends when the grappler cannot hold on.
    final hold = now[key]!.state.conditionTimers
        .where(
          (one) =>
              one.dc != null &&
              parseCondition(one.condition)?.key == 'grappled',
        )
        .firstOrNull;
    final holder = hold?.from == null ? null : find(hold!.from!);
    if (hold != null && (holder == null || !acts(holder))) {
      shed(key, 'grappled');
    }
    // One knocked down gets up, unless something holds it there.
    if (_has(now[key]!, 'prone') &&
        !_has(now[key]!, 'grappled') &&
        !_has(now[key]!, 'restrained')) {
      shed(key, 'prone');
      rolls.add('$key gets up.');
    }
    testNerve(foe);
    // Fled, or cut down as it ran.
    if (broke.containsKey(key) || !up(key)) return;
    final planned = byAttacker[key]
        ?.map((one) => one.to)
        .where(up)
        .where((to) => !isCharmedBy(now[key]!.state, now[to]!.name))
        .firstOrNull;
    final base = key.toLowerCase().replaceFirst(RegExp(r' \d+$'), '');
    if (planned == null &&
        (!ready.contains(key) ||
            plan.holding.contains(key.toLowerCase()) ||
            plan.holding.contains(base))) {
      return;
    }
    const player = MechanicalTarget.player;
    final others = [
      for (final other in now.keys)
        if (!now[other]!.creature &&
            up(other) &&
            !isCharmedBy(now[key]!.state, now[other]!.name) &&
            (other == player ||
                !now.containsKey(player) ||
                allies.contains(now[other]!.name)))
          other,
    ];
    final kept = others
        .where((other) => now[other]!.name == foe.target)
        .firstOrNull;
    final to =
        planned ??
        kept ??
        (others.length > 1
            ? others[random.randint(0, others.length - 1)]
            : others.firstOrNull);
    if (to == null) return;
    aimed[key] = now[to]!.name;
    // Held, and after someone else: the turn goes on breaking free (#1127).
    if (hold != null && _has(now[key]!, 'grappled') && to != holder) {
      int bonusOf(String save) =>
          foe.saves.elementAtOrNull(checkAbilities.indexOf(save)) ?? 0;
      final bonus = math.max(bonusOf('strength'), bonusOf('dexterity'));
      final die = random.randint(1, 20);
      final blessing = diceOf(now[key]!);
      final total = die + bonus + spellDiceTotal(blessing);
      final free = total >= hold.dc!;
      rolls.add(
        '$key tries to break free: $die ${_plus(bonus)}${spellDiceText(blessing)} = $total against ${hold.dc}, ${free ? 'and does' : 'and cannot'}.',
      );
      if (free) shed(key, 'grappled');
      return;
    }
    if (foe.special case final special? when charged) {
      if (Dice.parse(special.damage) case final damage?) {
        final caught = [
          if (special.area) ...[
            if (others.contains(player)) player,
            ...others.where((other) => other != player),
          ] else
            to,
        ];
        attack(
          key,
          caught,
          _Form(
            name: special.name,
            damage: damage,
            type: special.type,
            save: special.save,
            dc: special.dc,
            half: special.half,
          ),
        );
        spent[key] = true;
        return;
      }
    }
    // Those left when the target falls go on to another still up.
    final targets = [to, ...others.where((other) => other != to)];
    for (final form in _foeForms(foe)) {
      attack(key, targets, form);
    }
  }

  // A companion who attacks a foe, or whom the story has one attack, is in
  // the fight from this round on.
  for (final MapEntry(key: from, value: wanted) in byAttacker.entries) {
    for (final one in wanted) {
      final companion = now[from]!.creature ? one.to : from;
      if (companion != MechanicalTarget.player &&
          now[companion]!.creature !=
              now[from == companion ? one.to : from]!.creature) {
        allies.add(now[companion]!.name);
      }
    }
  }

  // Class powers (#1132), each a choice of its owner. A Rage comes first: it
  // holds from the start of the round, and stops a smite.
  final fighting =
      (fight?.standing.isNotEmpty ?? false) ||
      byAttacker.entries.any(
        (one) => one.value.any((aimed) => now[aimed.to]!.creature),
      );
  if (!fighting) {
    for (final (:name, :power) in plan.powers) {
      if (find(name) case final key?
          when powersOf(now[key]!, sheets[key]?.sheet, rules).contains(power)) {
        rolls.add(
          '${now[key]!.name}: there is no fight, so ${_titled(power)} is not used.',
        );
      }
    }
  } else {
    final wanted = [...plan.powers]
      ..sort(
        (a, b) => classPowers
            .indexOf(a.power)
            .compareTo(classPowers.indexOf(b.power)),
      );
    for (final (:name, :power) in wanted) {
      final key = find(name);
      if (key == null || key == stopped || !acts(key)) continue;
      if (!powersOf(now[key]!, sheets[key]?.sheet, rules).contains(power)) {
        continue;
      }
      switch (power) {
        case ragePower:
          pay(key, rageResource);
          final one = now[key]!;
          now[key] = one.withState(
            one.state.copyWith({
              'conditions': [...one.state.conditions, ragingCondition],
            }),
          );
          changed.add(key);
          rolls.add('${one.name} flies into a Rage.');
        case actionSurgePower:
          surging.add(key);
        case divineSmitePower:
          smiting.add(key);
      }
    }
  }

  // What an idle companion does: heals the fallen, else attacks, when
  // someone is attacking this round, the player's target first and then
  // the weakest foe.
  void companionTurn(String key) {
    if (!acts(key) || key == stopped || busy.contains(key)) return;
    if (obeys(key) || heals(key)) return;
    final standing = [
      for (final foe in fight?.standing ?? const <Foe>[])
        if (up(foe.name) &&
            !broke.containsKey(foe.name) &&
            !isCharmedBy(now[key]!.state, foe.name))
          foe.name,
    ];
    bool fighting(String name) =>
        !plan.holding.contains(name.toLowerCase()) &&
        !plan.holding.contains(
          name.toLowerCase().replaceFirst(RegExp(r' \d+$'), ''),
        );
    final struck = [
      for (final one in byAttacker[MechanicalTarget.player] ?? const [])
        if (standing.contains(one.to)) one.to,
    ];
    if (standing.isEmpty || struck.isEmpty && !standing.any(fighting)) {
      return;
    }
    int left(String name) => now[name]!.state.hitPointsCurrent ?? 0;
    final to =
        struck.firstOrNull ??
        standing.where(fighting).reduce((a, b) => left(b) < left(a) ? b : a);
    byAttacker[key] = [
      (
        to: to,
        using: _bestCantrip(
          now[key]!,
          sheets[key]!,
          rules: rules,
          spells: spells,
        ),
      ),
    ];
    allies.add(now[key]!.name);
    characterTurn(key);
  }

  // Everyone in the order of their initiative, a tie in the order listed.
  final turns = <(int, void Function())>[
    // A Shield spell ends as its caster's turn starts.
    for (final MapEntry(:key, :value) in now.entries)
      if (!value.creature)
        (
          fight?.initiative[value.name] ?? 0,
          () {
            if (now[key]!.state.conditions.contains(shieldRaisedCondition)) {
              shed(key, shieldRaisedCondition);
            }
          },
        ),
    for (final from in order)
      (fight?.initiative[now[from]!.name] ?? 0, () => characterTurn(from)),
    for (final key in own)
      if (!order.contains(key))
        (fight?.initiative[now[key]!.name] ?? 0, () => companionTurn(key)),
    for (final foe in fight?.standing ?? const <Foe>[])
      (foe.initiative ?? 0, () => foeTurn(foe)),
  ];
  final places = [for (var i = 0; i < turns.length; i++) i]
    ..sort((a, b) {
      final higher = turns[b].$1.compareTo(turns[a].$1);
      return higher != 0 ? higher : a.compareTo(b);
    });
  for (final place in places) {
    turns[place].$2();
  }

  // The traps that go off (#1237).
  final sprung = <String>{};
  for (final planned in trapsAttack ? plan.attacks : const <PlannedAttack>[]) {
    final name = cutText(planned.attacker, maxFoeName);
    if (!isTrapName(name) || find(name) != null) continue;
    final to = find(planned.target);
    if (to == null || now[to]!.creature || !up(to)) continue;
    if (!sprung.add(name.toLowerCase())) continue;
    final trap = Foe(name: name, armorClass: 10, hitPoints: 1, maximum: 1);
    now[name] = trap.character(env);
    attack(name, [to], _foeForms(trap).first);
    now.remove(name);
  }

  for (final key in [...now.keys]) {
    if (!foes.containsKey(key) && isRaging(now[key]!.state) && !acts(key)) {
      shed(key, ragingCondition);
      rolls.add('${now[key]!.name}\'s Rage ends.');
    }
  }

  return FightRound(
    characters: now,
    changed: changed,
    rolls: rolls,
    casters: casters,
    powersSpent: powersSpent,
    fired: fired,
    shooters: shooters,
    bonusesRolled: bonusesRolled,
    attacked: attacked,
    spent: spent,
    targets: aimed,
    allies: allies,
    broke: broke,
    tried: tried,
    tested: tested,
    morale: morale,
    uses: uses,
  );
}

/// The cantrip [fighter] does more with than with any weapon, or null
/// (#1137).
String? _bestCantrip(
  MechanicalCharacter who,
  FighterSheet fighter, {
  SrdRules? rules,
  List<SpellDamage> spells = const [],
}) {
  double average(String? using) {
    final form = _formOf(who, fighter, using, rules: rules, spells: spells);
    return form.count *
        (form.damage.count * (form.damage.size + 1) / 2 + form.damage.bonus);
  }

  String? best;
  var most = average(null);
  for (final one in fighter.sheet?.castableSpells ?? const <SheetSpell>[]) {
    if (rules?.spell(one.spell)?.level != 0) continue;
    final name = one.spell.replaceAll('-', ' ');
    final form = _formOf(who, fighter, name, rules: rules, spells: spells);
    // One that does no damage comes out as a weapon.
    if (form.weapon) continue;
    final does = average(name);
    if (does > most) {
      most = does;
      best = name;
    }
  }
  return best;
}

/// Does [amount] damage the engine rolled to [key], one of [characters], or
/// null when there is none to do or their hit points are not recorded.
MechanicalResult? engineDamage(
  String key,
  int amount, {
  required Map<String, MechanicalCharacter> characters,
  required String reason,
  bool npcsDie = false,
  EngineRules engineRules = EngineRules.standard,
  EngineEnv env = const EngineEnv(),
}) => amount < 1 || characters[key]!.state.hitPointsCurrent == null
    ? null
    : applyMechanicalProposals(
        Turn.validate({
          'campaign_id': 'fight',
          'player_input': '-',
          'narration': '-',
          'proposed_updates': [
            {
              'type': mechanicalChangeProposal,
              'payload': {
                'character': key,
                'change': MechanicalChangeType.damage,
                'amount': math.min(amount, maxHitPointChange),
              },
              'source': engineMechanicalSource,
              'reason': reason,
            },
          ],
        }, env),
        characters,
        env: env,
        npcsDie: npcsDie,
        rules: engineRules,
      );

/// The damage of harm that is not an attack, by its [severity] (one of
/// [harmSeverities]) for a character of [level].
int rollHarm(String severity, {required int seed, int? level}) {
  final tier = 1 + (level ?? 1) ~/ 5;
  return switch (severity) {
    'minor' => Dice(tier, 4),
    'serious' => Dice(2 * tier, 6),
    _ => Dice(4 * tier, 6),
  }.roll(PyRandom(seed));
}

/// The dice of what heals, by its name in lower case: the SRD 5.2.1's own.
/// With `true` the healer's casting modifier is added.
const _healing = <String, (Dice, bool)>{
  'false life': (Dice(2, 4, 4), false),
  'cure wounds': (Dice(2, 8), true),
  'healing word': (Dice(2, 4), true),
  'mass healing word': (Dice(2, 4), true),
  'mass cure wounds': (Dice(5, 8), true),
  'prayer of healing': (Dice(2, 8), false),
  'regenerate': (Dice(4, 8, 15), false),
  'power word heal': (Dice(0, 1, maxHitPointChange), false),
  'heal': (Dice(0, 1, 70), false),
  'mass heal': (Dice(0, 1, 700), false),
  'potion of healing': (_ordinaryHealing, false),
  'potion of greater healing': (Dice(4, 4, 4), false),
  'potion of superior healing': (Dice(8, 4, 8), false),
  'potion of supreme healing': (Dice(10, 4, 20), false),
  'goodberry': (Dice(0, 1, 1), false),
};

/// The class features that heal, and what each spends (SRD 5.2.1).
const _healingFeatures = <String, String>{
  'second wind': secondWindResource,
  'lay on hands': layOnHandsResource,
  'divine spark': channelDivinityResource,
};

/// What heals from the world, such as a spring or a remedy, by how much it
/// gives back (#1124). The SRD has no rule for it: these are AzeRPG's own,
/// the dice of its potions.
const healingSizes = <String, Dice>{
  'small': _ordinaryHealing,
  'medium': Dice(4, 4, 4),
  'large': Dice(8, 4, 8),
};

/// Why healing from nothing the rules know is refused (#1124).
const unclearHealingProblem =
    'it did not say what heals; say what you use on your next turn';

String? _sizeName(Object? size) =>
    size is String ? pyStrip(size).toLowerCase() : null;

/// Whether healing [using] something, or of a [size] from the world, says
/// what heals (#1124).
bool namesHealing(String using, [Object? size]) {
  final name = _healingName(using);
  return _healing.containsKey(name) ||
      revivalSpells.containsKey(name) ||
      _healingFeatures.containsKey(name) ||
      healingSizes.containsKey(_sizeName(size));
}

/// Healing the rules have no dice for is a Potion of Healing's.
const _ordinaryHealing = Dice(2, 4, 2);

/// What the player picks to use before sending a turn (#1317): a potion,
/// spell or feature that heals, and who it is for, [ItemUse.self] or another
/// character's name.
class ItemUse {
  const ItemUse(this.source, [this.target = self, this.by = self]);

  static const self = 'player';

  final String source;
  final String target;

  /// Who uses it: the player, or whoever revives them (#1126).
  final String by;

  ItemUse on(String target) => ItemUse(source, target, by);
}

/// The sections of what can be used.
enum UseGroup { potion, spell, feature, magic }

/// One thing a character can use, as their menu lists it (#1317).
typedef UseOption = ({
  String name,
  UseGroup group,
  String detail,
  bool enabled,
});

String _titled(String name) => [
  for (final word in name.split(RegExp(r'[-_ ]+')))
    if (word == 'of' || word == 'on')
      word
    else if (word.isNotEmpty)
      '${word[0].toUpperCase()}${word.substring(1)}',
].join(' ');

String _ordinal(int level) => switch (level) {
  1 => '1st',
  2 => '2nd',
  3 => '3rd',
  _ => '${level}th',
};

/// What [who] can use to heal, what they have run out of included. Empty
/// without a sheet.
List<UseOption> useOptions(MechanicalCharacter who, FighterSheet by) {
  final sheet = by.sheet;
  if (sheet == null) return const [];
  final options = <UseOption>[];
  for (final entry in itemsOf(who.state)) {
    final item = parseItem(entry);
    final name = _healingName(item.name);
    if (name.startsWith('potion of ') && _healing.containsKey(name)) {
      options.add((
        name: item.name,
        group: UseGroup.potion,
        detail: '×${item.quantity}',
        enabled: true,
      ));
    }
  }
  for (final one in sheet.castableSpells) {
    final name = _healingName(one.spell.replaceAll('-', ' '));
    final level = _healingSpells[name];
    if (level == null || grantsTemporaryHitPoints(name)) continue;
    final slot = slotFor(who.state, level, name);
    final at = slot == null
        ? level
        : int.parse(slot.substring(slot.lastIndexOf('_') + 1));
    options.add((
      name: _titled(name),
      group: UseGroup.spell,
      detail: slot == null
          ? 'no slot left'
          : '${_ordinal(at)}-level: ${who.state.remainingResources[slot]}',
      enabled: slot != null,
    ));
  }
  for (final MapEntry(key: feature, value: resource)
      in _healingFeatures.entries) {
    final has = switch (feature) {
      'second wind' => _levelIn(sheet, 'fighter') > 0,
      'lay on hands' => _levelIn(sheet, 'paladin') > 0,
      _ => _levelIn(sheet, 'cleric') > 1,
    };
    if (!has) continue;
    final key = resourceKey(who.state, resource);
    // A card saved before uses were counted has no count to show (#1133).
    final left = key == null ? null : who.state.remainingResources[key] ?? 0;
    options.add((
      name: _titled(feature),
      group: UseGroup.feature,
      detail: left == null ? '' : '$left of ${who.state.resources[key]}',
      enabled: left == null || left > 0,
    ));
  }
  if (carries(who.state, staffOfHealing)) {
    final left = chargesLeft(who.state, staffOfHealing);
    options.add((
      name: staffOfHealing.name,
      group: UseGroup.feature,
      detail: '$left of ${staffOfHealing.charges} charges',
      enabled:
          left > 0 &&
          attunedItems(who.state)
              .any((one) => magicItem(one) == staffOfHealing),
    ));
  }
  // Class powers, greyed out when they cannot be used (#1132).
  final usable = powersOf(who, sheet, null);
  for (final (power, key, level, resource) in const [
    (ragePower, 'barbarian', 1, rageResource),
    (actionSurgePower, 'fighter', 2, actionSurgeResource),
    (divineSmitePower, 'paladin', 2, divineSmiteResource),
  ]) {
    if (classLevel(sheet, key) < level) continue;
    final counted = resourceKey(who.state, resource);
    options.add((
      name: _titled(power),
      group: UseGroup.feature,
      detail: [
        // A smite can also cost a slot, so its free use is not all it has.
        if (counted != null && power != divineSmitePower)
          '${who.state.remainingResources[counted] ?? 0} of ${who.state.resources[counted]}',
        'in a fight',
      ].join(', '),
      enabled: usable.contains(power),
    ));
  }
  // Slots and points turned into each other (#1376).
  options.addAll(magicOptions(who.state, sheet));
  return options;
}

/// What healing with a source costs (#1124): the spell slot a caster spends,
/// or the potion that is used up.
class HealingCost {
  const HealingCost({
    this.slot,
    this.potion,
    this.use,
    this.slotLevel = 0,
    this.points = 1,
    this.amount,
    this.charge,
  });

  /// The item a charge of which pays for it (#1135), or null.
  final MagicItem? charge;

  static const none = HealingCost();

  /// The resource the cast spends, or null.
  final String? slot;

  /// The level of [slot], or 0.
  final int slotLevel;

  /// The carried item used up, or null.
  final String? potion;

  /// The class feature [points] of which are spent, or null.
  final String? use;

  final int points;

  /// The hit points given back when they are not rolled, as from Lay on
  /// Hands, or null.
  final int? amount;

  bool get isFree =>
      slot == null && potion == null && use == null && charge == null;

  /// [state] with the cost paid. A slot or potion that has gone since it was
  /// checked is left as it is.
  MechanicalState pay(MechanicalState state, {String seed = ''}) {
    var after = state;
    if (charge case final item?) {
      after = spendCharge(after, item, seed: seed).state;
    }
    for (final (key, count) in [(slot, 1), (use, points)]) {
      if (key != null && (after.remainingResources[key] ?? 0) >= count) {
        after = spendResource(after, key, count);
      }
    }
    if (potion case final name?
        when itemsOf(after).any((entry) => parseItem(entry).name == name)) {
      after = removeItem(after, name, 1);
    }
    return after;
  }
}

/// The healing spells and their own levels.
const _healingSpells = <String, int>{
  'false life': 1,
  'cure wounds': 1,
  'healing word': 1,
  'prayer of healing': 2,
  'mass healing word': 3,
  'mass cure wounds': 5,
  'heal': 6,
  'regenerate': 7,
  'mass heal': 9,
  'power word heal': 9,
};

/// What each slot level above the spell's own adds (SRD 5.2.1).
const _higherSlot = <String, Dice>{
  'false life': Dice(0, 1, 5),
  'cure wounds': Dice(2, 8),
  'healing word': Dice(2, 4),
  'prayer of healing': Dice(1, 8),
  'mass healing word': Dice(1, 4),
  'mass cure wounds': Dice(1, 8),
  'heal': Dice(0, 1, 10),
};

/// Another name the model gives a potion.
const _healingAliases = {'healing potion': 'potion of healing'};

String _healingName(String using) {
  final name = pyStrip(using).toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  return _healingAliases[name] ?? name;
}

/// Whether healing with [using] spends a spell slot.
bool healsWithSlot(String using) =>
    _healingSpells.containsKey(_healingName(using));

/// Whether [using] gives temporary hit points, not healing (#1133): False
/// Life (SRD 5.2.1).
bool grantsTemporaryHitPoints(String using) =>
    _healingName(using) == 'false life';

/// The class resource healing with [using] spends, or null.
String? healingResource(String using) => _healingFeatures[_healingName(using)];

/// Whether [item] is the potion [using] heals with.
bool isHealingPotion(String item, String using) {
  final name = _healingName(using);
  return name.startsWith('potion of ') && _healingName(item) == name;
}

/// What [who] pays to heal with [using] (#1124). Throws a
/// [ProposalRejection] when they cannot pay it. Whoever has no sheet, and no
/// inventory for a potion, pays nothing, as for an attack: the story gives
/// it. A character with a sheet heals from nothing the rules do not know,
/// unless the story gives a [size] for something in the world. [missing] is
/// how many hit points the healed one lacks.
HealingCost healingCost(
  String using,
  MechanicalCharacter who,
  FighterSheet by, {
  Object? size,
  int missing = 0,
}) {
  final name = _healingName(using);
  final sheet = by.sheet;
  if (name == 'second wind') {
    if (sheet != null && _levelIn(sheet, 'fighter') == 0) {
      throw const ProposalRejection('only a fighter has Second Wind');
    }
    // A card saved before uses were counted has none to spend (#1133).
    final key = resourceKey(who.state, secondWindResource);
    if (key == null) return HealingCost.none;
    if ((who.state.remainingResources[key] ?? 0) < 1) {
      throw const ProposalRejection('no use of Second Wind is left');
    }
    return HealingCost(use: key);
  }
  if (name == 'lay on hands') {
    if (sheet == null) return HealingCost.none;
    final level = _levelIn(sheet, 'paladin');
    if (level == 0) {
      throw const ProposalRejection('only a paladin has Lay on Hands');
    }
    if (missing < 1) {
      throw const ProposalRejection('no hit points are missing');
    }
    final key = resourceKey(who.state, layOnHandsResource);
    // The SRD lets the paladin choose: all that is missing, while it lasts.
    final left = key == null
        ? 5 * level
        : who.state.remainingResources[key] ?? 0;
    if (left < 1) {
      throw const ProposalRejection('nothing is left in Lay on Hands');
    }
    final given = math.min(missing, left);
    return HealingCost(use: key, points: given, amount: given);
  }
  if (name == 'divine spark') {
    if (sheet == null) return HealingCost.none;
    if (_levelIn(sheet, 'cleric') < 2) {
      throw const ProposalRejection('only a cleric has Divine Spark');
    }
    final key = resourceKey(who.state, channelDivinityResource);
    if (key == null) return HealingCost.none;
    if ((who.state.remainingResources[key] ?? 0) < 1) {
      throw const ProposalRejection('no use of Channel Divinity is left');
    }
    return HealingCost(use: key);
  }
  // Cure Wounds from a Staff of Healing, for one charge (#1135).
  if (name == 'staff of healing') {
    if (!attunedItems(who.state)
        .any((one) => magicItem(one) == staffOfHealing)) {
      throw const ProposalRejection('they are not attuned to that staff');
    }
    if (chargesLeft(who.state, staffOfHealing) < 1) {
      throw const ProposalRejection('no charge is left in the staff');
    }
    return const HealingCost(charge: staffOfHealing, slotLevel: 1);
  }
  if (_healingSpells[name] case final level?) {
    if (sheet == null) return HealingCost.none;
    if (!sheet.castableSpells.any(
      (one) => skillKey(one.spell) == skillKey(name),
    )) {
      throw const ProposalRejection('the caster does not have that spell');
    }
    final slot = slotFor(who.state, level, name);
    if (slot == null) {
      throw const ProposalRejection('no spell slot is left for it');
    }
    return HealingCost(
      slot: slot,
      slotLevel: int.parse(slot.substring(slot.lastIndexOf('_') + 1)),
    );
  }
  if (name.startsWith('potion of ') && _healing.containsKey(name)) {
    if (sheet == null && who.state.inventory.isEmpty) return HealingCost.none;
    final carried = [
      for (final entry in itemsOf(who.state)) parseItem(entry).name,
    ].where((item) => _healingName(item) == name).firstOrNull;
    if (carried == null) {
      throw const ProposalRejection('the character does not have that potion');
    }
    return HealingCost(potion: carried);
  }
  if (sheet != null && !namesHealing(using, size)) {
    throw const ProposalRejection(unclearHealingProblem);
  }
  return HealingCost.none;
}

/// The hit points [using], a spell, potion or feature, gives back when [by]
/// casts or uses it, from a slot of [slotLevel] when that is above the
/// spell's own. Any amount the model wrote is not read.
int rollHealing(
  String using, {
  required int seed,
  FighterSheet by = const FighterSheet(),
  SrdRules? rules,
  int slotLevel = 0,
  Object? size,
}) {
  final random = PyRandom(seed);
  final name = _healingName(using);
  if (name == 'second wind') {
    return Dice(1, 10, _levelIn(by.sheet, 'fighter')).roll(random);
  }
  if (name == 'divine spark') {
    final level = _levelIn(by.sheet, 'cleric');
    final count = level >= 18
        ? 4
        : level >= 13
        ? 3
        : level >= 7
        ? 2
        : 1;
    return math.max(
      1,
      Dice(count, 8, by.stats.modifier('wisdom')).roll(random),
    );
  }
  final (dice, casts) =
      _healing[name] ??
      (healingSizes[_sizeName(size)] ?? _ordinaryHealing, false);
  final modifier = casts ? _castingModifier(by, using, rules) : 0;
  var total = dice.plus(modifier).roll(random);
  final above = slotLevel - (_healingSpells[name] ?? slotLevel);
  if (_higherSlot[name] case final more? when above > 0) {
    total += Dice(
      more.count * above,
      more.size,
      more.bonus * above,
    ).roll(random);
  }
  return math.max(1, total);
}

String _helped(CheckPenalty? bonus) =>
    bonus == null ? '' : ' + ${bonus.amount} (${bonus.reason})';

String _plus(int bonus) => bonus < 0 ? '- ${-bonus}' : '+ $bonus';

/// Whether [who] has the condition [key], or one that includes it.
bool _has(MechanicalCharacter who, String key) =>
    who.state.conditions.any((text) {
      final found = parseCondition(text);
      return found != null &&
          (found.key == key || found.rule.implies.contains(key));
    });

int _exhaustion(MechanicalCharacter who) => who.state.conditions.fold(
  0,
  (most, text) => math.max(most, switch (parseCondition(text)) {
    final found? when found.key == 'exhaustion' => found.level ?? 1,
    _ => 0,
  }),
);

/// Above 0 when [who] attacks [target] with advantage, below 0 with
/// disadvantage, 0 with neither or both: from their conditions alone.
int _edge(
  MechanicalCharacter who,
  MechanicalCharacter target, {
  required bool ranged,
  bool far = false,
  bool grappler = false,
  bool helped = false,
  bool hindered = false,
}) {
  bool any(MechanicalCharacter one, List<String> keys) =>
      keys.any((key) => _has(one, key));
  final prone = _has(target, 'prone');
  final better =
      helped ||
      any(who, const ['invisible']) ||
      // Grappler: advantage against the one they hold (#1136).
      (grappler && isGrappledBy(target.state, who.name)) ||
      any(target, const [
        'blinded',
        'paralyzed',
        'petrified',
        'restrained',
        'stunned',
        'unconscious',
      ]) ||
      (prone && !ranged);
  final worse =
      hindered ||
      far ||
      isGrappledAwayFrom(who.state, target.name) ||
      any(who, const [
        'blinded',
        'frightened',
        'poisoned',
        'prone',
        'restrained',
      ]) ||
      any(target, const ['invisible']) ||
      (prone && ranged);
  return (better ? 1 : 0) - (worse ? 1 : 0);
}

const _unarmedName = 'an unarmed strike';

int _armorClass(MechanicalCharacter who, Foe? foe, FighterSheet? sheet) =>
    foe?.armorClass ??
    armorClassWith(
      who.state,
      who.state.armorClass ?? 10 + (sheet?.stats.modifier('dexterity') ?? 0),
    );

int _levelIn(CharacterSheet? sheet, String key) {
  for (final one in sheet?.classes ?? const []) {
    if (one.classKey == key) return one.level;
  }
  return 0;
}

/// The dice of a rogue's Sneak Attack: one for every two levels, rounded up.
int _sneakAttack(CharacterSheet? sheet) => (_levelIn(sheet, 'rogue') + 1) ~/ 2;

/// The attacks of one Attack action: two from level 5 in a martial class, and
/// a fighter's three and four.
int _attacks(CharacterSheet? sheet) {
  final fighter = _levelIn(sheet, 'fighter');
  if (fighter >= 20) return 4;
  if (fighter >= 11) return 3;
  return const [
        'barbarian',
        'fighter',
        'monk',
        'paladin',
        'ranger',
      ].any((key) => _levelIn(sheet, key) >= 5)
      ? 2
      : 1;
}

/// One attack of a foe's turn, as its [Foe.attack] writes it: how often, the
/// name, the bonus, the damage and what a hit adds (`3x Rend +11, 2d6+6
/// slashing plus 1d8 acid`).
final _listedAttack = RegExp(
  r'^(?:(\d)x )?(.+?) ([+-]\d+), (\S+) (\w+)(?: plus (\S+) (\w+))?$',
);

/// What a foe attacks with in one turn, its attacks apart by `; ` (#1115), or
/// an ordinary attack for its hit points.
List<_Form> _foeForms(Foe foe) {
  final forms = <_Form>[];
  for (final one in (foe.attack ?? '').split('; ')) {
    final found = _listedAttack.firstMatch(one);
    final dice = found == null ? null : Dice.parse(found[4]!);
    if (found == null || dice == null) continue;
    forms.add(
      _Form(
        name: found[2]!,
        damage: dice,
        type: found[5]!,
        toHit: int.parse(found[3]!),
        count: int.parse(found[1] ?? '1'),
        extra: found[6] == null ? null : Dice.parse(found[6]!),
        extraType: found[7] ?? '',
        ranged: RegExp(
          r'bow|sling|bolt|javelin|spear throw|rock|ray',
          caseSensitive: false,
        ).hasMatch(found[2]!),
      ),
    );
  }
  if (forms.isNotEmpty) return forms;
  final tier = foe.maximum ~/ 25;
  return [
    _Form(
      name: 'its attack',
      damage: Dice(1 + tier, 6, 1 + tier),
      type: 'physical',
      toHit: 3 + tier,
    ),
  ];
}

/// How [who] attacks with [using]: a spell their sheet has, a weapon they
/// carry, or else the best weapon they carry, or their fists.
_Form _formOf(
  MechanicalCharacter who,
  FighterSheet fighter,
  String? using, {
  required SrdRules? rules,
  required List<SpellDamage> spells,
  // The slot level the player asked to cast from, or 0.
  int asked = 0,
}) {
  final stats = fighter.stats;
  final proficiency = stats.proficiencyBonus ?? 2;
  final wanted = pyStrip(using ?? '').toLowerCase();
  // A monk's Martial Arts die, or null without them (#1132).
  final martial = _martialArtsDie(who, fighter.sheet, rules);
  final int body = martial == null
      ? stats.modifier('strength')
      : math.max(stats.modifier('strength'), stats.modifier('dexterity'));
  if (const {'grapple', 'shove'}.contains(wanted) && !who.creature) {
    return _Form(
      name: wanted,
      damage: const Dice(0, 1),
      type: '',
      contest: wanted == 'grapple' ? 'grappled' : 'prone',
      dc: 8 + body + proficiency,
    );
  }
  // A Wand of Magic Missiles casts it for a charge (#1135). One who rages
  // casts nothing.
  String? spentWand;
  if (!who.creature &&
      !isRaging(who.state) &&
      wanted.contains('wand') &&
      carries(who.state, wandOfMagicMissiles)) {
    if (chargesLeft(who.state, wandOfMagicMissiles) > 0) {
      return _Form(
        name: wandOfMagicMissiles.name,
        damage: const Dice(1, 4, 1),
        type: 'force',
        count: 3,
        charge: wandOfMagicMissiles,
      );
    }
    spentWand = '${who.name}\'s ${wandOfMagicMissiles.name} has no charges.';
  }
  // One who rages casts no spell.
  final spell = isRaging(who.state)
      ? null
      : _spellForm(who, fighter, wanted, rules, spells, proficiency, asked);
  if (spell != null) return spell;

  final weapons = <(String, SrdWeapon)>[];
  // Ammunition is counted for those with a sheet (#1135).
  final counted = fighter.sheet != null && !who.creature;
  String? ammunitionFor(SrdWeapon weapon) {
    if (!counted) return null;
    for (final property in weapon.properties) {
      if (!property.startsWith('Ammunition')) continue;
      return RegExp(r'(\w+)\)$').firstMatch(property)?.group(1)?.toLowerCase();
    }
    return null;
  }

  // The weapons with nothing to fire.
  final empty = <(String, String)>[];
  for (final entry in who.state.inventory) {
    if (isMoneyEntry(entry)) continue;
    final carried = parseItem(entry).name;
    final found = _weapon(carried, rules);
    if (found == null) continue;
    final kind = ammunitionFor(found);
    if (kind != null && ammunitionLeft(who.state, kind) == 0) {
      empty.add((carried, kind));
    } else {
      weapons.add((carried, found));
    }
  }
  final equipped = {
    for (final item in fighter.sheet?.equipment ?? const <SheetItem>[])
      if (item.equipped) item.name.toLowerCase(),
  };
  // Nothing recorded, as for an NPC with no sheet: what the story gives them.
  if (who.state.inventory.isEmpty) {
    if (_weapon(wanted, rules) case final found?) {
      weapons.add((pyStrip(using!), found));
    }
  }
  final attacks = _attacks(fighter.sheet);
  _Form form(String name, SrdWeapon weapon) {
    final finesse = weapon.properties.contains('Finesse');
    final strength = stats.modifier('strength');
    final dexterity = stats.modifier('dexterity');
    // A monk weapon takes the Martial Arts die when it is the better one,
    // and Dexterity when that is (SRD 5.2.1, `classes.md`, Monk).
    final monks = martial != null && _isMonkWeapon(weapon);
    var damage = Dice.parse(weapon.damage) ?? const Dice(1, 4);
    if (monks && damage.count * (damage.size + 1) < martial + 1) {
      damage = Dice(1, martial);
    }
    final modifier = finesse || monks
        ? math.max(strength, dexterity)
        : weapon.ranged
        ? dexterity
        : strength;
    final magic = int.parse(
      RegExp(r'\+([1-3])\b').firstMatch(name)?.group(1) ?? '0',
    );
    final trained = _proficient(fighter.sheet, rules, name, weapon);
    // Fighting Styles (#1348, SRD 5.2.1 `feats.md`).
    final archery = weapon.ranged && hasStyle(fighter.sheet, archeryStyle);
    final great =
        !weapon.ranged &&
        weapon.properties.contains('Two-Handed') &&
        hasStyle(fighter.sheet, greatWeaponStyle);
    final key = _weaponItem(name, rules)?.key;
    return _Form(
      mastery: key == null ? null : masteryOf(fighter.sheet, key),
      ability: modifier,
      masteryDc: 8 + modifier + proficiency,
      least: great ? 3 : 1,
      style: [
        if (archery) ', Archery +2 included',
        if (great) ', Great Weapon Fighting',
      ].join(),
      name: name,
      damage: damage.plus(modifier + magic),
      type: weapon.damageType,
      toHit: modifier + (trained ? proficiency : 0) + magic + (archery ? 2 : 0),
      weapon: true,
      thrownOrShot: weapon.properties.any(
        (one) => one.startsWith('Ammunition') || one.startsWith('Thrown'),
      ),
      untrained: !trained,
      strength:
          !weapon.ranged && (!(finesse || monks) || strength >= dexterity),
      ammunition: ammunitionFor(weapon),
      count: attacks,
      ranged: weapon.ranged,
      precise: finesse || weapon.ranged,
    );
  }

  final unarmed = _Form(
    name: _unarmedName,
    damage: martial == null
        ? Dice(0, 1, math.max(1 + body, 1))
        : Dice(1, martial, body),
    type: 'bludgeoning',
    toHit: body + proficiency,
    count: attacks,
    weapon: true,
    strength: body == stats.modifier('strength'),
  );
  final forms = [
    for (final (name, weapon) in weapons) form(name, weapon),
    // A monk's own strikes are a choice beside the weapons they carry.
    if (martial != null) unarmed,
  ];
  // Anyone may punch or kick, whatever they carry (#1364).
  if (_unarmedWords.hasMatch(wanted)) return unarmed;
  // The weapon they would have used has nothing to fire.
  final dry = empty.where((one) {
    final name = one.$1.toLowerCase();
    return wanted.isEmpty
        ? equipped.contains(name)
        : name == wanted ||
              wanted.contains(name) ||
              name.contains(wanted) ||
              _isNamed(one.$1, wanted);
  }).firstOrNull;
  _Form told(_Form one) => spentWand != null
      ? one.noted(spentWand)
      : dry == null
      ? one
      : one.noted(
          '${who.name} has no ${dry.$2}s for the ${dry.$1}, and uses '
          '${one.name == unarmed.name ? one.name : 'the ${one.name}'}.',
        );
  if (wanted.isNotEmpty) {
    for (final one in forms) {
      final name = one.name.toLowerCase();
      if (name == wanted || wanted.contains(name) || name.contains(wanted)) {
        return told(one);
      }
    }
    // A bow or a sword, by its last word.
    for (final one in forms) {
      if (_isNamed(one.name, wanted)) return told(one);
    }
  }
  double average(_Form one) =>
      one.damage.count * (one.damage.size + 1) / 2 + one.damage.bonus;
  // What they have equipped, before anything else they carry (#1121).
  final ready = [
    for (final one in forms)
      if (equipped.contains(one.name.toLowerCase())) one,
  ];
  final choices = ready.isEmpty ? forms : ready;
  if (choices.isNotEmpty) {
    return told(choices.reduce((a, b) => average(b) > average(a) ? b : a));
  }
  return told(unarmed);
}

final _unarmedWords = RegExp(r'\b(unarmed|fist|fists|punch|kick)\b');

/// Whether [weapon] is one of a monk's: simple melee, or martial melee with
/// the Light property.
bool _isMonkWeapon(SrdWeapon weapon) =>
    !weapon.ranged && (weapon.simple || weapon.properties.contains('Light'));

/// The die of [who]'s Martial Arts, or null when they have none or may not
/// use it: it takes no armor, no shield and no weapon but a monk's in hand.
int? _martialArtsDie(
  MechanicalCharacter who,
  CharacterSheet? sheet,
  SrdRules? rules,
) {
  final level = _levelIn(sheet, 'monk');
  if (who.creature || level < 1 || sheet == null) return null;
  for (final item in sheet.equipment) {
    if (!item.equipped) continue;
    final listed = rules == null ? null : listedItem(item, rules);
    if (listed?.armor != null) return null;
    if (listed?.weapon case final weapon? when !_isMonkWeapon(weapon)) {
      return null;
    }
  }
  return level >= 17
      ? 12
      : level >= 11
      ? 10
      : level >= 5
      ? 8
      : 6;
}

/// Whether the character of [sheet] is proficient with [weapon], carried as
/// [name] (SRD 5.2.1, `equipment.md`, Weapon Proficiency): by a class or by
/// their other proficiencies. One whose sheet names no class is.
bool _proficient(
  CharacterSheet? sheet,
  SrdRules? rules,
  String name,
  SrdWeapon weapon,
) {
  if (sheet == null || sheet.classes.isEmpty || rules == null) return true;
  final given = <String>[
    ?rules.classNamed(sheet.classes.first.classKey)?.weaponProficiencies,
    for (final one in sheet.classes.skip(1))
      for (final kind
          in rules.classNamed(one.classKey)?.multiclass.proficiencies.weapons ??
              const <String>[])
        '$kind weapons',
    for (final other in sheet.otherProficiencies) ...other.split(','),
  ];
  final carried = name.toLowerCase();
  for (final text in given) {
    final one = pyStrip(text).toLowerCase();
    final group = one.contains('weapon') || one == 'simple' || one == 'martial';
    if (!group) {
      // A weapon named alone, such as `Longswords`.
      final single = one.replaceFirst(RegExp(r's$'), '');
      if (single.length > 2 && ' $carried '.contains(' $single ')) return true;
      continue;
    }
    if (weapon.simple && one.contains('simple')) return true;
    if (!weapon.simple && one.contains('martial')) {
      // A Monk's and a Rogue's: only those with a property they name.
      final only = one.split('that have').elementAtOrNull(1);
      if (only == null ||
          weapon.properties.any((p) => only.contains(p.toLowerCase()))) {
        return true;
      }
    }
  }
  return false;
}

/// Whether [wanted], in lower case, names the weapon [carried]: in full, in
/// part, or by its last word.
bool _isNamed(String carried, String wanted) {
  final name = carried.toLowerCase();
  if (name == wanted || wanted.contains(name) || name.contains(wanted)) {
    return true;
  }
  final word = wanted.split(' ').last;
  return word.length > 2 && name.endsWith(word);
}

/// Whether [sheet] has the spell [wanted] names.
bool _hasSpell(CharacterSheet? sheet, String wanted) =>
    sheet?.castableSpells.any(
      (one) => skillKey(one.spell) == skillKey(wanted),
    ) ??
    false;

/// The listed weapon that [name] is, or is a kind of (`+1 Longsword`).
SrdWeapon? _weapon(String name, SrdRules? rules) =>
    _weaponItem(name, rules)?.weapon;

SrdItem? _weaponItem(String name, SrdRules? rules) {
  final plain = name.toLowerCase();
  if (plain.isEmpty) return null;
  SrdItem? best;
  for (final item in rules?.items ?? const <SrdItem>[]) {
    if (item.weapon == null) continue;
    final listed = item.name.toLowerCase();
    if (listed == plain) return item;
    // The longest name wins: a longbow is no bow of another kind.
    if (' $plain '.contains(' $listed ') &&
        (best == null || listed.length > best.name.length)) {
      best = item;
    }
  }
  return best;
}

/// How [who] casts the spell [wanted] names, or null when it is no spell of
/// theirs that does damage, or they have no slot left for it.
_Form? _spellForm(
  MechanicalCharacter who,
  FighterSheet fighter,
  String wanted,
  SrdRules? rules,
  List<SpellDamage> spells,
  int proficiency,
  int asked,
) {
  final sheet = fighter.sheet;
  if (wanted.isEmpty || sheet == null) return null;
  final spell = spells
      .where((spell) => spell.name.toLowerCase() == wanted)
      .firstOrNull;
  if (spell == null) return null;
  final known = sheet.castableSpells.any(
    (one) => skillKey(one.spell) == skillKey(spell.name),
  );
  if (!known) return null;
  String? slot;
  // One that is held strikes again with the slot it was cast with (#1134).
  if (spell.level > 0 && !strikesFree(who.state, spell.name)) {
    // A higher slot the player asked for, where one is left (#1134).
    slot =
        (asked > spell.level ? lowestSlot(who.state, asked) : null) ??
        slotFor(who.state, spell.level, spell.name);
    if (slot == null) return null;
  }
  // Held, it keeps the level it was cast at.
  final above = slot == null
      ? strikesFree(who.state, spell.name)
            ? math.max(0, (who.state.concentration!.level ?? 0) - spell.level)
            : 0
      : int.parse(slot.substring(slot.lastIndexOf('_') + 1)) - spell.level;
  final modifier = _castingModifier(fighter, spell.name, rules);
  final level = who.state.level ?? 1;
  return _Form(
    name: spell.name,
    damage: spell.damageAt(level, above: above),
    type: spell.type,
    toHit: spell.attack ? proficiency + modifier : null,
    save: spell.save,
    dc: 8 + proficiency + modifier,
    half: spell.half,
    count: spell.countAt(level, above: above),
    ranged: !const {
      'Shocking Grasp',
      'Vampiric Touch',
      'Inflict Wounds',
    }.contains(spell.name),
    slot: slot,
  );
}

/// The casting ability modifier [fighter] uses for [spell].
/// The spell save DC of [fighter] when their sheet has the spell [name]
/// names, or null.
int? spellSaveDc(FighterSheet fighter, String name, SrdRules? rules) =>
    _hasSpell(fighter.sheet, pyStrip(name).toLowerCase())
    ? 8 +
          (fighter.stats.proficiencyBonus ?? 2) +
          _castingModifier(fighter, name, rules)
    : null;

int _castingModifier(FighterSheet fighter, String spell, SrdRules? rules) {
  // Magic Initiate's spells use the ability chosen for them (#1364).
  final sheet = fighter.sheet;
  if (sheet?.magicInitiate case final one?
      when [
            ...one.cantrips,
            one.spell,
          ].any((key) => skillKey(key) == skillKey(spell)) &&
          !sheet!.spells.any((s) => skillKey(s.spell) == skillKey(spell))) {
    return fighter.stats.modifier(one.ability);
  }
  // The best casting ability of their classes, those with the spell first.
  final listed = rules?.spells
      .where((one) => skillKey(one.name) == skillKey(spell))
      .firstOrNull
      ?.classes;
  final casters = [
    for (final one in fighter.sheet?.classes ?? const [])
      if (rules?.classNamed(one.classKey)?.spellcasting case final casting?)
        (
          has: listed?.contains(one.classKey) ?? false,
          modifier: fighter.stats.modifier(casting.ability),
        ),
  ];
  final usual = casters.where((one) => one.has).toList();
  return (usual.isEmpty ? casters : usual).fold<int?>(
        null,
        (best, one) =>
            best == null ? one.modifier : math.max(best, one.modifier),
      ) ??
      0;
}

/// The spell slot level [action] asks to cast from, as in "with a 4th-level
/// slot" or "at level 4", or 0.
int askedSlotLevel(String action) {
  final found = _askedSlot.firstMatch(action.toLowerCase());
  if (found == null) return 0;
  return int.parse(found[1] ?? found[2] ?? found[3]!);
}

final _askedSlot = RegExp(
  r'\b(?:([1-9])(?:st|nd|rd|th)[ -]level (?:spell )?slot'
  r'|level[ -]([1-9]) (?:spell )?slot'
  r'|at (?:level |(?=[1-9](?:st|nd|rd|th)[ -]level))([1-9])(?:st|nd|rd|th)?)\b',
);

/// What a cast of [spell], of [level], is paid with: the free one of Magic
/// Initiate first, or else the lowest slot.
String? slotFor(MechanicalState state, int level, String spell) {
  final hunter = resourceKey(state, favoredEnemyResource);
  if (skillKey(spell) == "hunter's-mark" &&
      hunter != null &&
      (state.remainingResources[hunter] ?? 0) > 0) {
    return hunter;
  }
  final free = resourceKey(state, initiateResource(spell));
  if (level == 1 && free != null && (state.remainingResources[free] ?? 0) > 0) {
    return free;
  }
  return lowestSlot(state, level);
}

/// The lowest slot [state] has left for a spell of [level], or null.
String? lowestSlot(MechanicalState state, int level) {
  final left = state.remainingResources;
  for (var at = level; at <= 9; at++) {
    for (final prefix in [spellSlotResourcePrefix, pactSlotResourcePrefix]) {
      if ((left['$prefix$at'] ?? 0) > 0) return '$prefix$at';
    }
  }
  return null;
}
