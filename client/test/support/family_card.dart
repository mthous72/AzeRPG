// A card that describes three people (#785), and what a model would find in
// it. Shared by the splitter's tests.
import 'dart:convert';

import 'package:azerpg_client/services/card_import/local_card_parser.dart';
import 'package:azerpg_client/services/characters/card_character_suggester.dart';
import 'package:azerpg_client/services/characters/card_characters.dart';

/// A Chara Card v2 of the Ashford family: Mara, Tobin and Hester.
final familyCardJson = jsonEncode({
  'spec': 'chara_card_v2',
  'spec_version': '2.0',
  'data': {
    'name': 'The Ashford Family',
    'role': 'npc',
    'description':
        'The Ashfords run the forge in Saltgate. Mara Ashford is the '
        "smith's daughter, quick with a hammer. Tobin Ashford is her younger "
        'brother, a dreamer who wants to sail. Old Hester is their '
        'grandmother, who remembers the flood.',
    'personality': 'Proud, stubborn, kind',
    'scenario': '{{user}} arrives at the forge with a broken sword.',
    'first_mes': '{{char}} looks up from the anvil. "Another customer?"',
    'alternate_greetings': ['', '{{char}} waves you in from the rain.'],
  },
});

/// [familyCardJson] as the importer reads it, with a new ID each time.
Map<String, dynamic> parseFamilyCard({DateTime Function()? clock}) =>
    Map<String, dynamic>.from(
      LocalCardParser(
            clock: clock,
          ).parseJson(familyCardJson, sourceName: 'ashford.json')['character']
          as Map,
    );

/// The three people of the card, as a model reply lists them.
const familyReply = '''
```json
{"characters": [
  {"name": "Mara Ashford", "description": "The smith's daughter, quick with a hammer.",
   "personality": ["quick", "proud"], "goals": ["Keep the forge"], "aliases": ["Mara"]},
  {"name": "Tobin Ashford", "description": "A dreamer who wants to sail.",
   "personality": ["dreamy"], "goals": ["Sail"], "aliases": []},
  {"name": "Old Hester", "description": "Their grandmother.",
   "personality": ["wise"], "goals": [], "aliases": ["Grandmother"]}
]}
```''';

/// A suggester that answers [reply], or throws [error]; it asks no model.
class FakeCardCharacterSuggester implements CardCharacterSuggester {
  FakeCardCharacterSuggester({this.reply = familyReply, this.error});

  final String reply;
  final Object? error;
  int calls = 0;

  @override
  Future<CardCharacterSuggestions> suggest(Map<String, dynamic> card) async {
    calls++;
    if (error case final error?) throw error;
    return parseCardCharacters(reply, card);
  }
}

/// The three people of the card, as the review keeps them.
const familyCharacters = [
  ExtractedCharacter(
    name: 'Mara Ashford',
    description: "The smith's daughter.",
    personality: ['proud'],
    goals: ['Keep the forge'],
    aliases: ['Mara'],
  ),
  ExtractedCharacter(name: 'Tobin Ashford', description: 'A dreamer.'),
  ExtractedCharacter(name: 'Old Hester', description: 'Their grandmother.'),
];
