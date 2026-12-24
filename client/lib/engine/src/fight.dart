/// The fight under way (#1081): who the characters are fighting, and what
/// each of them has left.
///
/// A fight starts when the engine brings a listed creature (see
/// `rollEncounter`) or the story model says one breaks out with a `fight`
/// proposal. Its foes are then named in `mechanical_change` proposals like
/// the characters, and go through the same checks. It ends when no foe is
/// left standing, when the model says so, when the scene becomes safe, or
/// after [quietTurnsToEnd] turns in which nothing happened in it.
///
/// It lives only on the turns, as the scene's danger does: each turn of a
/// fight keeps the foes as it left them, so Undo and restore bring back the
/// ones before. A device-only feature (ADR-009), so it has no parity
/// fixtures.
library;

import 'death_saves.dart' show deadCondition, isDead;
import 'models.dart';
import 'proposal_applier.dart';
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

/// The longest name a proposal may give a foe.
const maxFoeName = 60;

/// Added to the engine's instructions: how a fight is kept.
const fightContract =
    'Fights: the engine keeps the hit points of everyone the characters fight. A creature the engine brings is in the fight already. '
    'When a fight breaks out with anyone else who is not a listed character, add:\n'
    '{"type": "$fightProposal", "updates": {"change": "started", "foes": [{"name": "<short name, such as Drow scout>", "like": "<the closest D&D monster, such as Scout>", "count": <1 to $maxGroupSize>}]}, "reason": "<why>"}\n'
    'When one flees, surrenders or stops fighting: "updates": {"change": "left", "foe": "<name as listed>"}. When the whole fight is over before every foe is down: "updates": {"change": "ended"}.\n'
    'When a foe is hurt, healed or gets a condition, add a "mechanical_change" with its name as listed, number included, as "character". One attack hurts one foe. '
    'Damage fits the weapon or spell, and an attack whose check failed does none. A foe hits a character when its attack would beat their armor class. '
    'A foe at 0 hit points is dead: do not narrate a death the engine has not been given the damage for.';

/// One creature or person the characters fight.
class Foe {
  const Foe({
    required this.name,
    required this.armorClass,
    required this.hitPoints,
    required this.maximum,
    this.like,
    this.attack,
    this.conditions = const [],
    this.left = false,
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
  final List<String> conditions;

  /// Whether it fled, gave up or stopped fighting.
  final bool left;

  bool get standing => !left && hitPoints > 0;

  Foe copyWith({int? hitPoints, List<String>? conditions, bool? left}) => Foe(
    name: name,
    like: like,
    armorClass: armorClass,
    hitPoints: hitPoints ?? this.hitPoints,
    maximum: maximum,
    attack: attack,
    conditions: conditions ?? this.conditions,
    left: left ?? this.left,
  );

  Map<String, dynamic> get json => {
    'name': name,
    'like': ?like,
    'armor_class': armorClass,
    'hit_points': hitPoints,
    'hit_points_maximum': maximum,
    'attack': ?attack,
    if (conditions.isNotEmpty) 'conditions': conditions,
    if (left) 'left': true,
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
    return Foe(
      name: name,
      like: like is String ? like : null,
      armorClass: armor,
      hitPoints: now,
      maximum: most,
      attack: attack is String ? attack : null,
      conditions: conditions is List
          ? conditions.whereType<String>().toList()
          : const [],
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
  );

  /// `7/11 hit points · prone`, `dead` or `gone`.
  String get status => hitPoints == 0
      ? 'dead'
      : left
      ? 'gone'
      : ['$hitPoints/$maximum hit points', ...conditions].join(' · ');
}

/// A fight, as a turn left it or will start with.
class Fight {
  const Fight(this.foes, {this.quietTurns = 0});

  final List<Foe> foes;

  /// The turns since anything changed in it.
  final int quietTurns;

  List<Foe> get standing => [
    for (final foe in foes)
      if (foe.standing) foe,
  ];
}

/// The fight under way after the turns [existing], oldest first, or null
/// when there is none. Only the last turn counts: a fight is kept on every
/// turn it lasts.
Fight? savedFight(List<Map<String, dynamic>> existing) {
  final payload = existing.isEmpty ? null : _payload(existing.last['outcomes']);
  if (payload == null || payload['ended'] != null) return null;
  final saved = payload['foes'];
  final foes = saved is List
      ? saved.map(Foe.read).nonNulls.toList()
      : const <Foe>[];
  final quiet = payload['quiet_turns'];
  final fight = Fight(foes, quietTurns: quiet is int && quiet > 0 ? quiet : 0);
  return fight.standing.isEmpty ? null : fight;
}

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
Fight? fightAtStart(
  List<Map<String, dynamic>> existing,
  Encounter? encounter, {
  Iterable<String> taken = const [],
}) {
  final fight = savedFight(existing);
  final monster = encounter?.monster;
  if (monster == null) return fight;
  return _join(
    fight,
    name: monster.name,
    count: encounter!.count,
    taken: taken,
    stats: _Stats.of(monster),
  );
}

class _Stats {
  const _Stats(this.armorClass, this.hitPoints, {this.like, this.attack});

  _Stats.of(SrdMonster monster)
    : this(
        monster.armorClass,
        monster.hitPoints,
        like: monster.name,
        attack: monster.attack,
      );

  final int armorClass;
  final int hitPoints;
  final String? like;
  final String? attack;
}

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
      ),
    );
  }
  return Fight(foes);
}

/// The numbers for a foe the story calls [name] and says is like [like]:
/// those of the listed creature of either name, or of the weakest one whose
/// name has it as a word (`Goblin` is a Goblin Warrior), trying the last word
/// too (`scarred boar`). With none, the middle numbers of the creatures that
/// are an ordinary fight at [level].
_Stats _statsFor(
  String name,
  String? like,
  List<SrdMonster> monsters,
  int level,
) {
  String clean(String text) => pyStrip(text).toLowerCase();
  final wanted = {
    for (final text in [?like, name]) clean(text),
    for (final text in [?like, name]) clean(text).split(' ').last,
  }..remove('');
  for (final word in wanted) {
    SrdMonster? found;
    for (final monster in monsters) {
      final listed = monster.name.toLowerCase();
      if (listed == word) return _Stats.of(monster);
      if (' $listed '.contains(' $word ') &&
          !listed.startsWith('swarm of ') &&
          (found == null || monster.challenge < found.challenge)) {
        found = monster;
      }
    }
    if (found != null) return _Stats.of(found);
  }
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
String fightText(Fight? fight) => fight == null
    ? ''
    : 'The fight under way, kept by the engine:\n'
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
      final read = [for (final foe in foes) _readFoe(foe)];
      final names = {for (final name in taken) pyStrip(name).toLowerCase()};
      var changed = false;
      for (final foe in read) {
        // A character of the campaign has hit points of their own, and one
        // already in the fight has not joined it again.
        if (names.contains(foe.name.toLowerCase())) continue;
        final before = now;
        if (before != null &&
            before.standing.any(
              (other) => _base(other.name) == _base(foe.name),
            )) {
          continue;
        }
        now = _join(
          before,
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
        changed = changed || now!.foes.length > (before?.foes.length ?? 0);
      }
      return changed;
    },
  );
  return (fight: now, appliedIds: applied, rejected: rejected);
}

String _base(String name) =>
    name.toLowerCase().replaceFirst(RegExp(r' \d+$'), '');

({String name, String? like, int count}) _readFoe(Object? foe) {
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
}

/// A fight after a turn.
class FightAfter {
  const FightAfter({
    required this.fight,
    this.ended,
    this.appliedIds = const [],
    this.rejected = const [],
    this.summaries = const [],
  });

  final Fight fight;

  /// Why it ended, one of [FightEnd]'s, or null while it goes on.
  final String? ended;
  final List<String> appliedIds;

  /// Why proposals were refused, for logs: fixed words.
  final List<String> rejected;

  /// What the player is told.
  final List<String> summaries;

  Map<String, dynamic> get payload => {
    'foes': [for (final foe in fight.foes) foe.json],
    if (fight.quietTurns > 0) 'quiet_turns': fight.quietTurns,
    'ended': ?ended,
  };
}

/// [fight] after [turn], or null when there is none: with what [mechanics]
/// did to its foes, then who left it, then whether it is over.
///
/// [before] is the fight the turns before this one left, for telling the
/// player who has joined. [danger] is the scene's score after the turn.
FightAfter? fightAfter(
  Turn turn,
  Fight? fight, {
  required Fight? before,
  MechanicalResult? mechanics,
  double? danger,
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
    // Nothing to keep; the refusals are still reported.
    return rejected.isEmpty
        ? null
        : FightAfter(fight: const Fight([]), rejected: rejected);
  }
  final known = {for (final foe in before?.foes ?? const <Foe>[]) foe.name};
  final joined = [
    for (final foe in foes)
      if (!known.contains(foe.name)) foe.name,
  ];
  final stirred =
      joined.isNotEmpty ||
      applied.isNotEmpty ||
      (mechanics?.changed.isNotEmpty ?? false);
  final after = Fight(foes, quietTurns: stirred ? 0 : fight.quietTurns + 1);
  final ended = after.standing.isEmpty
      ? FightEnd.won
      : over
      ? FightEnd.story
      : danger != null && danger <= safeDanger
      ? FightEnd.safe
      : after.quietTurns >= quietTurnsToEnd
      ? FightEnd.quiet
      : null;
  return FightAfter(
    fight: after,
    ended: ended,
    appliedIds: applied,
    rejected: rejected,
    summaries: [
      if (joined.isNotEmpty)
        '${before == null ? 'A fight begins' : 'Joining the fight'}: ${joined.join(', ')}.',
      for (final name in gone) '$name leaves the fight.',
      if (ended != null) 'The fight is over.',
    ],
  );
}

/// The fight saved in a turn's [outcomes] in one line, for the director, or
/// null when it has none.
String? savedFightLine(Object? outcomes) {
  final payload = _payload(outcomes);
  final foes = payload?['foes'];
  if (foes is! List) return null;
  final read = foes.map(Foe.read).nonNulls;
  if (read.isEmpty) return null;
  final ended = payload!['ended'];
  return 'Fight. ${read.map((foe) => '${foe.name}: ${foe.status}').join('; ')}.'
      '${ended is String ? ' Over: $ended.' : ''}';
}
