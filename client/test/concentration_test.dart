// Concentration (#1134), per the SRD 5.2.1: who holds a spell, the save when
// they are hurt, and what ends with it.
import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'engine/srd_support.dart';

MechanicalCharacter one(String name, [Map<String, dynamic> state = const {}]) =>
    MechanicalCharacter(
      characterId: name,
      name: name,
      state: MechanicalState.validate({
        'hit_points_current': 40,
        'hit_points_maximum': 40,
        'resources': {'spell_slots_1': 1, 'spell_slots_2': 1},
        ...state,
      }),
    );

MechanicalCharacter holding(
  String name,
  String spell, [
  Map<String, dynamic> more = const {},
]) => one(name, {
  'concentration': {'spell': spell, 'since': 't0', 'turns': 10},
  ...more,
});

/// Paralyzed by [from].
Map<String, dynamic> heldBy(String from, {String since = 't0'}) => {
  'conditions': ['paralyzed'],
  'condition_timers': [
    {'condition': 'paralyzed', 'from': from, 'since': since},
  ],
};

const known = {
  'player': ['Bless', 'Hold Person', 'Guidance', 'Moonbeam', 'Mind Spike'],
};

ConcentrationResult cast(
  Map<String, MechanicalCharacter> who,
  List<PlannedCast> planned, {
  List<PlannedAttack> attacks = const [],
  String? stopped,
}) => castSpells(
  planned,
  who,
  known: known,
  attacks: attacks,
  turnId: 't1',
  clock: 100,
  stopped: stopped,
);

ConcentrationResult hold(
  Map<String, MechanicalCharacter> before,
  Map<String, MechanicalCharacter> after, {
  int bonus = 0,
  String turnId = 't1',
  List<String> over = const [],
}) => holdSpells(
  before,
  after,
  bonus: (_) => bonus,
  turnId: turnId,
  phase: 'round',
  over: over,
);

List<String> texts(ConcentrationResult result) => [
  for (final line in result.lines) line.text,
];

MechanicalCharacter hurt(MechanicalCharacter who, List<int> amounts) =>
    amounts.fold(
      who,
      (now, amount) => now.withState(
        const MechanicalStateEngine().damage(
          now.state,
          amount,
          source: 'engine',
          reason: 'a blow',
        ),
      ),
    );

void main() {
  test('the listed spells are the SRD\'s, at their levels', () {
    final spells = loadSrdRules().spells;
    expect(concentrationSpells, hasLength(133));
    for (final one in concentrationSpells) {
      final listed = spells.where((spell) => spell.name == one.name);
      expect(listed.single.level, one.level, reason: one.name);
    }
  });

  group('casting', () {
    test('spends the lowest slot that fits and holds the spell', () {
      final done = cast(
        {'player': one('Ari')},
        [(by: 'ari', spell: 'hold person')],
      );
      final state = done.characters['player']!.state;
      expect(state.concentration!.spell, 'Hold Person');
      expect(state.concentration!.turns, minuteTurns);
      expect(state.remainingResources, {
        'spell_slots_1': 1,
        'spell_slots_2': 0,
      });
      expect(done.casters, {'player'});
      expect(texts(done), [
        'Ari casts Hold Person with a level 2 spell slot and concentrates on '
            'it.',
      ]);
      expect(MechanicalState.validate(state.json).concentration!.since, 't1');
    });

    test('a cantrip needs no slot', () {
      final done = cast(
        {'player': one('Ari')},
        [(by: 'player', spell: 'Guidance')],
      );
      expect(done.casters, isEmpty);
      expect(done.characters['player']!.state.resourcesSpent, isEmpty);
      expect(texts(done).single, 'Ari casts Guidance and concentrates on it.');
    });

    test('with no slot left it is refused, and the held one stays', () {
      final done = cast(
        {
          'player': holding('Ari', 'Guidance', {'resources': <String, int>{}}),
        },
        [(by: 'player', spell: 'Bless')],
      );
      expect(done.characters['player']!.state.concentration!.spell, 'Guidance');
      expect(texts(done).single, contains('has no spell slot left for Bless'));
      expect(done.words, ['refused']);
      expect(done.casters, {'player'});
    });

    test('a second spell ends the first, and what it did', () {
      final done = cast(
        {
          'player': holding('Ari', 'Hold Person'),
          'Bandit': one('Bandit', heldBy('Hold Person')),
        },
        [(by: 'Ari', spell: 'Bless')],
      );
      expect(done.characters['player']!.state.concentration!.spell, 'Bless');
      expect(done.characters['Bandit']!.state.conditions, isEmpty);
      expect(done.characters['Bandit']!.state.conditionTimers, isEmpty);
      expect(texts(done), [
        'Ari lets Hold Person end.',
        'Bandit is no longer paralyzed.',
        'Ari casts Bless with a level 1 spell slot and concentrates on it.',
      ]);
    });

    test('letting go ends it', () {
      final done = cast(
        {'player': holding('Ari', 'Bless')},
        [(by: 'Ari', spell: null)],
      );
      expect(done.characters['player']!.state.concentration, isNull);
      expect(done.words, ['released']);
    });

    test('letting go and casting another may come as two', () {
      final done = cast(
        {'player': holding('Ari', 'Bless')},
        [(by: 'Ari', spell: null), (by: 'Ari', spell: 'Hold Person')],
      );
      expect(
        done.characters['player']!.state.concentration!.spell,
        'Hold Person',
      );
      expect(done.words, ['released', 'cast']);
    });

    for (final (name, who, planned) in [
      ('unknown to them', one('Ari'), 'Haste'),
      ('that needs no concentration', one('Ari'), 'Fireball'),
      ('already held', holding('Ari', 'Bless'), 'Bless'),
      ('of one who is down', one('Ari', {'hit_points_current': 0}), 'Bless'),
      (
        'of one who is stunned',
        one('Ari', {
          'conditions': ['stunned'],
        }),
        'Bless',
      ),
    ]) {
      test('a spell $name changes nothing', () {
        final done = cast({'player': who}, [(by: 'Ari', spell: planned)]);
        expect(done.changed, isEmpty);
        expect(done.lines, isEmpty);
      });
    }

    const PlannedAttack moonbeam = (
      attacker: 'Ari',
      target: 'Wolf',
      using: 'Moonbeam',
    );
    test('an attack with such a spell casts it, once', () {
      final done = cast(
        {'player': one('Ari')},
        [(by: 'Ari', spell: 'Moonbeam')],
        attacks: [moonbeam],
      );
      final state = done.characters['player']!.state;
      expect(state.concentration!.spell, 'Moonbeam');
      expect(state.remainingResources['spell_slots_2'], 0);
      expect(strikesFree(state, 'moonbeam'), isTrue);
      expect(strikesFree(state, 'fireball'), isFalse);
    });

    test('Mind Spike strikes once, so the attack spends each slot', () {
      final done = cast(
        {'player': one('Ari')},
        const [],
        attacks: [(attacker: 'Ari', target: 'Wolf', using: 'Mind Spike')],
      );
      final state = done.characters['player']!.state;
      expect(state.concentration!.spell, 'Mind Spike');
      expect(state.resourcesSpent, isEmpty);
      expect(strikesFree(state, 'Mind Spike'), isFalse);
    });

    test('one who failed the check it needed casts nothing', () {
      final done = cast(
        {'player': one('Ari')},
        const [],
        attacks: [moonbeam],
        stopped: 'player',
      );
      expect(done.changed, isEmpty);
    });
  });

  group('harm', () {
    final ari = holding('Ari', 'Hold Person');

    test('each blow is a save against 10, or half of a big one', () {
      final done = hold(
        {'player': ari},
        {
          'player': hurt(ari, [5, 30]),
        },
        bonus: 30,
      );
      expect(done.characters['player']!.state.concentration, isNotNull);
      expect(done.words, ['kept', 'kept']);
      expect(texts(done).first, contains('against 10)'));
      expect(texts(done).last, contains('against 15)'));
    });

    test('the target number stops at 30', () {
      final tough = holding('Ari', 'Bless', {
        'hit_points_current': 300,
        'hit_points_maximum': 300,
      });
      final done = hold(
        {'player': tough},
        {
          'player': hurt(tough, [200]),
        },
        bonus: 40,
      );
      expect(texts(done).single, contains('against 30)'));
    });

    test('a failed save ends the spell and what it did, once', () {
      final bandit = one('Bandit', heldBy('Hold Person'));
      final done = hold(
        {'player': ari, 'Bandit': bandit},
        {
          'player': hurt(ari, [5, 5]),
          'Bandit': bandit,
        },
        bonus: -30,
      );
      expect(done.characters['player']!.state.concentration, isNull);
      expect(done.characters['Bandit']!.state.conditions, isEmpty);
      expect(done.words, ['broken']);
      expect(done.ended, ['Hold Person']);
      expect(texts(done).first, startsWith('Ari loses concentration, and '));
    });

    test('a blow only temporary hit points take still counts', () {
      final shielded = holding('Ari', 'Bless', {'temporary_hit_points': 9});
      expect(damageSince(shielded.state, hurt(shielded, [4]).state), [4]);
    });

    test('damage is found when the old records are dropped', () {
      final old = hurt(
        holding('Ari', 'Bless', {
          'hit_points_current': 500,
          'hit_points_maximum': 500,
        }),
        [for (var i = 0; i < maxAuditHistory; i++) 1],
      );
      expect(damageSince(old.state, hurt(old, [7, 8]).state), [7, 8]);
      expect(damageSince(old.state, old.state), isEmpty);
    });

    test('one who falls loses it with no roll', () {
      final done = hold(
        {'player': ari},
        {
          'player': hurt(ari, [40]),
        },
        bonus: 30,
      );
      expect(done.characters['player']!.state.concentration, isNull);
      expect(texts(done).single, contains('can no longer concentrate'));
    });

    test('so does one who is paralyzed', () {
      final done = hold(
        {'player': ari},
        {'player': holding('Ari', 'Bless', heldBy('Ghoul'))},
      );
      expect(done.words, ['broken']);
      // The ghoul's doing stays.
      expect(done.characters['player']!.state.conditions, ['paralyzed']);
    });

    test('another caster\'s spell of that name goes on', () {
      final bandit = one('Bandit', heldBy('Hold Person'));
      final everyone = {
        'player': ari,
        'Bram': holding('Bram', 'Hold Person'),
        'Bandit': bandit,
      };
      final done = hold(everyone, {
        ...everyone,
        'player': hurt(ari, [5]),
      }, bonus: -30);
      expect(done.characters['Bandit']!.state.conditions, ['paralyzed']);
    });

    test('named by its caster, only what came with the spell ends', () {
      for (final (since, left) in [
        ('t0', isEmpty),
        ('earlier', ['paralyzed']),
      ]) {
        final done = hold(
          {'player': ari},
          {
            'player': hurt(ari, [5]),
            'Bandit': one('Bandit', heldBy('Ari', since: since)),
          },
          bonus: -30,
        );
        expect(done.characters['Bandit']!.state.conditions, left);
      }
    });

    test('a spell that ended before the story puts nothing on', () {
      final done = hold(
        const {},
        {'Bandit': one('Bandit', heldBy('Hold Person', since: 't1'))},
        over: ['Hold Person'],
      );
      expect(done.characters['Bandit']!.state.conditions, isEmpty);
    });
  });

  group('time', () {
    ConcentrationResult tick(
      Map<String, dynamic> held, {
      bool moved = false,
      bool fightEnded = false,
      int clock = 100,
    }) => tickSpells(
      {
        'player': one('Ari', {
          'concentration': {'spell': 'Bless', ...held},
        }),
      },
      turnId: 't1',
      clock: clock,
      moved: moved,
      fightEnded: fightEnded,
    );
    Concentration? after(ConcentrationResult result) =>
        result.characters['player']!.state.concentration;

    test('a spell of a minute runs down by turns', () {
      expect(after(tick({'since': 't0', 'turns': 3}))!.turns, 2);
      expect(after(tick({'since': 't0', 'turns': 1})), isNull);
      expect(after(tick({'since': 't1', 'turns': 10}, moved: true))!.turns, 10);
      expect(after(tick({'since': 't0', 'turns': 9}, moved: true)), isNull);
      expect(
        after(tick({'since': 't1', 'turns': 9}, fightEnded: true)),
        isNull,
      );
    });

    test('a longer one ends by the clock', () {
      expect(after(tick({'until': 101}, fightEnded: true)), isNotNull);
      expect(after(tick({'until': 100})), isNull);
    });
  });

  test('in a fight, only an action that speaks of magic is asked about', () {
    const spells = ['Bless', 'Hold Person', 'Fly', "Hunter's Mark", 'Moonbeam'];
    for (final said in [
      'I cast it on him!',
      'Bram, give us your blessing.',
      'I hold that person where they stand.',
      "HUNTER'S MARK on the wolf.",
      'I stop concentrating.',
      'I fly up.',
      'I call a beam of moonlight down.',
    ]) {
      expect(speaksOfMagic(said, spells), isTrue, reason: said);
    }
    for (final said in [
      'I vault the table and stab him.',
      'I hold my ground.',
      'I flying-kick the door.',
      '',
    ]) {
      expect(speaksOfMagic(said, spells), isFalse, reason: said);
    }
  });

  test('the reply is read, and only a plain null lets go', () {
    final plan = FightPlan.read(
      '{"check": null, "casts": [{"by": "Ari", "spell": "Bless"}, '
      '{"by": "Bram", "spell": null}, {"by": "Cy"}, {"by": "Di", '
      '"spell": 3}, {"spell": "Bless"}, 4]}',
    )!;
    expect(plan.casts, [
      (by: 'Ari', spell: 'Bless'),
      (by: 'Bram', spell: null),
    ]);
  });
}
