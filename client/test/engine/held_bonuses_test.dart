// Bardic Inspiration's uses, die and rests, and the dice characters hold
// (#1086), without a turn.
import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'srd_support.dart';

/// A bard of [level] with a Charisma of [charisma].
CharacterSheet bard({int level = 1, int charisma = 16}) =>
    CharacterSheet.validate(
      sheetJson(
        cls: 'bard',
        subclass: level < 3 ? null : 'college-of-lore',
        level: level,
        base: [8, 14, 13, 10, 12, 15],
        bonuses: {'charisma': charisma - 15},
        method: AbilityMethod.manual,
      ),
    );

CharacterSheet multiclass(int bardLevel, int fighterLevel) =>
    bard().withClasses([
      (
        classKey: 'fighter',
        subclass: fighterLevel < 3 ? null : 'champion',
        level: fighterLevel,
      ),
      (
        classKey: 'bard',
        subclass: bardLevel < 3 ? null : 'college-of-lore',
        level: bardLevel,
      ),
    ]);

MechanicalState stateOf(CharacterSheet sheet) => MechanicalState.validate(
  sheetMechanical(deriveSheet(sheet, loadSrdRules()), const {}),
);

MechanicalState holding({int die = 6}) => holdBonus(
  MechanicalState.validate({'hit_points_current': 5, 'hit_points_maximum': 9}),
  HeldBonus.validate({
    'source': bardicInspirationSource,
    'die': die,
    'from': 'Ari',
    'ends': BonusEnd.hour,
  }),
);

MechanicalCharacter character(
  String name,
  MechanicalState state, {
  Set<String> shortRest = const {},
}) => MechanicalCharacter(
  characterId: name,
  name: name,
  state: state,
  shortRestResources: shortRest,
);

MechanicalResult propose(
  Map<String, dynamic> updates,
  Map<String, MechanicalCharacter> characters,
) => applyMechanicalProposals(
  Turn.validate({
    'id': 'turn-1',
    'campaign_id': 'c',
    'player_input': 'wait',
    'narration': 'Time passes.',
    'proposed_updates': [
      {
        'type': 'mechanical_change',
        'updates': updates,
        'reason': 'The story says so.',
      },
    ],
  }),
  characters,
);

void main() {
  group('uses and die', () {
    test('the die grows at bard levels 5, 10 and 15', () {
      expect(
        [
          for (final level in [1, 4, 5, 9, 10, 14, 15, 20])
            deriveSheet(
              bard(level: level),
              loadSrdRules(),
            ).bardicInspiration!.die,
        ],
        [6, 6, 8, 8, 10, 10, 12, 12],
      );
    });

    test('the uses are the Charisma modifier, at least one', () {
      expect(stateOf(bard()).resources[bardicInspirationResource], 3);
      expect(bardicInspirationUses(10), 1);
      expect(bardicInspirationUses(6), 1);
      expect(bardicInspirationUses(20), 5);
    });

    test('a multiclass character uses the bard level alone', () {
      final stats = deriveSheet(multiclass(4, 6), loadSrdRules());
      expect(stats.level, 10);
      expect(stats.bardicInspiration, (uses: 3, die: 6));
      expect(
        deriveSheet(multiclass(5, 1), loadSrdRules()).bardicInspiration!.die,
        8,
      );
    });

    test('no bard has none, and one who stops being a bard loses them', () {
      final fighter = sheet();
      expect(deriveSheet(fighter, loadSrdRules()).bardicInspiration, isNull);
      expect(
        sheetMechanical(deriveSheet(fighter, loadSrdRules()), {
          'resources': {bardicInspirationResource: 3, 'luck': 1},
        })['resources'],
        {'luck': 1, secondWindResource: 2},
      );
    });

    test('a card saved before the engine kept them has them too', () {
      final old = MechanicalState.validate({
        ...stateOf(bard()).json,
        'resources': {'spell_slots_1': 2},
      });
      expect(withBardicInspiration(old, bard()).resources, {
        'spell_slots_1': 2,
        bardicInspirationResource: 3,
      });
      expect(withBardicInspiration(old, sheet()), same(old));
      expect(withBardicInspiration(old, null), same(old));
    });
  });

  group('rests', () {
    MechanicalResult rest(String change, CharacterSheet sheet) {
      final state = stateOf(sheet).copyWith({
        'resources_spent': {bardicInspirationResource: 2},
      });
      return propose(
        {'character': 'player', 'change': change},
        {
          'player': character(
            'Ari',
            state,
            shortRest: shortRestResourcesOf(
              sheet.classKey,
              state,
              multiclass: sheet.isMulticlass,
              bardLevel: bardLevelOf(sheet),
            ),
          ),
        },
      );
    }

    int left(MechanicalResult result) => result
        .characters['player']!
        .state
        .remainingResources[bardicInspirationResource]!;

    test('a long rest restores the uses at any level', () {
      expect(left(rest('long_rest', bard())), 3);
    });

    test('a short rest restores them from bard level 5 only', () {
      expect(left(rest('short_rest', bard(level: 4))), 1);
      final five = rest('short_rest', bard(level: 5));
      expect(left(five), 3);
      expect(
        five.outcomes.single.summary,
        'Ari takes a short rest. Bardic Inspiration restored.',
      );
      // Level 10, but only level 4 as a bard.
      expect(left(rest('short_rest', multiclass(4, 6))), 1);
      expect(left(rest('short_rest', multiclass(5, 1))), 3);
    });

    test('a Warlock and bard restores both on a short rest', () {
      final both = {bardicInspirationResource, 'pact_slots_1'};
      final state = MechanicalState.validate({
        'resources': {for (final key in both) key: 2, 'spell_slots_1': 4},
      });
      expect(
        shortRestResourcesOf('bard', state, multiclass: true, bardLevel: 5),
        both,
      );
      expect(shortRestResourcesOf('bard', state, multiclass: true), {
        'pact_slots_1',
      });
    });
  });

  group('giving', () {
    InspirationResult give(
      List<PlannedInspiration> planned, {
      Map<String, int>? spent,
      Map<String, dynamic> ari = const {},
      MechanicalState? teo,
    }) => giveInspiration(
      planned,
      {
        'player': character(
          'Ari',
          stateOf(bard(level: 5)).copyWith({'resources_spent': spent, ...ari}),
        ),
        'npc': character('Edrin', MechanicalState.validate(const {})),
        'Teo': character('Teo', teo ?? MechanicalState.validate(const {})),
      },
      bardLevels: {'player': 5},
    );

    test('spends one use, and the other holds the die', () {
      final result = give([(by: 'Ari', to: 'teo')]);
      expect(result.given, 1);
      expect(result.changed, {'player', 'Teo'});
      expect(result.characters['player']!.state.resourcesSpent, {
        bardicInspirationResource: 1,
      });
      expect(
        result.characters['Teo']!.state.heldBonuses.single.words,
        'a Bardic Inspiration d8 from Ari',
      );
      expect(result.lines, [
        'Ari gives Teo a Bardic Inspiration die, a d8 (2 of 3 uses left).',
      ]);
    });

    test('is refused when no use is left', () {
      final result = give(
        [(by: 'player', to: 'Teo')],
        spent: {bardicInspirationResource: 3},
      );
      expect(result.changed, isEmpty);
      expect(result.characters['Teo']!.state.heldBonuses, isEmpty);
      expect(
        result.lines.single,
        startsWith('Ari has no Bardic Inspiration left'),
      );
    });

    test('a second die is refused, and costs nothing', () {
      final result = give([(by: 'Ari', to: 'Teo')], teo: holding());
      expect(result.changed, isEmpty);
      expect(result.characters['Teo']!.state.heldBonuses, hasLength(1));
      expect(result.lines.single, startsWith('Teo already holds'));
    });

    test('only one a turn, never to oneself, and never by who is down', () {
      final two = give([(by: 'Ari', to: 'Teo'), (by: 'Ari', to: 'Edrin')]);
      expect(two.given, 1);
      expect(two.lines.last, startsWith('Ari can inspire only one'));
      expect(give([(by: 'Ari', to: 'player')]).lines, isEmpty);
      expect(give([(by: 'Teo', to: 'Ari')]).lines, isEmpty);
      expect(give([(by: 'Ari', to: 'Nobody')]).lines, isEmpty);
      final down = give(
        [(by: 'Ari', to: 'Teo')],
        ari: {'hit_points_current': 0},
      );
      expect(down.given, 0);
      expect(
        give([
          (by: 'Ari', to: 'Teo'),
        ], teo: MechanicalState.validate({'hit_points_current': 0})).given,
        0,
      );
    });
  });

  group('the held die', () {
    test('is rolled once, by the engine, the same for the same turn', () {
      final state = holding();
      final first = rollHeldBonus(
        state,
        shortBy: 2,
        turnId: 't',
        characterId: 'teo',
      )!;
      final again = rollHeldBonus(
        state,
        shortBy: 2,
        turnId: 't',
        characterId: 'teo',
      )!;
      expect(first.bonus.amount, again.bonus.amount);
      expect(first.bonus.amount, inInclusiveRange(1, 6));
      expect(first.bonus.reason, 'Bardic Inspiration d6');
      expect(first.state.heldBonuses, isEmpty);
      expect(first.state.json.containsKey('held_bonuses'), isFalse);
    });

    test('is kept when its highest number would not be enough', () {
      RolledBonus? roll(int shortBy) => rollHeldBonus(
        holding(),
        shortBy: shortBy,
        turnId: 't',
        characterId: 'teo',
      );
      expect(roll(6), isNotNull);
      expect(roll(7), isNull);
    });

    test('ends with anyone\'s rest, or when an hour is said to pass', () {
      Map<String, MechanicalCharacter> party() => {
        'player': character(
          'Ari',
          MechanicalState.validate({
            'hit_points_current': 9,
            'hit_points_maximum': 9,
          }),
        ),
        'Teo': character('Teo', holding()),
      };
      for (final updates in [
        {'character': 'player', 'change': 'short_rest'},
        {'character': 'Teo', 'change': 'long_rest'},
        {'character': 'Teo', 'change': bonusEndedChange},
      ]) {
        final result = propose(updates, party());
        expect(result.rejected, isEmpty);
        expect(result.characters['Teo']!.state.heldBonuses, isEmpty);
        expect(result.changed, contains('Teo'));
        expect(
          result.outcomes.first.summary,
          startsWith('Teo no longer holds a Bardic Inspiration d6'),
        );
      }
      // Nothing to end, or a rest that is refused, ends nothing.
      expect(
        propose({
          'character': 'player',
          'change': bonusEndedChange,
        }, party()).changed,
        isEmpty,
      );
      expect(
        propose({
          'character': 'Teo',
          'change': bonusEndedChange,
          'amount': 1,
        }, party()).rejected,
        hasLength(1),
      );
    });

    test('is the story\'s: a card edit keeps it', () {
      final state = campaignMechanicalState(
        card: MechanicalState.validate({'armor_class': 15}),
        story: holding(),
      );
      expect(state.armorClass, 15);
      expect(state.heldBonuses, hasLength(1));
    });

    test('turns a miss or a failed save into a success in a fight', () {
      var hits = 0;
      var saves = 0;
      for (var turn = 0; turn < 60; turn++) {
        FightRound play(MechanicalState teo) => rollRound(
          const FightPlan(
            attacks: [(attacker: 'Teo', target: 'Bo', using: null)],
          ),
          fight: null,
          ready: const {},
          characters: {
            'Teo': character('Teo', teo),
            'Bo': character(
              'Bo',
              MechanicalState.validate({
                'armor_class': 14,
                'hit_points_current': 50,
                'hit_points_maximum': 50,
              }),
            ),
          },
          sheets: const {},
          turnId: 'turn-$turn',
        );
        final plain = play(MechanicalState.validate(const {}));
        final helped = play(holding());
        final left = helped.characters['Teo']!.state.heldBonuses;
        expect(left.length, 1 - helped.bonusesRolled);
        if (helped.bonusesRolled == 0) {
          // Not needed, or not enough: the same dice as without it.
          expect(helped.rolls, plain.rolls);
          continue;
        }
        saves++;
        expect(plain.rolls.single, contains('a miss'));
        expect(helped.rolls.single, contains('(Bardic Inspiration d6)'));
        if (helped.rolls.single.contains('a hit')) hits++;
      }
      expect(saves, greaterThan(0));
      expect(hits, greaterThan(0));
    });
  });
}
