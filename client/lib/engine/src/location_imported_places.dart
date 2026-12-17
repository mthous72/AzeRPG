// Applying places imported with a card or lorebook.
// Part of location_proposals.dart.

part of 'location_proposals.dart';

/// A place imported with a card (#356) or a lorebook (#357).
typedef ImportedPlace = ({
  String name,
  List<String> aliases,
  String description,
  bool visible,
});

/// What [applyImportedPlaces] did with one place.
abstract final class ImportedPlaceOutcome {
  /// A new place.
  static const created = 'created';

  /// It matched a known place and gave it new aliases.
  static const merged = 'merged';

  /// It matched a known place and had nothing to add.
  static const unchanged = 'unchanged';

  /// The checks refused it.
  static const rejected = 'rejected';
}

/// What [applyImportedPlaces] changed.
class ImportedPlacesChanges {
  const ImportedPlacesChanges({
    required this.outcomes,
    this.created = const [],
    this.updated = const [],
    this.rows = const [],
    this.aliasesDropped = 0,
  });

  /// One entry per place, in the order given: an [ImportedPlaceOutcome]
  /// and the ID of the place it created or matched.
  final List<({String outcome, String? placeId})> outcomes;

  /// The places created, as they are saved.
  final List<Location> created;

  /// The known places that gained aliases, as they are saved.
  final List<Location> updated;

  /// The places to save.
  final List<Location> rows;

  /// Aliases left out because another place already had them.
  final int aliasesDropped;

  int _count(String outcome) =>
      outcomes.where((item) => item.outcome == outcome).length;

  int get merged => _count(ImportedPlaceOutcome.merged);
  int get unchanged => _count(ImportedPlaceOutcome.unchanged);
  int get rejected => _count(ImportedPlaceOutcome.rejected);
}

/// Adds [places] to [existing], a campaign's stored places.
///
/// A place whose name or alias matches a known place (by [locationKey],
/// hidden places included) only gives that place its new aliases; its name,
/// description, kind, visibility and source stay. A new place has
/// [source], kind other, heard_of, no parent or links, and player
/// visibility when `visible`, else director. An alias another place has is
/// left out. Later places in the list see earlier ones, so two cards with
/// the same place make one. New places are laid out once at the end, as in
/// [applyStoryPlaces]. [source] must be `card` or `lorebook`. This never
/// throws for a bad place.
ImportedPlacesChanges applyImportedPlaces(
  List<ImportedPlace> places, {
  List<Location> existing = const [],
  String source = LocationSource.card,
  EngineEnv env = const EngineEnv(),
}) {
  if (source != LocationSource.card && source != LocationSource.lorebook) {
    throw ArgumentError.value(source, 'source', 'not card or lorebook');
  }
  final outcomes = <({String outcome, String? placeId})>[
    for (final _ in places)
      (outcome: ImportedPlaceOutcome.rejected, placeId: null),
  ];
  LocationMap map;
  try {
    map = LocationMap(existing);
  } on LocationMapError {
    // The engine never builds on a map it cannot check.
    return ImportedPlacesChanges(outcomes: outcomes);
  }
  final hidden = _Origin(
    source: source,
    changesPlayFields: false,
    holdsLinksOnPlay: false,
    newVisibility: Visibility.director,
  );
  final shown = _Origin(
    source: source,
    changesPlayFields: false,
    holdsLinksOnPlay: false,
    newVisibility: Visibility.player,
  );
  final createdIds = <String>[];
  final updatedIds = <String>[];
  var aliasesDropped = 0;
  var layOut = false;

  int droppedAliases(List<DroppedLocationPart> parts) =>
      parts.where((part) => part.part == LocationPart.alias).length;

  for (var i = 0; i < places.length; i++) {
    final place = places[i];
    final origin = place.visible ? shown : hidden;
    Location? found;
    for (final name in [place.name, ...place.aliases]) {
      if (pyStrip(name).isEmpty) continue;
      found = map.find(name);
      if (found != null) break;
    }
    final payload = found == null
        ? <String, dynamic>{
            'name': place.name,
            'aliases': place.aliases,
            'description': place.description,
          }
        : <String, dynamic>{
            'name': found.name,
            'aliases': [
              if (locationKey(place.name) != locationKey(found.name))
                place.name,
              ...place.aliases,
            ],
          };
    final parts = <DroppedLocationPart>[];
    try {
      final change = _change(
        origin,
        'import-$i',
        payload,
        map,
        env,
        parts,
        <LocationContradiction>[],
      );
      try {
        map = LocationMap([
          for (final location in map.locations)
            location.id == change.place.id ? change.place : location,
          if (change.created) change.place,
        ]);
      } on LocationMapError {
        continue;
      }
      aliasesDropped += droppedAliases(parts);
      if (change.created) {
        createdIds.add(change.place.id);
        layOut = true;
      } else if (!createdIds.contains(change.place.id) &&
          !updatedIds.contains(change.place.id)) {
        updatedIds.add(change.place.id);
      }
      outcomes[i] = (
        outcome: change.created
            ? ImportedPlaceOutcome.created
            : ImportedPlaceOutcome.merged,
        placeId: change.place.id,
      );
    } on ProposalRejection catch (rejection) {
      if (rejection.keepsParts) aliasesDropped += droppedAliases(parts);
      if (identical(rejection, _unchanged) && found != null) {
        outcomes[i] = (
          outcome: ImportedPlaceOutcome.unchanged,
          placeId: found.id,
        );
      }
    } on EngineValueError {
      // Left as rejected.
    }
  }

  final placed = <String>{};
  if (layOut) {
    final layout = layOutMap(map);
    map = layout.map;
    placed.addAll([for (final location in layout.placed) location.id]);
  }
  final saved = {...createdIds, ...updatedIds, ...placed};
  final finalMap = map;
  return ImportedPlacesChanges(
    outcomes: outcomes,
    created: [for (final id in createdIds) finalMap[id]!],
    updated: [for (final id in updatedIds) finalMap[id]!],
    rows: [
      for (final location in finalMap.locations)
        if (saved.contains(location.id)) location,
    ],
    aliasesDropped: aliasesDropped,
  );
}
