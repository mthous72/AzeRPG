import 'package:azerpg_client/services/characters/character_card.dart';
import 'package:azerpg_client/services/characters/character_card_editor.dart';
import 'package:azerpg_client/services/characters/character_kind.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _card(String description) => {
  'name': 'Pell',
  'description': description,
};

void main() {
  test('the card suggests a type when nothing else says', () {
    expect(
      characterKindLine(_card('A baker next door.')),
      'Relationship · No D&D stats',
    );
    expect(
      characterKindLine(_card('A knight on a quest.')),
      'Adventure · No D&D stats',
    );
    expect(
      characterKindLine({
        ..._card('A baker.'),
        'mechanical': {
          'ability_scores': {'strength': 10},
        },
      }),
      'Adventure · D&D stats',
    );
  });

  test(
    'the stories that use it come before the card, a choice before both',
    () {
      final card = _card('A baker.');
      expect(characterKinds(card, {'adventure'}), ['adventure']);
      expect(
        characterKindLine(card, {'relationship', 'adventure'}),
        'Adventure and Relationship · No D&D stats',
      );
      final chosen = {
        ...card,
        'extensions': {
          'story': {'kind': 'relationship'},
        },
      };
      expect(characterKinds(chosen, {'adventure'}), ['relationship']);
    },
  );

  test('a choice on the card page is saved, and can be cleared', () {
    final editor = CharacterCardEditor(
      card: CharacterCard(character: _card('A baker.')),
      slot: CharacterRole.npc,
      narrative: true,
    );
    expect(editor.kind, isNull);
    editor.kind = 'adventure';
    expect(editor.isDirty, isTrue);
    expect(editor.save(), isTrue);
    expect(chosenKind(editor.card.character), 'adventure');
    editor.kind = null;
    expect(editor.save(), isTrue);
    expect(chosenKind(editor.card.character), isNull);
  });
}
