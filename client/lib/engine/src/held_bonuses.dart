/// Dice a character holds from someone else, and Bardic Inspiration, the
/// first to use them (#1086), per the SRD 5.2.1.
///
/// A held bonus is a die with its source, who gave it and when it ends
/// ([HeldBonus]), kept with the character's state in the campaign, so Undo and
/// restore bring it back. The engine gives it, spends the giver's use and
/// rolls it when its holder fails a d20 roll. No model text ever sets its
/// number.
///
/// A bard's uses are a resource of the sheet ([bardicInspirationResource]),
/// spent and restored like any other (#569).
library;

import 'dart:math' as math;

import 'ability_generation.dart';
import 'character_sheet.dart';
import 'check_advantage.dart' show CheckPenalty;
import 'check_decision.dart' show checkSeed;
import 'conditions.dart';
import 'models.dart';
import 'py_random.dart';
import 'rests.dart' show spendResource;
import 'turn_mechanics.dart';

/// The resource key of a bard's uses of Bardic Inspiration.
const bardicInspirationResource = 'bardic_inspiration';

/// The [HeldBonus.source] of a Bardic Inspiration die.
const bardicInspirationSource = 'Bardic Inspiration';

/// The bard level from which a short rest restores the uses (Font of
/// Inspiration).
const fontOfInspirationLevel = 5;

/// The `change` of a `mechanical_change` proposal that ends the bonus a
/// character holds, because an hour or more has passed without a rest.
const bonusEndedChange = 'bonus_ended';

/// The size of the Bardic Inspiration die at [bardLevel].
int bardicInspirationDie(int bardLevel) => bardLevel >= 15
    ? 12
    : bardLevel >= 10
    ? 10
    : bardLevel >= 5
    ? 8
    : 6;

/// [sheet]'s levels as a bard, not its total level; 0 without any.
int bardLevelOf(CharacterSheet? sheet) => [
  for (final entry in sheet?.classes ?? const [])
    if (entry.classKey == 'bard') entry.level as int,
].fold(0, (total, level) => total + level);

/// How many times a bard with [charisma] can give the die between rests: the
/// Charisma modifier, at least once.
int bardicInspirationUses(int charisma) =>
    math.max(1, abilityModifier(charisma));

/// [card], a character card's state, with the Bardic Inspiration uses [sheet]
/// gives, so a card saved before the engine kept them has them too. The same
/// state for a character who is no bard.
MechanicalState withBardicInspiration(
  MechanicalState card,
  CharacterSheet? sheet,
) {
  if (sheet == null || bardLevelOf(sheet) < 1) return card;
  final charisma =
      card.abilityScores?.charisma ?? finalScores(sheet)['charisma'] ?? 10;
  return card.copyWith({
    'resources': {
      ...card.resources,
      bardicInspirationResource: bardicInspirationUses(charisma),
    },
  });
}

/// [state] holding [bonus] as well.
MechanicalState holdBonus(MechanicalState state, HeldBonus bonus) =>
    _withBonuses(state, [...state.heldBonuses, bonus]);

/// [state] without [bonus].
MechanicalState dropBonus(MechanicalState state, HeldBonus bonus) {
  final left = [...state.heldBonuses];
  final at = left.indexWhere((held) => held.source == bonus.source);
  if (at >= 0) left.removeAt(at);
  return _withBonuses(state, left);
}

/// [state] an hour later: the bonuses that last at most an hour are gone.
MechanicalState endHourBonuses(MechanicalState state) => _withBonuses(state, [
  for (final bonus in state.heldBonuses)
    if (bonus.ends != BonusEnd.hour) bonus,
]);

MechanicalState _withBonuses(MechanicalState state, List<HeldBonus> bonuses) =>
    state.copyWith({
      'held_bonuses': bonuses.isEmpty
          ? null
          : [for (final bonus in bonuses) bonus.json],
    });

/// One use of Bardic Inspiration the model says is made, by name.
typedef PlannedInspiration = ({String by, String to});

/// What the turn's uses of Bardic Inspiration did.
class InspirationResult {
  const InspirationResult({
    required this.characters,
    this.changed = const {},
    this.lines = const [],
    this.given = 0,
  });

  /// Everyone after them, by their key.
  final Map<String, MechanicalCharacter> characters;
  final Set<String> changed;

  /// Each die given or refused, as the player and the narration are told.
  final List<String> lines;
  final int given;
}

/// Gives the dice of [planned] among [characters], by their `MechanicalTarget`
/// or name. [bardLevels] has the bard level of each that has any.
///
/// A bard gives at most one a turn (it takes their Bonus Action), to another
/// character. Each spends one use. It is refused, and spends none, when no use
/// is left, when either is down, or when the other already holds a die. A name
/// that is nobody's, and a giver who is no bard, are passed over.
InspirationResult giveInspiration(
  List<PlannedInspiration> planned,
  Map<String, MechanicalCharacter> characters, {
  required Map<String, int> bardLevels,
}) {
  final now = Map.of(characters);
  final changed = <String>{};
  final lines = <String>[];
  final gave = <String>{};
  var given = 0;
  String? find(String named) {
    final wanted = named.trim().toLowerCase();
    for (final MapEntry(:key, :value) in now.entries) {
      if (!value.creature &&
          (key.toLowerCase() == wanted ||
              value.name.trim().toLowerCase() == wanted)) {
        return key;
      }
    }
    return null;
  }

  for (final plan in planned) {
    final by = find(plan.by);
    final to = find(plan.to);
    if (by == null || to == null || by == to) continue;
    final level = bardLevels[by] ?? 0;
    if (level < 1) continue;
    final bard = now[by]!;
    final other = now[to]!;
    final uses = bard.state.resources[bardicInspirationResource] ?? 0;
    final left = bard.state.remainingResources[bardicInspirationResource] ?? 0;
    final refusal = gave.contains(by)
        ? '${bard.name} can inspire only one creature a turn'
        : !_able(bard.state)
        ? '${bard.name} cannot inspire anyone now'
        : !_awake(other.state)
        ? '${other.name} cannot hear ${bard.name}'
        : _inspiration(other.state) != null
        ? '${other.name} already holds a Bardic Inspiration die'
        : left < 1
        ? '${bard.name} has no Bardic Inspiration left'
        : null;
    if (refusal != null) {
      lines.add('$refusal: ${other.name} gains no die, and no use is spent.');
      continue;
    }
    final die = bardicInspirationDie(level);
    now[by] = bard.withState(
      spendResource(bard.state, bardicInspirationResource, 1),
    );
    now[to] = other.withState(
      holdBonus(
        other.state,
        HeldBonus.validate({
          'source': bardicInspirationSource,
          'die': die,
          'from': bard.name,
          'ends': BonusEnd.hour,
        }),
      ),
    );
    changed.addAll([by, to]);
    gave.add(by);
    given++;
    lines.add(
      '${bard.name} gives ${other.name} a Bardic Inspiration die, a d$die '
      '(${left - 1} of $uses uses left).',
    );
  }
  return InspirationResult(
    characters: now,
    changed: changed,
    lines: lines,
    given: given,
  );
}

HeldBonus? _inspiration(MechanicalState state) => state.heldBonuses
    .where((bonus) => bonus.source == bardicInspirationSource)
    .firstOrNull;

bool _awake(MechanicalState state) =>
    state.hitPointsCurrent != 0 && !_has(state, 'unconscious');

bool _able(MechanicalState state) =>
    _awake(state) && !_has(state, 'incapacitated');

bool _has(MechanicalState state, String key) => state.conditions.any((text) {
  final found = parseCondition(text);
  return found != null &&
      (found.key == key || found.rule.implies.contains(key));
});

/// A held die that was rolled: [state] no longer holds it, and [bonus] is
/// what it adds, as the player is shown it.
typedef RolledBonus = ({MechanicalState state, CheckPenalty bonus});

/// Rolls the die [state] holds, for a d20 roll that failed by [shortBy], or
/// null when there is none. A die whose highest number would still fail is
/// kept. Seeded by the turn and [characterId], so a turn tried again rolls the
/// same.
RolledBonus? rollHeldBonus(
  MechanicalState state, {
  required int shortBy,
  required String turnId,
  required String characterId,
}) {
  final bonus = state.heldBonuses
      .where((bonus) => bonus.die >= shortBy)
      .firstOrNull;
  if (bonus == null || shortBy < 1) return null;
  final rolled = PyRandom(checkSeed('$turnId:bonus:$characterId'))
      .randint(1, bonus.die);
  return (
    state: dropBonus(state, bonus),
    bonus: CheckPenalty('${bonus.source} d${bonus.die}', rolled),
  );
}

/// Added to a check decision's request when a character is a bard: how to say
/// that one gives Bardic Inspiration. [bards] are their names.
String inspirationRequest(List<String> bards) =>
    'Also add to the same JSON object "inspire": [{"by": "<bard>", "to": "<name>"}], only when the action has a bard give someone else Bardic Inspiration, and [] otherwise. '
    'The engine keeps the uses and rolls the die: add it even when you think none are left.\n'
    'Bards: ${bards.join(', ')}.';

/// Added to a player story's check decision request when a companion holds a
/// die or could be given one: the check may be a companion's.
String companionCheckRequest(List<String> companions) =>
    'The check may be a companion\'s: when it is a companion who attempts the uncertain thing, add "character": "<name>" to "check", exactly as written here: ${companions.join(', ')}. '
    'Leave "character" out when the player character attempts it. At most one check is made.';

/// Added to `mechanicsInstructions` when a character is a bard or holds a die.
const heldBonusInstruction =
    'Bardic Inspiration: the engine gives the die, spends the use and rolls the die, all before you narrate, and tells you here. Never add a "resource_spent" for giving it, and never narrate a die given or used, or its number, that is not listed. '
    'A die lasts an hour, and a rest ends it. When an hour or more passes without a rest, add a "mechanical_change" with "change": "bonus_ended" for each character who holds one.';
