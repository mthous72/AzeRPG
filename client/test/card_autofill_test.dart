import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart' show SrdRules;
import 'package:azerpg_client/screens/character_setup_page.dart';
import 'package:azerpg_client/services/characters/card_facts.dart';
import 'package:azerpg_client/services/characters/card_sheet_hints.dart';
import 'package:azerpg_client/services/characters/character_card.dart';
import 'package:azerpg_client/services/characters/character_card_editor.dart';
import 'package:azerpg_client/services/characters/character_sheet_builder.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';
import 'support/sheet_builder_driver.dart';

// A made-up card in the labelled format.
const _description =
    'Name(Pell) Surname(Ambry) Gender(female) Age(twenty one) Height(160 cm) '
    'Personality(cheerful, clumsy, brave (on the outside), curious) '
    'Voice(soft and calm) Speech({{char}} speaks brightly.) '
    'Abilities({{char}} brews potions) Backstory({{char}} grew up in an '
    'orphanage. Later she waited tables.)';

Map<String, dynamic> _card([String description = _description]) => {
  'name': 'Pell',
  'description': description,
};

Map<CardField, String> _values(
  Map<String, dynamic> card, [
  Map<CardField, String> current = const {},
]) => {for (final s in cardFactSuggestions(card, current)) s.field: s.value};

void main() {
  final rules = SrdRules.fromJson(
    jsonDecode(File('assets/srd/srd-5.2.1.json').readAsStringSync())
        as Map<String, dynamic>,
  );

  test('reads the facts a card states under labels', () {
    final values = _values(_card());
    expect(values[CardField.age], '21');
    expect(values[CardField.pronouns], 'she/her');
    expect(
      values[CardField.personality],
      'cheerful\nclumsy\nbrave (on the outside)\ncurious',
    );
    expect(
      values[CardField.speechStyle],
      'Voice: soft and calm. Pell speaks brightly.',
    );
    expect(values[CardField.background], startsWith('Pell grew up'));
  });

  test('reads labelled lines and W++, and leaves filled fields alone', () {
    final values = _values(
      _card('- **Age:** 30 years old\nPersonality("kind" + "shy")'),
      {CardField.personality: 'proud'},
    );
    expect(values[CardField.age], '30');
    expect(values.containsKey(CardField.personality), isFalse);
  });

  test('reads spaced brackets and bulleted lists, not prose', () {
    final values = _values(
      _card(
        'Name (Pell)\nGender (Female)\nAge (23)\nPronouns: She/Her.\n'
        'Personality (loyal, easily flustered)\nAliases: None\n'
        'Goals:\n- Feed the soldiers\n- Become a great healer\n'
        'Background: Soldier',
      ),
    );
    expect(values[CardField.age], '23');
    expect(values[CardField.pronouns], 'She/Her');
    expect(values[CardField.personality], 'loyal\neasily flustered');
    expect(values[CardField.goals], 'Feed the soldiers\nBecome a great healer');
    expect(values.containsKey(CardField.aliases), isFalse);
    expect(values.containsKey(CardField.background), isFalse);
    // Prose is not cut at its commas: its trait words are picked out.
    expect(
      _values(
        _card(
          'Personality: Pell is a deeply sensitive and emotional person, '
          'burdened by the weight of a traumatic past.',
        ),
      )[CardField.personality],
      'sensitive\nemotional',
    );
  });

  test('reads fields that end with a semicolon', () {
    final values = _values(
      _card('[Character: Pell;\nAge: 27;\nNickname: Pip, Miss Pell;\n]'),
    );
    expect(values[CardField.age], '27');
    expect(values[CardField.aliases], 'Pip, Miss Pell');
  });

  test('offers no adult age when the card is unclear or says a child', () {
    for (final text in [
      'Age(300, looks sixteen)',
      'Age(25) Age(looks young)',
      'Age(25) Pell is a high school student.',
    ]) {
      expect(_values(_card(text))[CardField.age], isNull, reason: text);
    }
    // The youngest stated age counts.
    expect(_values(_card('Age(25) Age(seventeen)'))[CardField.age], '17');
  });

  test('statedAge', () {
    expect(statedAge('twenty-one'), 21);
    expect(statedAge('nineteen years old'), 19);
    expect(statedAge('forty'), 40);
    expect(statedAge('twenty eleven'), isNull);
    expect(statedAge('around 20'), isNull);
  });

  test('a suggestion becomes a complete sheet', () {
    final builder = CharacterSheetBuilder(rules: rules);
    final hints = parseCardSheetHints(
      '{"classes":[{"class":"Wizard","level":1}],"species":"Human",'
      '"background":"Sage","abilities":["int","con","wisdom","dexterity",'
      '"charisma","strength"],"skills":["Medicine","Survival","Arcana"],'
      '"reason":"Brews potions."}',
    );
    final result = builder.importCardHints(hints);
    expect(builder.problems, isEmpty);
    expect(builder.baseScores['intelligence'], 15);
    expect(builder.baseScores['strength'], 8);
    expect(builder.backgroundBonuses, {'intelligence': 2, 'constitution': 1});
    expect(builder.classSkills, contains('medicine'));
    expect(builder.speciesSkill, 'survival');
    expect(result.notes, contains('Brews potions.'));
  });

  test('every class gives a complete sheet, its main ability kept high', () {
    for (final cls in rules.classes) {
      final builder = CharacterSheetBuilder(rules: rules)
        ..importCardHints(
          CardSheetHints(
            classes: [(name: cls.name, level: 1)],
            species: 'Elf',
            background: 'Soldier',
            abilities: const ['charisma', 'intelligence'],
            fromModel: true,
          ),
        );
      expect(builder.problems, isEmpty, reason: cls.name);
      expect(
        cls.primaryAbilities.any((a) => builder.baseScores[a]! >= 14),
        isTrue,
        reason: cls.name,
      );
    }
  });

  test('fills every choice for every class at any level', () {
    for (final cls in rules.classes) {
      for (final level in [1, 5, 12, 20]) {
        final builder = CharacterSheetBuilder(rules: rules)
          ..importCardHints(
            CardSheetHints(classes: [(name: cls.name, level: level)]),
          )
          ..completeSheet();
        final reason = '${cls.name} $level';
        expect(builder.problems, isEmpty, reason: reason);
        expect(builder.skillChoicesLeft, 0, reason: reason);
        expect(builder.equipment, isNotEmpty, reason: reason);
        expect(builder.cantripsLeft, 0, reason: reason);
        expect(builder.preparedLeft, 0, reason: reason);
        expect(builder.improvementPointsLeft, 0, reason: reason);
      }
    }
  });

  test('rolled scores go to the best abilities', () {
    final builder = CharacterSheetBuilder(rules: rules, seed: () => 7)
      ..setClass('wizard')
      ..setMethod('rolled')
      ..completeSheet();
    final scores = builder.baseScores;
    expect(
      scores['intelligence'],
      scores.values.reduce((a, b) => a > b ? a : b),
    );
    expect(builder.problems, isEmpty);
  });

  test('guesses from a card with no labels, and from an empty one', () {
    expect(
      guessSheetHints(_card('A thief who sneaks about.')).classes.single.name,
      'Rogue',
    );
    final empty = guessSheetHints(_card(''));
    expect(empty.classes.single.name, 'Fighter');
    expect(empty.species, 'Human');
    expect(empty.background, 'Soldier');
    // A weakness does not make the class.
    expect(
      guessSheetHints(
        _card('Weaknesses(barely uses a spellbook) She carries a sword.'),
      ).classes.single.name,
      'Fighter',
    );
  });

  test('a new class places the untouched array again', () {
    final builder = CharacterSheetBuilder(rules: rules)..setClass('wizard');
    expect(builder.baseScores['intelligence'], 15);
    expect(builder.baseScores['wisdom'], 14);
  });

  test('picks the story fields out of prose with no labels', () {
    final values = _values(
      _card(
        'Pell is a cheerful and curious herbalist, not shy at all. '
        'She grew up in a fishing village. '
        'She wants to open her own shop. '
        'She speaks softly and quickly. '
        'She likes {{user}} and wants to help them.',
      ),
    );
    expect(values[CardField.personality], 'cheerful\ncurious');
    expect(values[CardField.background], 'She grew up in a fishing village.');
    expect(values[CardField.goals], 'She wants to open her own shop.');
    expect(values[CardField.speechStyle], 'She speaks softly and quickly.');
  });

  test('takes pronouns from prose only when they are clear', () {
    String? pronouns(String description, {String name = 'Charles Penske'}) =>
        cardFactSuggestions({
          'name': name,
          'description': description,
        }, {}).where((s) => s.field == CardField.pronouns).firstOrNull?.value;

    expect(
      pronouns(
        'Charles Penske is a senior student. He has dirty blonde hair. '
        'His hands are often rough. Charles carries himself well.',
      ),
      'he/him',
    );
    expect(
      pronouns('Mia keeps maps. She hides one from her brother.', name: 'Mia'),
      'she/her',
    );
    for (final unclear in [
      'Charles Penske is a senior engineering student.',
      // Someone else is written of too.
      'Charles lives with Ana. She is a guard. He is her brother.',
      'Charles is quiet around his mother. She and her sister raised him.',
      'He is a guard on the wall.',
      'Charles leads a crew. They work at night. They keep their word.',
      // What the card states goes first.
      'Gender: nonbinary\nHe is a tall guard. He keeps his word.',
    ]) {
      expect(pronouns(unclear), isNull, reason: unclear);
    }
    expect(
      pronouns('Pronouns: they/them\nHe is a tall guard. He keeps his word.'),
      'they/them',
    );
  });

  test('takes speech habits from example messages, and invents nothing', () {
    final values = _values({
      ..._card('A baker.'),
      'extensions': {
        'mes_example':
            '<START>\n{{user}}: Hello.\n{{char}}: *waves* Hi! Come in! Sit!',
      },
    });
    expect(
      values[CardField.speechStyle],
      'Speaks in short sentences. Exclaims often.',
    );
    for (final field in [
      CardField.personality,
      CardField.goals,
      CardField.background,
    ]) {
      expect(values[field], isNull, reason: field.key);
    }
  });

  testWidgets('one press fills the fields, another builds the sheet', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: CharacterSetupPage(
          campaignStore: FakeCampaignStore(),
          role: CharacterRole.npc,
          rulesLoader: fileRulesLoader(),
          initial: _card(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('fill-from-card')));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, '21'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'she/her'), findsOneWidget);
    expect(find.byKey(const Key('repair-use-all')), findsNothing);

    await tester.tap(find.byKey(const Key('sheet-from-card')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sheet-summary')), findsOneWidget);
  });
}
