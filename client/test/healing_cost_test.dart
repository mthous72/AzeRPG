// Healing costs what the rules say (#1124): a spell takes a slot the caster
// has, a potion is used up, and Second Wind needs fighter levels.
import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'engine/srd_support.dart' as srd;

const _env = EngineEnv();

void main() {
  final rules = srd.loadSrdRules();

  MechanicalCharacter character(
    String name, {
    List<String> inventory = const [],
    Map<String, int> resources = const {},
    bool sheet = true,
  }) => MechanicalCharacter(
    characterId: name,
    name: name,
    sheet: sheet ? 'a sheet' : null,
    state: MechanicalState.validate({
      'hit_points_current': 1,
      'hit_points_maximum': 900,
      'inventory': inventory,
      'resources': resources,
    }, _env),
  );

  FighterSheet cleric([List<String> spells = const ['cure-wounds']]) =>
      FighterSheet(
        sheet: srd.sheet(
          cls: 'cleric',
          spells: [for (final key in spells) srd.spell(key)],
        ),
      );

  Map<String, dynamic> heal(String using, {String to = 'player'}) => {
    'character': to,
    'change': 'healing',
    'with': using,
    'by': 'player',
  };

  MechanicalResult apply(
    List<Map<String, dynamic>> updates,
    MechanicalCharacter player,
    FighterSheet by, {
    MechanicalCharacter? npc,
  }) => applyMechanicalProposals(
    Turn.validate({
      'campaign_id': 'c',
      'player_input': 'x',
      'narration': 'y',
      'proposed_updates': [
        for (final payload in updates)
          {
            'type': mechanicalChangeProposal,
            'payload': payload,
            'reason': 'r',
            'source': 'model',
          },
      ],
    }, _env),
    {MechanicalTarget.player: player, MechanicalTarget.npc: ?npc},
    env: _env,
    harm: RolledHarm(
      roll: (severity, index) => 1,
      heal: (using, from, caster, index, {paidLevel, size, missing = 0}) {
        final cost = paidLevel != null || caster == null
            ? HealingCost.none
            : healingCost(using, caster, by, size: size, missing: missing);
        return (
          amount:
              cost.amount ??
              rollHealing(
                using,
                seed: index,
                by: by,
                rules: rules,
                slotLevel: paidLevel ?? cost.slotLevel,
                size: size,
              ),
          cost: cost,
        );
      },
    ),
  );

  int slots(MechanicalResult result, [int level = 1]) =>
      result
          .characters[MechanicalTarget.player]!
          .state
          .remainingResources['spell_slots_$level'] ??
      0;

  List<String> carried(MechanicalResult result) =>
      result.characters[MechanicalTarget.player]!.state.inventory;

  test('a healing spell spends a slot, once however many it heals', () {
    final result = apply(
      [heal('Cure Wounds'), heal('Cure Wounds', to: 'npc')],
      character('Ari', resources: {'spell_slots_1': 3}),
      cleric(),
      npc: character('Brann'),
    );
    expect(result.rejected, isEmpty);
    expect(result.appliedIds, hasLength(2));
    expect(slots(result), 2);
    expect(
      result.outcomes.map((o) => o.summary),
      contains('Ari spends a level 1 spell slot.'),
    );
  });

  test('a healing spell with no slot left is refused', () {
    final result = apply([heal('Cure Wounds')], character('Ari'), cleric());
    expect(result.rejected.single.problem, 'no spell slot is left for it');
    expect(
      result.characters[MechanicalTarget.player]!.state.hitPointsCurrent,
      1,
    );
  });

  test('a healing spell that is not on the sheet is refused', () {
    final result = apply(
      [heal('Healing Word')],
      character('Ari', resources: {'spell_slots_1': 1}),
      cleric(),
    );
    expect(
      result.rejected.single.problem,
      'the caster does not have that spell',
    );
    expect(slots(result), 1);
  });

  test('a higher slot rolls more dice', () {
    final result = apply(
      [heal('Cure Wounds')],
      character('Ari', resources: {'spell_slots_3': 1}),
      cleric(),
    );
    expect(slots(result, 3), 0);
    // Six d8 and the Wisdom modifier, 0 without stats.
    expect(
      result.characters[MechanicalTarget.player]!.state.hitPointsCurrent! - 1,
      inInclusiveRange(6, 48),
    );
  });

  test("the model's own spending of the same slot is passed over", () {
    final result = apply(
      [
        {
          'character': 'player',
          'change': resourceSpentChange,
          'resource': 'spell_slots_1',
          'amount': 1,
        },
        heal('Cure Wounds'),
      ],
      character('Ari', resources: {'spell_slots_1': 3}),
      cleric(),
    );
    expect(result.rejected, isEmpty);
    expect(slots(result), 2);
  });

  test('a potion is used up, and only once', () {
    final result = apply(
      [
        {
          'character': 'player',
          'change': itemUsedChange,
          'item': 'Potion of Healing',
        },
        heal('healing potion'),
      ],
      character('Ari', inventory: ['Potion of Healing (x2)']),
      const FighterSheet(),
    );
    expect(result.rejected, isEmpty);
    expect(carried(result), ['Potion of Healing']);
    expect(
      result.outcomes.map((o) => o.summary),
      contains('Ari uses Potion of Healing.'),
    );
  });

  test('a potion that is not carried is refused', () {
    final result = apply(
      [heal('Potion of Healing')],
      character('Ari', inventory: ['Rope']),
      cleric(),
    );
    expect(
      result.rejected.single.problem,
      'the character does not have that potion',
    );
  });

  test('Second Wind needs fighter levels', () {
    final result = apply([heal('Second Wind')], character('Ari'), cleric());
    expect(result.rejected.single.problem, 'only a fighter has Second Wind');
  });

  test('with no sheet, the story gives the spell or potion', () {
    for (final using in ['Cure Wounds', 'Potion of Healing', 'a spring']) {
      final result = apply(
        [heal(using)],
        character('Ari', sheet: false),
        const FighterSheet(),
      );
      expect(result.rejected, isEmpty, reason: using);
      expect(result.appliedIds, hasLength(1), reason: using);
    }
  });

  Map<String, dynamic> world({String? using, String? size}) => {
    'character': 'player',
    'change': 'healing',
    'with': ?using,
    'size': ?size,
  };

  int hitPoints(MechanicalResult result) =>
      result.characters[MechanicalTarget.player]!.state.hitPointsCurrent!;

  FighterSheet of(String cls, int level) => FighterSheet(
    sheet: srd.sheet(cls: cls, level: level),
  );

  test('healing that names nothing is refused for a sheet', () {
    for (final update in [world(), world(using: 'a warm glow')]) {
      final result = apply([update], character('Ari'), cleric());
      expect(result.rejected.single.problem, unclearHealingProblem);
      expect(hitPoints(result), 1);
    }
  });

  test('healing that names nothing heals one with no sheet', () {
    final result = apply(
      [world()],
      character('Ari', sheet: false),
      const FighterSheet(),
    );
    expect(result.rejected, isEmpty);
    expect(hitPoints(result), greaterThan(1));
  });

  test('the world heals by the size the story gives', () {
    for (final MapEntry(key: size, value: dice) in healingSizes.entries) {
      final result = apply([world(size: size)], character('Ari'), cleric());
      expect(result.rejected, isEmpty, reason: size);
      expect(
        hitPoints(result) - 1,
        inInclusiveRange(
          dice.count + dice.bonus,
          dice.count * dice.size + dice.bonus,
        ),
        reason: size,
      );
    }
  });

  test('Lay on Hands gives what is missing, from the pool', () {
    final result = apply(
      [world(using: 'Lay on Hands')],
      character('Ari', resources: {'lay_on_hands': 15}),
      of('paladin', 2),
    );
    expect(result.rejected, isEmpty);
    expect(hitPoints(result), 16);
    expect(
      result.outcomes.map((o) => o.summary),
      contains('Ari uses 15 of Lay on Hands (0 of 15 left).'),
    );
  });

  test('Lay on Hands needs a paladin and something in the pool', () {
    expect(
      apply(
        [world(using: 'Lay on Hands')],
        character('Ari'),
        of('fighter', 2),
      ).rejected.single.problem,
      'only a paladin has Lay on Hands',
    );
    expect(
      apply(
        [world(using: 'Lay on Hands')],
        character('Ari', resources: {'lay_on_hands': 0}),
        of('paladin', 2),
      ).rejected.single.problem,
      'nothing is left in Lay on Hands',
    );
  });

  test('Divine Spark spends a Channel Divinity use', () {
    final result = apply(
      [world(using: 'Divine Spark')],
      character('Ari', resources: {'channel_divinity': 2}),
      of('cleric', 2),
    );
    expect(result.rejected, isEmpty);
    expect(hitPoints(result), greaterThan(1));
    expect(
      result
          .characters[MechanicalTarget.player]!
          .state
          .remainingResources['channel_divinity'],
      1,
    );
  });

  test('a goodberry gives one hit point', () {
    final result = apply(
      [world(using: 'Goodberry')],
      character('Ari'),
      cleric(),
    );
    expect(hitPoints(result), 2);
  });

  test('the answer to what healed fills in the proposal', () {
    final proposals = [
      {'type': mechanicalChangeProposal, 'updates': world()},
      {'type': mechanicalChangeProposal, 'updates': world()},
    ];
    final asked = unclearHealing(
      proposals,
      {MechanicalTarget.player: character('Ari')},
      {MechanicalTarget.player: cleric()},
    );
    expect(asked.map((one) => one.index), [0, 1]);
    final answered = answeredHealing(proposals, [
      0,
      1,
    ], 'Sure: {"healing": [{"with": "Cure Wounds"}, {"nothing": true}]}');
    expect((answered.single['updates'] as Map)['with'], 'Cure Wounds');
    for (final reply in ['{}', 'no idea', '{"healing": [']) {
      expect(answeredHealing(proposals, [0, 1], reply), proposals);
    }
  });
}
