/// The fight under way (#1081): who the characters are fighting, and what
/// each of them has left.
///
/// A fight starts when the engine brings a listed creature (see
/// `rollEncounter`) or the story model says one breaks out with a `fight`
/// proposal. Its foes are then named in `mechanical_change` proposals like
/// the characters, and go through the same checks. It ends when no foe is
/// left standing, when the model says so, when the scene becomes safe,
/// after [quietTurnsToEnd] turns in which nothing happened in it, or when it
/// is left behind (#1237): the story moves to a new place, or
/// [turnsWithoutAnAttack] turns pass, with nobody attacking the foes.
///
/// Everyone in it rolls initiative once, when they come into it (#1116), and
/// every round follows that order.
///
/// A foe may break when a fight turns against it (#1118): it flees or
/// surrenders. The SRD 5.2.1 has no morale rule, so this is AzeRPG's own.
///
/// It lives only on the turns, as the scene's danger does: each turn of a
/// fight keeps the foes as it left them, so Undo and restore bring back the
/// ones before. A device-only feature (ADR-009), so it has no parity
/// fixtures.
library;

import 'check_decision.dart' show checkSeed;
import 'death_saves.dart' show deadCondition, isDead;
import 'fight_spoils.dart' show coinCarriers;
import 'models.dart';
import 'proposal_applier.dart';
import 'py_random.dart';
import 'py_text.dart';
import 'scene_danger.dart';
import 'schema.dart';
import 'turn_mechanics.dart';

/// The proposal type that starts, changes or ends a fight, and the kind of
/// the turn outcome that keeps it.
const fightProposal = 'fight';
const fightOutcomeKind = 'fight';

/// The most foes standing at once.
const maxFoes = 12;

/// The turns with no change to anyone after which a fight is over: a model
/// that forgets to end one does not keep it for ever.
const quietTurnsToEnd = 4;

/// The turns in a row nobody attacks a foe after which a fight is left
/// behind, however hard the foes keep attacking (#1237).
const turnsWithoutAnAttack = 4;

/// The longest name a proposal may give a foe.
const maxFoeName = 60;

/// Added to the engine's instructions: how a fight is kept.
const fightContract =
    'Fights: the engine keeps the hit points of everyone the characters fight. A creature the engine brings is in the fight already. '
    'When a fight breaks out with anyone else who is not a listed character, add:\n'
    '{"type": "$fightProposal", "updates": {"change": "started", "foes": [{"name": "<short name, such as Drow scout>", "like": "<the closest D&D monster, such as Scout>", "count": <1 to $maxGroupSize>}]}, "reason": "<why>"}\n'
    'When one flees, surrenders or stops fighting: "updates": {"change": "left", "foe": "<name as listed>"}. When the whole fight is over before every foe is down: "updates": {"change": "ended"}.\n'
    'The engine rolls every attack, by the characters and by their foes, and all damage. This turn\'s attacks, when there are any, are listed with their results: tell those, and no others. '
    'Never decide yourself that an attack hits, misses or kills, and never narrate a death the engine has not listed. '
    'When a foe gets or loses a condition, or is healed, add a "mechanical_change" with its name as listed, number included, as "character".';

/// One creature or person the characters fight.
class Foe {
  const Foe({
    required this.name,
    required this.armorClass,
    required this.hitPoints,
    required this.maximum,
    this.like,
    this.attack,
    this.saves = const [],
    this.defenses = DamageDefenses.none,
    this.special,
    this.spent = false,
    this.initiativeBonus = 0,
    this.initiative,
    this.target,
    this.steady = false,
    this.tried = false,
    this.broke,
    this.challenge,
    this.carriesCoin = false,
    this.conditions = const [],
    this.timers = const [],
    this.left = false,
    this.unholy = false,
  });

  /// Its name in the fight, unlike any other there, such as `Wolf 2`.
  final String name;

  /// The listed creature its numbers come from, or null when none fitted.
  final String? like;
  final int armorClass;
  final int hitPoints;
  final int maximum;

  /// Its attack, such as `Bite +4, 1d6+2 piercing`.
  final String? attack;

  /// Its saving throw bonuses, in the order of `checkAbilities`; none known
  /// counts as 0.
  final List<int> saves;
  final DamageDefenses defenses;
  final SaveAttack? special;

  /// Whether [special] has been used and not yet recharged.
  final bool spent;
  final int initiativeBonus;

  /// Its place in the order of the fight, or null before it has rolled.
  final int? initiative;

  /// The character it is fighting, by name, until they drop (#1117).
  final String? target;

  /// Whether it never breaks: a construct, an ooze, or a mindless undead or
  /// plant.
  final bool steady;

  /// Whether it has already tested its nerve for being badly hurt.
  final bool tried;

  /// [fled] or [surrendered] once it has broken, or null.
  final String? broke;
  static const fled = 'fled';
  static const surrendered = 'surrendered';

  /// The challenge rating of its listed creature, or null when none fitted.
  final double? challenge;
  final bool carriesCoin;
  final List<String> conditions;

  /// How long its conditions last (#1123), as a state keeps them.
  final List<ConditionTimer> timers;

  /// Whether it fled, gave up or stopped fighting.
  final bool left;

  /// Whether it is a fiend or undead, which a Divine Smite hurts more (#1132).
  final bool unholy;

  bool get standing => !left && hitPoints > 0;

  Foe copyWith({
    int? hitPoints,
    List<String>? conditions,
    List<ConditionTimer>? timers,
    bool? left,
    bool? spent,
    int? initiative,
    String? target,
    bool? tried,
    String? broke,
  }) => Foe(
    name: name,
    like: like,
    armorClass: armorClass,
    hitPoints: hitPoints ?? this.hitPoints,
    maximum: maximum,
    attack: attack,
    saves: saves,
    defenses: defenses,
    special: special,
    spent: spent ?? this.spent,
    initiativeBonus: initiativeBonus,
    initiative: initiative ?? this.initiative,
    target: target ?? this.target,
    steady: steady,
    tried: tried ?? this.tried,
    broke: broke ?? this.broke,
    challenge: challenge,
    carriesCoin: carriesCoin,
    conditions: conditions ?? this.conditions,
    timers: timers ?? this.timers,
    left: left ?? this.left,
    unholy: unholy,
  );

  Map<String, dynamic> get json => {
    'name': name,
    'like': ?like,
    'armor_class': armorClass,
    'hit_points': hitPoints,
    'hit_points_maximum': maximum,
    'attack': ?attack,
    if (saves.isNotEmpty) 'saves': saves,
    ...defenses.json,
    'special': ?special?.json,
    if (spent) 'spent': true,
    if (initiativeBonus != 0) 'initiative_bonus': initiativeBonus,
    'initiative': ?initiative,
    'target': ?target,
    if (steady) 'steady': true,
    if (tried) 'tried': true,
    'broke': ?broke,
    'cr': ?challenge,
    if (carriesCoin) 'coin': true,
    if (conditions.isNotEmpty) 'conditions': conditions,
    if (timers.isNotEmpty) 'timers': [for (final one in timers) one.json],
    if (left) 'left': true,
    if (unholy) 'unholy': true,
  };

  /// The foe saved as [json], or null when it cannot be read.
  static Foe? read(Object? json) {
    if (json is! Map) return null;
    final name = json['name'];
    final armor = json['armor_class'];
    final now = json['hit_points'];
    final most = json['hit_points_maximum'];
    if (name is! String ||
        name.isEmpty ||
        armor is! int ||
        now is! int ||
        most is! int ||
        most < 1 ||
        now < 0 ||
        now > most) {
      return null;
    }
    final like = json['like'];
    final attack = json['attack'];
    final conditions = json['conditions'];
    final saves = json['saves'];
    return Foe(
      name: name,
      like: like is String ? like : null,
      armorClass: armor,
      hitPoints: now,
      maximum: most,
      attack: attack is String ? attack : null,
      saves: saves is List ? saves.whereType<int>().toList() : const [],
      defenses: DamageDefenses.read(json),
      special: SaveAttack.read(json['special']),
      spent: json['spent'] == true,
      initiativeBonus: switch (json['initiative_bonus']) {
        final int bonus => bonus,
        _ => 0,
      },
      steady: json['steady'] == true,
      tried: json['tried'] == true,
      broke: switch (json['broke']) {
        final String how => how,
        _ => null,
      },
      challenge: switch (json['cr']) {
        final num rating => rating.toDouble(),
        _ => null,
      },
      carriesCoin: json['coin'] == true,
      unholy: json['unholy'] == true,
      target: switch (json['target']) {
        final String name => name,
        _ => null,
      },
      initiative: switch (json['initiative']) {
        final int rolled => rolled,
        _ => null,
      },
      conditions: conditions is List
          ? conditions.whereType<String>().toList()
          : const [],
      timers: [
        if (json['timers'] case final List listed)
          for (final one in listed)
            if (one is Map && one['condition'] is String)
              ConditionTimer.raw(one.cast<String, dynamic>()),
      ],
      left: json['left'] == true,
    );
  }

  /// This foe as `applyMechanicalProposals` changes it.
  MechanicalCharacter character(EngineEnv env) => MechanicalCharacter(
    characterId: 'foe:$name',
    name: name,
    creature: true,
    state: MechanicalState.validate({
      'armor_class': armorClass,
      'hit_points_current': hitPoints,
      'hit_points_maximum': maximum,
      'conditions': conditions,
      if (timers.isNotEmpty)
        'condition_timers': [for (final one in timers) one.json],
    }, env),
  );

  /// This foe after [state]. `dead` is not kept as a condition: 0 hit
  /// points say it.
  Foe after(MechanicalState state) => copyWith(
    hitPoints: isDead(state) ? 0 : state.hitPointsCurrent ?? hitPoints,
    conditions: [
      for (final condition in state.conditions)
        if (condition.toLowerCase() != deadCondition) condition,
    ],
    timers: state.conditionTimers,
  );

  /// `7/11 hit points · prone`, `dead` or `gone`.
  String get status => hitPoints == 0
      ? 'dead'
      : left
      ? broke ?? 'gone'
      : ['$hitPoints/$maximum hit points', ...conditions].join(' · ');
}

/// A fight, as a turn left it or will start with.
class Fight {
  const Fight(
    this.foes, {
    this.quietTurns = 0,
    this.heldBack = 0,
    this.initiative = const {},
    this.allies = const {},
    this.tested = const {},
    this.fired = const {},
  });

  final List<Foe> foes;

  /// The ammunition fired in it, by character name and then by the name of a
  /// piece: half comes back when it ends (#1135).
  final Map<String, Map<String, int>> fired;

  /// The turns since anything changed in it.
  final int quietTurns;

  /// The turns since anyone attacked a foe.
  final int heldBack;

  /// The characters' initiative, by name, the player character first.
  final Map<String, int> initiative;

  /// The companions who are in it, by name (#1117): those who have attacked a
  /// foe, or whom the story has had one attack. Who else is in the scene is
  /// not tracked.
  final Set<String> allies;

  /// The turns of the fight its side has already tested its nerve for:
  /// [halved] and [leaderless].
  final Set<String> tested;
  static const halved = 'half';
  static const leaderless = 'leader';

  List<Foe> get standing => [
    for (final foe in foes)
      if (foe.standing) foe,
  ];
}

/// [fight] with initiative rolled for those who have none yet: each of
/// [characters], by name with their bonus, and each kind of foe once, so that
/// identical creatures share it (SRD 5.2.1). Surprise is not tracked.
Fight rollInitiative(
  Fight fight,
  Map<String, int> characters, {
  required String turnId,
}) {
  int roll(String who, int bonus) =>
      PyRandom(checkSeed('$turnId:initiative:$who')).randint(1, 20) + bonus;
  String kind(Foe foe) => foe.like ?? _base(foe.name);
  final kinds = {
    for (final foe in fight.foes)
      if (foe.initiative != null) kind(foe): foe.initiative!,
  };
  return Fight(
    [
      for (final foe in fight.foes)
        foe.initiative != null || !foe.standing
            ? foe
            : foe.copyWith(
                initiative: kinds.putIfAbsent(
                  kind(foe),
                  () => roll(kind(foe), foe.initiativeBonus),
                ),
              ),
    ],
    quietTurns: fight.quietTurns,
    heldBack: fight.heldBack,
    allies: fight.allies,
    tested: fight.tested,
    fired: fight.fired,
    initiative: {
      ...fight.initiative,
      for (final MapEntry(:key, :value) in characters.entries)
        if (!fight.initiative.containsKey(key)) key: roll(key, value),
    },
  );
}

/// The order of [fight] as the player is shown it, or null before anyone has
/// rolled. A tie goes to the characters, the player character first.
String? initiativeLine(Fight fight) {
  final order = [
    for (final MapEntry(:key, :value) in fight.initiative.entries) (key, value),
    for (final foe in fight.standing)
      if (foe.initiative case final rolled?) (foe.name, rolled),
  ];
  if (order.isEmpty) return null;
  final places = [for (var i = 0; i < order.length; i++) i]
    ..sort((a, b) {
      final higher = order[b].$2.compareTo(order[a].$2);
      return higher != 0 ? higher : a.compareTo(b);
    });
  return 'Initiative: ${[for (final i in places) '${order[i].$1} ${order[i].$2}'].join(', ')}.';
}

/// Whether [name] is a trap's, such as `Poison Dart Trap 2` or `darts from
/// the wall`, and not a creature's (#1237). Only what the name is about
/// counts: not a goblin in a trap, nor a trapper.
bool isTrapName(String name) => _trap.hasMatch(
  pyStrip(name.toLowerCase().split(_aside).first)
      .replaceFirst(RegExp(r'\s+\d+$'), ''),
);

/// What follows the thing a name is about.
final _aside = RegExp(
  r'\s*\(|\s(?:in|on|by|at|from|near|of|behind|beside|under|with)\s',
);
final _trap = RegExp(
  r'\b(?:traps?|trip ?wires?|pitfalls?|deadfalls?|pressure plates?|darts|spikes)$',
);

/// The fight under way after the turns [existing], oldest first, or null
/// when there is none. Only the last turn counts: a fight is kept on every
/// turn it lasts. A trap an earlier build kept as a foe is left out (#1237).
Fight? savedFight(List<Map<String, dynamic>> existing) {
  final payload = existing.isEmpty ? null : _payload(existing.last['outcomes']);
  if (payload == null || payload['ended'] != null) return null;
  final saved = payload['foes'];
  final foes = saved is List
      ? [
          for (final foe in saved.map(Foe.read).nonNulls)
            if (!isTrapName(foe.name)) foe,
        ]
      : const <Foe>[];
  final quiet = payload['quiet_turns'];
  final heldBack = payload['held_back'];
  final order = payload['initiative'];
  final allies = payload['allies'];
  final tested = payload['tested'];
  final fired = payload['fired'];
  final fight = Fight(
    foes,
    fired: {
      if (fired is Map)
        for (final MapEntry(:key, :value) in fired.entries)
          if (key is String && value is Map)
            key: {
              for (final MapEntry(key: name, value: count) in value.entries)
                if (name is String && count is int && count > 0) name: count,
            },
    },
    allies: {if (allies is List) ...allies.whereType<String>()},
    tested: {if (tested is List) ...tested.whereType<String>()},
    initiative: {
      if (order is Map)
        for (final MapEntry(:key, :value) in order.entries)
          if (key is String && value is int) key: value,
    },
    quietTurns: quiet is int && quiet > 0 ? quiet : 0,
    heldBack: heldBack is int && heldBack > 0 ? heldBack : 0,
  );
  return fight.standing.isEmpty ? null : fight;
}

/// Everyone who has fought beside the player character in any of the turns
/// [existing], by name.
Set<String> foughtBeside(List<Map<String, dynamic>> existing) => {
  for (final turn in existing)
    if (_payload(turn['outcomes'])?['allies'] case final List allies)
      ...allies.whereType<String>(),
};

Map<Object?, Object?>? _payload(Object? outcomes) {
  if (outcomes is! List) return null;
  for (final outcome in outcomes) {
    if (outcome is Map &&
        outcome['kind'] == fightOutcomeKind &&
        outcome['payload'] is Map) {
      return outcome['payload'] as Map;
    }
  }
  return null;
}

/// The fight a turn starts with: the one under way after [existing], and the
/// creatures [encounter] brings. Null when there is neither. [taken] are the
/// characters' names, which no foe may have.
/// [joining], the foes the player's action turns on (see `FightPlan`), join
/// it with the numbers of [monsters].
Fight? fightAtStart(
  List<Map<String, dynamic>> existing,
  Encounter? encounter, {
  Iterable<String> taken = const [],
  List<PlannedFoe> joining = const [],
  List<SrdMonster> monsters = const [],
  int? level,
}) {
  final fight = joinFight(
    savedFight(existing),
    joining,
    monsters: monsters,
    taken: taken,
    level: level,
  );
  return encounter == null
      ? fight
      : fightJoinedBy(fight, encounter, taken: taken);
}

/// [fight] with the creatures [encounter] brings, when it is a listed one.
Fight? fightJoinedBy(
  Fight? fight,
  Encounter encounter, {
  Iterable<String> taken = const [],
}) {
  final monster = encounter.monster;
  if (monster == null) return fight;
  final led = _join(
    fight,
    name: monster.name,
    count: encounter.count,
    taken: taken,
    stats: _Stats.of(monster),
  );
  final follower = encounter.follower;
  if (follower == null) return led;
  return _join(
    led,
    name: follower.name,
    count: encounter.followers,
    taken: taken,
    stats: _Stats.of(follower),
  );
}

class _Stats {
  const _Stats(
    this.armorClass,
    this.hitPoints, {
    this.like,
    this.attack,
    this.saves = const [],
    this.defenses = DamageDefenses.none,
    this.special,
    this.initiative = 0,
    this.steady = false,
    this.challenge,
    this.carriesCoin = false,
    this.unholy = false,
  });

  _Stats.of(SrdMonster monster)
    : this(
        monster.armorClass,
        monster.hitPoints,
        like: monster.name,
        attack: monster.attack,
        saves: monster.saves,
        defenses: monster.defenses,
        special: monster.special,
        initiative: monster.initiative,
        steady: _neverBreaks(monster),
        challenge: monster.challenge,
        carriesCoin: coinCarriers.contains(monster.type),
        unholy: const {'fiend', 'undead'}.contains(monster.type),
      );

  final int armorClass;
  final int hitPoints;
  final String? like;
  final String? attack;
  final List<int> saves;
  final DamageDefenses defenses;
  final SaveAttack? special;
  final int initiative;
  final bool steady;
  final double? challenge;
  final bool carriesCoin;
  final bool unholy;
}

/// Constructs and oozes, and the undead and plants with no mind to speak of,
/// by their intelligence save.
bool _neverBreaks(SrdMonster monster) =>
    const {'construct', 'ooze'}.contains(monster.type) ||
    (const {'undead', 'plant'}.contains(monster.type) &&
        (monster.saves.elementAtOrNull(3) ?? 0) <= -2);

/// [fight] with [count] more foes called [name], numbered when there is more
/// than one or the name is taken, and at most [maxFoes] standing.
Fight _join(
  Fight? fight, {
  required String name,
  required int count,
  required Iterable<String> taken,
  required _Stats stats,
}) {
  final foes = [...?fight?.foes];
  final used = {
    ...MechanicalTarget.values,
    for (final other in taken) pyStrip(other).toLowerCase(),
    for (final foe in foes) foe.name.toLowerCase(),
  };
  final room = maxFoes - (fight?.standing.length ?? 0);
  var number = count == 1 && !used.contains(name.toLowerCase()) ? 0 : 1;
  for (var added = 0; added < count && added < room; number++) {
    final called = number == 0 ? name : '$name $number';
    if (!used.add(called.toLowerCase())) continue;
    added++;
    foes.add(
      Foe(
        name: called,
        like: stats.like,
        armorClass: stats.armorClass,
        hitPoints: stats.hitPoints,
        maximum: stats.hitPoints,
        attack: stats.attack,
        saves: stats.saves,
        defenses: stats.defenses,
        special: stats.special,
        initiativeBonus: stats.initiative,
        steady: stats.steady,
        challenge: stats.challenge,
        unholy: stats.unholy,
        carriesCoin: stats.carriesCoin,
      ),
    );
  }
  return Fight(
    foes,
    initiative: fight?.initiative ?? const {},
    allies: fight?.allies ?? const {},
    tested: fight?.tested ?? const {},
    fired: fight?.fired ?? const {},
  );
}

/// The listed creature the story means by [name], or by [like]: the one of
/// either name, or the weakest one whose name has it as a word (`Goblin` is a
/// Goblin Warrior), trying the last word too (`scarred boar`). Null with none.
SrdMonster? monsterCalled(
  String name,
  List<SrdMonster> monsters, {
  String? like,
}) {
  String clean(String text) => pyStrip(text).toLowerCase();
  final wanted = {
    for (final text in [?like, name]) clean(text),
    for (final text in [?like, name]) clean(text).split(' ').last,
  }..remove('');
  for (final word in wanted) {
    SrdMonster? found;
    for (final monster in monsters) {
      final listed = monster.name.toLowerCase();
      if (listed == word) return monster;
      if (' $listed '.contains(' $word ') &&
          !listed.startsWith('swarm of ') &&
          (found == null || monster.challenge < found.challenge)) {
        found = monster;
      }
    }
    if (found != null) return found;
  }
  return null;
}

/// The numbers for a foe the story calls [name] and says is like [like]:
/// those of [monsterCalled]'s creature, or else the middle numbers of the
/// creatures that are an ordinary fight at [level].
_Stats _statsFor(
  String name,
  String? like,
  List<SrdMonster> monsters,
  int level,
) {
  final listed = monsterCalled(name, monsters, like: like);
  if (listed != null) return _Stats.of(listed);
  final most = maxChallenge(0, level);
  final usual = [
    for (final monster in monsters)
      if (monster.challenge <= most && monster.challenge >= most / 2) monster,
  ];
  int middle(int Function(SrdMonster) read) =>
      (usual.map(read).toList()..sort())[usual.length ~/ 2];
  return usual.isEmpty
      ? _Stats(12, 5 + 3 * level)
      : _Stats(middle((m) => m.armorClass), middle((m) => m.hitPoints));
}

/// The turn text for the [fight] under way, or '' for none.
///
/// [rolls] are the attacks the engine rolled this turn, already in the
/// numbers: the narration tells them and adds none.
String fightText(
  Fight? fight, {
  List<String> rolls = const [],
  bool broke = false,
  // The coin found, when this turn's attacks won the fight (#1119).
  String? found,
}) => [
  if (fight != null) _standingText(fight),
  if (rolls.isNotEmpty)
    'This turn\'s attacks, rolled by the engine. They are final, and the numbers above already have them:\n'
        '${[for (final roll in rolls) '- $roll'].join('\n')}\n'
        'Narrate every one of them, in this order and with this result, as part of the action. Add no other attack, hit or wound, and never state a roll or a number.',
  if (broke) 'A foe listed as fleeing or surrendering does so now: tell it. It fights no more.',
  if (found != null)
    'The fight is won, and $found are found on the fallen: tell it. The engine has added them, so propose no "gold_changed" for them.',
].join('\n');

String _standingText(Fight fight) =>
    'The fight under way, kept by the engine:\n'
    '${[for (final foe in fight.foes) foe.standing ? '- ${foe.name}: ${foe.hitPoints} of ${foe.maximum} hit points; armor class ${foe.armorClass}${foe.attack == null ? '' : '; attack ${foe.attack}'}${foe.conditions.isEmpty ? '' : '; ${foe.conditions.join(', ')}'}' : '- ${foe.name}: ${foe.status}, out of the fight'].join('\n')}\n'
    'Never state these numbers in the narration.';

/// What [turn]'s proposals to start a fight make of [fight].
({Fight? fight, List<String> appliedIds, List<String> rejected}) startFights(
  Turn turn,
  Fight? fight, {
  required List<SrdMonster> monsters,
  required Iterable<String> taken,
  int? level,
}) {
  var now = fight;
  final rejected = <String>[];
  final applied = applyProposals(
    turn.proposedUpdates,
    accepts: (proposal) =>
        proposal.type == fightProposal &&
        proposal.payload['change'] == 'started',
    cap: 2,
    onRejected: (_, rejection) => rejected.add(rejection.problem),
    apply: (proposal, _) {
      final foes = proposal.payload['foes'];
      if (foes is! List || foes.isEmpty || foes.length > maxGroupSize) {
        throw const ProposalRejection('it lists no foes, or too many');
      }
      final before = now?.foes.length ?? 0;
      now = joinFight(
        now,
        [for (final foe in foes) readFoe(foe)],
        monsters: monsters,
        taken: taken,
        level: level,
      );
      return (now?.foes.length ?? 0) > before;
    },
  );
  return (fight: now, appliedIds: applied, rejected: rejected);
}

/// [fight] with [joining], but for the characters of the campaign ([taken]),
/// who have hit points of their own, those already in it, and traps (#1237).
Fight? joinFight(
  Fight? fight,
  List<PlannedFoe> joining, {
  required List<SrdMonster> monsters,
  required Iterable<String> taken,
  int? level,
}) {
  final names = {for (final name in taken) pyStrip(name).toLowerCase()};
  var now = fight;
  for (final foe in joining) {
    if (isTrapName(foe.name) ||
        names.contains(foe.name.toLowerCase()) ||
        (now?.standing.any((other) => _base(other.name) == _base(foe.name)) ??
            false)) {
      continue;
    }
    now = _join(
      now,
      name: foe.name,
      count: foe.count,
      taken: taken,
      stats: _statsFor(
        foe.name,
        foe.like,
        monsters,
        level ?? defaultEncounterLevel,
      ),
    );
  }
  return now;
}

/// A foe the model names, with what it is like and how many there are.
typedef PlannedFoe = ({String name, String? like, int count});

String _base(String name) =>
    name.toLowerCase().replaceFirst(RegExp(r' \d+$'), '');

/// The foe the model wrote as [foe]. Throws a [ProposalRejection] when it
/// cannot be used.
PlannedFoe readFoe(Object? foe) {
  if (foe is! Map) throw const ProposalRejection('a foe is not an object');
  final name = foe['name'];
  final like = foe['like'];
  final count = foe['count'] ?? 1;
  final called = name is String
      ? pyStrip(name.replaceAll(RegExp(r'\s+'), ' '))
      : '';
  if (called.isEmpty || called.length > maxFoeName) {
    throw const ProposalRejection('a foe has no name, or one too long');
  }
  if (count is! int || count < 1 || count > maxGroupSize) {
    throw const ProposalRejection('a foe\'s count is not in range');
  }
  return (name: called, like: like is String ? like : null, count: count);
}

/// Why a fight ended: fixed words, kept on the turn.
abstract final class FightEnd {
  static const won = 'no foe left';
  static const story = 'the story ended it';
  static const safe = 'the scene is safe';
  static const quiet = 'nothing more happened';
  static const leftBehind = 'the fight was left behind';
}

/// A fight after a turn.
class FightAfter {
  const FightAfter({
    required this.fight,
    this.ended,
    this.appliedIds = const [],
    this.rejected = const [],
    this.summaries = const [],
    this.rolls = const [],
    this.morale = const [],
  });

  final Fight fight;

  /// Why it ended, one of [FightEnd]'s, or null while it goes on.
  final String? ended;
  final List<String> appliedIds;

  /// Why proposals were refused, for logs: fixed words.
  final List<String> rejected;

  /// What the player is told.
  final List<String> summaries;

  /// The attacks the engine rolled this turn, as the player is shown them.
  final List<String> rolls;

  /// The morale rolls, with their numbers, for the director.
  final List<String> morale;

  Map<String, dynamic> get payload => {
    'foes': [for (final foe in fight.foes) foe.json],
    if (fight.initiative.isNotEmpty) 'initiative': fight.initiative,
    if (fight.allies.isNotEmpty) 'allies': [...fight.allies],
    if (fight.tested.isNotEmpty) 'tested': [...fight.tested],
    if (fight.fired.isNotEmpty) 'fired': fight.fired,
    if (morale.isNotEmpty) 'morale': morale,
    if (fight.quietTurns > 0) 'quiet_turns': fight.quietTurns,
    if (fight.heldBack > 0) 'held_back': fight.heldBack,
    'ended': ?ended,
    if (rolls.isNotEmpty) 'rolls': rolls,
  };
}

/// [fight] after [turn], or null when there is none: with what [mechanics]
/// did to its foes, then who left it, then whether it is over.
///
/// [before] is the fight the turns before this one left, for telling the
/// player who has joined. [rolls] are the attacks the engine rolled. [danger] is the scene's score after the turn.
FightAfter? fightAfter(
  Turn turn,
  Fight? fight, {
  required Fight? before,
  MechanicalResult? mechanics,
  double? danger,
  List<String> rolls = const [],
  List<String> morale = const [],
  bool attacked = false,
  bool moved = false,
  bool helpless = false,
}) {
  final rejected = <String>[];
  var foes = [
    for (final foe in fight?.foes ?? const <Foe>[])
      switch (mechanics?.characters[foe.name]) {
        final after? when after.creature => foe.after(after.state),
        _ => foe,
      },
  ];
  final gone = <String>[];
  var over = false;
  final applied = applyProposals(
    turn.proposedUpdates,
    accepts: (proposal) =>
        proposal.type == fightProposal &&
        proposal.payload['change'] != 'started',
    cap: maxFoes,
    onRejected: (_, rejection) => rejected.add(rejection.problem),
    apply: (proposal, _) {
      if (fight == null) {
        throw const ProposalRejection('there is no fight');
      }
      switch (proposal.payload['change']) {
        case 'ended':
          return over = true;
        case 'left':
          final named = proposal.payload['foe'];
          final wanted = named is String ? pyStrip(named).toLowerCase() : '';
          final up = foes.where((foe) => foe.standing);
          final foe =
              up.where((foe) => foe.name.toLowerCase() == wanted).firstOrNull ??
              up.where((foe) => _base(foe.name) == wanted).firstOrNull;
          if (foe == null) {
            throw const ProposalRejection('it names no foe still fighting');
          }
          gone.add(foe.name);
          foes = [
            for (final other in foes)
              identical(other, foe) ? other.copyWith(left: true) : other,
          ];
          return true;
        default:
          throw const ProposalRejection(
            'its change is not one the engine knows',
          );
      }
    },
  );
  if (fight == null) {
    // Nobody to keep; the rolls and refusals still are.
    return rejected.isEmpty && rolls.isEmpty
        ? null
        : FightAfter(fight: const Fight([]), rejected: rejected, rolls: rolls);
  }
  final known = {for (final foe in before?.foes ?? const <Foe>[]) foe.name};
  final joined = [
    for (final foe in foes)
      if (!known.contains(foe.name)) foe.name,
  ];
  final stirred =
      joined.isNotEmpty ||
      rolls.isNotEmpty ||
      applied.isNotEmpty ||
      (mechanics?.changed.isNotEmpty ?? false);
  // Whether anyone took the fight to the foes: by an attack, by the harm the
  // story did one, or by its starting or growing.
  final engaged =
      attacked ||
      joined.isNotEmpty ||
      foes.any((foe) => mechanics?.changed.contains(foe.name) ?? false);
  // A character who is down has not chosen to hold back.
  final heldBack = engaged
      ? 0
      : helpless
      ? fight.heldBack
      : fight.heldBack + 1;
  final after = Fight(
    foes,
    initiative: fight.initiative,
    allies: fight.allies,
    tested: fight.tested,
    fired: fight.fired,
    quietTurns: stirred ? 0 : fight.quietTurns + 1,
    heldBack: heldBack,
  );
  final ended = after.standing.isEmpty
      ? FightEnd.won
      : over
      ? FightEnd.story
      : danger != null && danger <= safeDanger
      ? FightEnd.safe
      : after.quietTurns >= quietTurnsToEnd
      ? FightEnd.quiet
      : !engaged && !helpless && (moved || heldBack >= turnsWithoutAnAttack)
      ? FightEnd.leftBehind
      : null;
  // Told when anyone has just taken a place in the order.
  final placed = {
    for (final foe in before?.foes ?? const <Foe>[])
      if (foe.initiative != null) foe.name,
  };
  final reordered =
      after.standing.any(
        (foe) => foe.initiative != null && !placed.contains(foe.name),
      ) ||
      after.initiative.keys.any(
        (name) => !(before?.initiative.containsKey(name) ?? false),
      );
  return FightAfter(
    fight: after,
    ended: ended,
    rolls: rolls,
    morale: morale,
    appliedIds: applied,
    rejected: rejected,
    summaries: [
      if (joined.isNotEmpty)
        '${before == null ? 'A fight begins' : 'Joining the fight'}: ${joined.join(', ')}.',
      if (reordered && ended == null) ?initiativeLine(after),
      for (final name in gone) '$name leaves the fight.',
      if (ended != null) 'The fight is over.',
    ],
  );
}

/// The attacks rolled in a saved turn's [outcomes], as the player was shown
/// them.
List<String> savedAttackRolls(Object? outcomes) =>
    switch (_payload(outcomes)?['rolls']) {
      final List rolls => rolls.whereType<String>().toList(),
      _ => const [],
    };

/// The fight saved in a turn's [outcomes] in one line, for the director, or
/// null when it has none. A foe that fits no listed creature (#1120) says
/// so: its armor class and hit points are a guess from the level.
String? savedFightLine(Object? outcomes) {
  final payload = _payload(outcomes);
  final foes = payload?['foes'];
  if (foes is! List) return null;
  final read = foes.map(Foe.read).nonNulls;
  if (read.isEmpty) return null;
  final ended = payload!['ended'];
  String told(Foe foe) =>
      '${foe.name}: ${foe.status}'
      '${foe.like == null ? ' (no listed creature fits: numbers guessed)' : ''}';
  final morale = payload['morale'];
  return 'Fight. ${read.map(told).join('; ')}.'
      '${morale is List ? [for (final line in morale) ' $line'].join() : ''}'
      '${ended is String ? ' Over: $ended.' : ''}';
}
