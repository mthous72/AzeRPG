/// How dangerous the scene is, from -1.0 (safe or intimate) to 1.0 (deadly),
/// and the random encounters that come of it.
///
/// The story model scores the danger, as it scores a relationship, with a
/// `scene_danger` proposal. The engine keeps the score and, before each
/// narration, rolls against a chance worked out from it: none in a safe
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
import 'models.dart';
import 'py_random.dart';

/// The proposal type that scores the scene, and the kind of the turn outcome
/// that keeps the score and the roll. The score lives only on the turns, so
/// Undo and restore bring back the one before.
const sceneDangerProposal = 'scene_danger';
const sceneDangerOutcomeKind = 'scene_danger';

/// At this danger or below nothing is rolled: -1.0, with room for a model
/// that answers -0.9.
const safeDanger = -0.8;

/// How much further a change of score goes when the characters move to
/// another place, or leave safety straight into danger (#1080): models move
/// the score too little on their own.
const dangerShiftRate = 1.5;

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

/// Added to the engine's instructions: how to score the scene.
final sceneDangerContract =
    'Keep how dangerous the scene is with a proposal in every reply, even when nothing has changed:\n'
    '{"type": "$sceneDangerProposal", "updates": {"danger": <-1.0 to 1.0>, "terrain": "<terrain>"}, "reason": "<why>"}\n'
    '"danger" says how likely trouble is to find the characters where they are now: '
    '-1.0 is an intimate moment or a truly safe place, such as a locked room at a friendly inn; '
    '-0.5 a calm, guarded place; 0.0 an ordinary road or wood; 0.5 hostile country, or being hunted; '
    '1.0 the heart of an enemy\'s lair. '
    'Judge the place and the moment, not the mood of the conversation, and move it at once when the scene moves.\n'
    'Whenever the characters go to another place, send a new score in that same reply, for where they arrive: '
    'far lower when they reach safety, far higher when they step from safety into danger.\n'
    '"terrain" is one of: ${sceneTerrains.join(', ')}. Leave it out when none fits.\n'
    'The engine uses the score to decide when something unexpected happens. Never mention the score in the narration.';

/// The scene as the story last scored it.
class SceneDanger {
  const SceneDanger({
    required this.danger,
    this.terrain,
    this.quietTurns = 0,
    this.hadEncounter = false,
    double? said,
  }) : said = said ?? danger;

  /// From -1.0 to 1.0.
  final double danger;

  /// One of [sceneTerrains], or null.
  final String? terrain;

  /// The turns since the last encounter, or since the scoring began.
  final int quietTurns;

  /// Whether [quietTurns] counts from an encounter.
  final bool hadEncounter;

  /// The score as the story gave it; [danger] may have gone further (see
  /// [dangerAfterShift]).
  final double said;
}

/// The scene after the turns [existing], oldest first, or null when the
/// story has not scored it. Anything unreadable is passed over.
SceneDanger? savedSceneDanger(List<Map<String, dynamic>> existing) {
  double? danger;
  double? said;
  String? terrain;
  var quiet = 0;
  for (final turn in existing.reversed) {
    final payload = _payload(turn['outcomes']);
    if (danger == null && payload != null) {
      danger = _score(payload['danger']);
      if (danger != null) {
        said = _score(payload['said']);
        terrain = _terrain(payload['terrain']);
      }
    }
    if (payload?['encounter'] is Map) {
      return danger == null
          ? null
          : SceneDanger(
              danger: danger,
              terrain: terrain,
              quietTurns: quiet,
              hadEncounter: true,
              said: said,
            );
    }
    if (payload != null) quiet++;
  }
  return danger == null
      ? null
      : SceneDanger(
          danger: danger,
          terrain: terrain,
          quietTurns: quiet,
          said: said,
        );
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

  /// Its hardest attack, such as `Bite +4, 1d6+2 piercing`.
  final String? attack;
}

/// The most creatures one encounter brings.
const maxGroupSize = 6;

/// The most of [monster] that may come together: their challenge ratings
/// add up to no more than [most], the limit for one creature alone, so a
/// pack is no harder than the single creature it replaces. Huge creatures
/// come alone, and so do swarms, which are groups already.
int groupLimit(SrdMonster monster, double most) {
  if (const {'huge', 'gargantuan'}.contains(monster.size) ||
      monster.name.startsWith('Swarm of ')) {
    return 1;
  }
  return (most / monster.challenge).floor().clamp(1, maxGroupSize);
}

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

/// The creatures of [monsters] that fit [terrain], [danger] and [level],
/// leaving out those far too weak to matter when stronger ones fit.
List<SrdMonster> fittingMonsters(
  List<SrdMonster> monsters, {
  required String? terrain,
  required double danger,
  required int level,
}) {
  if (terrain == null) return const [];
  final most = maxChallenge(danger, level);
  final fit = [
    for (final monster in monsters)
      if (monster.terrains.contains(terrain) && monster.challenge <= most)
        monster,
  ];
  final strong = [
    for (final monster in fit)
      if (monster.challenge >= most / maxGroupSize) monster,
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
}

/// A turn's roll: the scene it was made for, or null when the story has not
/// scored it yet, and what came of it.
class EncounterRoll {
  const EncounterRoll({
    this.scene,
    this.chance = 0,
    this.encounter,
    this.requested = false,
  });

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
  bool requested = false,
}) {
  if (requested) return _requestedEncounter(scene, turnId, monsters, level);
  if (scene == null) return const EncounterRoll();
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
        ? _drawCreature(scene, random, monsters, level)
        : Encounter(kind),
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
  ),
);

/// A creature that fits [scene] and [level], and how many there are.
Encounter _drawCreature(
  SceneDanger scene,
  PyRandom random,
  List<SrdMonster> monsters,
  int? level,
) {
  final fitting = fittingMonsters(
    monsters,
    terrain: scene.terrain,
    danger: scene.danger,
    level: level ?? defaultEncounterLevel,
  );
  final monster = fitting.isEmpty
      ? null
      : fitting[random.randint(0, fitting.length - 1)];
  if (monster != null) {
    final led = _withFollowers(
      monster,
      monsters,
      maxChallenge(scene.danger, level ?? defaultEncounterLevel),
      random,
    );
    if (led != null) return led;
  }
  final count = monster == null
      ? 1
      : random.randint(
          1,
          groupLimit(
            monster,
            maxChallenge(scene.danger, level ?? defaultEncounterLevel),
          ),
        );
  return Encounter(EncounterKind.creature, monster: monster, count: count);
}

/// [leader] alone with some of its followers, the two together no harder
/// than [most], or null when it leads none or there is no room for one.
Encounter? _withFollowers(
  SrdMonster leader,
  List<SrdMonster> monsters,
  double most,
  PyRandom random,
) {
  final name = encounterFollowers[leader.name];
  for (final follower in monsters) {
    if (follower.name != name) continue;
    final room = math.min(
      ((most - leader.challenge) / follower.challenge).floor(),
      maxGroupSize - 1,
    );
    if (room < 1) return null;
    return Encounter(
      EncounterKind.creature,
      monster: leader,
      follower: follower,
      followers: random.randint(1, room),
    );
  }
  return null;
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

/// The turn text for [roll]: where the score stands, and the encounter.
String sceneDangerText(EncounterRoll roll) {
  final scene = roll.scene;
  final now = scene == null
      ? 'The scene\'s danger has not been scored. Add a "$sceneDangerProposal" proposal this turn.'
      : 'The scene\'s danger is ${scene.danger}'
            '${scene.terrain == null ? '' : ' and its terrain ${scene.terrain}'}.';
  final encounter = roll.encounter;
  if (encounter == null) return now;
  final monster = encounter.monster;
  return '$now\n'
      'Something unexpected happens this turn, ${roll.requested ? 'asked for by the player' : 'rolled by the engine'}: ${encounter.kind.instruction}'
      '${monster == null ? '' : _cast(encounter)}\n'
      'Bring it into this reply as part of the story, fitting the place and what has happened, '
      'and end while it is still unfolding so the characters can answer it. Do not resolve it, '
      'and never mention that the engine chose it. '
      '${roll.requested ? 'It must happen in this reply, and not only as a sound or a hint.' : 'Only if this turn\'s action has just moved the characters to a safe or intimate moment, keep it to a distant hint.'}';
}

/// The score to keep when the story says [said] for [before], on a turn
/// whose characters [moved] or not. A move, or leaving safety straight into
/// danger, takes the change [dangerShiftRate] times as far. A score only
/// said again leaves the kept one as it was, so it does not drift back.
double dangerAfterShift(
  SceneDanger? before,
  double said, {
  required bool moved,
}) {
  if (before == null) return said;
  if (said == before.said) return before.danger;
  final leftSafety = before.danger <= safeDanger && said > 0;
  if (!moved && !leftSafety) return said;
  final shifted = before.danger + (said - before.danger) * dangerShiftRate;
  return double.parse(shifted.clamp(-1.0, 1.0).toStringAsFixed(2));
}

/// The score and terrain [turn]'s `scene_danger` proposals give, and the IDs
/// of the proposals used. A score outside -1 to 1 is ignored, and so is a
/// terrain the engine does not know. The last good one wins.
({double? danger, String? terrain, List<String> ids}) _proposed(Turn turn) {
  double? danger;
  String? terrain;
  final ids = <String>[];
  for (final proposal in turn.proposedUpdates) {
    if (proposal.type != sceneDangerProposal) continue;
    final score = _score(proposal.payload['danger']);
    if (score == null) continue;
    danger = score;
    terrain = _terrain(proposal.payload['terrain']) ?? terrain;
    ids.add(proposal.id);
  }
  return (danger: danger, terrain: terrain, ids: ids);
}

/// Whether the score has to be asked for after [turn]: its reply sent none,
/// or the characters moved and it only repeated the one before.
bool sceneScoreDue(Turn turn, EncounterRoll roll, {bool moved = false}) {
  final sent = _proposed(turn);
  if (sent.danger == null) return true;
  final from = roll.scene?.terrain;
  final elsewhere =
      moved || (from != null && sent.terrain != null && sent.terrain != from);
  return elsewhere && sent.danger == roll.scene?.said;
}

/// The most of a reply a score request carries: its end, where the
/// characters now are.
const sceneScorePassageLimit = 1500;

/// The request for the score alone, after a reply that owed one. It carries
/// only the action and the end of [narration], so it costs little, and the
/// story's premise and history cannot colour the score.
List<ChatMessage> sceneScoreMessages({
  required String playerInput,
  required String narration,
}) {
  var passage = narration.trim();
  if (passage.length > sceneScorePassageLimit) {
    passage = passage.substring(passage.length - sceneScorePassageLimit);
  }
  return [
    ChatMessage(
      'system',
      'Score how likely trouble is to find the characters where they are at '
          'the end of the passage. Reply with JSON only: '
          '{"danger": <-1.0 to 1.0>, "terrain": "<terrain>"}\n'
          'danger: -1.0 an intimate moment or a truly safe place, -0.5 a calm, '
          'guarded place, 0.0 an ordinary road or wood, 0.5 hostile country or '
          'being hunted, 1.0 the heart of an enemy\'s lair.\n'
          'terrain: one of ${sceneTerrains.join(', ')}, or leave it out.',
    ),
    ChatMessage('user', 'Action: ${playerInput.trim()}\nPassage: $passage'),
  ];
}

/// The score in the reply to [sceneScoreMessages], or null.
({double danger, String? terrain})? readSceneScore(String reply) {
  // The last flat object, past any reasoning the model wrote first.
  for (final match in RegExp(
    r'\{[^{}]*\}',
  ).allMatches(reply).toList().reversed) {
    try {
      final Object? json = jsonDecode(match[0]!);
      if (json is! Map) continue;
      final danger = _score(json['danger']);
      if (danger != null) {
        return (danger: danger, terrain: _terrain(json['terrain']));
      }
    } on FormatException {
      continue;
    }
  }
  return null;
}

/// What [turn]'s `scene_danger` proposals make of the scene [roll] was made
/// for: the outcome payload to store, or null when there is no score yet,
/// and the IDs of the proposals used. [asked], the answer to
/// [sceneScoreMessages], replaces what the reply sent.
({Map<String, dynamic>? payload, List<String> appliedIds}) sceneDangerAfter(
  Turn turn,
  EncounterRoll roll, {
  bool moved = false,
  ({double danger, String? terrain})? asked,
}) {
  // An encounter the player asked for before the first score still counts
  // from here, in an ordinary scene.
  var danger = roll.scene?.danger ?? (roll.requested ? 0.0 : null);
  final sent = _proposed(turn);
  final applied = sent.ids;
  var said = asked?.danger ?? sent.danger;
  final terrain = asked?.terrain ?? sent.terrain ?? roll.scene?.terrain;
  if (said != null) {
    final from = roll.scene?.terrain;
    danger = dangerAfterShift(
      roll.scene,
      said,
      // New terrain is a move too, for a campaign that keeps no places.
      moved: moved || (from != null && terrain != from),
    );
  }
  said ??= roll.scene?.said;
  if (danger == null) return (payload: null, appliedIds: applied);
  final encounter = roll.encounter;
  return (
    payload: {
      'danger': danger,
      if (said != null && said != danger) 'said': said,
      'terrain': ?terrain,
      'chance': double.parse(roll.chance.toStringAsFixed(4)),
      if (encounter != null)
        'encounter': {
          'kind': encounter.kind.word,
          'monster': ?encounter.monster?.name,
          if (encounter.count > 1) 'count': encounter.count,
          'follower': ?encounter.follower?.name,
          if (encounter.followers > 0) 'followers': encounter.followers,
          if (roll.requested) 'requested': true,
        },
    },
    appliedIds: applied,
  );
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
      '${encounter is Map && encounter['requested'] == true ? 'Encounter asked for' : 'Encounter chance ${((chance is num ? chance : 0) * 100).round()}%'}: '
      '${encounter is Map ? '${encounter['kind']}${monster == null ? '' : ' (${count is int ? '$count × ' : ''}$monster${encounter['follower'] == null ? '' : ', ${encounter['followers']} × ${encounter['follower']}'})'}' : 'none'}.';
}

/// Whether a saved turn's [outcomes] hold an encounter the player asked for.
bool encounterWasRequested(Object? outcomes) =>
    outcomes is List &&
    outcomes.any((outcome) {
      final payload = outcome is Map && outcome['kind'] == sceneDangerProposal
          ? outcome['payload']
          : null;
      final encounter = payload is Map ? payload['encounter'] : null;
      return encounter is Map && encounter['requested'] == true;
    });
