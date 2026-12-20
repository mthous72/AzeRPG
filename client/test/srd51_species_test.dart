// The SRD 5.1 species (Half-Elf, Half-Orc, High Elf, Hill Dwarf, Lightfoot
// Halfling, Rock Gnome) and their ability score increases on the sheet.
import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/screens/character_sheet_builder_page.dart';
import 'package:azerpg_client/services/characters/card_sheet_hints.dart';
import 'package:azerpg_client/services/characters/character_sheet_builder.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'engine/srd_support.dart';
import 'support/sheet_builder_driver.dart';

void main() {
  final rules = loadSrdRules();

  CharacterSheetBuilder open() => CharacterSheetBuilder(rules: rules);

  test('the six species are in the rules, from the SRD 5.1', () {
    final fifty = rules.species.where((s) => s.source == 'srd-5.1');
    expect(fifty.map((s) => s.key).toList()..sort(), [
      'half-elf',
      'half-orc',
      'high-elf',
      'hill-dwarf',
      'lightfoot-halfling',
      'rock-gnome',
    ]);
    // The 5.2.1 species carry no ability bonuses of their own.
    expect(
      rules.species
          .where((s) => s.source == null)
          .every((s) => s.abilityBonuses.isEmpty && s.abilityChoice == null),
      isTrue,
    );
  });

  test('a subrace has its race\'s bonuses, size, speed and traits', () {
    final hill = rules.speciesNamed('hill-dwarf')!;
    expect(hill.abilityBonuses, {'constitution': 2, 'wisdom': 1});
    expect(hill.speed, 25);
    expect(
      hill.traits,
      containsAll(['Dwarven Resilience', 'Dwarven Toughness']),
    );
    final lightfoot = rules.speciesNamed('lightfoot-halfling')!;
    expect(lightfoot.abilityBonuses, {'dexterity': 2, 'charisma': 1});
    expect(lightfoot.size, 'Small');
    final half = rules.speciesNamed('half-elf')!;
    expect(half.abilityBonuses, {'charisma': 2});
    expect(half.abilityChoice!.count, 2);
    expect(half.abilityChoice!.amount, 1);
    expect(half.abilityChoice!.exclude, ['charisma']);
  });

  group('the builder', () {
    test('choosing Half-Orc puts +2 Strength and +1 Constitution on it', () {
      final b = open()..setSpecies('half-orc');
      expect(b.speciesBonuses, {'strength': 2, 'constitution': 1});
      final before = open().sheet.baseScores;
      final after = finalScores(b.sheet);
      expect(after['strength'], before['strength']! + 2);
      expect(after['constitution'], before['constitution']! + 1);
    });

    test('changing species swaps the bonuses; a 5.2.1 species has none', () {
      final b = open()
        ..setSpecies('half-orc')
        ..setSpecies('elf');
      expect(b.speciesBonuses, isEmpty);
      expect(b.sheet.json.containsKey('species_bonuses'), isFalse);
    });

    test('Half-Elf needs two picks other than Charisma', () {
      final b = open()..setSpecies('half-elf');
      expect(b.speciesBonuses, {'charisma': 2});
      expect(b.problems.any((p) => p.contains('Choose 2 abilities')), isTrue);

      b.setSpeciesChoices(['charisma', 'strength', 'wisdom', 'dexterity']);
      expect(b.speciesChoices, ['strength', 'wisdom']);
      expect(b.speciesBonuses, {'charisma': 2, 'strength': 1, 'wisdom': 1});
      expect(b.problems.any((p) => p.contains('Choose 2 abilities')), isFalse);
    });

    test('a species with no choice ignores choices', () {
      final b = open()
        ..setSpecies('half-orc')
        ..setSpeciesChoices(['dexterity']);
      expect(b.speciesBonuses, {'strength': 2, 'constitution': 1});
    });
  });

  group('the sheet check', () {
    test('rejects bonuses that do not match the species', () {
      final b = open()..setSpecies('half-orc');
      final json = Map<String, dynamic>.of(b.sheet.json)
        ..['species_bonuses'] = {'strength': 2};
      final problems = checkSheet(CharacterSheet.raw(json), rules);
      expect(
        problems.any(
          (p) => p.contains('Half-Orc gives') && p.contains('+2 Strength'),
        ),
        isTrue,
      );
    });

    test('rejects bonuses on a species that gives none', () {
      final b = open();
      final json = Map<String, dynamic>.of(b.sheet.json)
        ..['species_bonuses'] = {'strength': 2};
      final problems = checkSheet(CharacterSheet.raw(json), rules);
      expect(problems, isNotEmpty);
    });

    test('a sheet round-trips through validation', () {
      final b = open()
        ..setSpecies('half-elf')
        ..setSpeciesChoices(['dexterity', 'constitution']);
      final again = CharacterSheet.validate(b.sheet.json);
      expect(again.speciesBonuses, {
        'charisma': 2,
        'dexterity': 1,
        'constitution': 1,
      });
    });
  });

  test('Hill Dwarf gets Dwarven Toughness: +1 hit point per level', () {
    final hill = open()..setSpecies('hill-dwarf');
    // The same sheet as an Elf, keeping the same ability bonuses, differs
    // by one hit point per level only.
    final asElf = CharacterSheet.raw(
      Map<String, dynamic>.of(hill.sheet.json)..['species'] = 'elf',
    );
    expect(
      deriveSheet(hill.sheet, rules).hitPointsMaximum -
          deriveSheet(asElf, rules).hitPointsMaximum,
      hill.sheet.level,
    );
  });

  test('a card that says Half-Elf is matched to the species', () {
    final b = open();
    final result = b.importCardHints(const CardSheetHints(species: 'Half-Elf'));
    expect(b.sheet.species, 'half-elf');
    expect(result.applied, ['Half-Elf']);
    expect(result.notes, isEmpty);
  });

  testWidgets('the page shows the bonuses and the Half-Elf picks', (
    tester,
  ) async {
    useTallView(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: CharacterSheetBuilderPage(rules: rules, seed: () => 5),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('species-bonuses')), findsNothing);

    await pick(tester, 'sheet-species', 'Half-Elf');
    expect(
      tester.widget<Text>(find.byKey(const Key('species-bonuses'))).data,
      contains('+2 Charisma'),
    );
    expect(find.byKey(const Key('species-choice-charisma')), findsNothing);

    await tester.ensureVisible(
      find.byKey(const Key('species-choice-strength')),
    );
    await tester.tap(find.byKey(const Key('species-choice-strength')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('species-choice-wisdom')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.byKey(const Key('species-bonuses'))).data,
      allOf(contains('+1 Strength'), contains('+1 Wisdom')),
    );
  });
}
