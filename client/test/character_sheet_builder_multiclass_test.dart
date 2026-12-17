// Taking, levelling and dropping classes in the sheet builder, and the
// level-up class choice (#873).
import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/characters/character_sheet_builder.dart';
import 'package:flutter_test/flutter_test.dart';

import 'engine/srd_support.dart';

void main() {
  final rules = loadSrdRules();

  CharacterSheetBuilder open(
    CharacterSheet sheet, {
    EngineRules engineRules = EngineRules.standard,
  }) => CharacterSheetBuilder(
    rules: rules,
    initial: sheet,
    engineRules: engineRules,
  );

  // Strength 17, Dexterity 13, Intelligence 10, Charisma 8: a Rogue and a
  // Barbarian are open, a Wizard and a Paladin are not.
  CharacterSheet fighter({int level = 3}) => CharacterSheet.validate(
    sheetJson(level: level, subclass: level >= 3 ? 'champion' : null),
  );

  test('adding a class puts the sheet in its multiclass form', () {
    final builder = open(fighter());
    expect(builder.addClass('rogue'), isTrue);
    expect(builder.isMulticlass, isTrue);
    expect(builder.sheet.schemaVersion, 2);
    expect(builder.sheet.classes.map((c) => (c.classKey, c.level)), [
      ('fighter', 3),
      ('rogue', 1),
    ]);
    expect(builder.level, 4);
    expect(builder.sheet.lastLevelledClass, 'rogue');
  });

  test('a class that fails its prerequisite is refused with the reason', () {
    final builder = open(fighter());
    final wizard = builder.classAvailability('wizard');
    expect(wizard.canTake, isFalse);
    expect(wizard.reason, 'needs Intelligence 13');
    expect(
      builder.classAvailability('paladin').reason,
      contains('needs Strength and Charisma 13'),
    );
    expect(builder.addClass('wizard'), isFalse);
    expect(builder.isMulticlass, isFalse);
  });

  test('the engine rule lets a class fail its prerequisite', () {
    final builder = open(
      fighter(),
      engineRules: const EngineRules(ignoreMulticlassPrerequisites: true),
    );
    final wizard = builder.classAvailability('wizard');
    expect(wizard.canTake, isTrue);
    expect(wizard.reason, 'needs Intelligence 13');
    expect(builder.addClass('wizard'), isTrue);
    expect(builder.isMulticlass, isTrue);
  });

  test('a class already held, or past level 20, is not offered', () {
    final builder = open(fighter());
    expect(builder.classAvailability('fighter').canTake, isFalse);
    expect(builder.addClass('rogue'), isTrue);
    builder.setClassLevel('fighter', 19);
    expect(builder.level, 20);
    expect(builder.classAvailability('barbarian').canTake, isFalse);
  });

  test('levels in all classes together stop at 20', () {
    final builder = open(fighter())..addClass('rogue');
    builder.setClassLevel('fighter', 19);
    expect(builder.level, 20);
    builder.setClassLevel('rogue', 2);
    expect(builder.sheet.classes.last.level, 1);
    builder.setClassLevel('fighter', 20);
    expect(builder.sheet.classes.first.level, 19);
    builder.setClassLevel('rogue', 1);
    builder.setClassLevel('fighter', 5);
    expect(builder.level, 6);
  });

  test('a later class gets its subclass at level 3', () {
    final builder = open(fighter())..addClass('rogue');
    expect(builder.sheet.classes.last.subclass, isNull);
    builder.setClassLevel('rogue', 3);
    expect(
      builder.sheet.classes.last.subclass,
      rules.classNamed('rogue')!.subclass.key,
    );
    builder.setClassLevel('rogue', 2);
    expect(builder.sheet.classes.last.subclass, isNull);
  });

  test('a later class adds its skill picks to the total', () {
    final builder = open(fighter());
    final base = builder.skillChoiceTotal;
    builder.addClass('rogue');
    expect(
      builder.skillChoiceTotal,
      base +
          rules
              .classNamed('rogue')!
              .multiclass
              .proficiencies
              .skillChoices
              .count,
    );
    expect(builder.problems, isNotEmpty);
  });

  test('removing a class returns the sheet to its one-class form', () {
    final builder = open(fighter())..addClass('rogue');
    expect(builder.removeClass('rogue'), isTrue);
    expect(builder.isMulticlass, isFalse);
    expect(builder.sheet.schemaVersion, 1);
    expect(builder.sheet.json.containsKey('classes'), isFalse);
    expect(builder.sheet.json.containsKey('last_levelled_class'), isFalse);
    expect(builder.level, 3);
  });

  test('the starting class cannot be removed or swapped for a held one', () {
    final builder = open(fighter())..addClass('rogue');
    expect(builder.removeClass('fighter'), isFalse);
    builder.setClass('rogue');
    expect(builder.classEntries.first.classKey, 'fighter');
    expect(builder.removeClass('barbarian'), isFalse);
  });

  group('level-up', () {
    CharacterSheet multi({String? lastLevelled}) => fighter().withClasses([
      (classKey: 'fighter', subclass: 'champion', level: 3),
      (classKey: 'rogue', subclass: null, level: 2),
    ], lastLevelled: lastLevelled);

    test('a one-class sheet levels its class, as before', () {
      final builder = open(fighter())..startLevelUp();
      expect(builder.levelUpTarget, 'fighter');
      expect(builder.level, 4);
      expect(builder.isMulticlass, isFalse);
    });

    test('the level defaults to the class last levelled', () {
      final builder = open(multi(lastLevelled: 'fighter'))..startLevelUp();
      expect(builder.levelUpTarget, 'fighter');
      expect(builder.classEntries.map((c) => c.level), [4, 2]);
    });

    test('without a record, the latest class is the default', () {
      final builder = open(multi())..startLevelUp();
      expect(builder.levelUpTarget, 'rogue');
      expect(builder.classEntries.map((c) => c.level), [3, 3]);
    });

    test('choosing another class moves the level to it', () {
      final builder = open(multi(lastLevelled: 'fighter'))..startLevelUp();
      expect(builder.raiseLevelIn('rogue'), isTrue);
      expect(builder.classEntries.map((c) => c.level), [3, 3]);
      expect(builder.level, 6);
      expect(builder.sheet.lastLevelledClass, 'rogue');
      expect(builder.sheet.classes.last.subclass, isNotNull);
    });

    test('a new class takes the level, and moving off it drops the class', () {
      final builder = open(fighter())..startLevelUp();
      expect(builder.levelUpAvailability('rogue').canTake, isTrue);
      expect(builder.raiseLevelIn('rogue'), isTrue);
      expect(builder.levelUpAddsClass, isTrue);
      expect(builder.classEntries.map((c) => (c.classKey, c.level)), [
        ('fighter', 3),
        ('rogue', 1),
      ]);
      expect(builder.level, 4);
      expect(builder.raiseLevelIn('fighter'), isTrue);
      expect(builder.isMulticlass, isFalse);
      expect(builder.level, 4);
    });

    test('adding a class during a level-up takes the level, not two', () {
      final builder = open(fighter())..startLevelUp();
      expect(builder.addClass('rogue'), isTrue);
      expect(builder.level, 4);
    });

    test('a class that fails its prerequisite cannot take the level', () {
      final builder = open(fighter())..startLevelUp();
      expect(builder.levelUpAvailability('wizard').canTake, isFalse);
      expect(builder.raiseLevelIn('wizard'), isFalse);
      expect(builder.levelUpTarget, 'fighter');
      expect(builder.level, 4);
    });

    test('a level-up cannot pass total level 20', () {
      final builder = open(fighter(level: 20))..startLevelUp();
      expect(builder.levelUpTarget, isNull);
      expect(builder.level, 20);
      final multiAtCap = open(
        fighter(level: 19).withClasses([
          (classKey: 'fighter', subclass: 'champion', level: 19),
          (classKey: 'rogue', subclass: null, level: 1),
        ], lastLevelled: 'rogue'),
      )..startLevelUp();
      expect(multiAtCap.levelUpTarget, isNull);
      expect(multiAtCap.level, 20);
    });
  });

  test('a sheet remembers the class last levelled through JSON', () {
    final builder = open(fighter())..addClass('rogue');
    final again = CharacterSheet.validate(builder.sheet.json);
    expect(again.lastLevelledClass, 'rogue');
    expect(
      () => CharacterSheet.validate({
        ...fighter().json,
        'last_levelled_class': 'rogue',
      }),
      throwsA(isA<ValidationError>()),
    );
  });
}
