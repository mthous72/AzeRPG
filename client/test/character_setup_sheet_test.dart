// Character setup with a fifth edition sheet (#406): a rules campaign offers
// the sheet builder and attaches the sheet's character; a narrative
// campaign shows no sheet controls.
import 'package:azerpg_client/engine/engine.dart' hide CharacterRole;
import 'package:azerpg_client/screens/character_setup_page.dart';
import 'package:azerpg_client/services/characters/character_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';
import 'support/sheet_builder_driver.dart';

void main() {
  testWidgets('a rules campaign builds and attaches a sheet character', (
    tester,
  ) async {
    useTallView(tester);
    final store = FakeCharacterStore();
    await tester.pumpWidget(
      MaterialApp(
        home: CharacterSetupPage(
          campaignStore: store,
          role: CharacterRole.user,
          rulesLoader: fileRulesLoader(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('build-sheet')), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Ada');
    await tapKey(tester, 'build-sheet');
    await buildFighter(tester);
    await tapKey(tester, 'use-sheet');

    // Back on the setup page, with the sheet's numbers in the form.
    expect(find.byKey(const Key('sheet-summary')), findsOneWidget);
    expect(
      find.textContaining('Level 1 Dragonborn Fighter, Acolyte'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('edit-sheet')), findsOneWidget);

    await tester.ensureVisible(find.text('Attach character'));
    await tester.tap(find.text('Attach character'));
    await tester.pumpAndSettle();

    final saved = store.saved.single;
    final sheet = characterSheetOf(saved);
    expect(sheet, isNotNull);
    expect(sheet!.classKey, 'fighter');
    final mechanical = MechanicalState.validate(saved['mechanical']);
    // Chain mail 16; d10 + CON (13, +1) = 11.
    expect(mechanical.armorClass, 16);
    expect(mechanical.hitPointsMaximum, 11);
    expect(mechanical.level, 1);
    expect(mechanical.abilityScores?.dexterity, 15);
    expect(mechanical.inventory, contains('Chain Mail'));
  });

  testWidgets('a narrative campaign shows no sheet controls', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: CharacterSetupPage(
          campaignStore: FakeCharacterStore(),
          role: CharacterRole.user,
          narrative: true,
          rulesLoader: fileRulesLoader(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('build-sheet')), findsNothing);
    expect(find.text('Character sheet'), findsNothing);
  });
}
