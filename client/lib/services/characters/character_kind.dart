/// Whether a saved character is for adventure or relationship stories, and
/// what D&D numbers it has (#1367), as the Characters page shows them.
library;

import '../../engine/engine.dart' show CampaignType, characterSheetOf;
import '../json_coerce.dart';

/// The key under `extensions.story` of the type the player chose.
const characterKindKey = 'kind';

/// The type the player chose on the card page, or null.
String? chosenKind(Map<String, dynamic> character) {
  final kind = jsonMap(
    jsonMap(character['extensions'])['story'],
  )[characterKindKey];
  return kind == CampaignType.adventure || kind == CampaignType.relationship
      ? kind as String
      : null;
}

final _adventureWords = RegExp(
  r'\b(?:adventurers?|quests?|dungeons?|swords?|magic|spells?|guild|dragons?|'
  r'kingdom|mercenary|wizard|sorcerer|knight|mage|thief|ranger|paladin|'
  r'cleric|bard|monsters?|battle)\b',
  caseSensitive: false,
);

/// What the card itself suggests: adventure for one with D&D numbers or that
/// speaks of adventuring more than once, else relationship.
String guessedKind(Map<String, dynamic> character) {
  if (dndStats(character) != DndStats.none) return CampaignType.adventure;
  final text = [
    jsonText(character['description']),
    ...jsonStrings(character['goals']),
    ...jsonStrings(character['personality']),
  ].join('\n');
  return _adventureWords.allMatches(text).length >= 2
      ? CampaignType.adventure
      : CampaignType.relationship;
}

/// The character's types: the player's choice; else those of the campaigns
/// that use it ([usedIn]); else what the card suggests.
List<String> characterKinds(
  Map<String, dynamic> character, [
  Set<String> usedIn = const {},
]) {
  if (chosenKind(character) case final chosen?) return [chosen];
  if (usedIn.isNotEmpty) {
    return [
      for (final kind in [CampaignType.adventure, CampaignType.relationship])
        if (usedIn.contains(kind)) kind,
    ];
  }
  return [guessedKind(character)];
}

/// The D&D numbers a character has.
enum DndStats {
  sheet('D&D sheet'),
  scores('D&D stats'),
  none('No D&D stats');

  const DndStats(this.label);
  final String label;
}

DndStats dndStats(Map<String, dynamic> character) {
  if (characterSheetOf(character) != null) return DndStats.sheet;
  return jsonMap(jsonMap(character['mechanical'])['ability_scores']).isEmpty
      ? DndStats.none
      : DndStats.scores;
}

/// The line shown for a character: its types, then its D&D numbers.
String characterKindLine(
  Map<String, dynamic> character, [
  Set<String> usedIn = const {},
]) {
  final kinds = [
    for (final kind in characterKinds(character, usedIn))
      kind == CampaignType.relationship ? 'Relationship' : 'Adventure',
  ].join(' and ');
  return '$kinds · ${dndStats(character).label}';
}
