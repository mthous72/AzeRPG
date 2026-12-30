/// Concentration (#1134), per the SRD 5.2.1 (`rules-glossary.md`,
/// Concentration): who holds which spell, the Constitution saving throw when
/// they are hurt, and what ends with the spell.
///
/// The model says that a spell is cast ([PlannedCast]). The engine spends the
/// slot, keeps the spell with the caster's state in the campaign
/// ([MechanicalState.concentration]), so Undo and restore bring it back, and
/// rolls the saves. A spell of a minute is counted as a condition of a minute
/// is (see [minuteTurns]): AzeRPG's own.
library;

import 'dart:math' as math;

import 'check_stats.dart' show skillKey;
import 'class_powers.dart' show isRaging;
import 'class_resources.dart' show favoredEnemyResource;
import 'condition_timers.dart';
import 'conditions.dart';
import 'death_saves.dart' show isDead, isDown;
import 'engine_rules.dart';
import 'fight_round.dart'
    show PlannedAttack, askedSlotLevel, lowestSlot, slotFor;
import 'mechanics.dart';
import 'models.dart';
import 'rests.dart' show spendResource;
import 'schema.dart';
import 'spell_armor.dart';
import 'spell_dice.dart';
import 'spell_marks.dart';
import 'turn_mechanics.dart';

/// A spell that needs concentration: its name, its level (0 for a cantrip) and
/// the longest it can be held, in minutes.
class ConcentrationSpell {
  const ConcentrationSpell(this.name, this.level, this.minutes);

  final String name;
  final int level;
  final int minutes;
}

/// The SRD 5.2.1 spells that need concentration. Names and numbers only. A
/// test checks the names and levels against the bundled rules data.
const concentrationSpells = <ConcentrationSpell>[
  ConcentrationSpell('Alter Self', 2, 60),
  ConcentrationSpell('Animate Objects', 5, 1),
  ConcentrationSpell('Antilife Shell', 5, 60),
  ConcentrationSpell('Antimagic Field', 8, 60),
  ConcentrationSpell('Arcane Eye', 4, 60),
  ConcentrationSpell('Arcane Hand', 5, 1),
  ConcentrationSpell('Arcane Sword', 7, 1),
  ConcentrationSpell('Aura of Life', 4, 10),
  ConcentrationSpell('Bane', 1, 1),
  ConcentrationSpell('Banishment', 4, 1),
  ConcentrationSpell('Beacon of Hope', 3, 1),
  ConcentrationSpell('Bestow Curse', 3, 1),
  ConcentrationSpell('Black Tentacles', 4, 1),
  ConcentrationSpell('Blade Barrier', 6, 10),
  ConcentrationSpell('Bless', 1, 1),
  ConcentrationSpell('Blur', 2, 1),
  ConcentrationSpell('Call Lightning', 3, 10),
  ConcentrationSpell('Calm Emotions', 2, 1),
  ConcentrationSpell('Clairvoyance', 3, 10),
  ConcentrationSpell('Cloudkill', 5, 10),
  ConcentrationSpell('Compulsion', 4, 1),
  ConcentrationSpell('Confusion', 4, 1),
  ConcentrationSpell('Conjure Animals', 3, 10),
  ConcentrationSpell('Conjure Celestial', 7, 10),
  ConcentrationSpell('Conjure Elemental', 5, 10),
  ConcentrationSpell('Conjure Fey', 6, 10),
  ConcentrationSpell('Conjure Minor Elementals', 4, 10),
  ConcentrationSpell('Conjure Woodland Beings', 4, 10),
  ConcentrationSpell('Control Water', 4, 10),
  ConcentrationSpell('Control Weather', 8, 480),
  ConcentrationSpell('Dancing Lights', 0, 1),
  ConcentrationSpell('Darkness', 2, 10),
  ConcentrationSpell('Delayed Blast Fireball', 7, 1),
  ConcentrationSpell('Detect Evil and Good', 1, 10),
  ConcentrationSpell('Detect Magic', 1, 10),
  ConcentrationSpell('Detect Poison and Disease', 1, 10),
  ConcentrationSpell('Detect Thoughts', 2, 1),
  ConcentrationSpell('Dispel Evil and Good', 5, 1),
  ConcentrationSpell('Dominate Beast', 4, 1),
  ConcentrationSpell('Dominate Monster', 8, 60),
  ConcentrationSpell('Dominate Person', 5, 1),
  ConcentrationSpell("Dragon's Breath", 2, 1),
  ConcentrationSpell('Earthquake', 8, 1),
  ConcentrationSpell('Enhance Ability', 2, 60),
  ConcentrationSpell('Enlarge/Reduce', 2, 1),
  ConcentrationSpell('Ensnaring Strike', 1, 1),
  ConcentrationSpell('Entangle', 1, 1),
  ConcentrationSpell('Enthrall', 2, 1),
  ConcentrationSpell('Expeditious Retreat', 1, 10),
  ConcentrationSpell('Eyebite', 6, 1),
  ConcentrationSpell('Faerie Fire', 1, 1),
  ConcentrationSpell('Fear', 3, 1),
  ConcentrationSpell('Find the Path', 6, 1440),
  ConcentrationSpell('Flame Blade', 2, 10),
  ConcentrationSpell('Flaming Sphere', 2, 1),
  ConcentrationSpell('Flesh to Stone', 6, 1),
  ConcentrationSpell('Fly', 3, 10),
  ConcentrationSpell('Fog Cloud', 1, 60),
  ConcentrationSpell('Forcecage', 7, 60),
  ConcentrationSpell('Gaseous Form', 3, 60),
  ConcentrationSpell('Gate', 9, 1),
  ConcentrationSpell('Giant Insect', 4, 10),
  ConcentrationSpell('Globe of Invulnerability', 6, 1),
  ConcentrationSpell('Greater Invisibility', 4, 1),
  ConcentrationSpell('Guidance', 0, 1),
  ConcentrationSpell('Gust of Wind', 2, 1),
  ConcentrationSpell('Haste', 3, 1),
  ConcentrationSpell('Heat Metal', 2, 1),
  ConcentrationSpell('Heroism', 1, 1),
  ConcentrationSpell('Hex', 1, 60),
  ConcentrationSpell('Hideous Laughter', 1, 1),
  ConcentrationSpell('Hold Monster', 5, 1),
  ConcentrationSpell('Hold Person', 2, 1),
  ConcentrationSpell('Holy Aura', 8, 1),
  ConcentrationSpell("Hunter's Mark", 1, 60),
  ConcentrationSpell('Hypnotic Pattern', 3, 1),
  ConcentrationSpell('Incendiary Cloud', 8, 1),
  ConcentrationSpell('Insect Plague', 5, 10),
  ConcentrationSpell('Invisibility', 2, 60),
  ConcentrationSpell('Irresistible Dance', 6, 1),
  ConcentrationSpell('Levitate', 2, 10),
  ConcentrationSpell('Locate Creature', 4, 60),
  ConcentrationSpell('Locate Object', 2, 10),
  ConcentrationSpell('Major Image', 3, 10),
  ConcentrationSpell('Maze', 8, 10),
  ConcentrationSpell('Mind Spike', 2, 60),
  ConcentrationSpell('Mislead', 5, 60),
  ConcentrationSpell('Modify Memory', 5, 1),
  ConcentrationSpell('Moonbeam', 2, 1),
  ConcentrationSpell('Move Earth', 6, 120),
  ConcentrationSpell('Pass without Trace', 2, 60),
  ConcentrationSpell('Phantasmal Force', 2, 1),
  ConcentrationSpell('Phantasmal Killer', 4, 1),
  ConcentrationSpell('Polymorph', 4, 60),
  ConcentrationSpell('Project Image', 7, 1440),
  ConcentrationSpell('Protection from Energy', 3, 60),
  ConcentrationSpell('Protection from Evil and Good', 1, 10),
  ConcentrationSpell('Ray of Enfeeblement', 2, 1),
  ConcentrationSpell('Resilient Sphere', 4, 1),
  ConcentrationSpell('Resistance', 0, 1),
  ConcentrationSpell('Reverse Gravity', 7, 1),
  ConcentrationSpell('Scrying', 5, 10),
  ConcentrationSpell('Shapechange', 9, 60),
  ConcentrationSpell('Shield of Faith', 1, 10),
  ConcentrationSpell('Shining Smite', 2, 1),
  ConcentrationSpell('Silence', 2, 10),
  ConcentrationSpell('Silent Image', 1, 10),
  ConcentrationSpell('Sleep', 1, 1),
  ConcentrationSpell('Sleet Storm', 3, 1),
  ConcentrationSpell('Slow', 3, 1),
  ConcentrationSpell('Spider Climb', 2, 60),
  ConcentrationSpell('Spike Growth', 2, 10),
  ConcentrationSpell('Spirit Guardians', 3, 10),
  ConcentrationSpell('Spiritual Weapon', 2, 1),
  ConcentrationSpell('Stinking Cloud', 3, 1),
  ConcentrationSpell('Stoneskin', 4, 60),
  ConcentrationSpell('Storm of Vengeance', 9, 1),
  ConcentrationSpell('Suggestion', 2, 480),
  ConcentrationSpell('Summon Dragon', 5, 60),
  ConcentrationSpell('Sunbeam', 6, 1),
  ConcentrationSpell('Telekinesis', 5, 10),
  ConcentrationSpell('Tree Stride', 5, 1),
  ConcentrationSpell('True Polymorph', 9, 60),
  ConcentrationSpell('Tsunami', 8, 1),
  ConcentrationSpell('Vampiric Touch', 3, 1),
  ConcentrationSpell('Wall of Fire', 4, 1),
  ConcentrationSpell('Wall of Force', 5, 10),
  ConcentrationSpell('Wall of Ice', 6, 10),
  ConcentrationSpell('Wall of Stone', 5, 10),
  ConcentrationSpell('Wall of Thorns', 6, 10),
  ConcentrationSpell('Web', 2, 60),
  ConcentrationSpell('Weird', 9, 1),
  ConcentrationSpell('Wind Wall', 3, 1),
];

final _byKey = {for (final one in concentrationSpells) skillKey(one.name): one};

/// The concentration spell [name] is, or null.
ConcentrationSpell? concentrationSpell(String? name) =>
    name == null ? null : _byKey[skillKey(name)];

/// Whether [from], what a condition is said to come from, names [source], as
/// whole words: "Mira's Hold Person" names Hold Person.
bool comesFrom(String from, String source) =>
    '-${skillKey(from)}-'.contains('-${skillKey(source)}-');

/// The spells the engine keeps on their target that need no concentration.
const lastingSpells = <ConcentrationSpell>[
  ConcentrationSpell('Barkskin', 2, 60),
  ConcentrationSpell('Blindness/Deafness', 2, 1),
  ConcentrationSpell('Charm Person', 1, 60),
  ConcentrationSpell('Mage Armor', 1, 480),
];

/// [name] as a spell's key: a sheet has Blindness/Deafness without the stroke.
String _spellKey(String name) => skillKey(name).replaceAll('/', '');

final _lasting = {for (final one in lastingSpells) _spellKey(one.name): one};

/// Either half of a spell's name, for the whole of it.
const _halves = {
  'blindness': 'blindnessdeafness',
  'deafness': 'blindnessdeafness',
};

/// The spell [name] is, of those a cast of which the engine is told of: one
/// that needs concentration or one of [lastingSpells]; or null.
ConcentrationSpell? trackedSpell(String? name) {
  if (name == null) return null;
  final key = _spellKey(name);
  return concentrationSpell(name) ?? _lasting[_halves[key] ?? key];
}

/// Damage spells that strike again, with no new slot, while they are held.
const _strikesAgain = {
  'call-lightning',
  'cloudkill',
  'flaming-sphere',
  'insect-plague',
  'moonbeam',
  'spirit-guardians',
  'sunbeam',
  'vampiric-touch',
};

/// Whether [state] holds [spell], and its damage needs no new slot.
bool strikesFree(MechanicalState state, String spell) =>
    _strikesAgain.contains(skillKey(spell)) && _holds(state, spell);

bool _holds(MechanicalState state, String spell) =>
    switch (state.concentration) {
      final held? => skillKey(held.spell) == skillKey(spell),
      null => false,
    };

/// A spell the player's action has [by] cast, or let go of when [spell] is
/// null, as a model said before the narration.
/// [on] names who it is cast on to hinder them.
typedef PlannedCast = ({String by, String? spell, List<String> on});

/// The most targets one cast may name.
const maxCastTargets = 8;

/// What a spell does to a target that fails its save.
class HoldingSpell {
  const HoldingSpell(
    this.save,
    this.conditions, {
    this.repeats = false,
    this.area = false,
    this.more = false,
    this.stays = false,
    this.only,
    this.harm = SpellHarm.nothing,
    this.warier = false,
    this.count = 1,
    this.helps = false,
    this.marks = false,
    this.then,
  });

  /// The ability of the saving throw; empty for one that [helps].
  final String save;

  /// The conditions put on, the one the others go with first.
  final List<String> conditions;

  /// Whether the target saves again at the end of each of its turns.
  final bool repeats;

  /// Whether it catches everyone in a place; otherwise one target, and with
  /// [more] one more for each level of the slot above the spell's.
  final bool area;
  final bool more;

  /// Whether it goes on with nobody caught in it.
  final bool stays;

  /// The one kind of creature it works on, or null.
  final String? only;
  final SpellHarm harm;

  /// Whether a target already being fought has advantage on the save.
  final bool warier;

  /// How many it names at its own level.
  final int count;

  /// Whether it is cast to help the caster's own side, with no save.
  final bool helps;

  /// Whether it only marks its target, with no save (see [markSpell]).
  final bool marks;

  /// The condition a second failed save puts in place of the first, at the
  /// end of the target's next turn, as Sleep's does.
  final String? then;
}

/// The SRD 5.2.1 creatures immune to Exhaustion, whom Sleep cannot touch
/// (`monsters-A-Z.md`). Names only, those of the bundled monsters.
const neverSleeps = <String>{
  'Air Elemental',
  'Animated Armor',
  'Black Pudding',
  'Clay Golem',
  'Earth Elemental',
  'Flesh Golem',
  'Gargoyle',
  'Gelatinous Cube',
  'Ghast',
  'Ghost',
  'Ghoul',
  'Gorgon',
  'Gray Ooze',
  'Invisible Stalker',
  'Iron Golem',
  'Lich',
  'Dust Mephit',
  'Ice Mephit',
  'Magma Mephit',
  'Steam Mephit',
  'Mummy',
  'Mummy Lord',
  'Ochre Jelly',
  'Shadow',
  'Shambling Mound',
  'Shield Guardian',
  'Skeleton',
  'Warhorse Skeleton',
  'Minotaur Skeleton',
  'Specter',
  'Stone Golem',
  'Water Elemental',
  'Wight',
  "Will-o'-Wisp",
  'Wraith',
  'Zombie',
  'Ogre Zombie',
};

/// The species that magic cannot put to sleep: the elves, and the half-elf of
/// the SRD 5.1.
const sleeplessSpecies = {'elf', 'high-elf', 'half-elf'};

/// What damage to the target does to a spell on it.
enum SpellHarm { nothing, saves, savesWithAdvantage, ends }

/// The concentration spells of the SRD 5.2.1 (`spells.md`) whose one save the
/// engine rolls, by [skillKey]. Those that need more, such as Sleep's second
/// save or Flesh to Stone's three, are left to the narration.
const holdingSpells = <String, HoldingSpell>{
  'bane': HoldingSpell('charisma', [banedCondition], more: true, count: 3),
  'barkskin': HoldingSpell('', [barkSkinnedCondition], helps: true),
  'blindnessdeafness': HoldingSpell(
    'constitution',
    ['blinded'],
    repeats: true,
    more: true,
  ),
  'charm-person': HoldingSpell(
    'wisdom',
    ['charmed'],
    more: true,
    only: 'humanoid',
    harm: SpellHarm.ends,
    warier: true,
  ),
  'bless': HoldingSpell(
    '',
    [blessedCondition],
    more: true,
    count: 3,
    helps: true,
  ),
  'compulsion': HoldingSpell('wisdom', ['charmed'], repeats: true, area: true),
  'dominate-beast': HoldingSpell(
    'wisdom',
    ['charmed'],
    only: 'beast',
    harm: SpellHarm.saves,
    warier: true,
  ),
  'dominate-monster': HoldingSpell(
    'wisdom',
    ['charmed'],
    harm: SpellHarm.saves,
    warier: true,
  ),
  'dominate-person': HoldingSpell(
    'wisdom',
    ['charmed'],
    only: 'humanoid',
    harm: SpellHarm.saves,
    warier: true,
  ),
  'entangle': HoldingSpell('strength', ['restrained'], area: true, stays: true),
  'fear': HoldingSpell('wisdom', ['frightened'], area: true),
  'hex': HoldingSpell('', [hexedCondition], marks: true, stays: true),
  "hunter's-mark": HoldingSpell(
    '',
    [quarryCondition],
    marks: true,
    stays: true,
  ),
  'hideous-laughter': HoldingSpell(
    'wisdom',
    ['incapacitated', 'prone'],
    repeats: true,
    more: true,
    harm: SpellHarm.savesWithAdvantage,
  ),
  'hold-monster': HoldingSpell(
    'wisdom',
    ['paralyzed'],
    repeats: true,
    more: true,
  ),
  'hold-person': HoldingSpell(
    'wisdom',
    ['paralyzed'],
    repeats: true,
    more: true,
    only: 'humanoid',
  ),
  'mage-armor': HoldingSpell('', [mageArmoredCondition], helps: true),
  'shield-of-faith': HoldingSpell('', [shieldedCondition], helps: true),
  'hypnotic-pattern': HoldingSpell(
    'wisdom',
    ['charmed', 'incapacitated'],
    area: true,
    harm: SpellHarm.ends,
  ),
  'sleep': HoldingSpell(
    'wisdom',
    ['incapacitated'],
    area: true,
    harm: SpellHarm.ends,
    then: 'unconscious',
  ),
  'suggestion': HoldingSpell('wisdom', ['charmed'], harm: SpellHarm.ends),
  'web': HoldingSpell('dexterity', ['restrained'], area: true, stays: true),
};

/// Whether [spell] is Hex or Hunter's Mark.
bool isMarkSpell(String? spell) =>
    spell != null && (_holding(spell)?.marks ?? false);

/// Whether [spell] is one of [holdingSpells].
bool isHoldingSpell(String? spell) => spell != null && _holding(spell) != null;

HoldingSpell? _holding(String spell) =>
    holdingSpells[_spellKey(trackedSpell(spell)?.name ?? spell)];

/// What Blindness/Deafness does when the caster's words ask for the other of
/// the two.
const _deafening = HoldingSpell(
  'constitution',
  ['deafened'],
  repeats: true,
  more: true,
);
final _deaf = RegExp(r'\bdeaf', caseSensitive: false);

/// What the engine rolls a target's save against a spell with.
class SpellSaves {
  const SpellSaves({
    required this.dc,
    required this.bonus,
    this.kind,
    this.mageArmor,
    this.sleepless,
    this.rules = EngineRules.standard,
  });

  /// The spell save DC of the caster with a key, for a spell; null when it
  /// cannot be told.
  final int? Function(String caster, String spell) dc;

  /// The bonus of a target's saving throw of an ability.
  final int Function(String target, String ability) bonus;

  /// The kind of creature a target is, such as `beast`; null when unknown.
  final String? Function(String target)? kind;

  /// What Mage Armor adds to a target's armor class; null for one who wears
  /// armor or has no sheet.
  final int? Function(String target)? mageArmor;

  /// Whether a target is one Sleep cannot touch.
  final bool Function(String target)? sleepless;
  final EngineRules rules;
}

/// The most casts one action may have.
const maxPlannedCasts = 6;

/// Added to a check decision's request when someone knows a spell the engine
/// is told of ([trackedSpell]): how to say that one is cast. Each of [casters] has those they know,
/// and the one they hold.
String castRequest(
  List<({String name, List<String> spells, String? holding})> casters,
) =>
    'Also add to the same JSON object "casts": [{"by": "<character>", "spell": "<spell, as listed>", "on": ["<name>"]}], one when the action has a character start casting a spell listed here, and "spell": null when the action has them let go of the spell they hold. "on" names each creature the spell is meant to hinder, by the names listed under Characters and Foes, and is [] for any other spell: the engine rolls their saving throws, so casting it is no "check". Use [] on every other turn. '
    // Only where someone can cast it, so other requests read as before.
    '${_helping(casters)}'
    'Talking about a spell, planning it, or using one that is already held is no casting, but casting it again on someone else is. '
    'A spell that hurts someone, cast now or already held and used on them, goes in "attacks" as well.\n'
    '${[for (final one in casters) '${one.name} can cast: ${one.spells.isEmpty ? 'none of them' : one.spells.join(', ')}. Holds: ${one.holding ?? 'none'}.'].join('\n')}';

/// The spells cast to help, which the request has to except from "on".
const _helpingSpells = ['Bless', 'Shield of Faith', 'Mage Armor', 'Barkskin'];

/// Which of them [casters] can cast, said so; only then, so other requests
/// read as before.
String _helping(
  List<({String name, List<String> spells, String? holding})> casters,
) {
  final theirs = {
    for (final one in casters)
      for (final spell in one.spells) skillKey(spell),
  };
  final named = [
    for (final spell in _helpingSpells)
      if (theirs.contains(skillKey(spell))) spell,
  ];
  if (named.isEmpty) return '';
  return named.length == 1
      ? '${named.single} is the exception: its "on" names each one it is meant to help. '
      : '${named.join(', ')} are the exceptions: their "on" names each one it is meant to help. ';
}

/// Words that speak of magic, by how they begin.
const _magicWords = [
  'cast',
  'spell',
  'magic',
  'concentrat',
  'conjur',
  'summon',
  'invok',
  'incant',
  'chant',
  'pray',
];

final _lettingGo = RegExp(
  r'\b(?:stops? (?:concentrating|holding)|'
  r'(?:lets?|letting) (?:go of|(?:\S+ ){1,4}?(?:go|end|fade|drop|lapse|die)\b'
  r'(?!\s+(?:first|ahead|on|to|through|in|into|back|with|after)\b))|'
  r'(?:drops?|ends?|releases?|dismiss(?:es)?) (?:\S+ ){0,3}?'
  r'(?:spell|concentration|magic))',
);
final _anew = RegExp(r'\b(?:again|anew|afresh|recast)\b');

/// Which of [held], the spells held, [action] says to let go of, by
/// [skillKey]: all of them when it speaks of that at all. For a reply that
/// then names the spell on nobody, as Qwen's do, where it should give null.
Set<String> lettingGo(String action, Iterable<String> held) {
  final text = action.toLowerCase();
  return _lettingGo.hasMatch(text) && !_anew.hasMatch(text)
      ? held.map(skillKey).toSet()
      : const {};
}

/// Words that name a spell by what it does, by how they begin.
const _spellWords = {
  'hex': ['hex', 'curse'],
  "hunter's-mark": ['mark', 'quarry'],
  'blindnessdeafness': ['blind', 'deaf'],
  'charm-person': ['charm'],
};

/// Whether [action] speaks of magic, or names one of [spells].
///
/// In a fight only such an action is asked about ([castRequest]): asked of
/// every one, all three models tried lost some of "failing the check stops the
/// attack". A damage spell also comes with the attack made with it.
bool speaksOfMagic(String action, Iterable<String> spells) {
  List<String> words(String text) => text
      .toLowerCase()
      .split(RegExp(r'[^\p{L}]+', unicode: true))
      .where((word) => word.isNotEmpty)
      .toList();
  final said = words(action);
  bool has(String start) => said.any(
    (word) => word == start || start.length > 3 && word.startsWith(start),
  );
  return _magicWords.any(has) ||
      spells.any((spell) => _spellWords[_spellKey(spell)]?.any(has) ?? false) ||
      spells.any(
        (spell) => words(spell).every(
          (word) =>
              has(word) ||
              // "A beam of moonlight" is Moonbeam.
              said.any((part) => part.length > 3 && word.contains(part)),
        ),
      );
}

/// What the narration is told of the [lines] about held spells. With [cast],
/// one began this turn whose targets the engine does not know. With [rolled],
/// it rolled the saves against one.
String concentrationInstruction(
  List<String> lines, {
  bool cast = false,
  bool rolled = false,
}) =>
    '[concentration]\n${lines.join('\n')}\n'
    'This is final, and the engine has counted the spell slots: narrate it that way, and add no "resource_spent" for these spells.'
    '${rolled ? ' It has rolled the saves against them and recorded who is held: nobody else is, and add no "condition_added" for these spells.' : ''}'
    '${cast ? ' If the spell just cast puts a condition on someone, such as paralyzed, add its "condition_added", with the name of the one it is cast on as "character" (a foe by the foe\'s own name, never "npc"), the save against it, and the spell as "from". The engine knows of it only from you.' : ''}';

/// What a turn's casts, or the harm done in it, did to held spells.
class ConcentrationResult {
  const ConcentrationResult(
    this.characters, {
    this.changed = const {},
    this.lines = const [],
    this.casters = const {},
    this.words = const [],
    this.ended = const [],
    this.rolled = const {},
    this.unknown = false,
  });

  /// Everyone after it, by their key.
  final Map<String, MechanicalCharacter> characters;
  final Set<String> changed;

  /// What happened, as the player and the narration are told, each with the
  /// key of whom it is about.
  final List<({String key, String text})> lines;

  /// Those whose spell slot is spent, or was refused, by key.
  final Set<String> casters;

  /// What happened, in fixed words for logs: `cast`, `refused`, `kept`,
  /// `broken`, `released`, `resisted` or `over`.
  final List<String> words;

  /// The spells that ended, by name.
  final List<String> ended;

  /// The conditions of the spells whose saves were rolled at the cast.
  final Set<String> rolled;

  /// Whether a spell was cast whose targets, if any, the engine cannot tell.
  final bool unknown;
}

const _marks = {
  blessedCondition,
  banedCondition,
  shieldedCondition,
  mageArmoredCondition,
  barkSkinnedCondition,
  hexedCondition,
  quarryCondition,
};

/// Works on a copy of everyone, noting what changes.
class _Work {
  _Work(Map<String, MechanicalCharacter> characters, this.env)
    : now = Map.of(characters);

  final Map<String, MechanicalCharacter> now;
  final EngineEnv env;
  final changed = <String>{};
  final lines = <({String key, String text})>[];
  final casters = <String>{};
  final words = <String>[];
  final ended = <String>[];
  final rolled = <String>{};
  var unknown = false;

  void set(String key, MechanicalState state) {
    now[key] = now[key]!.withState(state);
    changed.add(key);
  }

  void say(String key, String word, String text) {
    words.add(word);
    lines.add((key: key, text: text));
  }

  /// Ends the spell [key] holds, and the conditions it put on anyone.
  void end(String key) {
    final caster = now[key]!;
    final held = caster.state.concentration!;
    ended.add(held.spell);
    set(key, caster.state.copyWith({'concentration': null}));
    // Another caster's spell of that name goes on.
    final shared = now.values.any((one) => _holds(one.state, held.spell));
    lift((timer) => _isOf(timer, caster.name, held, shared: shared));
  }

  /// Whether [timer] is of the spell [held] by the one named [caster]. With
  /// [shared], someone else holds a spell of that name too.
  static bool _isOf(
    ConditionTimer timer,
    String caster,
    Concentration held, {
    bool shared = false,
  }) {
    final source = timer.from;
    if (source == null) return false;
    if (skillKey(source) == skillKey(caster)) {
      // Named by the caster: only what came with the spell.
      return timer.since != null && timer.since == held.since;
    }
    return !shared && comesFrom(source, held.spell);
  }

  /// Rolls the saves of [targets] against [spell], just cast by [caster], and
  /// puts its conditions on those who fail. Whether it caught anyone.
  bool catchAll(
    String caster,
    String spell,
    HoldingSpell holding,
    List<String> targets, {
    required int dc,
    // Null for a spell that [HoldingSpell.helps].
    required SpellSaves? saves,
    required String turnId,
    required int? until,
  }) {
    var caught = false;
    for (final target in targets) {
      final one = now[target]!;
      final kind = saves?.kind?.call(target);
      if (holding.only != null && kind != null && kind != holding.only) {
        lines.add((key: target, text: '$spell has no effect on ${one.name}.'));
        continue;
      }
      if (holding.then != null && (saves?.sleepless?.call(target) ?? false)) {
        lines.add((key: target, text: '$spell has no effect on ${one.name}.'));
        continue;
      }
      final save = holding.helps || holding.marks
          ? null
          : rollConditionSave(
              one.state,
              ability: holding.save,
              dc: dc,
              bonus: saves!.bonus(target, holding.save),
              seed: '$turnId:spell:$caster:$target',
              helped: holding.warier && one.creature,
              rules: saves.rules,
            );
      final what = holding.conditions.join(' and ');
      if (save != null && save.saved) {
        lines.add((
          key: target,
          text: '${one.name}: ${save.roll}, saved: not $what.',
        ));
        continue;
      }
      caught = true;
      var state = one.state;
      for (final condition in holding.conditions) {
        if (state.conditions.any((text) => text.toLowerCase() == condition)) {
          continue;
        }
        // A spell's mark is no SRD condition.
        if (_marks.contains(condition)) {
          state = state.copyWith({
            'conditions': [...state.conditions, condition],
          });
        } else {
          state = MechanicalStateEngine(env: env).addCondition(
            state,
            condition,
            source: engineMechanicalSource,
            reason: 'a spell',
          );
        }
      }
      state = withTimers(state, [
        for (final timer in state.conditionTimers)
          if (!holding.conditions.contains(timer.condition.toLowerCase()))
            timer,
        for (final (index, condition) in holding.conditions.indexed)
          ConditionTimer.raw({
            'condition': condition,
            // The charmed cannot attack who charmed them.
            'from': condition == 'charmed' || holding.marks
                ? now[caster]!.name
                : spell,
            if (!holding.helps && !holding.marks) 'save': holding.save,
            if (!holding.helps && !holding.marks) 'dc': dc,
            if (index == 0 && (holding.repeats || holding.then != null))
              'repeats': true,
            if (index == 0) 'then': ?holding.then,
            'until': ?until,
            if (until == null) 'turns': minuteTurns,
            'since': turnId,
            if (condition == mageArmoredCondition)
              'ac': saves?.mageArmor?.call(target),
            // Nothing else ends one of these when its target is hurt.
            if (holding.harm == SpellHarm.ends &&
                _lasting.containsKey(_spellKey(spell)))
              'ends_on_harm': true,
          }),
      ]);
      set(target, state);
      lines.add((
        key: target,
        text: save == null
            ? '${one.name} is $what.'
            : '${one.name}: ${save.roll}, failed: $what.',
      ));
    }
    return caught;
  }

  /// Lets go of whoever is no longer held by the first condition of a spell
  /// whose saves the engine rolled, and ends one that holds nobody.
  void release() {
    for (final key in now.keys.toList()) {
      final caster = now[key]!;
      final held = caster.state.concentration;
      if (held == null || !held.rolled) continue;
      final holding = _holding(held.spell);
      if (holding == null) continue;
      bool of(ConditionTimer timer) => _isOf(timer, caster.name, held);
      var holds = false;
      for (final MapEntry(key: on, value: one) in now.entries.toList()) {
        final timers = one.state.conditionTimers.where(of);
        if (timers.isEmpty) continue;
        if (timers.any(
          (timer) =>
              (timer.condition == holding.conditions.first ||
                  timer.condition == holding.then) &&
              one.state.conditions.any((text) => timesCondition(timer, text)),
        )) {
          // Bless stays on the fallen, whose death saves it helps, and one
          // asleep is down and still under Sleep.
          holds =
              holds ||
              holding.helps ||
              (holding.then != null
                  ? one.state.hitPointsCurrent != 0
                  : !isDown(one.state));
        } else {
          lift(of, on: on);
        }
      }
      if (holds || holding.stays) continue;
      say(key, 'over', '${held.spell} holds nobody any more, and ends.');
      end(key);
    }
  }

  /// Takes off everyone the conditions [from] is true for.
  /// With [on], only off that one.
  void lift(bool Function(ConditionTimer timer) from, {String? on}) {
    for (final MapEntry(key: on, value: one)
        in now.entries.where((one) => on == null || one.key == on).toList()) {
      final ending = one.state.conditionTimers.where(from).toList();
      if (ending.isEmpty) continue;
      var state = one.state;
      for (final timer in ending) {
        final condition = state.conditions
            .where((text) => timesCondition(timer, text))
            .firstOrNull;
        if (condition == null) continue;
        state = MechanicalStateEngine(env: env).removeCondition(
          state,
          condition,
          source: engineMechanicalSource,
          reason: 'the spell ended',
        );
        lines.add((key: on, text: '${one.name} is no longer $condition.'));
      }
      set(
        on,
        withTimers(state, [
          for (final timer in one.state.conditionTimers)
            if (!from(timer)) timer,
        ]),
      );
    }
  }

  ConcentrationResult get result => ConcentrationResult(
    now,
    changed: changed,
    lines: lines,
    casters: casters,
    words: words,
    ended: ended,
    rolled: rolled,
    unknown: unknown,
  );
}

/// Whether [state] cannot hold a spell: down, dead or incapacitated.
bool _helpless(MechanicalState state) =>
    isDown(state) ||
    state.conditions.any((text) {
      final found = parseCondition(text);
      return found != null &&
          (found.key == 'incapacitated' ||
              found.rule.implies.contains('incapacitated'));
    });

/// Starts the spells of [planned], and those of [attacks] that need
/// concentration, among [characters]. [known] has the spells on each caster's
/// sheet, by key, and [clock] is the story's, in minutes.
///
/// A caster holds one spell: the new one ends the old. The slot is spent here,
/// and a cast with none left is refused. A spell nobody knows, one already
/// held and one of a caster who cannot act are passed over, and so is
/// everything of [stopped], who failed the check their attack needed.
ConcentrationResult castSpells(
  List<PlannedCast> planned,
  Map<String, MechanicalCharacter> characters, {
  required Map<String, List<String>> known,
  required String turnId,
  required int clock,
  List<PlannedAttack> attacks = const [],
  String? stopped,
  SpellSaves? saves,
  // The player's words, for a choice the reply does not make.
  String action = '',
  EngineEnv env = const EngineEnv(),
}) {
  final work = _Work(characters, env);
  final done = <String>{};
  final all = <PlannedCast>[
    ...planned,
    for (final attack in attacks)
      if (concentrationSpell(attack.using) != null)
        (by: attack.attacker, spell: attack.using, on: const []),
  ];
  for (final (:by, :spell, :on) in all) {
    final wanted = by.trim().toLowerCase();
    final key = work.now.entries
        .where(
          (entry) =>
              entry.key.toLowerCase() == wanted ||
              entry.value.name.trim().toLowerCase() == wanted,
        )
        .firstOrNull
        ?.key;
    if (key == null || key == stopped) continue;
    final caster = work.now[key]!;
    final held = caster.state.concentration;
    if (_helpless(caster.state)) continue;
    if (spell == null) {
      // Not done: "I let it go and cast another" comes as two entries.
      if (held == null) continue;
      work
        ..say(key, 'released', '${caster.name} lets ${held.spell} end.')
        ..end(key);
      continue;
    }
    final casting = trackedSpell(spell);
    if (casting == null ||
        isRaging(caster.state) ||
        !(known[key]?.any((one) => _spellKey(one) == _spellKey(casting.name)) ??
            false)) {
      continue;
    }
    // A higher slot the player's words ask for (#1134).
    final asked = key == MechanicalTarget.player ? askedSlotLevel(action) : 0;
    if (_lasting.containsKey(_spellKey(casting.name))) {
      // One of these takes nothing from the spell held.
      if (done.add('$key:${_spellKey(casting.name)}')) {
        _castLasting(
          work,
          key,
          casting,
          on,
          saves,
          turnId,
          clock,
          deafen: _deaf.hasMatch(action),
          asked: asked,
        );
      }
      continue;
    }
    if (done.contains(key)) continue;
    // Mind Spike does its damage once: used again, it is cast again.
    final attacking = attacks.any(
      (attack) => skillKey(attack.using ?? '') == skillKey(spell),
    );
    final again = attacking && !_strikesAgain.contains(skillKey(casting.name));
    // One that hinders may be cast again, on someone it does not hold.
    final holding = _holding(casting.name);
    // A mark moves by itself, with no new slot.
    if ((holding?.marks ?? false) && _holds(caster.state, spell)) continue;
    final elsewhere =
        held != null &&
        holding != null &&
        (holding.helps
                ? (on.isEmpty
                      ? const <String>[]
                      : castAllies(on, work.now, caster: key))
                : castTargets(on, work.now, caster: key))
            .any(
              (target) => !work.now[target]!.state.conditionTimers.any(
                (timer) => _Work._isOf(timer, caster.name, held),
              ),
            );
    if (_holds(caster.state, spell) && !again && !elsewhere) continue;
    done.add(key);
    var state = caster.state;
    var paid = '';
    var above = 0;
    int? paidLevel;
    if (casting.level > 0) {
      final slot = _slot(state, casting, asked);
      work.casters.add(key);
      if (slot == null) {
        work.say(
          key,
          'refused',
          '${caster.name} has no spell slot left for ${casting.name}, and it '
              'is not cast.',
        );
        continue;
      }
      // An attack with a spell that strikes once spends its own.
      if (!again) state = spendResource(state, slot, 1);
      final free = slot == favoredEnemyResource;
      paidLevel = free ? casting.level : int.parse(slot.split('_').last);
      above = paidLevel - casting.level;
      paid = free
          ? ' with Favored Enemy'
          : ' with a level $paidLevel spell slot';
    }
    if (held != null) {
      work
        ..say(key, 'released', '${caster.name} lets ${held.spell} end.')
        ..end(key);
      state = state.copyWith({
        'concentration': null,
        // What ending it took off the caster too.
        'conditions': work.now[key]!.state.conditions,
        'condition_timers': work.now[key]!.state.json['condition_timers'],
        'audit_history': work.now[key]!.state.json['audit_history'],
      });
    }
    final minutes = minutesAt(casting.name, casting.minutes, paidLevel);
    work
      ..set(
        key,
        state.copyWith({
          'concentration': Concentration.raw({
            'spell': casting.name,
            'since': turnId,
            'level': ?paidLevel,
            if (minutes > 1) 'until': clock + minutes else 'turns': minuteTurns,
          }).json,
        }),
      )
      ..say(
        key,
        'cast',
        '${caster.name} casts ${casting.name}$paid and concentrates on it.',
      );
    // Its targets save before anything else happens (#1134).
    final helps = holding?.helps ?? false;
    final marks = holding?.marks ?? false;
    final dc = holding == null || helps || marks
        ? null
        : saves?.dc(key, casting.name);
    final most = holding == null || holding.area
        ? null
        : holding.count + (holding.more ? above : 0);
    final targets = holding == null
        ? const <String>[]
        : helps
        ? castAllies(on, work.now, caster: key, most: most)
        : castTargets(on, work.now, caster: key, most: most);
    // A mark with no target yet goes on whom the caster attacks.
    if (marks && targets.isEmpty) continue;
    if (holding == null || !helps && !marks && dc == null || targets.isEmpty) {
      work.unknown = true;
      continue;
    }
    work.rolled.addAll(holding.conditions);
    final caught = work.catchAll(
      key,
      casting.name,
      holding,
      targets,
      dc: dc ?? 0,
      saves: saves,
      turnId: turnId,
      until: minutes > 1 ? clock + minutes : null,
    );
    if (caught || holding.stays) {
      final now = work.now[key]!.state;
      work.set(
        key,
        now.copyWith({
          'concentration': {...now.concentration!.json, 'rolled': true},
        }),
      );
    } else {
      work
        ..say(key, 'resisted', '${casting.name} holds nobody, and ends.')
        ..end(key);
    }
  }
  return work.result;
}

/// What [casting] is paid with: a slot of the level [asked] for, when that is
/// above the spell's and one is left, or else the lowest that will do.
String? _slot(MechanicalState state, ConcentrationSpell casting, int asked) =>
    (asked > casting.level ? lowestSlot(state, asked) : null) ??
    slotFor(state, casting.level, casting.name);

/// [caster] casts one of [lastingSpells] on whom [on] names; one that helps,
/// naming none, on themself. Not again on someone it is on already, and no
/// slot goes on Mage Armor for one it cannot help.
void _castLasting(
  _Work work,
  String caster,
  ConcentrationSpell casting,
  List<String> on,
  SpellSaves? saves,
  String turnId,
  int clock, {
  required bool deafen,
  required int asked,
}) {
  final holding = deafen && casting.name == 'Blindness/Deafness'
      ? _deafening
      : _holding(casting.name)!;
  final by = work.now[caster]!;
  final slot = _slot(by.state, casting, asked);
  final paidLevel = slot == null ? null : int.parse(slot.split('_').last);
  final most =
      holding.count +
      (holding.more && paidLevel != null ? paidLevel - casting.level : 0);
  final meant = holding.helps
      ? castAllies(on, work.now, caster: caster, most: most)
      : castTargets(on, work.now, caster: caster, most: most);
  final mark = holding.conditions.single;
  bool under(String key) => work.now[key]!.state.conditionTimers.any(
    (timer) =>
        timer.condition == mark &&
        // The charm is kept as its caster's, so they are not attacked.
        (mark == 'charmed' ? timer.endsOnHarm : timer.from == casting.name) &&
        work.now[key]!.state.conditions.any(
          (text) => timesCondition(timer, text),
        ),
  );
  final targets = [
    for (final key in meant)
      if (!under(key)) key,
  ];
  if (meant.isNotEmpty && targets.isEmpty) return;
  if (mark == mageArmoredCondition &&
      targets.isNotEmpty &&
      saves?.mageArmor?.call(targets.first) == null) {
    work.say(
      caster,
      'refused',
      '${casting.name} does nothing for ${work.now[targets.first]!.name}, who '
          'is not without armor, and it is not cast.',
    );
    return;
  }
  work.casters.add(caster);
  if (slot == null) {
    work.say(
      caster,
      'refused',
      '${by.name} has no spell slot left for ${casting.name}, and it is not '
          'cast.',
    );
    return;
  }
  work
    ..set(caster, spendResource(by.state, slot, 1))
    ..say(
      caster,
      'cast',
      '${by.name} casts ${casting.name} with a level $paidLevel spell slot.',
    );
  final dc = holding.helps ? 0 : saves?.dc(caster, casting.name);
  if (targets.isEmpty || dc == null) {
    work.unknown = true;
    return;
  }
  work.rolled.addAll(holding.conditions);
  work.catchAll(
    caster,
    casting.name,
    holding,
    targets,
    dc: dc,
    saves: saves,
    turnId: turnId,
    // A spell of a minute is counted in turns.
    until: casting.minutes > 1 ? clock + casting.minutes : null,
  );
}

/// Whom a spell that helps is on: the [caster]'s side that [on] names, or,
/// naming none of them, the caster and then the rest, at most [most].
List<String> castAllies(
  List<String> on,
  Map<String, MechanicalCharacter> characters, {
  required String caster,
  int? most,
}) {
  final side = [
    for (final MapEntry(:key, :value) in characters.entries)
      if (!value.creature && !isDead(value.state)) key,
  ];
  final wanted = {for (final name in on) name.trim().toLowerCase()};
  final named = [
    for (final key in side)
      if (wanted.contains(key.toLowerCase()) ||
          wanted.contains(characters[key]!.name.trim().toLowerCase()))
        key,
  ];
  final found = named.isNotEmpty
      ? named
      : [
          if (side.contains(caster)) caster,
          for (final key in side)
            if (key != caster) key,
        ];
  return most == null ? found : found.take(most).toList();
}

/// Whom of [characters] the names [on] mean, at most [most]: by name, or a foe
/// by its kind (`the nearest bandit` is `Bandit 1`). With no name at all, the
/// one foe there is, if there is one. While foes stand, a spell that hinders is
/// not meant for the [caster]'s own side.
List<String> castTargets(
  List<String> on,
  Map<String, MechanicalCharacter> characters, {
  required String caster,
  int? most,
}) {
  final foes = [
    for (final MapEntry(:key, :value) in characters.entries)
      if (value.creature && !isDown(value.state)) key,
  ];
  final found = <String>{};
  for (final name in on) {
    final wanted = name.trim().toLowerCase();
    final exact = characters.entries
        .where(
          (one) =>
              one.key.toLowerCase() == wanted ||
              one.value.name.trim().toLowerCase() == wanted,
        )
        .firstOrNull;
    if (exact != null) {
      final own = !exact.value.creature;
      if (exact.key == caster || own && foes.isNotEmpty) continue;
      if (!isDown(exact.value.state)) found.add(exact.key);
      continue;
    }
    final kinds = foes.where((key) {
      final kind = key.toLowerCase().replaceFirst(RegExp(r' \d+$'), '');
      return RegExp('\\b${RegExp.escape(kind)}s?\\b').hasMatch(wanted);
    });
    if (most == null) {
      found.addAll(kinds);
    } else if (kinds.where((key) => !found.contains(key)).firstOrNull
        case final foe?) {
      found.add(foe);
    }
  }
  if (on.isEmpty && foes.length == 1) found.add(foes.single);
  return found.take(most ?? found.length).toList();
}

/// The damage [after] has taken since [before], each time apart: the records
/// added since. They are capped, so the last old one is looked for.
List<int> damageSince(MechanicalState before, MechanicalState after) {
  final last = before.auditHistory.lastOrNull;
  bool same(MechanicalChangeRecord one) =>
      last != null &&
      one.changeType == last.changeType &&
      one.amount == last.amount &&
      one.condition == last.condition &&
      one.previousValue == last.previousValue &&
      one.resultingValue == last.resultingValue &&
      one.createdAt == last.createdAt;
  final records = after.auditHistory;
  final from = before.auditHistory.length < records.length
      ? before.auditHistory.length
      : records.lastIndexWhere(same) + 1;
  return [
    for (final one in records.skip(from))
      if (one.changeType == MechanicalChangeType.damage && one.amount > 0)
        one.amount,
  ];
}

/// Whether harm to [state], or what it holds, could end a spell: whether
/// [holdSpells] has anything to look at.
bool underSpell(MechanicalState state) =>
    state.concentration != null ||
    state.conditionTimers.any((timer) => timer.endsOnHarm);

/// Who of [after] still holds their spell, when they were as [before] has them:
/// each time they were hurt they save, Constitution against 10 or half the
/// damage, whichever is higher, and at most 30. One who is down, dead or
/// incapacitated loses it with no roll. [bonus] is a caster's to that save.
///
/// [over] are spells that ended earlier in the turn: a condition the story has
/// one of them put on after all is taken off, unless someone holds it.
///
/// [phase] keeps the dice of two parts of one turn apart.
ConcentrationResult holdSpells(
  Map<String, MechanicalCharacter> before,
  Map<String, MechanicalCharacter> after, {
  required int Function(String key) bonus,
  required String turnId,
  required String phase,
  SpellSaves? saves,
  List<String> over = const [],
  EngineRules rules = EngineRules.standard,
  EngineEnv env = const EngineEnv(),
}) {
  final work = _Work(after, env);
  for (final spell in over) {
    if (after.values.any((one) => _holds(one.state, spell))) continue;
    work.lift(
      (timer) => timer.since == turnId && comesFrom(timer.from ?? '', spell),
    );
  }
  for (final key in after.keys) {
    final caster = work.now[key]!;
    final held = caster.state.concentration;
    if (held == null) continue;
    if (_helpless(caster.state) || isRaging(caster.state)) {
      work
        ..say(
          key,
          'broken',
          '${caster.name} can no longer concentrate, and ${held.spell} ends.',
        )
        ..end(key);
      continue;
    }
    final was = before[key];
    if (was == null) continue;
    final hurt = damageSince(was.state, caster.state);
    for (final (index, amount) in hurt.indexed) {
      final save = rollConditionSave(
        caster.state,
        ability: 'constitution',
        dc: math.min(30, math.max(10, amount ~/ 2)),
        bonus: bonus(key),
        seed: '$turnId:concentration:$phase:$key:$index',
        rules: rules,
      );
      if (save.saved) {
        work.say(
          key,
          'kept',
          '${caster.name} keeps concentrating on ${held.spell} '
              '(${save.roll}).',
        );
        continue;
      }
      work
        ..say(
          key,
          'broken',
          '${caster.name} loses concentration, and ${held.spell} ends '
              '(${save.roll}).',
        )
        ..end(key);
      break;
    }
  }
  if (saves != null) _harmed(work, before, turnId, phase, saves);
  // A charm that takes no concentration ends with the first harm (#1134).
  for (final key in work.now.keys.toList()) {
    final was = before[key];
    if (was == null || damageSince(was.state, work.now[key]!.state).isEmpty) {
      continue;
    }
    work.lift((timer) => timer.endsOnHarm, on: key);
  }
  work.release();
  return work.result;
}

/// What the damage since [before] does to the spells on those hurt: some end,
/// and some are saved against again.
void _harmed(
  _Work work,
  Map<String, MechanicalCharacter> before,
  String turnId,
  String phase,
  SpellSaves saves,
) {
  for (final key in work.now.keys.toList()) {
    final caster = work.now[key]!;
    final held = caster.state.concentration;
    if (held == null || !held.rolled) continue;
    final harm = _holding(held.spell)?.harm ?? SpellHarm.nothing;
    if (harm == SpellHarm.nothing) continue;
    for (final MapEntry(key: on, value: one) in work.now.entries.toList()) {
      bool of(ConditionTimer timer) => _Work._isOf(timer, caster.name, held);
      final timer = one.state.conditionTimers.where(of).firstOrNull;
      final was = before[on];
      if (timer == null || was == null) continue;
      final hurt = damageSince(was.state, one.state);
      for (var index = 0; index < hurt.length; index++) {
        if (harm == SpellHarm.ends) {
          work.lift(of, on: on);
          break;
        }
        final save = rollConditionSave(
          one.state,
          ability: timer.save!,
          dc: timer.dc!,
          bonus: saves.bonus(on, timer.save!),
          seed: '$turnId:harmed:$phase:$on:$index',
          helped: harm == SpellHarm.savesWithAdvantage,
          rules: saves.rules,
        );
        if (!save.saved) continue;
        work.lines.add((
          key: on,
          text: '${one.name}: ${save.roll}, saved against ${held.spell}.',
        ));
        work.lift(of, on: on);
        break;
      }
    }
  }
}

/// [characters] once those a spell held may have shaken it off: a spell whose
/// saves the engine rolled ends when it holds nobody.
ConcentrationResult releaseSpells(
  Map<String, MechanicalCharacter> characters, {
  EngineEnv env = const EngineEnv(),
}) => (_Work(characters, env)..release()).result;

/// [characters] at the end of the turn [turnId]: a spell held as long as it can
/// be is over. [clock] is the story's after the turn and [moved] whether the
/// turn moved it. A spell of a minute also ends with a fight ([fightEnded]).
ConcentrationResult tickSpells(
  Map<String, MechanicalCharacter> characters, {
  required String turnId,
  required int clock,
  required bool moved,
  bool fightEnded = false,
  EngineEnv env = const EngineEnv(),
}) {
  final work = _Work(characters, env);
  for (final key in characters.keys) {
    final caster = work.now[key]!;
    final held = caster.state.concentration;
    if (held == null) continue;
    final turns = held.turns;
    final fresh = held.since == turnId;
    final over =
        turns != null && (fightEnded || !fresh && (turns <= 1 || moved)) ||
        held.until != null && clock >= held.until!;
    if (over) {
      work
        ..say(key, 'over', '${held.spell} ends for ${caster.name}.')
        ..end(key);
    } else if (turns != null && !fresh && !fightEnded) {
      work.set(
        key,
        caster.state.copyWith({
          'concentration': {...held.json, 'turns': turns - 1},
        }),
      );
    }
  }
  return work.result;
}
