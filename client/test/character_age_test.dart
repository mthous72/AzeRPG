import 'package:azerpg_client/engine/engine.dart' hide CharacterRole;
import 'package:azerpg_client/services/campaigns/content_limits_service.dart';
import 'package:azerpg_client/services/characters/character_card.dart';
import 'package:azerpg_client/services/characters/character_card_editor.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/memory_database.dart';

Map<String, dynamic> card({
  String name = 'Mia Vale',
  String description = '',
  List<String> personality = const [],
  Object? age,
}) => {
  'name': name,
  'role': 'npc',
  'description': description,
  'personality': personality,
  'extensions': {
    if (age != null) 'story': {'age': age},
  },
};

void main() {
  group('a character\'s age', () {
    test('is read from the card field and from its text', () {
      for (final (row, age) in [
        (card(age: '17'), 17),
        (card(age: 24), 24),
        (card(description: 'Age: 16\nA student.'), 16),
        (card(description: '- **Age:** 15'), 15),
        (card(personality: ['Age("14")']), 14),
        (card(description: '[age = 30, tall]'), 30),
        (card(description: 'Mia is a 17-year-old student.'), 17),
        (card(description: '{{char}} is 12 years old.'), 12),
        (card(description: 'She is 40 years old.'), 40),
      ]) {
        expect(characterAge(row), age, reason: '$row');
      }
    });

    test('takes the youngest of what is recorded and stated', () {
      expect(characterAge(card(age: '30', description: 'Age: 16')), 16);
    });

    test('is not taken from other numbers', () {
      for (final description in [
        'Her daughter, Ana, turned 5 years old.',
        'He kept the ring for 10 years.',
        'The tower is 90 years old.',
        'The Bronze Age 3 ruins.',
        'A courier.',
      ]) {
        expect(
          characterAge(card(description: description)),
          isNull,
          reason: description,
        );
      }
      expect(isMinor(card()), isFalse);
      expect(isMinor(card(age: '18')), isFalse);
    });
  });

  group('with a character under 18', () {
    test('romance and Explicit mode are off, whatever is stored', () {
      const stored = ContentLimits(
        explicitMode: true,
        avoidedThemes: ['spiders'],
        handling: LimitHandling.stepOut,
      );
      final played = limitsForAges(stored, minor: true)!;

      expect(played.romance, isFalse);
      expect(played.explicitMode, isFalse);
      expect(played.avoidedThemes, ['spiders']);
      expect(played.handling, LimitHandling.stepOut);
      expect(limitsForAges(null, minor: true)!.romance, isFalse);
      expect(limitsForAges(stored, minor: false), stored);
      expect(contentLimitsText(played), contains('No romance'));
    });

    test('the campaign is known to have one', () async {
      final database = MemoryDatabase();
      await database.put('characters', 'u', {'id': 'u', ...card(age: 30)});
      await database.put('characters', 'n', {'id': 'n', ...card()});
      await database.put('characters', 'x', {'id': 'x', ...card(age: 16)});
      await database.put('campaigns', 'adults', {
        'id': 'adults',
        'user_character_id': 'u',
        'primary_npc_id': 'n',
      });
      await database.put('campaigns', 'mixed', {
        'id': 'mixed',
        'user_character_id': 'u',
        'primary_npc_id': 'n',
        'additional_npc_ids': ['x'],
      });
      final service = ContentLimitsService(database);

      expect(await service.hasMinor('adults'), isFalse);
      expect(await service.hasMinor('mixed'), isTrue);
    });
  });

  test('requests that write text carry the adults-only rule', () {
    expect(withAdultsOnlyRule('Write.'), 'Write.\n\n$adultsOnlyRule');
    expect(
      npcIntentMessages(
        npcs: [(name: 'Mara', description: '', activity: null)],
        playerInput: 'hello',
      ).first.content,
      contains(adultsOnlyRule),
    );
    expect(
      storySummaryMessages(
        campaignTitle: 'c',
        playerName: 'Ari',
        previous: '',
        turns: const [],
      ).first.content,
      contains(adultsOnlyRule),
    );
  });

  test('the editor keeps the age in a rules and a narrative campaign', () {
    for (final narrative in [true, false]) {
      final editor = CharacterCardEditor.blank(
        CharacterRole.npc,
        narrative: narrative,
      );
      editor.setText(CardField.name, 'Mia');
      editor.setText(CardField.age, 'young');
      expect(editor.errors[CardField.age], isNotNull);
      editor.setText(CardField.age, '17');
      expect(editor.save(), isTrue);

      expect(characterAge(editor.card.character), 17);
      expect(editor.editable, isNot(contains(CardField.age)));
    }
  });
}
