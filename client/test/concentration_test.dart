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
        [(by: 'ari', spell: 'hold person', on: const <String>[])],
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
        [(by: 'player', spell: 'Guidance', on: const <String>[])],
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
        [(by: 'player', spell: 'Bless', on: const <String>[])],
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
        [(by: 'Ari', spell: 'Bless', on: const <String>[])],
      );
      expect(done.characters['player']!.state.concentration!.spell, 'Bless');
      // The bandit is no foe here, so Bless, naming nobody, is on them too.
      expect(done.characters['Bandit']!.state.conditions, ['blessed']);
      expect(texts(done), [
        'Ari lets Hold Person end.',
        'Bandit is no longer paralyzed.',
        'Ari casts Bless with a level 1 spell slot and concentrates on it.',
        'Ari is blessed.',
        'Bandit is blessed.',
      ]);
    });

    test('letting go ends it', () {
      final done = cast(
        {'player': holding('Ari', 'Bless')},
        [(by: 'Ari', spell: null, on: const <String>[])],
      );
      expect(done.characters['player']!.state.concentration, isNull);
      expect(done.words, ['released']);
    });

    test('letting go and casting another may come as two', () {
      final done = cast(
        {'player': holding('Ari', 'Bless')},
        [
          (by: 'Ari', spell: null, on: const <String>[]),
          (by: 'Ari', spell: 'Hold Person', on: const <String>[]),
        ],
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
        final done = cast(
          {'player': who},
          [(by: 'Ari', spell: planned, on: const <String>[])],
        );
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
        [(by: 'Ari', spell: 'Moonbeam', on: const <String>[])],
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
    expect(
      [for (final cast in plan.casts) '$cast'],
      ['(by: Ari, on: [], spell: Bless)', '(by: Bram, on: [], spell: null)'],
    );
  });

  test('a held spell named on nobody is let go when the action says so', () {
    List<String?> read(String action, [String on = '[]']) => [
      for (final cast in FightPlan.read(
        '{"check": null, "casts": [{"by": "Ari", "spell": "Fly", "on": $on}]}',
        ending: lettingGo(action, ['Fly']),
      )!.casts)
        cast.spell,
    ];
    for (final action in [
      'I stop concentrating and let the spell fade.',
      'I let my spell go and catch my breath.',
      'I let go of Fly.',
      'I drop the spell.',
      'I end my concentration.',
    ]) {
      expect(read(action), [null], reason: action);
    }
    for (final action in [
      'I fly over the wall.',
      'I let Bram go first.',
      'I drop my mace and cast Fly.',
      'I let the spell fade and cast Fly again.',
    ]) {
      expect(read(action), ['Fly'], reason: action);
    }
    expect(read('I let it go.', '["Bram"]'), ['Fly']);
  });

  group('the saves of those a spell is cast on', () {
    SpellSaves saves({int bonus = 0, Map<String, String> kinds = const {}}) =>
        SpellSaves(
          dc: (_, _) => 14,
          bonus: (_, _) => bonus,
          kind: (target) => kinds[target],
        );
    MechanicalCharacter foe(String name, [Map<String, dynamic>? state]) =>
        MechanicalCharacter(
          characterId: name,
          name: name,
          creature: true,
          state: MechanicalState.validate({
            'hit_points_current': 40,
            'hit_points_maximum': 40,
            ...?state,
          }),
        );
    const spells = {
      'player': ['Hold Person', 'Web', 'Suggestion', 'Hideous Laughter'],
    };
    ConcentrationResult at(
      String spell,
      List<String> on, {
      int bonus = -30,
      Map<String, String> kinds = const {},
      List<String> foes = const ['Bandit 1', 'Bandit 2'],
      Map<String, int> slots = const {'spell_slots_2': 2},
    }) => castSpells(
      [(by: 'Ari', spell: spell, on: on)],
      {
        'player': one('Ari', {'resources': slots}),
        'Bram': one('Bram'),
        for (final name in foes) name: foe(name),
      },
      known: spells,
      turnId: 't1',
      clock: 100,
      saves: saves(bonus: bonus, kinds: kinds),
    );
    List<String> held(ConcentrationResult done) => [
      for (final MapEntry(:key, :value) in done.characters.entries)
        if (value.state.conditions.isNotEmpty) key,
    ];

    test('a failed save holds the target, and is told', () {
      final done = at('Hold Person', ['the nearest bandit']);
      expect(held(done), ['Bandit 1']);
      final state = done.characters['Bandit 1']!.state;
      expect(state.conditions, ['paralyzed']);
      final timer = state.conditionTimers.single;
      expect((timer.from, timer.save, timer.dc), ('Hold Person', 'wisdom', 14));
      expect((timer.repeats, timer.turns), (true, minuteTurns));
      expect(done.lines.last.text, contains('failed: paralyzed'));
      expect(done.rolled, {'paralyzed'});
      expect(done.unknown, isFalse);
      expect(done.characters['player']!.state.concentration!.rolled, isTrue);
    });

    test('a spell that holds nobody ends, its slot spent', () {
      final done = at('Hold Person', ['Bandit 2'], bonus: 30);
      expect(held(done), isEmpty);
      expect(done.lines.first.text, contains('level 2 spell slot'));
      expect(done.characters['player']!.state.concentration, isNull);
      expect(done.words, ['cast', 'resisted']);
    });

    test('it can be cast again on another, which frees the first', () {
      final first = at('Hold Person', ['Bandit 1']);
      ConcentrationResult again(List<String> on) => castSpells(
        [(by: 'Ari', spell: 'Hold Person', on: on)],
        first.characters,
        known: spells,
        turnId: 't2',
        clock: 100,
        saves: saves(bonus: -30),
      );
      expect(again(['Bandit 1']).changed, isEmpty);
      final moved = again(['Bandit 2']);
      expect(held(moved), ['Bandit 2']);
      expect(moved.words, ['released', 'cast']);
      expect(
        moved.characters['player']!.state.remainingResources['spell_slots_2'],
        0,
      );
    });

    test('a web stays with nobody in it', () {
      final done = at('Web', ['bandits'], bonus: 30);
      expect(done.characters['player']!.state.concentration!.spell, 'Web');
    });

    test('an area catches all it names, one target only one', () {
      expect(held(at('Web', ['bandits'])), ['Bandit 1', 'Bandit 2']);
      expect(held(at('Hold Person', ['Bandit 1', 'Bandit 2'])), ['Bandit 1']);
      // A level 3 slot holds one more.
      expect(
        held(
          at(
            'Hold Person',
            ['Bandit 1', 'Bandit 2'],
            slots: {'spell_slots_3': 1},
          ),
        ),
        ['Bandit 1', 'Bandit 2'],
      );
    });

    test('never its caster, nor their side while foes stand', () {
      for (final name in ['Bram', 'Ari', 'player', 'somebody else']) {
        final done = at('Hold Person', [name]);
        expect(held(done), isEmpty, reason: name);
        expect(done.unknown, isTrue);
      }
      expect(held(at('Suggestion', ['Bram'], foes: [])), ['Bram']);
    });

    test('with nobody named it is the one foe there is', () {
      expect(held(at('Hold Person', [], foes: ['Thug'])), ['Thug']);
      expect(held(at('Hold Person', [])), isEmpty);
    });

    test('Hold Person does nothing to a beast', () {
      final done = at(
        'Hold Person',
        ['Wolf'],
        foes: ['Wolf'],
        kinds: {'Wolf': 'beast'},
      );
      expect(held(done), isEmpty);
      expect(done.lines[1].text, 'Hold Person has no effect on Wolf.');
    });

    test('damage ends Suggestion, and gives a new save to one laughing', () {
      for (final (spell, bonus, slots, left) in [
        ('Suggestion', -30, {'spell_slots_2': 1}, false),
        ('Hideous Laughter', 30, {'spell_slots_1': 1}, false),
        ('Hideous Laughter', -30, {'spell_slots_1': 1}, true),
        ('Hold Person', 30, {'spell_slots_2': 1}, true),
      ]) {
        final before = at(spell, ['Thug'], foes: ['Thug'], slots: slots);
        expect(held(before), ['Thug'], reason: spell);
        final done = holdSpells(
          before.characters,
          {
            ...before.characters,
            'Thug': hurt(before.characters['Thug']!, [4]),
          },
          bonus: (_) => 0,
          turnId: 't2',
          phase: 'round',
          saves: saves(bonus: bonus),
        );
        expect(held(done).isNotEmpty, left, reason: '$spell $bonus');
        expect(
          done.characters['player']!.state.concentration != null,
          left,
          reason: '$spell $bonus',
        );
      }
    });

    test('it ends when the last it held is free, or falls', () {
      final done = at(
        'Hideous Laughter',
        ['Thug'],
        foes: ['Thug'],
        slots: {'spell_slots_1': 1},
      );
      expect(done.characters['Thug']!.state.conditions, [
        'incapacitated',
        'prone',
      ]);
      expect(releaseSpells(done.characters).changed, isEmpty);
      // Free of the first condition, they are of the other.
      final free = releaseSpells({
        ...done.characters,
        'Thug': done.characters['Thug']!.withState(
          const MechanicalStateEngine().removeCondition(
            done.characters['Thug']!.state,
            'incapacitated',
            source: 'engine',
            reason: 'saved',
          ),
        ),
      });
      expect(held(free), isEmpty);
      expect(free.words, ['over']);
      final fallen = releaseSpells({
        ...done.characters,
        'Thug': hurt(done.characters['Thug']!, [40]),
      });
      expect(fallen.characters['player']!.state.concentration, isNull);
    });

    test('given as an attack it is a cast, and no blow', () {
      FightPlan read(String casts) => FightPlan.read(
        '{"check": null, "attacks": [{"attacker": "Ari", "target": "Thug", '
        '"with": "Hold Person"}, {"attacker": "Bram", "target": "Thug", '
        '"with": "Mace"}], "casts": $casts}',
      )!;
      for (final casts in ['[]', '[{"by": "Ari", "spell": "hold person"}]']) {
        final plan = read(casts);
        expect(plan.attacks.single.using, 'Mace');
        expect(plan.casts.single.on, ['Thug']);
      }
    });

    test('each spell and condition is one the rules know', () {
      for (final MapEntry(:key, :value) in holdingSpells.entries) {
        expect(trackedSpell(key), isNotNull, reason: key);
        for (final condition in value.conditions) {
          // A spell that helps marks its own, as Bane does.
          if (value.helps || value.marks || condition == banedCondition) {
            continue;
          }
          expect(parseCondition(condition)?.key, condition);
        }
      }
    });
  });
}
