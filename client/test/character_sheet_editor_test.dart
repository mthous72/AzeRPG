// The character card editor with fifth edition character sheets (#406,
// ADR-012): applying a sheet, overrides and their record, removing a sheet,
// and cards without a sheet saved exactly as before.
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart' hide CharacterRole;
import 'package:azerpg_client/services/characters/character_card.dart';
import 'package:azerpg_client/services/characters/character_card_editor.dart';
import 'package:flutter_test/flutter_test.dart';

import 'engine/srd_support.dart';

final _clock = DateTime.utc(2026, 12, 10, 12);

CharacterCardEditor _editor(
  Map<String, dynamic> character, {
  bool narrative = false,
  bool withRules = true,
}) => CharacterCardEditor(
  card: CharacterCard(character: character),
  slot: CharacterRole.user,
  narrative: narrative,
  rules: withRules ? loadSrdRules() : null,
  clock: () => _clock,
);

Map<String, dynamic> _legacy() => {
  'name': 'Bram',
  'role': 'user',
  'description': 'A tinker.',
  'mechanical': {
    'level': 2,
    'armor_class': 12,
    'hit_points_current': 9,
    'hit_points_maximum': 14,
    'inventory': ['rope'],
    'resources': {'gold': 5},
    'conditions': ['tired'],
    'languages': ['Common'],
  },
  'extensions': {
    'story': {'background': 'Raised in a mill.'},
    'voice': 'quick',
  },
};

Map<String, dynamic> _copy(Map<String, dynamic> json) =>
    jsonDecode(jsonEncode(json)) as Map<String, dynamic>;

Map<String, dynamic> _saved(CharacterCardEditor editor) =>
    _copy(editor.card.character);

void main() {
  final rules = loadSrdRules();
  final fighter = sheet(
    equipment: [
      item('chain-mail', 'Chain Mail', equipped: true),
      item('shield', 'Shield', equipped: true),
    ],
  );

  group('compatibility', () {
    final fixtures = Directory('../fixtures/character_cards')
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.expected.json'))
        .toList();

    test('there are card fixtures to check', () {
      expect(fixtures, isNotEmpty);
    });

    for (final file in fixtures) {
      for (final narrative in [false, true]) {
        test(
          '${file.uri.pathSegments.last} (${narrative ? 'narrative' : 'rules'}) '
          'saves as without sheets',
          () {
            final json =
                jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
            final card = CharacterCard.fromJson(json);
            CharacterCardEditor open(bool withRules) => CharacterCardEditor(
              card: card,
              slot: CharacterRole.npc,
              narrative: narrative,
              rules: withRules ? rules : null,
            );
            final withRules = open(true);
            final without = open(false);
            expect(withRules.sheet, isNull);
            for (final editor in [withRules, without]) {
              editor.setText(CardField.name, 'Somebody');
              editor.setText(CardField.description, 'Changed.');
              // A fixture whose numbers are out of range cannot be saved,
              // with or without sheets.
              editor.save();
            }
            expect(withRules.isValid, without.isValid);
            expect(
              jsonEncode(withRules.card.character),
              jsonEncode(without.card.character),
            );
            final extensions = withRules.card.character['extensions'];
            expect(
              extensions is Map && extensions.containsKey(characterSheetKey),
              isFalse,
            );
          },
        );
      }
    }

    test('a legacy card changes only in its description', () {
      for (final narrative in [false, true]) {
        final editor = _editor(_legacy(), narrative: narrative);
        editor.setText(CardField.description, 'A tinker and a liar.');
        expect(editor.save(), isTrue);
        final expected = _legacy()..['description'] = 'A tinker and a liar.';
        if (!narrative) {
          // The rules editor writes the mechanics it shows, as before.
          expect(_saved(editor)['mechanical'], expected['mechanical']);
        }
        expect(_saved(editor)['extensions'], expected['extensions']);
        expect(_saved(editor)['description'], 'A tinker and a liar.');
        expect(
          (_saved(editor)['extensions'] as Map).containsKey(characterSheetKey),
          isFalse,
        );
      }
    });

    test('a narrative editor ignores and keeps a sheet', () {
      final character = _legacy()
        ..['extensions'] = {
          ...(_legacy()['extensions'] as Map),
          characterSheetKey: fighter.toJson(),
        };
      final editor = _editor(character, narrative: true);
      expect(editor.sheet, isNull);
      expect(editor.isDirty, isFalse);
      editor.setText(CardField.description, 'Changed.');
      expect(editor.save(), isTrue);
      expect(
        jsonEncode(_saved(editor)['extensions'][characterSheetKey]),
        jsonEncode(fighter.toJson()),
      );
      expect(
        jsonEncode(_saved(editor)['mechanical']),
        jsonEncode(character['mechanical']),
      );
    });

    test('an invalid sheet is kept as it is and ignored', () {
      final character = _legacy()
        ..['extensions'] = {
          characterSheetKey: {'class': 5},
        };
      final editor = _editor(character);
      expect(editor.sheet, isNull);
      expect(editor.isDirty, isFalse);
      editor.setText(CardField.description, 'Changed.');
      expect(editor.save(), isTrue);
      expect(_saved(editor)['extensions'], {
        characterSheetKey: {'class': 5},
      });
    });
  });

  group('applySheet then save', () {
    test('writes the derived values and the sheet', () {
      final editor = _editor(_legacy());
      editor.applySheet(fighter);
      expect(editor.text(CardField.armorClass), '18');
      expect(editor.text(CardField.level), '1');
      expect(editor.text(CardField.hitPointsMaximum), '12');
      // Current hit points of 9 are within the new maximum.
      expect(editor.text(CardField.hitPointsCurrent), '9');
      expect(editor.isSheetDriven(CardField.level), isTrue);
      expect(editor.isSheetDriven(CardField.strength), isTrue);
      expect(editor.isSheetDriven(CardField.armorClass), isFalse);
      expect(editor.isDirty, isTrue);
      expect(editor.save(), isTrue);

      final saved = _saved(editor);
      final mechanical = saved['mechanical'] as Map<String, dynamic>;
      expect(mechanical['armor_class'], 18);
      expect(mechanical['hit_points_maximum'], 12);
      expect(mechanical['hit_points_current'], 9);
      expect(mechanical['level'], 1);
      expect(mechanical['proficiency_bonus'], 2);
      expect(mechanical['hit_dice'], '1d10');
      expect(mechanical['conditions'], ['tired']);
      expect(mechanical['languages'], ['Common']);
      expect((mechanical['saving_throws'] as Map)['strength'], 5);
      expect(mechanical['resources'], {'gold': 5, 'second_wind': 2});
      MechanicalState.validate(mechanical);
      Character.validate(saved);
      final extensions = saved['extensions'] as Map<String, dynamic>;
      expect(extensions['story'], {'background': 'Raised in a mill.'});
      expect(extensions['voice'], 'quick');
      final stored = CharacterSheet.validate(extensions[characterSheetKey]);
      expect(stored.overrides, isEmpty);
      expect(editor.sheet?.toJson(), stored.toJson());
      expect(editor.isDirty, isFalse);
    });

    test('a blank card gets a sheet', () {
      final editor = CharacterCardEditor.blank(
        CharacterRole.user,
        rules: rules,
        clock: () => _clock,
      );
      editor.setText(CardField.name, 'Ada');
      editor.applySheet(fighter);
      expect(editor.text(CardField.hitPointsCurrent), '12');
      expect(editor.save(), isTrue);
      expect(characterSheetOf(editor.card.character), isNotNull);
      MechanicalState.validate(editor.card.character['mechanical']);
    });

    test('isDirty after applySheet, not after undo; reload restores', () {
      final editor = _editor(_legacy());
      editor.applySheet(fighter);
      expect(editor.isDirty, isTrue);
      editor.undo();
      expect(editor.isDirty, isFalse);
      expect(editor.sheet, isNull);
      editor.applySheet(fighter);
      editor.save();
      editor.reload();
      expect(editor.sheet, isNull);
      expect(editor.hasEditsExcept(const {}), isFalse);
    });

    test('a narrative editor cannot take a sheet', () {
      final editor = _editor(_legacy(), narrative: true);
      expect(() => editor.applySheet(fighter), throwsStateError);
    });
  });

  group('overrides', () {
    CharacterCardEditor withSheet() {
      final editor = _editor(_legacy())..applySheet(fighter);
      editor.save();
      return editor;
    }

    List<SheetOverride> history(CharacterCardEditor editor) =>
        characterSheetOf(editor.card.character)!.overrideHistory;

    test('a changed armor class is recorded once', () {
      final editor = withSheet();
      editor.setText(CardField.armorClass, '20');
      expect(editor.save(), isTrue);
      expect(editor.card.character['mechanical']['armor_class'], 20);
      final sheet = characterSheetOf(editor.card.character)!;
      expect(sheet.overrides, {'armor_class': 20});
      expect(history(editor).single.json, {
        'stat': 'armor_class',
        'derived': 18,
        'value': 20,
        'source': 'player',
        'reason': '',
        'created_at': '2026-12-10T12:00:00Z',
      });
      // Saving again with no change adds nothing.
      expect(editor.isDirty, isFalse);
      editor.setText(CardField.description, 'Again.');
      editor.save();
      expect(history(editor), hasLength(1));
    });

    test('the derived value again removes the override', () {
      final editor = withSheet();
      editor.setText(CardField.armorClass, '20');
      editor.save();
      editor.setText(CardField.armorClass, '18');
      editor.save();
      expect(characterSheetOf(editor.card.character)!.overrides, isEmpty);
      expect(history(editor), hasLength(2));
      expect(history(editor).last.value, isNull);
    });

    test('a blank armor class goes back to the derived value', () {
      final editor = withSheet();
      editor.setText(CardField.armorClass, '20');
      editor.save();
      editor.setText(CardField.armorClass, '');
      expect(editor.save(), isTrue);
      expect(editor.card.character['mechanical']['armor_class'], 18);
      expect(editor.text(CardField.armorClass), '18');
      expect(characterSheetOf(editor.card.character)!.overrides, isEmpty);
    });

    test('maximum hit points clamp the current ones', () {
      final editor = withSheet();
      editor.setText(CardField.hitPointsMaximum, '8');
      editor.setText(CardField.hitPointsCurrent, '8');
      expect(editor.save(), isTrue);
      final mechanical = editor.card.character['mechanical'];
      expect(mechanical['hit_points_maximum'], 8);
      expect(mechanical['hit_points_current'], 8);
    });
  });

  test('removeSheet then save deletes the sheet and keeps the numbers', () {
    final editor = _editor(_legacy())..applySheet(fighter);
    editor.save();
    editor.removeSheet();
    expect(editor.sheet, isNull);
    expect(editor.isSheetDriven(CardField.level), isFalse);
    expect(editor.isDirty, isTrue);
    expect(editor.save(), isTrue);
    final saved = _saved(editor);
    expect(
      (saved['extensions'] as Map).containsKey(characterSheetKey),
      isFalse,
    );
    expect(saved['extensions'], {
      'story': {'background': 'Raised in a mill.'},
      'voice': 'quick',
    });
    expect(saved['mechanical']['armor_class'], 18);
    expect(saved['mechanical']['level'], 1);
  });

  test('removing the only extension removes the extensions', () {
    final character = {
      'name': 'Ada',
      'role': 'user',
      'extensions': {characterSheetKey: fighter.toJson()},
    };
    final editor = _editor(character);
    expect(editor.sheet, isNotNull);
    editor.removeSheet();
    expect(editor.save(), isTrue);
    expect(editor.card.character.containsKey('extensions'), isFalse);
  });

  test('sheet problems stop the save', () {
    final editor = _editor(_legacy());
    editor.applySheet(sheet(skills: const ['athletics', 'intimidation']));
    expect(editor.sheetErrors.values.single, contains('Choose 2'));
    expect(editor.isValid, isFalse);
    expect(editor.save(), isFalse);
  });

  test('without rules a sheet is kept but not derived', () {
    final character = _legacy()
      ..['extensions'] = {characterSheetKey: fighter.toJson()};
    final editor = _editor(character, withRules: false);
    expect(editor.sheet, isNotNull);
    expect(editor.sheetStats, isNull);
    expect(editor.sheetErrors, isEmpty);
    editor.setText(CardField.description, 'Changed.');
    expect(editor.save(), isTrue);
    expect(
      jsonEncode(editor.card.character['extensions'][characterSheetKey]),
      jsonEncode(fighter.toJson()),
    );
    editor.rules = rules;
    expect(editor.sheetStats?.armorClass, 18);
  });
}
