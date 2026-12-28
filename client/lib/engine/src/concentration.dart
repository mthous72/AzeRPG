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
import 'condition_timers.dart';
import 'conditions.dart';
import 'death_saves.dart' show isDown;
import 'engine_rules.dart';
import 'fight_round.dart' show PlannedAttack, lowestSlot;
import 'mechanics.dart';
import 'models.dart';
import 'rests.dart' show spendResource;
import 'schema.dart';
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
typedef PlannedCast = ({String by, String? spell});

/// The most casts one action may have.
const maxPlannedCasts = 6;

/// Added to a check decision's request when someone knows a concentration
/// spell: how to say that one is cast. Each of [casters] has those they know,
/// and the one they hold.
String castRequest(
  List<({String name, List<String> spells, String? holding})> casters,
) =>
    'Also add to the same JSON object "casts": [{"by": "<character>", "spell": "<spell, as listed>"}], one when the action has a character start casting a spell listed here, and "spell": null when the action has them let go of the spell they hold. Use [] on every other turn. '
    'Talking about a spell, planning it, or using one that is already held is no casting. '
    'A spell that hurts someone, cast now or already held and used on them, goes in "attacks" as well.\n'
    '${[for (final one in casters) '${one.name} can cast: ${one.spells.isEmpty ? 'none of them' : one.spells.join(', ')}. Holds: ${one.holding ?? 'none'}.'].join('\n')}';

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
/// one began this turn and still holds.
String concentrationInstruction(List<String> lines, {bool cast = false}) =>
    '[concentration]\n${lines.join('\n')}\n'
    'This is final, and the engine has counted the spell slots: narrate it that way, and add no "resource_spent" for these spells.'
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
  /// `broken`, `released` or `over`.
  final List<String> words;

  /// The spells that ended, by name.
  final List<String> ended;
}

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
    lift((timer) {
      final source = timer.from;
      if (source == null) return false;
      if (skillKey(source) == skillKey(caster.name)) {
        // Named by the caster: only what came with the spell.
        return timer.since != null && timer.since == held.since;
      }
      return !shared && comesFrom(source, held.spell);
    });
  }

  /// Takes off everyone the conditions [from] is true for.
  void lift(bool Function(ConditionTimer timer) from) {
    for (final MapEntry(key: on, value: one) in now.entries.toList()) {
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
  EngineEnv env = const EngineEnv(),
}) {
  final work = _Work(characters, env);
  final done = <String>{};
  final all = <PlannedCast>[
    ...planned,
    for (final attack in attacks)
      if (concentrationSpell(attack.using) != null)
        (by: attack.attacker, spell: attack.using),
  ];
  for (final (:by, :spell) in all) {
    final wanted = by.trim().toLowerCase();
    final key = work.now.entries
        .where(
          (entry) =>
              entry.key.toLowerCase() == wanted ||
              entry.value.name.trim().toLowerCase() == wanted,
        )
        .firstOrNull
        ?.key;
    if (key == null || key == stopped || done.contains(key)) continue;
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
    final casting = concentrationSpell(spell);
    if (casting == null ||
        isRaging(caster.state) ||
        !(known[key]?.any((one) => skillKey(one) == skillKey(spell)) ??
            false)) {
      continue;
    }
    // Mind Spike does its damage once: used again, it is cast again.
    final attacking = attacks.any(
      (attack) => skillKey(attack.using ?? '') == skillKey(spell),
    );
    final again = attacking && !_strikesAgain.contains(skillKey(casting.name));
    if (_holds(caster.state, spell) && !again) continue;
    done.add(key);
    var state = caster.state;
    var paid = '';
    if (casting.level > 0) {
      final slot = lowestSlot(state, casting.level);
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
      paid = ' with a level ${slot.split('_').last} spell slot';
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
    work
      ..set(
        key,
        state.copyWith({
          'concentration': Concentration.raw({
            'spell': casting.name,
            'since': turnId,
            if (casting.minutes > 1)
              'until': clock + casting.minutes
            else
              'turns': minuteTurns,
          }).json,
        }),
      )
      ..say(
        key,
        'cast',
        '${caster.name} casts ${casting.name}$paid and concentrates on it.',
      );
  }
  return work.result;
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
  return work.result;
}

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
