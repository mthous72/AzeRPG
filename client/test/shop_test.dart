// Buying and selling without asking the story (#1344).
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/screens/widgets/play/shop.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final rules = SrdRules.fromJson(
    jsonDecode(File('assets/srd/srd-5.2.1.json').readAsStringSync())
        as Map<String, dynamic>,
  );
  final dagger = rules.item('dagger')!;
  MechanicalState carrying(List<String> inventory) =>
      MechanicalState.validate({'inventory': inventory});

  test('buying takes the coin and adds the item', () {
    final state = buyItem(carrying(['10 GP']), dagger);
    expect(state.inventory, ['Dagger', '8 GP']);
  });

  test('selling takes the item and pays half', () {
    final state = sellItem(carrying(['Dagger (x2)']), rules.items, 'Dagger');
    expect(state.inventory, ['Dagger', '1 GP']);
  });

  test('what cannot be paid for, and what is not listed, is refused', () {
    expect(
      () => buyItem(carrying(['1 GP']), dagger),
      throwsA(isA<InventoryRejection>()),
    );
    expect(
      () => sellItem(carrying(['Old Locket']), rules.items, 'Old Locket'),
      throwsA(isA<InventoryRejection>()),
    );
    expect(shopView(carrying(['Old Locket']), rules.items).sales, isEmpty);
  });

  testWidgets('the shop sells to the player and buys from them', (
    tester,
  ) async {
    var state = carrying(['10 GP']);
    await tester.pumpWidget(
      MaterialApp(
        home: ShopDialog(
          shop: () => shopView(state, rules.items),
          onTrade: ({buy, sell}) async {
            state = buy != null
                ? buyItem(state, rules.item(buy)!)
                : sellItem(state, rules.items, sell!);
            return null;
          },
        ),
      ),
    );
    await tester.enterText(find.byKey(const Key('shop-search')), 'dagger');
    await tester.pump();
    await tester.tap(find.text('Buy for 2 GP'));
    await tester.pump();
    expect(state.inventory, ['Dagger', '8 GP']);
    await tester.tap(find.text('Sell for 1 GP'));
    await tester.pump();
    expect(state.inventory, ['9 GP']);
  });
}
