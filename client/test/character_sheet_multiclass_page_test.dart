// The multiclass parts of the sheet builder page (#873): Add a class, the
// prerequisite reason, the class rows, the derived multiclass numbers and the
// level-up class choice.
import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/screens/character_sheet_builder_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'engine/srd_support.dart';
import 'support/sheet_builder_driver.dart';

void main() {
  final rules = loadSrdRules();

  Future<void> open(
    WidgetTester tester,
    CharacterSheet initial, {
    bool raiseLevel = false,
    EngineRules engineRules = EngineRules.standard,
  }) async {
    useTallView(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: CharacterSheetBuilderPage(
          rules: rules,
          initial: initial,
          raiseLevel: raiseLevel,
          engineRules: engineRules,
          seed: () => 873,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  CharacterSheet fighter() =>
      CharacterSheet.validate(sheetJson(level: 3, subclass: 'champion'));

  Finder key(String k) => find.byKey(Key(k));

  Future<void> addClass(WidgetTester tester, String classKey) async {
    await tapKey(tester, 'add-class');
    await tapKey(tester, 'add-class-option-$classKey');
  }

  testWidgets('a one-class sheet shows only the Add a class button', (
    tester,
  ) async {
    await open(tester, fighter());
    expect(key('add-class'), findsOneWidget);
    expect(key('total-level'), findsNothing);
    expect(key('review-classes'), findsNothing);
    expect(find.text('Class'), findsOneWidget);
  });

  testWidgets('adds a class, shows what it adds and the derived panel', (
    tester,
  ) async {
    await open(tester, fighter());
    await addClass(tester, 'rogue');

    expect(find.text('Total level: 4 of 20'), findsOneWidget);
    expect(key('class-level-rogue'), findsOneWidget);
    final adds = tester.widget<Text>(key('class-adds-rogue')).data!;
    expect(adds, startsWith('Rogue adds: Choose '));
    expect(adds, contains('skill'));
    expect(find.text('Fighter 3 (Champion), Rogue 1'), findsOneWidget);
    expect(find.textContaining('Hit dice'), findsWidgets);
    // The sheet is not done until the new class's skills are picked.
    expect(tester.widget<FilledButton>(key('use-sheet')).onPressed, isNull);
  });

  testWidgets('levels a later class, the total stays within 20', (
    tester,
  ) async {
    await open(tester, fighter());
    await addClass(tester, 'rogue');
    await pick(tester, 'class-level-rogue', '3');
    expect(find.text('Total level: 6 of 20'), findsOneWidget);
    expect(find.textContaining('Rogue 3 ('), findsOneWidget);

    await tapKey(tester, 'class-level-rogue');
    // The most the Rogue can have is 20 less the Fighter's 3.
    expect(find.text('17'), findsWidgets);
    expect(find.text('18'), findsNothing);
    await tester.tap(find.text('3').last);
    await tester.pumpAndSettle();
  });

  testWidgets('removes a class and returns to the one-class view', (
    tester,
  ) async {
    await open(tester, fighter());
    await addClass(tester, 'rogue');
    await tapKey(tester, 'remove-class-rogue');
    expect(key('class-level-rogue'), findsNothing);
    expect(key('total-level'), findsNothing);
    expect(find.text('Class'), findsOneWidget);
  });

  testWidgets('a class that fails its prerequisite is listed with the reason', (
    tester,
  ) async {
    await open(tester, fighter());
    await tapKey(tester, 'add-class');
    final wizard = tester.widget<ListTile>(key('add-class-option-wizard'));
    expect(wizard.enabled, isFalse);
    expect(find.text('Needs Intelligence 13'), findsOneWidget);
    expect(find.text('Needs Strength and Charisma 13'), findsOneWidget);
    final rogue = tester.widget<ListTile>(key('add-class-option-rogue'));
    expect(rogue.enabled, isTrue);

    await tester.tap(key('add-class-option-wizard'));
    await tester.pumpAndSettle();
    // A disabled option does nothing; the dialog is still open.
    expect(key('add-class-option-wizard'), findsOneWidget);
  });

  testWidgets('the engine rule lets a class that fails its prerequisite in', (
    tester,
  ) async {
    await open(
      tester,
      fighter(),
      engineRules: const EngineRules(ignoreMulticlassPrerequisites: true),
    );
    await tapKey(tester, 'add-class');
    expect(
      tester.widget<ListTile>(key('add-class-option-wizard')).enabled,
      isTrue,
    );
    expect(
      find.textContaining('Needs Intelligence 13 (this campaign ignores'),
      findsOneWidget,
    );
    await tester.tap(key('add-class-option-wizard'));
    await tester.pumpAndSettle();
    expect(find.text('Total level: 4 of 20'), findsOneWidget);
  });

  testWidgets('shows pooled slots, Pact slots and each class\'s spell DC', (
    tester,
  ) async {
    // The campaign ignores prerequisites, so a Wizard takes Warlock levels.
    final sheet = CharacterSheet.validate(
      sheetJson(
        cls: 'wizard',
        level: 3,
        subclass: rules.classNamed('wizard')!.subclass.key,
        base: const [8, 14, 13, 15, 12, 10],
        bonuses: const {'intelligence': 2, 'constitution': 1},
        background: 'sage',
        skills: const [],
      ),
    );
    await open(
      tester,
      sheet,
      engineRules: const EngineRules(ignoreMulticlassPrerequisites: true),
    );
    await addClass(tester, 'warlock');
    await addClass(tester, 'cleric');

    expect(key('review-pooled'), findsOneWidget);
    expect(key('review-pact'), findsOneWidget);
    expect(key('review-caster-level'), findsOneWidget);
    expect(key('review-casting-wizard'), findsOneWidget);
    expect(key('review-casting-warlock'), findsOneWidget);
    expect(find.textContaining('spell save DC'), findsWidgets);
    expect(find.textContaining('Pact Magic slots: level 1'), findsOneWidget);
  });

  group('level-up', () {
    CharacterSheet twoClasses() => fighter().withClasses([
      (classKey: 'fighter', subclass: 'champion', level: 3),
      (classKey: 'rogue', subclass: null, level: 2),
    ], lastLevelled: 'fighter');

    testWidgets('asks which class gets the level, defaulting to the last', (
      tester,
    ) async {
      await open(tester, twoClasses(), raiseLevel: true);
      expect(
        find.text('Level 6: which class gets the new level?'),
        findsOneWidget,
      );
      final fighterChip = tester.widget<ChoiceChip>(key('level-up-fighter'));
      expect(fighterChip.selected, isTrue);
      expect(find.text('Fighter (level 3 to 4)'), findsOneWidget);
      expect(find.text('Total level: 6 of 20'), findsOneWidget);
    });

    testWidgets('choosing the other class gives it the level', (tester) async {
      await open(tester, twoClasses(), raiseLevel: true);
      await tapKey(tester, 'level-up-rogue');
      expect(tester.widget<ChoiceChip>(key('level-up-rogue')).selected, isTrue);
      expect(find.text('Rogue (level 2 to 3)'), findsOneWidget);
      expect(find.text('Fighter (level 3)'), findsOneWidget);
      expect(find.text('Total level: 6 of 20'), findsOneWidget);
    });

    testWidgets('a one-class level-up can take the level in a new class', (
      tester,
    ) async {
      await open(tester, fighter(), raiseLevel: true);
      expect(find.text('Fighter (level 3 to 4)'), findsOneWidget);
      await tapKey(tester, 'add-class');
      expect(
        tester.widget<ListTile>(key('add-class-option-wizard')).enabled,
        isFalse,
      );
      await tester.tap(key('add-class-option-rogue'));
      await tester.pumpAndSettle();
      expect(find.text('Rogue (new, level 1)'), findsOneWidget);
      expect(find.text('Total level: 4 of 20'), findsOneWidget);
    });

    testWidgets('a level-up at total level 20 is not raised', (tester) async {
      await open(
        tester,
        CharacterSheet.validate(sheetJson(level: 20, subclass: 'champion')),
        raiseLevel: true,
      );
      expect(key('level-up-fighter'), findsNothing);
      expect(
        find.text('Level 20: which class gets the new level?'),
        findsNothing,
      );
    });
  });
}
