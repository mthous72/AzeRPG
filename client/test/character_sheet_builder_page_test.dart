// The fifth edition sheet builder page (#406), with the rules read from the
// bundled asset file.
import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/screens/character_sheet_builder_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'engine/srd_support.dart';
import 'support/sheet_builder_driver.dart';

void main() {
  final rules = loadSrdRules();

  /// Opens the builder from a first route; [onResult] gets what it pops.
  Future<void> open(
    WidgetTester tester,
    void Function(CharacterSheet?) onResult, {
    CharacterSheet? initial,
    bool raiseLevel = false,
  }) async {
    useTallView(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => onResult(
              await Navigator.of(context).push<CharacterSheet>(
                MaterialPageRoute(
                  builder: (_) => CharacterSheetBuilderPage(
                    rules: rules,
                    initial: initial,
                    raiseLevel: raiseLevel,
                    seed: () => 406,
                  ),
                ),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('builds a level 1 fighter and returns the sheet', (tester) async {
    CharacterSheet? result;
    var returned = false;
    await open(tester, (sheet) {
      result = sheet;
      returned = true;
    });
    final use = find.byKey(const Key('use-sheet'));
    expect(tester.widget<FilledButton>(use).onPressed, isNull);

    await buildFighter(tester);

    expect(tester.widget<FilledButton>(use).onPressed, isNotNull);
    await tester.tap(use);
    await tester.pumpAndSettle();
    expect(returned, isTrue);
    expect(result?.classKey, 'fighter');
    expect(result?.baseScores['dexterity'], 15);
    expect(result?.equipment.first.name, 'Chain Mail');
    expect(checkSheet(result!, rules), isEmpty);
  });

  testWidgets('the player sets gold, silver and copper (#1470)', (
    tester,
  ) async {
    CharacterSheet? result;
    final initial = CharacterSheet.validate(
      sheetJson(level: 3, subclass: 'champion', gold: 10),
    );
    await open(tester, (sheet) => result = sheet, initial: initial);
    expect(find.text('Money: 10 GP'), findsOneWidget);

    await tapKey(tester, 'edit-money');
    await tester.enterText(find.byKey(const Key('money-silver')), '25');
    await tester.enterText(find.byKey(const Key('money-copper')), '3');
    await tapKey(tester, 'money-save');

    expect(find.text('Money: 12 GP 5 SP 3 CP'), findsOneWidget);
    await tapKey(tester, 'use-sheet');
    expect((result?.gold, result?.silver, result?.copper), (12, 5, 3));
  });

  testWidgets('a fighter chooses a style and masteries (#1348)', (
    tester,
  ) async {
    CharacterSheet? result;
    final initial = CharacterSheet.validate(
      sheetJson(level: 3, subclass: 'champion'),
    );
    await open(tester, (sheet) => result = sheet, initial: initial);

    for (final key in ['style-archery', 'mastery-maul']) {
      await tester.ensureVisible(find.byKey(Key(key)));
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byKey(const Key('use-sheet')));
    await tester.pumpAndSettle();

    expect(result?.fightingStyles, ['archery']);
    expect(result?.weaponMasteries, ['maul']);
  });

  testWidgets('a level-up opens at the next level and returns that sheet', (
    tester,
  ) async {
    CharacterSheet? result;
    final initial = CharacterSheet.validate(
      sheetJson(level: 3, subclass: 'champion'),
    );
    await open(
      tester,
      (sheet) => result = sheet,
      initial: initial,
      raiseLevel: true,
    );

    // What the level gives, and hit points by roll (#1136).
    expect(find.byKey(const Key('level-up-features')), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('roll-hit-die')));
    await tester.tap(find.byKey(const Key('roll-hit-die')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('roll-hit-die')), findsNothing);

    // Level 4 gives two points, which must be spent or traded (#1136).
    final use = find.byKey(const Key('use-sheet'));
    expect(tester.widget<FilledButton>(use).onPressed, isNull);
    await tester.ensureVisible(find.byKey(const Key('add-feat')));
    await tester.tap(find.byKey(const Key('add-feat')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alert'));
    await tester.pumpAndSettle();

    await tester.tap(use);
    await tester.pumpAndSettle();

    expect(result?.feats.single.feat, 'alert');
    expect(result?.hitRolls.keys, ['fighter:4']);
    expect(result?.level, 4);
    expect(result?.classKey, 'fighter');
  });

  testWidgets('raiseLevel without a sheet changes nothing', (tester) async {
    CharacterSheet? result;
    await open(tester, (sheet) => result = sheet, raiseLevel: true);
    await buildFighter(tester);

    await tester.tap(find.byKey(const Key('use-sheet')));
    await tester.pumpAndSettle();

    expect(result?.level, 1);
  });

  testWidgets('Cancel returns nothing', (tester) async {
    var returned = false;
    CharacterSheet? result;
    await open(tester, (sheet) {
      result = sheet;
      returned = true;
    });
    await tester.tap(find.byKey(const Key('cancel-sheet')));
    await tester.pumpAndSettle();
    expect(returned, isTrue);
    expect(result, isNull);
  });

  testWidgets('the Override dialog sets the armor class', (tester) async {
    await open(tester, (_) {});
    // Barbarian by default: DEX 14 (+2), CON 13 (+1), unarmored 13.
    await tapKey(tester, 'override-armor_class');
    await tester.enterText(find.byKey(const Key('override-value')), '19');
    await tester.enterText(
      find.byKey(const Key('override-reason')),
      'a magic cloak',
    );
    await tester.tap(find.byKey(const Key('override-save')));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Armor class: 19 (overridden; derived 13)'),
      findsOneWidget,
    );

    await tapKey(tester, 'override-armor_class');
    await tester.tap(find.byKey(const Key('override-derived')));
    await tester.pumpAndSettle();
    expect(find.text('Armor class: 13'), findsOneWidget);
  });

  testWidgets('a caster shows the Spells section, a fighter does not', (
    tester,
  ) async {
    await open(tester, (_) {});
    await pick(tester, 'sheet-class', 'Fighter');
    expect(find.byKey(const Key('spells-section')), findsNothing);
    await pick(tester, 'sheet-class', 'Wizard');
    expect(find.byKey(const Key('spells-section')), findsOneWidget);
    await tapKey(tester, 'spell-fire-bolt');
    expect(find.textContaining('Cantrips: 2 of 3 left'), findsOneWidget);
  });

  group('leaving with unsaved changes (#537)', () {
    const discardTitle = 'Discard unsaved changes?';

    testWidgets('Back after changing the class asks; Keep editing stays', (
      tester,
    ) async {
      var returned = false;
      CharacterSheet? result;
      await open(tester, (sheet) {
        result = sheet;
        returned = true;
      });
      await pick(tester, 'sheet-class', 'Fighter');

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text(discardTitle), findsOneWidget);
      await tester.tap(find.text('Keep editing'));
      await tester.pumpAndSettle();
      expect(returned, isFalse);
      expect(find.byType(CharacterSheetBuilderPage), findsOneWidget);
      expect(
        tester
            .widget<DropdownButton<String>>(
              find.byKey(const Key('sheet-class')),
            )
            .value,
        'fighter',
      );

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(returned, isTrue);
      expect(result, isNull);
      expect(find.byType(CharacterSheetBuilderPage), findsNothing);
    });

    testWidgets('Cancel with a change asks too', (tester) async {
      var returned = false;
      await open(tester, (_) => returned = true);
      await pick(tester, 'sheet-class', 'Fighter');
      await tapKey(tester, 'cancel-sheet');
      expect(find.text(discardTitle), findsOneWidget);
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(returned, isTrue);
    });

    testWidgets('an untouched new sheet leaves without asking', (tester) async {
      var returned = false;
      await open(tester, (_) => returned = true);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text(discardTitle), findsNothing);
      expect(returned, isTrue);
    });

    testWidgets('an existing sheet opened and left untouched does not ask', (
      tester,
    ) async {
      CharacterSheet? built;
      await open(tester, (sheet) => built = sheet);
      await buildFighter(tester);
      await tester.tap(find.byKey(const Key('use-sheet')));
      await tester.pumpAndSettle();
      // Use this sheet left a changed sheet without asking.
      expect(find.text(discardTitle), findsNothing);
      expect(built, isNotNull);

      var returned = false;
      await open(tester, (_) => returned = true, initial: built);
      await tapKey(tester, 'cancel-sheet');
      expect(find.text(discardTitle), findsNothing);
      expect(returned, isTrue);
    });
  });
}
