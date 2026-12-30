/// How dangerous the scene is, from -1.0 (safe or intimate) to 1.0 (deadly),
/// and the random encounters that come of it.
///
/// Before each reply a small request asks two multiple-choice questions, where
/// the characters are and how near trouble is, and the engine reads the
/// danger from [sceneDangerGrid]: models pick a choice far better than they
/// weigh a number. The engine keeps the score and, before each narration, rolls against a chance worked out from it: none in a safe
/// place, more the more dangerous the place is and the longer nothing has
/// happened. On a hit it draws what happens, and the narration writes it.
///
/// This is the split `decideCheck` makes for checks: the model judges, the
/// engine rolls. A device-only feature (ADR-009), so it has no parity
/// fixtures.
library;

import 'dart:convert';
import 'dart:math' as math;

import 'check_decision.dart' show checkSeed;
import 'context.dart' show ChatMessage;
import 'drawn_hazards.dart';
import 'fight_spoils.dart' show experienceForChallenge, experienceUpTo;
import 'hazard_play.dart' show HazardRoll;
import 'hazards.dart' show Hazard;
import 'py_random.dart';

/// The kind of the turn outcome that keeps the score and the roll. The score
/// lives only on the turns, so Undo and restore bring back the one before.
const sceneDangerOutcomeKind = 'scene_danger';

/// At this danger or below nothing is rolled.
const safeDanger = -0.8;

/// The turns after an encounter in which there is no other.
const encounterCooldownTurns = 3;

/// The most likely an encounter can be on one turn.
const maxEncounterChance = 0.6;

/// The level creatures are chosen for when the campaign records none.
const defaultEncounterLevel = 3;

/// The terrains a scene may have, as the bundled monsters list them.
const sceneTerrains = [
  'arctic',
  'coast',
  'desert',
  'forest',
  'grassland',
  'hills',
  'mountain',
  'ruins',
  'swamp',
  'underground',
  'urban',
  'water',
];

/// The danger for each answer: where the characters are, then how near
/// trouble is.
const sceneDangerGrid = <String, Map<String, double>>{
  'refuge': {'none': -1.0, 'sought': -0.85, 'close': 0.0},
  'guarded': {'none': -0.8, 'sought': -0.3, 'close': 0.4},
  'open': {'none': -0.1, 'sought': 0.4, 'close': 0.8},
  'enemy': {'none': 0.6, 'sought': 0.8, 'close': 1.0},
};

/// The scene as the story last scored it.
class SceneDanger {
  const SceneDanger({
    required this.danger,
    this.terrain,
    this.quietTurns = 0,
    this.hadEncounter = false,
  });

  /// From -1.0 to 1.0.
  final double danger;

  /// One of [sceneTerrains], or null.
  final String? terrain;

  /// The turns since the last encounter, or since the scoring began.
  final int quietTurns;

  /// Whether [quietTurns] counts from an encounter.
  final bool hadEncounter;
}

/// The scene after the turns [existing], oldest first, or null when the
/// story has not scored it. Anything unreadable is passed over.
SceneDanger? savedSceneDanger(List<Map<String, dynamic>> existing) {
  double? danger;
  String? terrain;
  var quiet = 0;
  for (final turn in existing.reversed) {
    final payload = _payload(turn['outcomes']);
    if (danger == null && payload != null) {
      danger = _score(payload['danger']);
      if (danger != null) terrain = _terrain(payload['terrain']);
    }
    if (payload?['encounter'] is Map) {
      return danger == null
          ? null
          : SceneDanger(
              danger: danger,
              terrain: terrain,
              quietTurns: quiet,
              hadEncounter: true,
            );
    }
    if (payload != null) quiet++;
  }
  return danger == null
      ? null
      : SceneDanger(danger: danger, terrain: terrain, quietTurns: quiet);
}

Map<Object?, Object?>? _payload(Object? outcomes) {
  if (outcomes is! List) return null;
  for (final outcome in outcomes) {
    if (outcome is Map &&
        outcome['kind'] == sceneDangerOutcomeKind &&
        outcome['payload'] is Map) {
      return outcome['payload'] as Map;
    }
  }
  return null;
}

double? _score(Object? value) =>
    value is num && value >= -1 && value <= 1 ? value.toDouble() : null;

String? _terrain(Object? value) {
  final word = value is String ? value.trim().toLowerCase() : null;
  return sceneTerrains.contains(word) ? word : null;
}

/// How likely an encounter is this turn, from 0 to [maxEncounterChance].
///
/// The danger alone gives 0 at -1, 10% at 0 and 40% at 1. Each quiet turn
/// adds a tenth of that, up to double.
double encounterChance(SceneDanger scene) {
  if (scene.danger <= safeDanger) return 0;
  if (scene.hadEncounter && scene.quietTurns < encounterCooldownTurns) return 0;
  final share = (scene.danger + 1) / 2;
  final waited = 1 + math.min(scene.quietTurns, 10) / 10;
  return math.min(share * share * 0.4 * waited, maxEncounterChance);
}

/// What an encounter may be. The weights are for a calm scene, an uneasy one
/// and a dangerous one.
enum EncounterKind {
  creature(
    'creature',
    [0, 2, 6],
    'A hostile or hungry creature finds the characters, or they come upon it.',
  ),
  foes(
    'foes',
    [0, 2, 4],
    'People who mean harm close in. If the story already has someone hunting or opposing the characters, it is them or their agents.',
  ),
  hazard(
    'hazard',
    [1, 2, 2],
    'The place itself turns on the characters: weather, ground, fire, water or a trap that fits it.',
  ),
  sign(
    'sign',
    [1, 3, 2],
    'The characters come upon a clear, fresh sign that danger is near, tied to the story where it can be.',
  ),
  traveller(
    'traveller',
    [4, 3, 1],
    'A stranger who means no harm crosses their path, with a purpose and a need of their own.',
  ),
  discovery('discovery', [
    4,
    2,
    1,
  ], 'The characters come upon something unexpected and worth a closer look.');

  const EncounterKind(this.word, this.weights, this.instruction);

  final String word;
  final List<int> weights;
  final String instruction;

  /// The weight of this kind at [danger].
  int weightAt(double danger) =>
      weights[danger < -0.25
          ? 0
          : danger < 0.35
          ? 1
          : 2];
}

/// The damage types a creature resists, ignores and takes double (#1115), in
/// lower case.
class DamageDefenses {
  const DamageDefenses({
    this.resist = const [],
    this.immune = const [],
    this.vulnerable = const [],
  });

  /// Those of the creature or saved foe written as [json].
  factory DamageDefenses.read(Map<Object?, Object?> json) {
    List<String> types(String key) => switch (json[key]) {
      final List listed => listed.whereType<String>().toList(),
      _ => const [],
    };
    return DamageDefenses(
      resist: types('resist'),
      immune: types('immune'),
      vulnerable: types('vulnerable'),
    );
  }

  static const none = DamageDefenses();

  final List<String> resist;
  final List<String> immune;
  final List<String> vulnerable;

  Map<String, dynamic> get json => {
    if (resist.isNotEmpty) 'resist': resist,
    if (immune.isNotEmpty) 'immune': immune,
    if (vulnerable.isNotEmpty) 'vulnerable': vulnerable,
  };

  /// What is taken of [amount] damage of [type], and why when that differs:
  /// resistance is applied before vulnerability (SRD 5.2.1).
  ({int amount, String? why}) meet(int amount, String type) {
    final kind = type.toLowerCase();
    if (amount < 1) return (amount: amount, why: null);
    if (immune.contains(kind)) return (amount: 0, why: 'is immune to $kind');
    final halved = resist.contains(kind);
    final doubled = vulnerable.contains(kind);
    var taken = halved ? amount ~/ 2 : amount;
    if (doubled) taken *= 2;
    return (
      amount: taken,
      why: halved && doubled
          ? 'resists and is vulnerable to $kind'
          : halved
          ? 'resists $kind'
          : doubled
          ? 'is vulnerable to $kind'
          : null,
    );
  }
}

/// An attack that takes a saving throw, does damage and recharges, such as a
/// dragon's breath (#1115).
class SaveAttack {
  const SaveAttack({
    required this.name,
    required this.save,
    required this.dc,
    required this.damage,
    required this.type,
    required this.recharge,
    this.half = false,
    this.area = false,
  });

  /// The one written as [json], or null when there is none to read.
  static SaveAttack? read(Object? json) => switch (json) {
    {
      'name': final String name,
      'save': final String save,
      'dc': final int dc,
      'damage': final String damage,
      'type': final String type,
      'recharge': final int recharge,
    } =>
      SaveAttack(
        name: name,
        save: save,
        dc: dc,
        damage: damage,
        type: type,
        recharge: recharge,
        half: json['half'] == true,
        area: json['area'] == true,
      ),
    _ => null,
  };

  final String name;

  /// The ability of the saving throw.
  final String save;
  final int dc;

  /// Its dice, such as `12d8`.
  final String damage;
  final String type;

  /// A d6 roll of this or more brings it back.
  final int recharge;

  /// Whether a successful save still takes half.
  final bool half;

  /// Whether it catches everyone, and not one creature.
  final bool area;

  Map<String, dynamic> get json => {
    'name': name,
    'save': save,
    'dc': dc,
    'damage': damage,
    'type': type,
    'recharge': recharge,
    if (half) 'half': true,
    if (area) 'area': true,
  };
}

/// A creature an encounter may bring.
class SrdMonster {
  const SrdMonster({
    required this.name,
    required this.size,
    required this.type,
    required this.challenge,
    required this.terrains,
    required this.armorClass,
    required this.hitPoints,
    this.saves = const [],
    this.attack,
    this.defenses = DamageDefenses.none,
    this.special,
    this.initiative = 0,
    this.passivePerception,
  });

  factory SrdMonster.fromJson(Map<String, dynamic> json) => SrdMonster(
    name: json['name'] as String,
    size: json['size'] as String,
    type: json['type'] as String,
    challenge: (json['cr'] as num).toDouble(),
    terrains: (json['terrains'] as List).cast<String>(),
    armorClass: json['ac'] as int,
    hitPoints: json['hp'] as int,
    saves: (json['saves'] as List).cast<int>(),
    attack: json['attack'] as String?,
    defenses: DamageDefenses.read(json),
    special: SaveAttack.read(json['special']),
    initiative: json['initiative'] as int? ?? 0,
    passivePerception: json['perception'] as int?,
  );

  final String name;
  final String size;
  final String type;

  /// The challenge rating, such as 0.25.
  final double challenge;
  final List<String> terrains;
  final int armorClass;

  /// The average hit points of its kind.
  final int hitPoints;

  /// Its saving throw bonuses, in the order of `checkAbilities`.
  final List<int> saves;

  /// The attacks of its turn, such as `2x Rend +6, 2d6+4 slashing`, those of
  /// different kinds apart by `; `.
  final String? attack;
  final DamageDefenses defenses;
  final SaveAttack? special;

  /// Its initiative bonus.
  final int initiative;

  /// What a creature sneaking past it has to beat (#1127), or null.
  final int? passivePerception;
}

/// The most creatures one encounter brings.
const maxGroupSize = 6;

/// The most of [monster] that may come together: their challenge ratings
/// add up to no more than [most], the limit for one creature alone, so a
/// pack is no harder than the single creature it replaces. Huge creatures
/// come alone, and so do swarms, which are groups already.
int groupLimit(SrdMonster monster, double most) => _comesAlone(monster)
    ? 1
    : (most / monster.challenge).floor().clamp(1, maxGroupSize);

bool _comesAlone(SrdMonster monster) =>
    const {'huge', 'gargantuan'}.contains(monster.size) ||
    monster.name.startsWith('Swarm of ');

/// Who comes with whom (#1081): a leader drawn brings some of these, when
/// the limit for one creature has room for at least one of them.
const encounterFollowers = {
  'Bandit Captain': 'Bandit',
  'Cultist Fanatic': 'Cultist',
  'Ghast': 'Ghoul',
  'Goblin Boss': 'Goblin Warrior',
  'Hobgoblin Captain': 'Hobgoblin Warrior',
  'Knight': 'Guard',
  'Mummy Lord': 'Mummy',
  'Werewolf': 'Wolf',
};

/// The highest challenge rating to meet at [danger] at [level]: a quarter of
/// the level in an ordinary place, half of it in the deadliest. A lone
/// character is weaker than the party of four the ratings are written for.
double maxChallenge(double danger, int level) =>
    math.max(level, 1) * (1 + danger.clamp(0.0, 1.0)) / 4;

/// The SRD 5.2.1 XP budget for each character of a party
/// (`gameplay-toolbox.md`, XP Budget per Character): low, moderate and high
/// difficulty, for levels 1 to 20.
const _characterBudgets = <List<int>>[
  [50, 75, 100],
  [100, 150, 200],
  [150, 225, 400],
  [250, 375, 500],
  [500, 750, 1100],
  [600, 1000, 1400],
  [750, 1300, 1700],
  [1000, 1700, 2100],
  [1300, 2000, 2600],
  [1600, 2300, 3100],
  [1900, 2900, 4100],
  [2200, 3700, 4700],
  [2600, 4200, 5400],
  [2900, 4900, 6200],
  [3300, 5400, 7800],
  [3800, 6100, 9800],
  [4500, 7200, 11700],
  [5000, 8700, 14200],
  [5500, 10700, 17200],
  [6400, 13200, 22000],
];

/// What one companion of [level] adds to an encounter's XP budget at
/// [danger]. Which danger is which difficulty is AzeRPG's own.
int companionBudget(double danger, int level) =>
    _characterBudgets[level.clamp(1, _characterBudgets.length) - 1][danger >= 1
        ? 2
        : danger >= 0.5
        ? 1
        : 0];

/// The XP an encounter with [companions], their levels, may be worth: what the
/// character of [level] would meet alone, which [maxChallenge] sets, and each
/// companion's share.
int encounterBudget(double danger, int level, List<int> companions) =>
    companions.fold(
      experienceUpTo(maxChallenge(danger, level)),
      (sum, companion) => sum + companionBudget(danger, companion),
    );

/// The creatures of [monsters] that fit [terrain], [danger], [level] and the
/// [companions], leaving out those far too weak to matter when stronger ones
/// fit. With companions, none has a challenge rating above [level].
List<SrdMonster> fittingMonsters(
  List<SrdMonster> monsters, {
  required String? terrain,
  required double danger,
  required int level,
  List<int> companions = const [],
}) {
  if (terrain == null) return const [];
  final alone = companions.isEmpty;
  final most = maxChallenge(danger, level);
  final budget = encounterBudget(danger, level, companions);
  final fit = [
    for (final monster in monsters)
      if (monster.terrains.contains(terrain) &&
          (alone
              ? monster.challenge <= most
              : monster.challenge <= math.max(level, 1) &&
                    experienceForChallenge(monster.challenge) <= budget))
        monster,
  ];
  final strong = [
    for (final monster in fit)
      if (alone
          ? monster.challenge >= most / maxGroupSize
          : experienceForChallenge(monster.challenge) * maxGroupSize >= budget)
        monster,
  ];
  return strong.isEmpty ? fit : strong;
}

/// An encounter the engine drew.
class Encounter {
  const Encounter(
    this.kind, {
    this.monster,
    this.count = 1,
    this.follower,
    this.followers = 0,
    this.hazard,
  });

  final EncounterKind kind;

  /// The creature of an [EncounterKind.creature], or null when none is
  /// listed for the place: the narration then chooses one.
  final SrdMonster? monster;

  /// How many of [monster] there are.
  final int count;

  /// The creature that comes with a leader [monster], or null.
  final SrdMonster? follower;

  /// How many of [follower] there are.
  final int followers;

  /// What an [EncounterKind.hazard] is (#1128), or null when the terrain is
  /// not known: the narration then chooses.
  final Hazard? hazard;
}

/// How long a rest the player starts is meant to be (#1326).
abstract final class RestLength {
  static const short = 'short';
  static const long = 'long';
}

/// A rest an encounter broke off (#1326): [hours] whole hours in, with the
/// [party] who were resting, by name. A short rest so broken gives nothing;
/// a long one gives what a short rest does once an hour has passed (SRD
/// 5.2.1, Interrupting the Rest).
class BrokenRest {
  const BrokenRest(this.length, {this.hours = 0, this.party = const []});

  final String length;
  final int hours;
  final List<String> party;

  bool get givesShortRest => length == RestLength.long && hours >= 1;

  /// The time that passed: half an hour when not one was finished, which is
  /// AzeRPG's own.
  int get minutes => hours < 1 ? 30 : hours * 60;

  /// What the player is told.
  String get notice =>
      'The $length rest is broken off '
      '${hours < 1 ? 'within the hour and gives nothing' : 'after $hours ${hours == 1 ? 'hour' : 'hours'}'}.';
}

/// A turn's roll: the scene it was made for, or null when the story has not
/// scored it yet, and what came of it.
class EncounterRoll {
  const EncounterRoll({
    this.scene,
    this.chance = 0,
    this.encounter,
    this.requested = false,
    this.score,
    this.broken,
  });

  /// This roll, with the answer [score] its [scene] was read from.
  EncounterRoll scored(SceneScore? score) => EncounterRoll(
    scene: scene,
    chance: chance,
    encounter: encounter,
    requested: requested,
    score: score,
    broken: broken,
  );

  /// The rest this roll's [encounter] breaks off, or null.
  final BrokenRest? broken;

  /// The answer to this turn's score request, or null when there was none.
  final SceneScore? score;

  final SceneDanger? scene;
  final double chance;
  final Encounter? encounter;

  /// Whether the player asked for the encounter, so nothing was rolled.
  final bool requested;
}

/// The roll for turn [turnId] in [scene]: the same for the same turn, so a
/// turn tried again keeps it, and new for the turn Regenerate plays.
EncounterRoll rollEncounter(
  SceneDanger? scene,
  String turnId, {
  List<SrdMonster> monsters = const [],
  int? level,
  List<int> companions = const [],
  bool requested = false,
  // The rest the player starts this turn (#1326), and who rests.
  String? rest,
  List<String> party = const [],
}) {
  if (requested) {
    return _requestedEncounter(scene, turnId, monsters, level, companions);
  }
  if (scene == null) return const EncounterRoll();
  if (rest != null) {
    return _restEncounter(
      scene,
      turnId,
      rest,
      party,
      monsters,
      level,
      companions,
    );
  }
  final chance = encounterChance(scene);
  final random = PyRandom(checkSeed('$turnId:encounter'));
  // Out of a million, so the roll is exact on every platform.
  if (random.randint(0, 999999) >= chance * 1000000) {
    return EncounterRoll(scene: scene, chance: chance);
  }
  var point = random.randint(
    1,
    EncounterKind.values.fold(0, (sum, k) => sum + k.weightAt(scene.danger)),
  );
  final kind = EncounterKind.values.firstWhere(
    (kind) => (point -= kind.weightAt(scene.danger)) <= 0,
  );
  return EncounterRoll(
    scene: scene,
    chance: chance,
    encounter: kind == EncounterKind.creature
        ? _drawCreature(scene, random, monsters, level, companions)
        : Encounter(
            kind,
            hazard: kind == EncounterKind.hazard
                ? drawHazard(scene.terrain, scene.danger, random)
                : null,
          ),
  );
}

/// What breaks a rest (SRD 5.2.1: rolling Initiative or taking damage), so
/// never a mere sign of danger.
const _restBreakers = [
  EncounterKind.creature,
  EncounterKind.foes,
  EncounterKind.hazard,
];

/// The roll for a turn that starts a [rest] (#1326), in place of the turn's
/// own. The odds are AzeRPG's own: a short rest is interrupted as often as a
/// turn meets an encounter, and a long one twice as often.
EncounterRoll _restEncounter(
  SceneDanger scene,
  String turnId,
  String rest,
  List<String> party,
  List<SrdMonster> monsters,
  int? level,
  List<int> companions,
) {
  final long = rest == RestLength.long;
  final chance = math.min(
    encounterChance(scene) * (long ? 2 : 1),
    maxEncounterChance,
  );
  final random = PyRandom(checkSeed('$turnId:rest'));
  if (random.randint(0, 999999) >= chance * 1000000) {
    return EncounterRoll(scene: scene, chance: chance);
  }
  var point = random.randint(
    1,
    _restBreakers.fold(0, (sum, k) => sum + k.weightAt(scene.danger)),
  );
  final kind = _restBreakers.firstWhere(
    (kind) => (point -= kind.weightAt(scene.danger)) <= 0,
  );
  return EncounterRoll(
    scene: scene,
    chance: chance,
    broken: BrokenRest(
      rest,
      hours: long ? random.randint(0, 7) : 0,
      party: party,
    ),
    encounter: kind == EncounterKind.creature
        ? _drawCreature(scene, random, monsters, level, companions)
        : Encounter(
            kind,
            hazard: kind == EncounterKind.hazard
                ? drawHazard(scene.terrain, scene.danger, random)
                : null,
          ),
  );
}

/// The encounter the player asked for: always a creature, whatever the
/// chance, the cooldown or the danger, and before the first score too. A
/// calm scene counts as an ordinary one when choosing it.
EncounterRoll _requestedEncounter(
  SceneDanger? scene,
  String turnId,
  List<SrdMonster> monsters,
  int? level,
  List<int> companions,
) => EncounterRoll(
  scene: scene,
  chance: 1,
  requested: true,
  encounter: _drawCreature(
    SceneDanger(
      danger: math.max(scene?.danger ?? 0, 0),
      terrain: scene?.terrain,
    ),
    PyRandom(checkSeed('$turnId:encounter')),
    monsters,
    level,
    companions,
  ),
);

/// A creature that fits [scene], [level] and the [companions], and how many
/// there are. A character alone meets from one up to what the limit allows; a
/// party meets at least half of what its budget buys.
Encounter _drawCreature(
  SceneDanger scene,
  PyRandom random,
  List<SrdMonster> monsters,
  int? level,
  List<int> companions,
) {
  final own = level ?? defaultEncounterLevel;
  final fitting = fittingMonsters(
    monsters,
    terrain: scene.terrain,
    danger: scene.danger,
    level: own,
    companions: companions,
  );
  if (fitting.isEmpty) return const Encounter(EncounterKind.creature);
  final monster = fitting[random.randint(0, fitting.length - 1)];
  final alone = companions.isEmpty;
  final most = maxChallenge(scene.danger, own);
  final budget = encounterBudget(scene.danger, own, companions);
  int draw(int limit) => random.randint(alone ? 1 : (limit + 1) ~/ 2, limit);
  // How many [follower] there is room for beside [monster].
  int room(SrdMonster follower) => alone
      ? ((most - monster.challenge) / follower.challenge).floor()
      : (budget - experienceForChallenge(monster.challenge)) ~/
            experienceForChallenge(follower.challenge);
  // A leader comes with some of its followers, when there is room for one.
  final name = encounterFollowers[monster.name];
  for (final follower in monsters) {
    if (follower.name != name) continue;
    final most = math.min(room(follower), maxGroupSize - 1);
    if (most < 1) break;
    return Encounter(
      EncounterKind.creature,
      monster: monster,
      follower: follower,
      followers: draw(most),
    );
  }
  final limit = alone
      ? groupLimit(monster, most)
      : _comesAlone(monster)
      ? 1
      : (budget ~/ experienceForChallenge(monster.challenge)).clamp(
          1,
          maxGroupSize,
        );
  return Encounter(
    EncounterKind.creature,
    monster: monster,
    count: draw(limit),
  );
}

String _creature(SrdMonster monster) =>
    '${monster.name} (${monster.size} ${monster.type})';

/// Who the creatures of [encounter] are, and how many: the narration must
/// keep to it.
String _cast(Encounter encounter) {
  final monster = encounter.monster!;
  final follower = encounter.follower;
  if (follower != null) {
    return ' There is exactly 1 ${_creature(monster)}, leading exactly '
        '${encounter.followers} of this creature: ${_creature(follower)}. '
        'Describe what the characters see, not the rules names, and keep the '
        'numbers the same in later turns.';
  }
  return ' There ${encounter.count == 1 ? 'is exactly 1' : 'are exactly ${encounter.count}'} of this creature: ${_creature(monster)}. '
      'Describe what the characters see, not the rules name, and keep the number the same in later turns.';
}

/// The turn text for [roll]: the encounter to bring in, or '' for none.
/// [struck] is what the engine rolled for a drawn hazard, in a campaign with
/// rules: it is then over, and not left to the story.
String sceneDangerText(EncounterRoll roll, {HazardRoll? struck}) {
  final encounter = roll.encounter;
  if (encounter == null) return '';
  final broken = roll.broken;
  // Said first, so that the reply does not narrate the rest finished.
  final rest = broken == null
      ? ''
      : 'The characters settle down for a ${broken.length} rest, and it is '
            'broken off ${broken.hours < 1 ? 'before an hour has passed' : 'about ${broken.hours} ${broken.hours == 1 ? 'hour' : 'hours'} in'}. '
            'Do not narrate the rest as finished, and propose no rest.\n';
  if (struck != null) {
    return '${rest}Something unexpected happens this turn, rolled by the engine: the place itself turns on the characters, and ${struck.hazard.trigger}. '
        '${struck.who} ${struck.saved! ? 'makes the saving throw and takes half the harm' : 'fails the saving throw and takes its full harm'}.\n'
        'Bring it into this reply as part of the story, fitting the place and what has happened. It strikes now and is then over. '
        'This is final and any damage is already applied: do not propose damage for it, never state a number, and never mention that the engine chose it.';
  }
  final monster = encounter.monster;
  return '${rest}Something unexpected happens this turn, ${roll.requested ? 'asked for by the player' : 'rolled by the engine'}: ${encounter.kind.instruction}'
      '${monster == null ? '' : _cast(encounter)}\n'
      'Bring it into this reply as part of the story, fitting the place and what has happened, '
      'and end while it is still unfolding so the characters can answer it. Do not resolve it, '
      'and never mention that the engine chose it. '
      '${roll.requested || broken != null ? 'It must happen in this reply, and not only as a sound or a hint.' : 'Only if this turn\'s action has just moved the characters to a safe or intimate moment, keep it to a distant hint.'}';
}

/// The most of the last reply a score request carries: its end, where the
/// characters now are.
const sceneScorePassageLimit = 1500;

/// The request for the scene's score, sent before a reply. It carries only
/// the end of [narration], the reply before, and the player's action, so it
/// costs little, and the story's premise and history cannot colour the answer.
List<ChatMessage> sceneScoreMessages({
  required String playerInput,
  required String narration,
  // Ask whether the action starts a rest (#1326), in a campaign with rules.
  bool rest = false,
}) {
  var passage = narration.trim();
  if (passage.length > sceneScorePassageLimit) {
    passage = passage.substring(passage.length - sceneScorePassageLimit);
  }
  return [
    ChatMessage(
      'system',
      rest ? sceneScoreRestInstructions : sceneScoreInstructions,
    ),
    ChatMessage('user', 'Passage: $passage\nAction: ${playerInput.trim()}'),
  ];
}

/// What [sceneScoreMessages] asks: the two questions of [sceneDangerGrid],
/// and the terrain.
final sceneScoreInstructions =
    'Say where the characters are once the action after the passage is taken, '
    'and how near trouble is then. Where the action takes them somewhere else, '
    'answer for where they go, not where the passage leaves them. '
    'Reply with JSON only: '
    '{"place": "<place>", "threat": "<threat>", "terrain": "<terrain>"}\n'
    'place: "refuge" somewhere they are safe and know it, such as their own '
    'barred room, a home, a friendly stronghold or a private moment among '
    'friends; '
    '"guarded" a town, an inn\'s common room, a camp with a watch; '
    '"open" a road or the wilds; '
    '"enemy" anywhere held by people or creatures who mean them harm. A cave, '
    'camp, hideout or building of an enemy is "enemy", however enclosed or '
    'quiet it is.\n'
    'threat: "none" nothing is after them here; '
    '"sought" someone is looking for them but has not found them; '
    '"close" an enemy or dangerous creature is seen or heard where they are, '
    'or is about to strike. Memories, worry and talk of danger do not count.\n'
    'terrain: one of ${sceneTerrains.join(', ')}, or leave it out.';

/// [sceneScoreInstructions] with the question of a rest (#1326) added.
final sceneScoreRestInstructions =
    '${sceneScoreInstructions.replaceFirst('"terrain": "<terrain>"}', '"terrain": "<terrain>", "rest": "<rest>"}')}\n'
    'rest: "long" when in the action they lie down to sleep for the night, or '
    'set out to rest for many hours; "short" when they stop to rest for about '
    'an hour; "none" otherwise. A pause, a drink, a talk, sitting down or '
    'only speaking of rest is "none". Only what the action itself does counts. '
    'Looking or asking for somewhere to rest, barring a door, or lying down to '
    'listen or think is "none". Where they rest, answer place and threat for '
    'that spot.';

/// A scene's score, read from an answer to [sceneScoreMessages].
typedef SceneScore = ({
  double danger,
  String place,
  String threat,
  String? terrain,
  String? rest,
});

/// The score in [reply], or null.
SceneScore? readSceneScore(String reply) {
  String? word(Object? value) =>
      value is String ? value.trim().toLowerCase() : null;
  // The last flat object, past any reasoning the model wrote first.
  for (final match in RegExp(
    r'\{[^{}]*\}',
  ).allMatches(reply).toList().reversed) {
    try {
      final Object? json = jsonDecode(match[0]!);
      if (json is! Map) continue;
      final place = word(json['place']);
      final threat = word(json['threat']);
      final danger = sceneDangerGrid[place]?[threat];
      if (danger != null) {
        return (
          danger: danger,
          place: place!,
          threat: threat!,
          terrain: _terrain(json['terrain']),
          rest: switch (word(json['rest'])) {
            RestLength.short => RestLength.short,
            RestLength.long => RestLength.long,
            _ => null,
          },
        );
      }
    } on FormatException {
      continue;
    }
  }
  return null;
}

/// The outcome payload to store for [roll]'s turn, or null when there is no
/// score yet. When the score request failed, the roll's scene still holds the
/// score before it.
Map<String, dynamic>? sceneDangerAfter(EncounterRoll roll) {
  // An encounter the player asked for before the first score still counts
  // from here, in an ordinary scene.
  final danger = roll.scene?.danger ?? (roll.requested ? 0.0 : null);
  if (danger == null) return null;
  final encounter = roll.encounter;
  return {
    'danger': danger,
    'place': ?roll.score?.place,
    'threat': ?roll.score?.threat,
    'terrain': ?roll.scene?.terrain,
    'chance': double.parse(roll.chance.toStringAsFixed(4)),
    if (roll.broken case final broken?)
      'broken_rest': {'length': broken.length, 'hours': broken.hours},
    if (encounter != null)
      'encounter': {
        'kind': encounter.kind.word,
        'monster': ?encounter.monster?.name,
        if (encounter.count > 1) 'count': encounter.count,
        'follower': ?encounter.follower?.name,
        if (encounter.followers > 0) 'followers': encounter.followers,
        if (roll.requested) 'requested': true,
      },
  };
}

/// The scene stored in a turn's [outcomes] as a line for a director-only
/// view, or null.
String? savedSceneDangerLine(Object? outcomes) {
  final payload = _payload(outcomes);
  final danger = _score(payload?['danger']);
  if (payload == null || danger == null) return null;
  final chance = payload['chance'];
  final encounter = payload['encounter'];
  final monster = encounter is Map ? encounter['monster'] : null;
  final count = encounter is Map ? encounter['count'] : null;
  return 'Scene danger $danger'
      '${payload['terrain'] == null ? '' : ', ${payload['terrain']}'}. '
      '${payload['place'] == null ? '' : 'Place ${payload['place']}, trouble ${payload['threat']}. '}'
      '${encounter is Map && encounter['requested'] == true ? 'Encounter asked for' : 'Encounter chance ${((chance is num ? chance : 0) * 100).round()}%'}: '
      '${encounter is Map ? '${encounter['kind']}${monster == null ? '' : ' (${count is int ? '$count × ' : ''}$monster${encounter['follower'] == null ? '' : ', ${encounter['followers']} × ${encounter['follower']}'})'}' : 'none'}.';
}

/// Whether a saved turn's [outcomes] hold an encounter the player asked for.
bool encounterWasRequested(Object? outcomes) =>
    outcomes is List &&
    outcomes.any((outcome) {
      final payload =
          outcome is Map && outcome['kind'] == sceneDangerOutcomeKind
          ? outcome['payload']
          : null;
      final encounter = payload is Map ? payload['encounter'] : null;
      return encounter is Map && encounter['requested'] == true;
    });
