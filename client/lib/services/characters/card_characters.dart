/// The characters one card describes, pulled out as library characters of
/// their own (#785), and the link each keeps to its card.
library;

import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../../engine/engine.dart' show cutText;
import '../card_import/lorebook_reader.dart';
import '../json_coerce.dart';
import '../portable/campaign_bundle.dart' show canonicalJson;
import 'card_greetings.dart';
import 'character_card.dart';
import 'character_card_editor.dart' show CardField;
import 'relationship_suggester.dart' show relationshipSuggestFields;

/// The extension key of an extracted character's link to its card.
const sourceCardKey = 'source_card';

/// `provenance.source_format` of a character the model or the player pulled
/// out of a card.
const cardSplitFormat = 'card_split';

/// `provenance.source_format` of a character made from a lorebook entry
/// marked Character.
const cardLorebookFormat = 'card_lorebook';

/// One character found in a card, as the review shows and edits it.
class ExtractedCharacter {
  const ExtractedCharacter({
    required this.name,
    this.description = '',
    this.aliases = const [],
    this.goals = const [],
    this.personality = const [],
    this.role = CharacterRole.npc,
    this.fromLorebook = false,
    this.alreadySaved = false,
  });

  final String name;
  final String description;
  final List<String> aliases;
  final List<String> goals;
  final List<String> personality;

  /// The slot the character is saved for; an NPC by default.
  final CharacterRole role;

  /// Made from a lorebook entry marked Character.
  final bool fromLorebook;

  /// The library already holds this character from the same card; set by
  /// the service.
  final bool alreadySaved;

  /// [name] trimmed, lower-case, with its whitespace collapsed: two
  /// characters with the same key are the same character.
  String get nameKey => characterNameKey(name);

  ExtractedCharacter copyWith({
    String? name,
    String? description,
    List<String>? aliases,
    List<String>? goals,
    List<String>? personality,
    CharacterRole? role,
    bool? fromLorebook,
    bool? alreadySaved,
  }) => ExtractedCharacter(
    name: name ?? this.name,
    description: description ?? this.description,
    aliases: aliases ?? this.aliases,
    goals: goals ?? this.goals,
    personality: personality ?? this.personality,
    role: role ?? this.role,
    fromLorebook: fromLorebook ?? this.fromLorebook,
    alreadySaved: alreadySaved ?? this.alreadySaved,
  );

  @override
  String toString() => 'ExtractedCharacter($name)';
}

/// [name] trimmed, lower-case, with its whitespace collapsed.
String characterNameKey(String name) =>
    name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

/// An extracted character's link to its card: `extensions.source_card`.
class SourceCardLink {
  const SourceCardLink({
    required this.id,
    required this.name,
    required this.fingerprint,
  });

  /// The library ID of the card.
  final String id;

  /// The card's name when the character was saved.
  final String name;

  /// [cardFingerprint] of the card.
  final String fingerprint;

  /// The link of [row], a character's JSON, or null when it has none or it
  /// cannot be read.
  static SourceCardLink? of(Map<String, dynamic> row) {
    final raw = jsonMap(row['extensions'])[sourceCardKey];
    if (raw is! Map) return null;
    final id = raw['id'];
    if (id is! String || id.isEmpty) return null;
    return SourceCardLink(
      id: id,
      name: jsonText(raw['name']),
      fingerprint: jsonText(raw['fingerprint']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'fingerprint': fingerprint,
  };
}

/// `sha256:<hex>` of the card's name, description, personality, scenario
/// and first message: the text the splitter reads. The same card imported
/// twice gets the same fingerprint, though each import has a new ID.
String cardFingerprint(Map<String, dynamic> card) {
  final values = [
    jsonText(card['name']),
    for (final (_, value) in relationshipSuggestFields(card)) value,
  ];
  return 'sha256:${sha256.convert(utf8.encode(canonicalJson(values)))}';
}

String _cut(String text, int length) => cutText(text, length);

/// The character a lorebook [entry] marked Character describes: its name,
/// its content as the description, and its other keywords as aliases.
ExtractedCharacter characterFromLorebookEntry(LorebookEntry entry) {
  final name = entry.name.trim();
  final key = characterNameKey(name);
  return ExtractedCharacter(
    name: name,
    description: _cut(entry.content.trim(), CardField.maxStoryLength),
    aliases: [
      for (final alias in entry.keys)
        if (alias.trim().isNotEmpty && characterNameKey(alias) != key)
          alias.trim(),
    ],
    fromLorebook: true,
  );
}

/// The library row of [character], pulled out of [card] and linked to it by
/// [link]. The card's greetings are copied, blank alternates left out.
Map<String, dynamic> extractedCharacterRow(
  ExtractedCharacter character, {
  required Map<String, dynamic> card,
  required SourceCardLink link,
  required String id,
  required DateTime now,
}) {
  final greetings = cardGreetings(card);
  final alternates = [
    for (final greeting in greetings.skip(1))
      if (greeting.trim().isNotEmpty) greeting,
  ];
  return {
    'id': id,
    'name': character.name.trim(),
    'role': character.role.wire,
    'description': character.description.trim(),
    'aliases': character.aliases,
    'goals': character.goals,
    'personality': character.personality,
    'extensions': {
      sourceCardKey: link.toJson(),
      'first_mes': greetings.isEmpty ? '' : greetings.first,
      if (alternates.isNotEmpty) 'alternate_greetings': alternates,
    },
    'provenance': {
      'source_format': character.fromLorebook
          ? cardLorebookFormat
          : cardSplitFormat,
      'source_name': jsonText(jsonMap(card['provenance'])['source_name']),
      'imported_at': now.toUtc().toIso8601String(),
      'repair_status': 'original',
    },
  };
}
