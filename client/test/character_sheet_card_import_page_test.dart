// A card's class split, species and background on the sheet builder page, and
// the button that asks a model to read the card's prose.
import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/screens/character_sheet_builder_page.dart';
import 'package:azerpg_client/services/characters/card_sheet_hints.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'engine/srd_support.dart';
import 'support/sheet_builder_driver.dart';

class _Suggester implements CardSheetSuggester {
  _Suggester(this.hints, {this.fail = false});

  final CardSheetHints hints;
  final bool fail;
  int calls = 0;

  @override
  Future<CardSheetHints> suggest(
    Map<String, dynamic> card,
    SrdRules rules,
  ) async {
    calls++;
    if (fail) throw StateError('no key');
    return hints;
  }
}

void main() {
  final rules = loadSrdRules();
  Finder key(String k) => find.byKey(Key(k));

  Future<void> open(
    WidgetTester tester, {
    CardSheetHints? hints,
    CardSheetSuggester? suggester,
    CharacterSheet? initial,
  }) async {
    useTallView(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: CharacterSheetBuilderPage(
          rules: rules,
          initial: initial,
          cardHints: hints,
          card: const {'name': 'Brannoch'},
          sheetSuggester: suggester,
          seed: () => 7,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a multiclass card opens with both classes on the sheet', (
    tester,
  ) async {
    await open(
      tester,
      hints: const CardSheetHints(
        classes: [(name: 'Fighter', level: 3), (name: 'Wizard', level: 2)],
        species: 'Elf',
      ),
    );
    expect(find.text('Total level: 5 of 20'), findsOneWidget);
    expect(key('class-level-wizard'), findsOneWidget);
    expect(
      tester.widget<Text>(key('card-import-applied')).data,
      'Set from the card: Fighter 3 / Wizard 2, Elf.',
    );
  });

  testWidgets('what the rules do not hold is named, not guessed', (
    tester,
  ) async {
    await open(
      tester,
      hints: const CardSheetHints(classes: [(name: 'Artificer', level: 4)]),
    );
    expect(
      tester.widget<Text>(key('card-import-note')).data,
      contains('Artificer 4'),
    );
    expect(key('total-level'), findsNothing);
  });

  testWidgets('a sheet being changed ignores the card', (tester) async {
    await open(
      tester,
      initial: CharacterSheet.validate(
        sheetJson(level: 3, subclass: 'champion'),
      ),
      hints: const CardSheetHints(classes: [(name: 'Wizard', level: 9)]),
    );
    expect(key('card-import-applied'), findsNothing);
    expect(key('suggest-from-card'), findsNothing);
  });

  testWidgets('Suggest from the card puts the model\'s reading on the sheet', (
    tester,
  ) async {
    final suggester = _Suggester(
      const CardSheetHints(
        classes: [(name: 'Rogue', level: 2), (name: 'Fighter', level: 3)],
        background: 'Soldier',
        fromModel: true,
      ),
    );
    await open(tester, suggester: suggester);
    await tester.ensureVisible(key('suggest-from-card'));
    await tester.tap(key('suggest-from-card'));
    await tester.pumpAndSettle();

    expect(suggester.calls, 1);
    expect(find.text('Total level: 5 of 20'), findsOneWidget);
    expect(
      tester.widget<Text>(key('card-import-applied')).data,
      contains('Rogue 2 / Fighter 3'),
    );
  });

  testWidgets('a failed suggestion says so and fills the sheet anyway', (
    tester,
  ) async {
    await open(
      tester,
      suggester: _Suggester(const CardSheetHints(), fail: true),
    );
    await tester.ensureVisible(key('suggest-from-card'));
    await tester.tap(key('suggest-from-card'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('the sheet was filled without it'),
      findsOneWidget,
    );
    expect(
      tester.widget<Text>(key('card-import-applied')).data,
      contains('Fighter 1, Human, Soldier'),
    );
  });

  testWidgets('without a model the button still fills the sheet', (
    tester,
  ) async {
    await open(tester, hints: const CardSheetHints(species: 'Elf'));
    await tester.ensureVisible(key('suggest-from-card'));
    await tester.tap(key('suggest-from-card'));
    await tester.pumpAndSettle();
    final applied = tester.widget<Text>(key('card-import-applied')).data;
    expect(applied, contains('Fighter 1, Elf, Soldier'));
    expect(applied, contains('starting equipment'));
    expect(key('suggest-from-card'), findsOneWidget);
  });
}
