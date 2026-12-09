import 'dart:convert';
import 'dart:typed_data';

import '../characters/character_card.dart';
import '../ids.dart';
import 'png_card_reader.dart';

/// Parses character cards on-device into the same preview shape the backend
/// returns: `{'character': {...}, 'diagnostics': [...]}`.
///
/// Problems are reported as diagnostics instead of exceptions, so the review
/// screen can show them and block saving on errors.
class LocalCardParser {
  LocalCardParser(
      {PngCardReader pngReader = const PngCardReader(),
      DateTime Function()? clock})
      : _pngReader = pngReader,
        _clock = clock ?? DateTime.now;

  final PngCardReader _pngReader;
  final DateTime Function() _clock;

  static const _nameKeys = ['name', 'character_name', 'char_name'];
  static const _roleKeys = ['role', 'type', 'character_type'];
  static const _userRoles = {'user', 'player', 'protagonist', 'pc'};
  static const _npcRoles = {
    'npc',
    'non-player character',
    'non player character'
  };

  /// Fields mapped onto the normalized character. Everything else in the card
  /// is preserved under `extensions.unmapped_fields`.
  static const _mappedKeys = {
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
    'extensions',
  };

  /// Where a card keeps its mechanics, in the order they are looked for.
  static const _mechanicalKeys = ['mechanical', 'stats', 'system'];

  /// The mechanics read from a card, with the names each may have. Other
  /// mechanics in the card are not imported, as in the backend importer.
  static const _statAliases = {
    'level': ['level'],
    'armor_class': ['armor_class', 'armorClass', 'ac'],
    'hit_points_current': ['hit_points_current', 'current_hp', 'hp'],
    'hit_points_maximum': ['hit_points_maximum', 'max_hp', 'hp_max'],
    'speed': ['speed'],
  };

  static const _abilities = [
    'strength',
    'dexterity',
    'constitution',
    'intelligence',
    'wisdom',
    'charisma',
  ];

  Map<String, dynamic> parseJson(String content,
          {required String sourceName}) =>
      _parseJson(content, sourceName: sourceName, sourceFormat: 'json');

  Map<String, dynamic> parsePng(Uint8List bytes, {required String sourceName}) {
    final PngCardPayload payload;
    try {
      payload = _pngReader.read(bytes);
    } on PngCardException catch (error) {
      return _invalid(
        sourceName: sourceName,
        sourceFormat: 'png',
        code: error.error == PngCardError.missingMetadata
            ? 'missing_required_field'
            : 'unsupported_field',
        message: error.message,
      );
    }
    return _parseJson(payload.json,
        sourceName: sourceName,
        sourceFormat: 'png',
        provenance: {'png_keyword': payload.keyword});
  }

  Map<String, dynamic> parseMarkdown(String content,
      {required String sourceName}) {
    final fields = <String, String>{};
    for (final line in const LineSplitter().convert(content)) {
      final match = RegExp(r'^\s*#?\s*([^:]+):\s*(.*)$').firstMatch(line);
      if (match != null) {
        fields.putIfAbsent(
            match.group(1)!.trim().toLowerCase(), () => match.group(2)!.trim());
      }
    }
    final diagnostics = <Map<String, dynamic>>[];
    var name = fields['name'] ?? fields['character'] ?? '';
    if (name.isEmpty) {
      diagnostics.add(_missingName());
      name = unnamedCharacter;
    }
    final role = _role((fields['role'] ?? '').toLowerCase(), diagnostics);
    return _card(
      character: {
        'name': name,
        'role': role,
        'description': content,
        'aliases': <String>[],
        'goals': <String>[],
        'personality': <String>[],
        'extensions': <String, dynamic>{},
      },
      sourceName: sourceName,
      sourceFormat: 'markdown',
      diagnostics: diagnostics,
    );
  }

  Map<String, dynamic> _parseJson(
    String content, {
    required String sourceName,
    required String sourceFormat,
    Map<String, dynamic> provenance = const {},
  }) {
    final Object? payload;
    try {
      payload = jsonDecode(content);
    } on FormatException {
      return _invalid(
          sourceName: sourceName,
          sourceFormat: sourceFormat,
          code: 'invalid_json',
          message: 'Invalid JSON character card.');
    }
    if (payload is! Map<String, dynamic>) {
      return _invalid(
          sourceName: sourceName,
          sourceFormat: sourceFormat,
          code: 'unsupported_field',
          message: 'JSON character card must contain an object.');
    }
    // Chara Card v2/v3 nest the character under `data`.
    final nested = payload['data'] is Map<String, dynamic>;
    final source = nested ? payload['data'] as Map<String, dynamic> : payload;
    final diagnostics = <Map<String, dynamic>>[];
    _reportConflicts(source, _nameKeys, 'character.name', diagnostics);
    _reportConflicts(source, _roleKeys, 'character.role', diagnostics);

    var name = _string(source, _nameKeys);
    if (name.isEmpty) {
      diagnostics.add(_missingName());
      name = unnamedCharacter;
    }
    final role = _role(_string(source, _roleKeys).toLowerCase(), diagnostics);
    final mechanical = _mechanical(source, diagnostics);

    final unmapped = <String, dynamic>{
      for (final entry in source.entries)
        if (!_mappedKeys.contains(entry.key)) entry.key: entry.value,
    };
    final extensions = <String, dynamic>{
      if (source['extensions'] is Map<String, dynamic>)
        ...source['extensions'] as Map<String, dynamic>,
      if (unmapped.isNotEmpty) 'unmapped_fields': unmapped,
    };
    final spec = nested ? payload['spec'] : null;
    return _card(
      character: {
        'name': name,
        'role': role,
        'description':
            _string(source, const ['description', 'bio', 'backstory']),
        'aliases': _strings(source['aliases'] ?? source['nicknames']),
        'goals': _strings(source['goals'] ?? source['motivations']),
        'personality': _strings(source['personality'] ?? source['traits']),
        if (mechanical != null) 'mechanical': mechanical,
        'extensions': extensions,
      },
      sourceName: sourceName,
      sourceFormat: sourceFormat,
      diagnostics: diagnostics,
      provenance: {
        ...provenance,
        if (spec is String) 'spec': spec,
        if (nested && payload['spec_version'] is String)
          'spec_version': payload['spec_version'],
      },
    );
  }

  Map<String, dynamic> _card({
    required Map<String, dynamic> character,
    required String sourceName,
    required String sourceFormat,
    required List<Map<String, dynamic>> diagnostics,
    Map<String, dynamic> provenance = const {},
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
          ...provenance,
        },
      },
      'diagnostics': diagnostics,
    };
  }

  Map<String, dynamic> _invalid({
    required String sourceName,
    required String sourceFormat,
    required String code,
    required String message,
  }) =>
      _card(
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
            'code': code,
            'severity': 'error',
            'message': message,
            'requires_review': true,
          }
        ],
      );

  String _role(String value, List<Map<String, dynamic>> diagnostics) {
    if (_userRoles.contains(value)) return 'user';
    if (_npcRoles.contains(value)) return 'npc';
    diagnostics.add({
      'code': 'ambiguous_role',
      'severity': 'warning',
      'message': 'Role is missing or ambiguous; confirm the selected role.',
      'field_path': 'character.role',
      'requires_review': true,
    });
    return 'npc';
  }

  Map<String, dynamic> _missingName() => {
        'code': 'missing_required_field',
        'severity': 'error',
        'message': 'Missing character name.',
        'field_path': 'character.name',
        'requires_review': true,
      };

  void _reportConflicts(Map<String, dynamic> source, List<String> keys,
      String fieldPath, List<Map<String, dynamic>> diagnostics) {
    // Compared as written, as the backend compares them: "Mara" and "mara"
    // conflict.
    final values = {
      for (final key in keys)
        if (source[key] is String && (source[key] as String).trim().isNotEmpty)
          (source[key] as String).trim(),
    };
    if (values.length > 1) {
      diagnostics.add({
        'code': 'conflicting_field',
        'severity': 'error',
        'message': 'Conflicting values provided for $fieldPath.',
        'field_path': fieldPath,
        'requires_review': true,
      });
    }
  }

  /// The card's mechanics in the normalized shape, read as the backend's
  /// JSON importer reads them. Null when the card has none or they are not
  /// valid, with a diagnostic for each problem.
  Map<String, dynamic>? _mechanical(
      Map<String, dynamic> source, List<Map<String, dynamic>> diagnostics) {
    final key = _mechanicalKeys.firstWhere(source.containsKey,
        orElse: () => _mechanicalKeys.first);
    final raw = source[key];
    if (raw == null) return null;
    if (raw is! Map<String, dynamic>) {
      diagnostics.add(_error('unsupported_field',
          'Mechanical stats must be an object.', 'character.mechanical'));
      return null;
    }
    final values = <String, dynamic>{};
    for (final MapEntry(key: target, value: aliases) in _statAliases.entries) {
      final alias = aliases.where(raw.containsKey).firstOrNull;
      final value = alias == null ? null : raw[alias];
      if (value == null) continue;
      final number = _integer(value);
      if (number == null) {
        diagnostics.add(_error('invalid_numeric_value',
            'Invalid numeric stat: $target.', 'character.mechanical.$target'));
      } else {
        values[target] = number;
      }
    }
    final abilities = raw['ability_scores'] ?? raw['abilities'];
    if (abilities is Map<String, dynamic>) {
      final scores = {
        for (final ability in _abilities)
          if (abilities.containsKey(ability))
            ability: _integer(abilities[ability]),
      };
      if (scores.length == _abilities.length &&
          scores.values.every((s) => s != null && s >= 1 && s <= 30)) {
        values['ability_scores'] = scores;
      } else {
        diagnostics.add({
          'code': 'incomplete_ability_scores',
          'severity': 'warning',
          'message': 'Ability scores are incomplete or invalid.',
          'field_path': 'character.mechanical.ability_scores',
          'requires_review': true,
        });
      }
    }
    if (!_validMechanics(values)) {
      diagnostics.add(_error('invalid_numeric_value',
          'Mechanical stats failed validation.', 'character.mechanical'));
      return null;
    }
    return values;
  }

  /// The backend's limits on the mechanics a card can set.
  static bool _validMechanics(Map<String, dynamic> values) {
    bool within(String key, int min, [int? max]) {
      final value = values[key] as int?;
      return value == null || (value >= min && (max == null || value <= max));
    }

    final current = values['hit_points_current'] as int?;
    final maximum = values['hit_points_maximum'] as int?;
    return within('level', 1, 20) &&
        within('armor_class', 0) &&
        within('hit_points_current', 0) &&
        within('hit_points_maximum', 0) &&
        within('speed', 0) &&
        (current == null || maximum == null || current <= maximum);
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
          String code, String message, String fieldPath) =>
      {
        'code': code,
        'severity': 'error',
        'message': message,
        'field_path': fieldPath,
        'requires_review': true,
      };

  String _string(Map<String, dynamic> source, List<String> keys) {
    for (final key in keys) {
      final value = source[key];
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
    return '';
  }

  /// Accepts a list of strings or a single string (as Chara Card v2 stores
  /// `personality`).
  List<String> _strings(Object? value) {
    if (value is String) {
      return value.trim().isEmpty ? <String>[] : [value.trim()];
    }
    if (value is List) {
      return [
        for (final item in value)
          if (item is String && item.trim().isNotEmpty) item.trim(),
      ];
    }
    return <String>[];
  }
}
