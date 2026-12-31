import 'dart:convert';
import 'dart:typed_data';

import '../../engine/engine.dart'
    show
        explicitModeBuild,
        hasSexualizedContent,
        sexualImportMessage,
        unsafeCard;
import '../content_guard.dart' show sexualField;
import '../characters/character_card.dart';
import '../ids.dart';
import '../json_coerce.dart';
import '../portraits/portrait_ref.dart' show portraitKey;
import 'card_play_values.dart';
import 'lorebook_reader.dart';
import 'png_card_reader.dart';

/// Parses character cards on-device into the preview shape
/// `{'character': {...}, 'diagnostics': [...]}`.
///
/// It is a port of the retired backend's importers (`backend/app/importers/`,
/// in the git history before #304), and runs the fixtures in
/// `fixtures/character_cards/`. Problems are reported
/// as diagnostics instead of exceptions, so the review screen can show them
/// and block saving on errors.
class LocalCardParser {
  LocalCardParser({
    this._pngReader = const PngCardReader(),
    DateTime Function()? clock,
    this.refusesSexualContent = !explicitModeBuild,
  }) : _clock = clock ?? DateTime.now;

  final PngCardReader _pngReader;

  /// Whether a card that is sexual in content or tone is refused, whoever is
  /// in it: in a build without Explicit mode (Google Play, #251).
  final bool refusesSexualContent;
  final DateTime Function() _clock;

  static const _nameKeys = ['name', 'character_name', 'char_name'];
  static const _roleKeys = ['role', 'type', 'character_type'];
  static const _userRoles = {'user', 'player', 'protagonist', 'pc'};
  static const _npcRoles = {
    'npc',
    'non-player character',
    'non player character',
  };

  /// Keys mapped onto the character. Every other key of a JSON card is kept
  /// in `extensions` as it is.
  /// The top-level keys a card is read from; any other becomes an extension.
  static Set<String> get knownKeys => _knownKeys;

  static const _knownKeys = {
    ..._nameKeys,
    ..._roleKeys,
    'description',
    'bio',
    'backstory',
    'aliases',
    'nicknames',
    'goals',
    'motivations',
    'personality',
    'traits',
    ..._mechanicalKeys,
    'data',
  };

  /// Where a card keeps its mechanics, in the order they are looked for.
  static const _mechanicalKeys = ['mechanical', 'stats', 'system'];

  /// The mechanics read from a JSON card, with the names each may have.
  /// Other mechanics in the card are not imported.
  static const _statAliases = {
    'level': ['level'],
    'armor_class': ['armor_class', 'armorClass', 'ac'],
    'hit_points_current': ['hit_points_current', 'current_hp', 'hp'],
    'hit_points_maximum': ['hit_points_maximum', 'max_hp', 'hp_max'],
    'speed': ['speed'],
  };

  /// The mechanics read from a Markdown card's stats, by line label.
  static const _markdownStats = {
    'hp': 'hit_points_current',
    'hit points': 'hit_points_current',
    'max hp': 'hit_points_maximum',
    'maximum hit points': 'hit_points_maximum',
    'ac': 'armor_class',
    'armor class': 'armor_class',
    'level': 'level',
    'speed': 'speed',
  };

  static const _abilities = [
    'strength',
    'dexterity',
    'constitution',
    'intelligence',
    'wisdom',
    'charisma',
  ];

  Map<String, dynamic> parseJson(
    String content, {
    required String sourceName,
  }) => _parseJson(content, sourceName: sourceName, sourceFormat: 'json');

  Map<String, dynamic> parsePng(Uint8List bytes, {required String sourceName}) {
    final PngCardPayload payload;
    try {
      payload = _pngReader.read(bytes);
    } on PngCardException catch (error) {
      return _invalid(
        sourceName: sourceName,
        sourceFormat: 'png',
        code: error.error == PngCardError.missingMetadata
            ? DiagnosticCode.missingRequiredField
            : DiagnosticCode.unsupportedField,
        message: error.message,
      );
    }
    return _parseJson(
      payload.json,
      sourceName: sourceName,
      sourceFormat: 'png',
    );
  }

  /// Throws an [UnsafeImportException] when [source] or its lorebook [book]
  /// puts a character under 18 with sexual wording (#1333).
  static void refuseUnsafeCard(
    Map<String, dynamic> source,
    LorebookRead? book,
  ) {
    if (unsafeCard(source, entries: lorebookTexts(book))) {
      throw const UnsafeImportException();
    }
  }

  Map<String, dynamic> _parseJson(
    String content, {
    required String sourceName,
    required String sourceFormat,
  }) {
    final Object? payload;
    try {
      payload = jsonDecode(content);
    } on FormatException catch (error) {
      return _invalid(
        sourceName: sourceName,
        sourceFormat: sourceFormat,
        code: DiagnosticCode.invalidJson,
        message: 'Invalid JSON character card: ${error.message}',
      );
    }
    if (payload is! Map<String, dynamic>) {
      return _invalid(
        sourceName: sourceName,
        sourceFormat: sourceFormat,
        code: DiagnosticCode.unsupportedField,
        message: 'JSON character card must contain an object',
      );
    }
    // Chara Card v2/v3 nest the character under `data`.
    final nested = payload['data'] is Map<String, dynamic>;
    final source = nested ? payload['data'] as Map<String, dynamic> : payload;
    refuseUnsafeCard(source, lorebookOf({'extensions': source}));
    // The whole file: a v2 or v3 card repeats fields outside `data`.
    if (refusesSexualContent && sexualField(payload) != null) {
      throw const UnsafeImportException(sexualImportMessage);
    }
    final diagnostics = <Map<String, dynamic>>[];
    _reportConflicts(source, _nameKeys, 'character.name', diagnostics);
    _reportConflicts(source, _roleKeys, 'character.role', diagnostics);
    final name = _name(_string(source, _nameKeys), diagnostics);
    final role = _role(_string(source, _roleKeys), diagnostics);
    final mechanical = _jsonMechanical(source, diagnostics);

    // Unmapped card fields (first_mes, scenario, extensions, ...) live in
    // `data` for v2/v3 cards; keep them, and wrapper fields such as `spec`.
    final extensions = <String, dynamic>{
      for (final entry in source.entries)
        if (!_knownKeys.contains(entry.key)) entry.key: entry.value,
    };
    if (nested) {
      for (final entry in payload.entries) {
        if (!_knownKeys.contains(entry.key)) {
          extensions.putIfAbsent(entry.key, () => entry.value);
        }
      }
    }
    // A card's portrait is the picture of its PNG file (#1365): a name for
    // one of this device's pictures is not the card's to give.
    extensions.remove(portraitKey);
    if (boundSheet(extensions)) {
      diagnostics.add(
        _warning(
          DiagnosticCode.invalidNumericValue,
          'Numbers or items on the character sheet were cut to the limits',
          'character.mechanical',
        ),
      );
    }
    diagnostics.addAll(
      lorebookDiagnostics(lorebookOf({'extensions': extensions})),
    );
    return _card(
      character: {
        'name': name,
        'role': role,
        'description': _string(source, const [
          'description',
          'bio',
          'backstory',
        ]),
        'aliases': jsonStrings(_first(source, const ['aliases', 'nicknames'])),
        'goals': jsonStrings(_first(source, const ['goals', 'motivations'])),
        'personality': jsonStrings(
          _first(source, const ['personality', 'traits']),
        ),
        'mechanical': ?mechanical,
        'extensions': extensions,
      },
      sourceName: sourceName,
      sourceFormat: sourceFormat,
      diagnostics: diagnostics,
    );
  }

  /// Reads a card written as `#` heading sections: name, role, description,
  /// lists and stats. A `Locations` or `Places` section is kept as written
  /// under `extensions.markdown_locations` (#356). Sections it does not know
  /// are kept under `extensions.markdown_sections`.
  Map<String, dynamic> parseMarkdown(
    String content, {
    required String sourceName,
  }) {
    // Read as one text, so no section is missed.
    refuseUnsafeCard({'description': content}, null);
    if (refusesSexualContent && hasSexualizedContent(content)) {
      throw const UnsafeImportException(sexualImportMessage);
    }
    final values = <String, String>{};
    final lists = <String, List<String>>{};
    final unknown = <String, String>{};
    String? locations;
    final diagnostics = <Map<String, dynamic>>[];

    void assign(String key, String value, String heading) {
      final current = values[key];
      if (current != null && current != value) {
        diagnostics.add(_conflict('character.$key', sourceSection: heading));
      } else {
        values[key] = value;
      }
    }

    for (final (heading, body) in _sections(content)) {
      switch (_normalize(heading)) {
        case 'name' || 'character name' || 'full name':
          assign('name', _firstLine(body), heading);
        case 'role' || 'type':
          assign('role', _firstLine(body).toLowerCase(), heading);
        case 'description' || 'appearance' || 'backstory':
          assign('description', body, heading);
        case final key
            when const {
              'personality',
              'traits',
              'goals',
              'aliases',
              'inventory',
              'languages',
            }.contains(key):
          lists[key] = _items(body);
        case 'locations' || 'places':
          // Read as places by the lorebook reader (#356).
          locations = locations == null ? body : '$locations\n\n$body';
        case 'stats' || 'abilities' || 'ability scores' || 'mechanics':
          for (final MapEntry(:key, :value) in _statFields(body).entries) {
            assign(key, value, heading);
          }
        default:
          unknown[heading] = body;
          diagnostics.add({
            'code': DiagnosticCode.unsupportedField.wire,
            'severity': 'warning',
            'message': 'Unsupported section: $heading',
            'source_section': heading,
            'requires_review': false,
          });
      }
    }
    final name = _name(values['name'] ?? '', diagnostics);
    final role = _role(values['role'] ?? '', diagnostics);
    final mechanical = _markdownMechanical(values, diagnostics);
    final extensions = <String, dynamic>{
      if (unknown.isNotEmpty) 'markdown_sections': unknown,
      if (locations != null && locations.isNotEmpty)
        'markdown_locations': locations,
    };
    diagnostics.addAll(
      lorebookDiagnostics(lorebookOf({'extensions': extensions})),
    );
    return _card(
      character: {
        'name': name,
        'role': role,
        'description': values['description'] ?? '',
        'aliases': lists['aliases'] ?? <String>[],
        'goals': lists['goals'] ?? <String>[],
        'personality': lists['personality'] ?? <String>[],
        'mechanical': ?mechanical,
        'extensions': extensions,
      },
      sourceName: sourceName,
      sourceFormat: 'markdown',
      diagnostics: diagnostics,
    );
  }

  static final _heading = RegExp(r'#{1,6}\s');
  static final _listMarker = RegExp(r'^\s*(?:[-*+]\s+|\d+[.)]\s+)');

  /// The card's (heading, body) sections. Text before the first heading is
  /// not part of any section.
  static List<(String, String)> _sections(String markdown) {
    final sections = <(String, String)>[];
    String? heading;
    var body = <String>[];
    for (final line in const LineSplitter().convert(markdown)) {
      final match = _heading.matchAsPrefix(line);
      final title = match == null ? '' : line.substring(match.end).trim();
      if (title.isNotEmpty) {
        if (heading != null) sections.add((heading, body.join('\n').trim()));
        heading = title;
        body = [];
      } else if (heading != null) {
        body.add(line);
      }
    }
    if (heading != null) sections.add((heading, body.join('\n').trim()));
    return sections;
  }

  static String _normalize(String value) =>
      value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9 ]'), '').trim();

  static String _firstLine(String value) => const LineSplitter()
      .convert(value)
      .map((line) => line.trim())
      .firstWhere((line) => line.isNotEmpty, orElse: () => '');

  static List<String> _items(String value) => [
    for (final line in const LineSplitter().convert(value))
      if (line.replaceFirst(_listMarker, '').trim() case final item
          when item.isNotEmpty)
        item,
  ];

  /// The `label: value` lines of a stats section, by normalized label.
  static Map<String, String> _statFields(String value) {
    final fields = <String, String>{};
    for (final line in const LineSplitter().convert(value)) {
      var text = line.trim();
      if (text.startsWith('-') || text.startsWith('*')) {
        text = text.substring(1).trimLeft();
      }
      final colon = text.indexOf(':');
      if (colon <= 0) continue;
      fields[_normalize(text.substring(0, colon))] = text
          .substring(colon + 1)
          .trim();
    }
    return fields;
  }

  Map<String, dynamic>? _markdownMechanical(
    Map<String, String> values,
    List<Map<String, dynamic>> diagnostics,
  ) {
    final parsed = <String, dynamic>{};
    for (final MapEntry(key: label, value: target) in _markdownStats.entries) {
      final text = values[label];
      if (text == null) continue;
      final number = _firstInteger(text, signed: true);
      if (number == null) {
        diagnostics.add(
          _error(
            DiagnosticCode.invalidNumericValue,
            'Invalid numeric stat: $label',
            'character.mechanical.$target',
          ),
        );
      } else {
        parsed[target] = number;
      }
    }
    final abilities = <String, int>{};
    for (final ability in _abilities) {
      final text = values[ability];
      if (text == null) continue;
      final number = _firstInteger(text, signed: false);
      if (number == null) {
        diagnostics.add(
          _error(
            DiagnosticCode.invalidNumericValue,
            'Invalid ability score: $ability',
            'character.mechanical.ability_scores.$ability',
          ),
        );
      } else {
        abilities[ability] = number;
      }
    }
    if (abilities.isNotEmpty) {
      if (abilities.length < _abilities.length) {
        diagnostics.add(
          _warning(
            DiagnosticCode.incompleteAbilityScores,
            'Incomplete ability scores',
            'character.mechanical.ability_scores',
          ),
        );
      } else if (abilities.values.every(_validAbility)) {
        parsed['ability_scores'] = abilities;
      } else {
        diagnostics.add(
          _error(
            DiagnosticCode.outOfRangeAbilityScore,
            'Ability scores are outside the supported range',
            'character.mechanical.ability_scores',
          ),
        );
      }
    }
    if (parsed.isEmpty) return null;
    return _validated(parsed, diagnostics);
  }

  /// The first whole number in [text], as the backend's `\d+` search reads it.
  static int? _firstInteger(String text, {required bool signed}) {
    final match = RegExp(signed ? r'-?\d+' : r'\d+').firstMatch(text);
    return match == null ? null : int.tryParse(match.group(0)!);
  }

  static bool _validAbility(int? score) =>
      score != null && score >= 1 && score <= 30;

  Map<String, dynamic> _card({
    required Map<String, dynamic> character,
    required String sourceName,
    required String sourceFormat,
    required List<Map<String, dynamic>> diagnostics,
  }) {
    final now = _clock().toUtc();
    return {
      'character': {
        'id': newLocalId(now),
        ...character,
        'provenance': {
          'source_format': sourceFormat,
          'source_name': sourceName,
          'imported_at': now.toIso8601String(),
          'repair_status': diagnostics.isEmpty ? 'original' : 'needs_review',
        },
      },
      'diagnostics': diagnostics,
    };
  }

  Map<String, dynamic> _invalid({
    required String sourceName,
    required String sourceFormat,
    required DiagnosticCode code,
    required String message,
  }) => _card(
    character: {
      'name': unnamedCharacter,
      'role': 'npc',
      'description': '',
      'aliases': <String>[],
      'goals': <String>[],
      'personality': <String>[],
      'extensions': <String, dynamic>{},
    },
    sourceName: sourceName,
    sourceFormat: sourceFormat,
    diagnostics: [
      {
        'code': code.wire,
        'severity': 'error',
        'message': message,
        'requires_review': true,
      },
    ],
  );

  /// The card's name, or the placeholder with a diagnostic when it has none.
  static String _name(String value, List<Map<String, dynamic>> diagnostics) {
    final name = value.trim();
    if (name.isNotEmpty) return name;
    diagnostics.add(
      _error(
        DiagnosticCode.missingRequiredField,
        'Missing character name',
        'character.name',
      ),
    );
    return unnamedCharacter;
  }

  /// The card's role; anything unrecognised becomes an NPC for review.
  static String _role(String value, List<Map<String, dynamic>> diagnostics) {
    final normalized = value.trim().toLowerCase();
    if (_userRoles.contains(normalized)) return 'user';
    if (!_npcRoles.contains(normalized)) {
      diagnostics.add(
        _warning(
          DiagnosticCode.ambiguousRole,
          'Role is missing or ambiguous; defaulted to npc',
          'character.role',
        ),
      );
    }
    return 'npc';
  }

  static Map<String, dynamic> _conflict(
    String fieldPath, {
    String? sourceSection,
  }) => {
    ..._error(
      DiagnosticCode.conflictingField,
      'Conflicting values provided for $fieldPath',
      fieldPath,
    ),
    'source_section': ?sourceSection,
  };

  void _reportConflicts(
    Map<String, dynamic> source,
    List<String> keys,
    String fieldPath,
    List<Map<String, dynamic>> diagnostics,
  ) {
    // Compared as written, as the backend compares them: "Mara" and "mara"
    // conflict.
    final values = {
      for (final key in keys)
        if (source[key] is String && (source[key] as String).trim().isNotEmpty)
          (source[key] as String).trim(),
    };
    if (values.length > 1) diagnostics.add(_conflict(fieldPath));
  }

  /// The card's mechanics in the normalized shape. Null when the card has
  /// none or they are not valid, with a diagnostic for each problem.
  Map<String, dynamic>? _jsonMechanical(
    Map<String, dynamic> source,
    List<Map<String, dynamic>> diagnostics,
  ) {
    final raw = _first(source, _mechanicalKeys);
    if (raw == null) return null;
    if (raw is! Map<String, dynamic>) {
      diagnostics.add(
        _error(
          DiagnosticCode.unsupportedField,
          'Mechanical stats must be an object',
          'character.mechanical',
        ),
      );
      return null;
    }
    final values = <String, dynamic>{};
    for (final MapEntry(key: target, value: aliases) in _statAliases.entries) {
      final value = _first(raw, aliases);
      if (value == null) continue;
      final number = _integer(value);
      if (number == null) {
        diagnostics.add(
          _error(
            DiagnosticCode.invalidNumericValue,
            'Invalid numeric stat: $target',
            'character.mechanical.$target',
          ),
        );
      } else {
        values[target] = number;
      }
    }
    final abilities = _first(raw, const ['ability_scores', 'abilities']);
    if (abilities is Map<String, dynamic>) {
      final scores = {
        for (final ability in _abilities)
          if (abilities.containsKey(ability))
            ability: _integer(abilities[ability]),
      };
      if (scores.length == _abilities.length &&
          scores.values.every(_validAbility)) {
        values['ability_scores'] = scores;
      } else {
        diagnostics.add(
          _warning(
            DiagnosticCode.incompleteAbilityScores,
            'Ability scores are incomplete or invalid',
            'character.mechanical.ability_scores',
          ),
        );
      }
    }
    values.addAll(
      playValuesOf(
        raw,
        dropped: (key) => diagnostics.add(
          _warning(
            DiagnosticCode.invalidNumericValue,
            'Some of $key was left out or cut to the limits',
            'character.mechanical.$key',
          ),
        ),
      ),
    );
    return _validated(values, diagnostics);
  }

  /// [values], or null with a diagnostic when they break the backend's
  /// limits on mechanics.
  static Map<String, dynamic>? _validated(
    Map<String, dynamic> values,
    List<Map<String, dynamic>> diagnostics,
  ) {
    bool within(String key, int min, [int? max]) {
      final value = values[key] as int?;
      return value == null || (value >= min && (max == null || value <= max));
    }

    final current = values['hit_points_current'] as int?;
    final maximum = values['hit_points_maximum'] as int?;
    final valid =
        within('level', 1, 20) &&
        within('armor_class', 0) &&
        within('hit_points_current', 0) &&
        within('hit_points_maximum', 0) &&
        within('speed', 0) &&
        (current == null || maximum == null || current <= maximum);
    if (valid) return values;
    diagnostics.add(
      _error(
        DiagnosticCode.invalidNumericValue,
        'Mechanical stats failed validation',
        'character.mechanical',
      ),
    );
    return null;
  }

  /// [value] as a whole number, as Python's `int()` converts it: numbers
  /// are truncated and text must be a whole number.
  static int? _integer(Object? value) => switch (value) {
    final int number => number,
    final double number when number.isFinite => number.truncate(),
    final bool flag => flag ? 1 : 0,
    final String text => int.tryParse(text.trim()),
    _ => null,
  };

  static Map<String, dynamic> _error(
    DiagnosticCode code,
    String message,
    String fieldPath,
  ) => _diagnostic(code, 'error', message, fieldPath);

  static Map<String, dynamic> _warning(
    DiagnosticCode code,
    String message,
    String fieldPath,
  ) => _diagnostic(code, 'warning', message, fieldPath);

  static Map<String, dynamic> _diagnostic(
    DiagnosticCode code,
    String severity,
    String message,
    String fieldPath,
  ) => {
    'code': code.wire,
    'severity': severity,
    'message': message,
    'field_path': fieldPath,
    'requires_review': true,
  };

  /// The value of the first of [keys] that [source] has, even when it is
  /// null, as Python's `dict.get(key, fallback)` chains read it.
  static Object? _first(Map<String, dynamic> source, List<String> keys) {
    for (final key in keys) {
      if (source.containsKey(key)) return source[key];
    }
    return null;
  }

  static String _string(Map<String, dynamic> source, List<String> keys) {
    for (final key in keys) {
      final value = source[key];
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
    return '';
  }
}
