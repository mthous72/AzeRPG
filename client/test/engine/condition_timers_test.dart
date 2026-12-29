// The save, source and duration of a condition (#1123).
import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

const env = EngineEnv();

MechanicalState state({List<String> conditions = const []}) =>
    MechanicalState.validate({
      'hit_points_current': 20,
      'hit_points_maximum': 20,
      'conditions': conditions,
    }, env);

MechanicalResult apply(
  Map<String, dynamic> terms, {
  String condition = 'poisoned',
  int bonus = 0,
  int? spellDc,
  String turnId = 't1',
  MechanicalState? before,
}) => applyMechanicalProposals(
  Turn.validate({
    'campaign_id': 'c',
    'player_input': '-',
    'narration': '-',
    'proposed_updates': [
      {
        'type': mechanicalChangeProposal,
        'payload': {
          'character': 'player',
          'change': 'condition_added',
          'condition': condition,
          ...terms,
        },
        'source': 'model',
        'reason': 'the story',
      },
    ],
  }, env),
  {
    'player': MechanicalCharacter(
      characterId: 'ari',
      name: 'Ari',
      state: before ?? state(),
    ),
  },
  env: env,
  saves: ConditionSaves(
    turnId: turnId,
    clock: 1000,
    bonus: (_, _) => bonus,
    spellDc: spellDc == null ? null : (_, _) => spellDc,
  ),
);

MechanicalState after(MechanicalResult result) =>
    result.characters['player']!.state;

({MechanicalState state, List<String> ended})? tick(
  MechanicalState from, {
  String turnId = 't2',
  int clock = 1000,
  bool moved = false,
  int bonus = 0,
}) => tickConditions(
  from,
  name: 'Ari',
  target: 'player',
  turnId: turnId,
  clock: clock,
  moved: moved,
  bonus: (_) => bonus,
);

void main() {
  const poison = {'save': 'constitution', 'difficulty': 'moderate'};

  test('a save keeps the condition off, and a failure puts it on', () {
    final saved = apply(poison, bonus: 30);
    expect(after(saved).conditions, isEmpty);
    expect(saved.outcomes.single.summary, contains('saved: not poisoned'));
    final failed = apply(poison, bonus: -30);
    expect(after(failed).conditions, ['poisoned']);
    expect(failed.outcomes.first.summary, contains('against 13, failed'));
  });

  test('a spell sets its own difficulty', () {
    final result = apply(
      {...poison, 'from': 'Ray of Sickness'},
      bonus: -30,
      spellDc: 15,
    );
    expect(result.outcomes.first.summary, contains('against 15'));
    expect(after(result).conditionTimers.single.from, 'Ray of Sickness');
  });

  test('with no save it is applied as before', () {
    final result = apply(const {}, condition: 'prone');
    expect(after(result).conditions, ['prone']);
    expect(after(result).conditionTimers, isEmpty);
  });

  test('a condition of a minute ends by itself', () {
    var now = after(apply({...poison, 'lasts': 'minute'}, bonus: -30));
    // Not on the turn that put it on.
    expect(tick(now, turnId: 't1'), isNull);
    for (var turn = 0; turn < minuteTurns - 1; turn++) {
      now = tick(now, turnId: 'n$turn')!.state;
      expect(now.conditions, ['poisoned'], reason: 'turn $turn');
    }
    final last = tick(now)!;
    expect(last.state.conditions, isEmpty);
    expect(last.ended, ['Ari is no longer poisoned.']);
  });

  test('the clock ends an hour, and a minute when it moves', () {
    final hour = after(apply({...poison, 'lasts': 'hour'}, bonus: -30));
    expect(tick(hour, clock: 1059), isNull);
    expect(tick(hour, clock: 1060)!.state.conditions, isEmpty);
    final minute = after(apply({...poison, 'lasts': 'minute'}, bonus: -30));
    expect(tick(minute, moved: true)!.state.conditions, isEmpty);
    final removed = after(apply({...poison, 'lasts': 'removed'}, bonus: -30));
    expect(tick(removed, clock: 999999, moved: true), isNull);
  });

  test('a stable character comes round after 1d4 hours (#1332)', () {
    final down = MechanicalState.validate({
      'hit_points_current': 0,
      'hit_points_maximum': 10,
      'conditions': ['unconscious', 'stable'],
    }, const EngineEnv());
    final lying = timeStable(down, target: 'player', turnId: 't1', clock: 100)!;
    final until = lying.conditionTimers.single.until!;
    expect(until - 100, isIn([60, 120, 180, 240]));
    expect(
      timeStable(lying, target: 'player', turnId: 't2', clock: 100),
      isNull,
    );
    expect(tick(lying, clock: until - 1), isNull);
    final up = tick(lying, clock: until)!;
    expect(up.state.hitPointsCurrent, 1);
    expect(up.state.conditions, isEmpty);
    expect(up.state.conditionTimers, isEmpty);
    expect(up.ended, ['Ari comes round with 1 hit point.']);
  });

  test('a repeat save ends it', () {
    final held = after(apply({...poison, 'repeats': true}, bonus: -30));
    expect(tick(held, bonus: -30), isNull);
    final over = tick(held, bonus: 30)!;
    expect(over.state.conditions, isEmpty);
    expect(over.ended.single, contains('Constitution save'));
  });

  test('a fight ending ends what lasts a minute', () {
    final minute = after(apply({...poison, 'lasts': 'minute'}, bonus: -30));
    expect(endFightConditions(minute, name: 'Ari')!.state.conditions, isEmpty);
  });

  test('who charmed or holds a character is kept', () {
    final charmed = after(apply({'from': 'Vampire 1'}, condition: 'charmed'));
    expect(isCharmedBy(charmed, 'Vampire 2'), isTrue);
    expect(isCharmedBy(charmed, 'Wolf'), isFalse);
    final grappled = after(apply({'from': 'Ogre'}, condition: 'grappled'));
    expect(isGrappledAwayFrom(grappled, 'Ogre'), isFalse);
    expect(isGrappledAwayFrom(grappled, 'Wolf'), isTrue);
  });
}
