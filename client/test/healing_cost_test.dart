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
      heal: (using, from, caster, index, {paidLevel}) {
        final cost = paidLevel != null || caster == null
            ? HealingCost.none
            : healingCost(using, caster, by);
        return (
          amount: rollHealing(
            using,
            seed: index,
            by: by,
            rules: rules,
            slotLevel: paidLevel ?? cost.slotLevel,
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
}
