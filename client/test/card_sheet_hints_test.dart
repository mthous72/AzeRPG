// What a card says about its sheet, read from its fields or a model's reply,
// and put on the sheet builder.
import 'package:azerpg_client/services/characters/card_sheet_hints.dart';
import 'package:azerpg_client/services/characters/character_sheet_builder.dart';
import 'package:flutter_test/flutter_test.dart';

import 'engine/srd_support.dart';

void main() {
  final rules = loadSrdRules();

  List<(String, int?)> classesOf(CardSheetHints h) => [
    for (final c in h.classes) (c.name, c.level),
  ];

  group('reading a card', () {
    test('a multiclass string, in the mechanical block', () {
      final hints = readCardSheetHints({
        'mechanical': {'class': 'Fighter 3 / Wizard 2'},
      });
      expect(classesOf(hints), [('Fighter', 3), ('Wizard', 2)]);
    });

    test('other separators, parentheses and a leading level', () {
      expect(
        classesOf(readCardSheetHints({'class': 'Rogue 4, Level 2 Cleric'})),
        [('Rogue', 4), ('Cleric', 2)],
      );
      expect(classesOf(readCardSheetHints({'class': 'Wizard (Evocation) 5'})), [
        ('Wizard', 5),
      ]);
    });

    test('a list of maps and its species and background', () {
      final hints = readCardSheetHints({
        'extensions': {
          'unmapped_fields': {
            'classes': [
              {'class': 'Barbarian', 'level': 2},
              {'name': 'Druid', 'level': 3},
            ],
            'race': 'Half-Orc',
            'background': 'Outlander',
          },
        },
      });
      expect(classesOf(hints), [('Barbarian', 2), ('Druid', 3)]);
      expect(hints.species, 'Half-Orc');
      expect(hints.background, 'Outlander');
    });

    test('lines in the description', () {
      final hints = readCardSheetHints({
        'description':
            'A tired knight.\n**Class:** Paladin 4 / Warlock 1\nRace: Human\n'
            '- Background: Soldier',
      });
      expect(classesOf(hints), [('Paladin', 4), ('Warlock', 1)]);
      expect(hints.species, 'Human');
      expect(hints.background, 'Soldier');
    });

    test('levels left out share the card level', () {
      expect(
        classesOf(
          readCardSheetHints({'class': 'Fighter / Wizard'}, totalLevel: 5),
        ),
        [('Fighter', 3), ('Wizard', 2)],
      );
      expect(
        classesOf(readCardSheetHints({'class': 'Fighter'}, totalLevel: 6)),
        [('Fighter', 6)],
      );
      expect(
        classesOf(
          readCardSheetHints({'class': 'Fighter 4 / Wizard'}, totalLevel: 6),
        ),
        [('Fighter', 4), ('Wizard', 2)],
      );
    });

    test('a card with nothing, or junk, has no hints', () {
      expect(readCardSheetHints({}).isEmpty, isTrue);
      final junk = readCardSheetHints({
        'class': 42,
        'mechanical': 'x',
        'extensions': 3,
      });
      expect(junk.isEmpty, isTrue);
    });
  });

  group('a model reply', () {
    test('is read, with a fence around it', () {
      final hints = parseCardSheetHints(
        '```json\n{"classes":[{"class":"Fighter","level":3},'
        '{"class":"Wizard","level":2}],"species":"Elf","background":null}\n```',
      );
      expect(classesOf(hints), [('Fighter', 3), ('Wizard', 2)]);
      expect(hints.species, 'Elf');
      expect(hints.background, isNull);
      expect(hints.fromModel, isTrue);
    });

    test('an out-of-range level is left without one', () {
      final hints = parseCardSheetHints(
        '{"classes":[{"class":"Rogue","level":99}]}',
      );
      expect(classesOf(hints), [('Rogue', null)]);
    });

    test('a reply with no object throws', () {
      expect(() => parseCardSheetHints('no json'), throwsFormatException);
    });

    test("the prompt names the rules' own classes", () {
      expect(cardSheetInstructions(rules), contains('Wizard'));
    });
  });

  group('importing into the builder', () {
    CharacterSheetBuilder open() => CharacterSheetBuilder(rules: rules);

    test('a multiclass card puts both classes and levels on the sheet', () {
      final b = open();
      final result = b.importCardHints(
        const CardSheetHints(
          classes: [(name: 'Fighter', level: 3), (name: 'Wizard', level: 2)],
          species: 'elf',
          background: 'Soldier',
        ),
      );
      expect(b.sheet.classes.map((c) => (c.classKey, c.level)), [
        ('fighter', 3),
        ('wizard', 2),
      ]);
      expect(b.isMulticlass, isTrue);
      expect(b.level, 5);
      expect(b.sheet.species, 'elf');
      expect(b.sheet.background, 'soldier');
      expect(b.sheet.savingThrowProficiencies, ['strength', 'constitution']);
      expect(result.applied, ['Fighter 3 / Wizard 2', 'Elf', 'Soldier']);
    });

    test('names match ignoring case and spacing, never a near miss', () {
      final b = open();
      final result = b.importCardHints(
        const CardSheetHints(
          classes: [(name: ' ROGUE ', level: 2), (name: 'Artificer', level: 4)],
          species: 'Dwarven',
          background: 'Soldier',
        ),
      );
      expect(b.sheet.classes.map((c) => c.classKey), ['rogue']);
      expect(result.notes, [contains('Artificer 4'), contains('Dwarven')]);
    });

    test('a class that fails its prerequisite is kept and reported', () {
      final b = open();
      final result = b.importCardHints(
        const CardSheetHints(
          classes: [(name: 'Fighter', level: 3), (name: 'Wizard', level: 2)],
        ),
      );
      expect(b.sheet.classes.length, 2);
      expect(result.notes.any((n) => n.contains('needs')), isTrue);
    });

    test('levels past 20 are cut, the later classes first', () {
      final b = open();
      final result = b.importCardHints(
        const CardSheetHints(
          classes: [(name: 'Fighter', level: 18), (name: 'Rogue', level: 5)],
        ),
      );
      expect(b.level, 20);
      expect(b.sheet.classes.map((c) => c.level), [18, 2]);
      expect(result.notes.single, contains('Rogue is cut to level 2'));
    });

    test('a repeated class is on the sheet once', () {
      final b = open();
      final result = b.importCardHints(
        const CardSheetHints(
          classes: [(name: 'Fighter', level: 2), (name: 'fighter', level: 3)],
        ),
      );
      expect(b.sheet.classes.length, 1);
      expect(b.level, 2);
      expect(result.notes.single, contains('twice'));
    });

    test('hints with nothing leave the sheet as it was', () {
      final b = open();
      final before = b.sheet.json.toString();
      final result = b.importCardHints(const CardSheetHints());
      expect(b.sheet.json.toString(), before);
      expect(result.isEmpty, isTrue);
    });
  });
}
