/// The name an importer gives a card with no usable name. The player must
/// replace it before the character can be saved.
const unnamedCharacter = 'Unnamed character';

/// Whether [name] is blank or still the importer's placeholder.
bool isUnnamedCharacter(String name) {
  final trimmed = name.trim();
  return trimmed.isEmpty || trimmed == unnamedCharacter;
}

/// Which campaign slot a character fills.
enum CharacterRole {
  user('Player character'),
  npc('Primary NPC');

  const CharacterRole(this.label);

  /// The slot's name, such as "Player character".
  final String label;

  /// The value stored in a character's `role` field.
  String get wire => name;
}

/// What a card diagnostic is about: the backend's codes (same wire values),
/// plus the lorebook codes added on device in #356.
enum DiagnosticCode {
  invalidJson('invalid_json'),
  missingRequiredField('missing_required_field'),
  ambiguousRole('ambiguous_role'),
  invalidNumericValue('invalid_numeric_value'),
  incompleteAbilityScores('incomplete_ability_scores'),
  outOfRangeAbilityScore('out_of_range_ability_score'),
  conflictingField('conflicting_field'),
  unsupportedField('unsupported_field'),
  inferredValue('inferred_value'),
  lorebookEntrySkipped('lorebook_entry_skipped'),
  lorebookEntryShortened('lorebook_entry_shortened');

  const DiagnosticCode(this.wire);

  /// The value sent and stored as a diagnostic's `code`.
  final String wire;

  /// The code with [wire] as its value, or null for one this app does not
  /// know.
  static DiagnosticCode? fromWire(Object? wire) {
    for (final code in values) {
      if (code.wire == wire) return code;
    }
    return null;
  }
}

/// One problem found in a character card.
class CardDiagnostic {
  const CardDiagnostic(this.json);

  factory CardDiagnostic.fromJson(Object? json) => CardDiagnostic(json is Map
      ? Map<String, dynamic>.from(json)
      : const <String, dynamic>{});

  /// The diagnostic as the parser gave it, kept whole so it goes
  /// back unchanged when the card is repaired.
  final Map<String, dynamic> json;

  String? get code => json['code'] as String?;

  /// [code] as a [DiagnosticCode], or null when this app does not know it.
  DiagnosticCode? get kind => DiagnosticCode.fromWire(json['code']);
  String? get severity => json['severity'] as String?;
  String? get message => json['message'] as String?;
  String? get fieldPath => json['field_path'] as String?;

  bool get isError => severity == 'error';

  /// About the card's game mechanics, which a narrative campaign does not
  /// use.
  bool get isMechanical {
    final path = fieldPath;
    return path != null &&
        (path == 'character.mechanical' ||
            path.startsWith('character.mechanical.'));
  }

  bool get isAmbiguousRole => kind == DiagnosticCode.ambiguousRole;

  /// A missing name: the player can fix it by entering one.
  bool get isMissingName =>
      kind == DiagnosticCode.missingRequiredField &&
      fieldPath == 'character.name';

  /// An error the player cannot fix by editing the name; the source card
  /// must be corrected and imported again.
  bool get blocksAttach => isError && !isMissingName;
}

/// A character with the problems found while reading it.
class CharacterCard {
  CharacterCard(
      {required this.character,
      this.diagnostics = const [],
      Map<String, dynamic> extra = const {}})
      : _extra = extra;

  /// A card read from `{'character': …, 'diagnostics': […]}`. Other fields
  /// are kept and given back by [toJson].
  factory CharacterCard.fromJson(Map<String, dynamic> json) => CharacterCard(
        character: Map<String, dynamic>.from(
            json['character'] as Map? ?? const <String, dynamic>{}),
        diagnostics: [
          for (final item in json['diagnostics'] as List<dynamic>? ?? const [])
            CardDiagnostic.fromJson(item),
        ],
        extra: {
          for (final entry in json.entries)
            if (entry.key != 'character' && entry.key != 'diagnostics')
              entry.key: entry.value,
        },
      );

  final Map<String, dynamic> character;
  final List<CardDiagnostic> diagnostics;
  final Map<String, dynamic> _extra;

  String get name => (character['name'] ?? '').toString();
  String get description => (character['description'] ?? '').toString();
  String? get role => character['role'] as String?;
  Map<String, dynamic>? get provenance =>
      character['provenance'] as Map<String, dynamic>?;
  Object? get mechanical => character['mechanical'];

  bool get hasAmbiguousRole => diagnostics.any((d) => d.isAmbiguousRole);

  Map<String, dynamic> toJson() => {
        ..._extra,
        'character': character,
        'diagnostics': [for (final d in diagnostics) d.json],
      };
}

/// A character saved on the device.
class SavedCharacter {
  const SavedCharacter(this.json);

  /// A saved character read from its JSON. Throws a [FormatException] when
  /// it has no ID.
  factory SavedCharacter.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    if (id is! String || id.isEmpty) {
      throw const FormatException('A saved character has no ID');
    }
    return SavedCharacter(Map<String, dynamic>.from(json));
  }

  /// The character as it was saved.
  final Map<String, dynamic> json;

  String get id => json['id'] as String;
  String get name => (json['name'] ?? '').toString();
  String? get role => json['role'] as String?;
}
