// The player picks what they use before sending (#1317): what the menu lists,
// what using it does, and what the story may not say again.
import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/screens/widgets/play/use_menu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'engine/srd_support.dart' as srd;

const _env = EngineEnv();

void main() {
  MechanicalCharacter ari({
    List<String> inventory = const [],
    Map<String, int> resources = const {},
    int hitPoints = 1,
  }) => MechanicalCharacter(
    characterId: 'ari',
    name: 'Ari',
    sheet: 'a sheet',
    state: MechanicalState.validate({
      'hit_points_current': hitPoints,
      'hit_points_maximum': 40,
      'inventory': inventory,
      'resources': resources,
    }, _env),
  );

  FighterSheet sheet(String cls, {List<String> spells = const []}) =>
      FighterSheet(
        sheet: srd.sheet(
          cls: cls,
          level: 2,
          spells: [for (final key in spells) srd.spell(key)],
        ),
      );

  test('the menu lists what heals, and greys out what has run out', () {
    final options = useOptions(
      ari(
        inventory: ['Potion of Healing (x2)', 'Rope'],
        resources: {'second_wind': 0},
      ),
      sheet('fighter'),
    );
    expect(
      [
        for (final one in options)
          (one.name, one.group, one.detail, one.enabled),
      ],
      [
        ('Potion of Healing', UseGroup.potion, '×2', true),
        ('Second Wind', UseGroup.feature, '0 of 0', false),
        ('Action Surge', UseGroup.feature, 'in a fight', true),
      ],
    );
    final spells = useOptions(
      ari(resources: {'spell_slots_1': 3}),
      sheet('cleric', spells: ['cure-wounds', 'bless']),
    ).where((one) => one.group == UseGroup.spell).toList();
    expect(spells.single.name, 'Cure Wounds');
    expect(spells.single.detail, '1st-level: 3');
    expect(
      useOptions(
        ari(),
        sheet('cleric', spells: ['cure-wounds']),
      ).firstWhere((one) => one.group == UseGroup.spell).enabled,
      isFalse,
    );
    expect(useOptions(ari(), const FighterSheet()), isEmpty);
  });

  MechanicalResult use(ItemUse picked, MechanicalCharacter who) => applyItemUse(
    picked,
    {MechanicalTarget.player: who},
    campaignId: 'c',
    turnId: 't',
    by: sheet('fighter'),
  );

  test('using a potion takes it and heals, the same when tried again', () {
    final who = ari(inventory: ['Potion of Healing']);
    final first = use(const ItemUse('Potion of Healing'), who);
    final after = first.characters[MechanicalTarget.player]!.state;
    expect(after.inventory, isEmpty);
    expect(after.hitPointsCurrent, greaterThan(1));
    expect(
      use(
        const ItemUse('Potion of Healing'),
        who,
      ).characters[MechanicalTarget.player]!.state.hitPointsCurrent,
      after.hitPointsCurrent,
    );
  });

  test('a character who is down, or has none, uses nothing', () {
    for (final who in [
      ari(inventory: ['Potion of Healing'], hitPoints: 0),
      ari(inventory: ['Rope']),
    ]) {
      final result = use(const ItemUse('Potion of Healing'), who);
      expect(result.changed, isEmpty);
      expect(result.rejected, hasLength(1));
    }
  });

  test('what the story says again is told apart from what is new', () {
    final characters = {MechanicalTarget.player: ari()};
    bool repeats(Map<String, Object> updates) => repeatsUse(
      {'character': 'player', ...updates},
      const ItemUse('Potion of Healing'),
      characters,
    );
    expect(repeats({'change': 'healing'}), isTrue);
    expect(repeats({'change': 'healing', 'with': 'potion of healing'}), isTrue);
    expect(
      repeats({'change': 'item_used', 'item': 'Potion of Healing'}),
      isTrue,
    );
    expect(repeats({'change': 'healing', 'with': 'Cure Wounds'}), isFalse);
    expect(repeats({'change': 'healing', 'size': 'small'}), isFalse);
    expect(repeats({'change': 'item_used', 'item': 'Rope'}), isFalse);
  });

  testWidgets('a pick from the menu, its target and taking it back', (
    tester,
  ) async {
    const menu = UseMenu(
      self: 'Ari',
      others: ['Brann'],
      options: [
        (
          name: 'Potion of Healing',
          group: UseGroup.potion,
          detail: '×2',
          enabled: true,
        ),
        (
          name: 'Second Wind',
          group: UseGroup.feature,
          detail: '0 of 2',
          enabled: false,
        ),
      ],
    );
    ItemUse? picked;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              void pick(ItemUse? use) => setState(() => picked = use);
              return Column(
                children: [
                  if (picked case final use?)
                    UseTag(menu: menu, use: use, onChanged: pick),
                  UseButton(menu: menu, enabled: true, onPick: pick),
                ],
              );
            },
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('use-button')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<MenuItemButton>(find.byKey(const Key('use-Second Wind')))
          .onPressed,
      isNull,
    );
    await tester.tap(find.byKey(const Key('use-Potion of Healing')));
    await tester.pumpAndSettle();
    expect(find.text('Potion of Healing → Ari'), findsOneWidget);
    await tester.tap(find.byKey(const Key('use-tag')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('use-on-Brann')));
    await tester.pumpAndSettle();
    expect(picked!.target, 'Brann');
    await tester.tap(find.byTooltip('Do not use it'));
    await tester.pumpAndSettle();
    expect(picked, isNull);
  });
}
