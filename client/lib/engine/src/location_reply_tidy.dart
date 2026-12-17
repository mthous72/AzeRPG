// Tidying a model reply before it is checked.
// Part of location_proposals.dart.

part of 'location_proposals.dart';

bool _playerVisible(Location place) => place.playerVisible;

final _camelHump = RegExp(r'([a-z0-9])([A-Z])');
final _spacesOrHyphens = RegExp(r'[\s-]+');

/// [key] as a field name: snake case, lower case, trimmed, with spaces and
/// hyphens as `_`. `buildingType` and `Building Type` are `building_type`.
String _fieldKey(String key) => pyStrip(
  key.replaceAllMapped(_camelHump, (match) => '${match[1]}_${match[2]}'),
).toLowerCase().replaceAll(_spacesOrHyphens, '_');

/// [value] as an enum word: lower case, trimmed, with spaces and hyphens as
/// `_`.
String _enumWord(String value) =>
    pyStrip(value).toLowerCase().replaceAll(_spacesOrHyphens, '_');

/// Words that mean no value.
const _placeholders = {'none', 'n/a', 'na', '-', 'unknown'};

bool _isBlank(Object? value) =>
    value == null ||
    (value is String &&
        (pyStrip(value).isEmpty ||
            _placeholders.contains(pyStrip(value).toLowerCase())));

/// The allowed values of each enum field of a location proposal.
const _enumFields = {
  'kind': LocationKind.values,
  'building_type': BuildingType.values,
  'visibility': Visibility.values,
  'discovery': LocationDiscovery.values,
};

/// Short and joined forms of the compass words.
const _compassForms = {
  'n': CompassDirection.north,
  'ne': CompassDirection.northEast,
  'northeast': CompassDirection.northEast,
  'e': CompassDirection.east,
  'se': CompassDirection.southEast,
  'southeast': CompassDirection.southEast,
  's': CompassDirection.south,
  'sw': CompassDirection.southWest,
  'southwest': CompassDirection.southWest,
  'w': CompassDirection.west,
  'nw': CompassDirection.northWest,
  'northwest': CompassDirection.northWest,
};

/// A turn's location [payload] with loose values fixed or left out (#407),
/// before [_change] checks it. Parts left out go to [dropped], and the
/// [LocationRepair] words to [repairs]. The name is not tidied.
Map<String, dynamic> _tidy(
  String proposalId,
  Map<String, dynamic> payload,
  List<DroppedLocationPart> dropped,
  Set<String> repairs,
) {
  void drop(String part, String problem) =>
      dropped.add(DroppedLocationPart(proposalId, part, problem));

  // Field names.
  final fields = <String, dynamic>{};
  for (final MapEntry(:key, :value) in payload.entries) {
    final field = _fieldKey(key);
    if (field != key) repairs.add(LocationRepair.keyFixed);
    if (const {'reason', 'type', 'id'}.contains(field)) {
      repairs.add(LocationRepair.reasonInUpdatesIgnored);
      continue;
    }
    if (!_proposalFields.contains(field)) {
      drop(LocationPart.field, 'a place has no such field');
      continue;
    }
    // The exact spelling wins over another one.
    if (field == key || !fields.containsKey(field)) fields[field] = value;
  }

  // Blanks.
  for (final field in [...fields.keys]) {
    if (field != 'name' && _isBlank(fields[field])) {
      fields.remove(field);
      repairs.add(LocationRepair.blankValueIgnored);
    }
  }

  // Enums.
  for (final MapEntry(key: field, value: allowed) in _enumFields.entries) {
    if (!fields.containsKey(field)) continue;
    final value = fields[field];
    final word = value is String ? _enumWord(value) : null;
    if (word != null && allowed.contains(word)) {
      if (word != value) repairs.add(LocationRepair.valueCaseFixed);
      fields[field] = word;
    } else {
      fields.remove(field);
      drop(LocationPart.value, '$field is not one the engine knows');
    }
  }

  // A building type belongs to a building.
  if (fields.containsKey('building_type')) {
    if (!fields.containsKey('kind')) {
      fields['kind'] = LocationKind.building;
      repairs.add(LocationRepair.kindFromBuildingType);
    } else if (fields['kind'] != LocationKind.building) {
      fields.remove('building_type');
      drop(LocationPart.value, 'only a building has a building type');
    }
  }

  // Text.
  if (fields.containsKey('description') && fields['description'] is! String) {
    fields.remove('description');
    drop(LocationPart.value, 'description is not text');
  }
  if (fields.containsKey('parent') && fields['parent'] is! String) {
    fields.remove('parent');
    drop(LocationPart.parent, 'the parent is not text');
  }

  // Aliases.
  if (fields.containsKey('aliases')) {
    var aliases = fields['aliases'];
    if (aliases is String) {
      aliases = [aliases];
      repairs.add(LocationRepair.aliasesWrapped);
    }
    if (aliases is List) {
      for (final alias in aliases) {
        if (alias is! String) drop(LocationPart.alias, 'an alias is not text');
      }
      fields['aliases'] = [
        for (final alias in aliases)
          if (alias is String) alias,
      ];
    } else {
      fields.remove('aliases');
      drop(LocationPart.alias, 'the aliases are not a list');
    }
  }

  // Links.
  if (fields.containsKey('links')) {
    var links = fields['links'];
    if (links is Map) {
      links = [links];
      repairs.add(LocationRepair.linksWrapped);
    }
    if (links is List) {
      fields['links'] = [
        for (final link in links) ?_tidyLink(link, drop, repairs),
      ];
    } else {
      fields.remove('links');
      drop(LocationPart.link, 'the links are not a list');
    }
  }
  return fields;
}

/// One proposed [link] with loose values fixed, or null when it is left
/// out.
Map<String, dynamic>? _tidyLink(
  Object? link,
  void Function(String part, String problem) drop,
  Set<String> repairs,
) {
  if (link is! Map) {
    drop(LocationPart.link, 'a link is not an object');
    return null;
  }
  final fields = <String, Object?>{};
  for (final MapEntry(:key, :value) in link.entries) {
    final field = key is String ? _fieldKey(key) : null;
    if (field == null || field != key || !_linkFields.contains(field)) {
      repairs.add(LocationRepair.keyFixed);
    }
    if (field == null || !_linkFields.contains(field)) continue;
    if (field == key || !fields.containsKey(field)) fields[field] = value;
  }
  final to = fields['to'];
  if (to is! String || pyStrip(to).isEmpty) {
    drop(LocationPart.link, 'a link names no place');
    return null;
  }
  String? read(String field, String? Function(String word) known) {
    final value = fields[field];
    if (_isBlank(value)) return null;
    final word = value is String ? known(_enumWord(value)) : null;
    if (word == null) {
      drop(LocationPart.link, 'its $field is not one the engine knows');
      return null;
    }
    if (word != value) repairs.add(LocationRepair.valueCaseFixed);
    return word;
  }

  return {
    'to': to,
    'direction': read(
      'direction',
      (word) =>
          CompassDirection.values.contains(word) ? word : _compassForms[word],
    ),
    'distance': read(
      'distance',
      (word) => LinkDistance.values.contains(word) ? word : null,
    ),
  };
}
