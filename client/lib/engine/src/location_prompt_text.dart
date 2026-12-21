// Place text for the turn prompt.
// Part of location_proposals.dart.

part of 'location_proposals.dart';

/// The place changed most recently (by `updated_at`, then `created_at`,
/// then ID), or null when there are none. The prompt uses it only when the
/// campaign has no current place (#347).
String? latestChangedPlaceId(Iterable<Location> places) {
  final latest = [...places]..sort(_latestFirst);
  return latest.isEmpty ? null : latest.first.id;
}

int _latestFirst(Location a, Location b) {
  final byUpdate = compareTimestamps(b.updatedAt, a.updatedAt);
  if (byUpdate != 0) return byUpdate;
  final byCreation = compareTimestamps(b.createdAt, a.createdAt);
  return byCreation != 0 ? byCreation : b.id.compareTo(a.id);
}

/// The places of [map], most relevant first: the place [focusId] names,
/// the places it is inside (nearest first), the places inside it, the
/// places it is linked with, then the places [inPlay] names (the turn's
/// own window of text), then those [sticky] names (the last turns'), then
/// the rest, each group with the most recently changed first (#993).
List<Location> placesByRelevance(
  LocationMap map, {
  String? focusId,
  NamesInPlay inPlay = NamesInPlay.none,
  NamesInPlay sticky = NamesInPlay.none,
}) {
  final ordered = <String, Location>{};
  void add(Location? location) {
    if (location != null) ordered.putIfAbsent(location.id, () => location);
  }

  final focus = focusId == null ? null : map[focusId];
  if (focus != null) {
    add(focus);
    map.ancestorsOf(focus).forEach(add);
    map.childrenOf(focus.id).forEach(add);
    for (final route in map.routesOf(focus.id)) {
      add(map[route.to]);
    }
  }
  final latest = [...map.locations]..sort(_latestFirst);
  bool named(NamesInPlay names, Location place) =>
      !names.isEmpty && [place.name, ...place.aliases].any(names.mentionedIn);
  latest.where((place) => named(inPlay, place)).forEach(add);
  latest.where((place) => named(sticky, place)).forEach(add);
  latest.forEach(add);
  return ordered.values.toList();
}

/// The places the player may know, for the scene context: "Known places:"
/// and a line for each of the first [maxKnownPlacesInPrompt] by relevance
/// (see [placesByRelevance]), or '' when there are none. A line names only
/// places the player may know.
String knownPlacesText(
  LocationMap? map, {
  String? focusId,
  NamesInPlay inPlay = NamesInPlay.none,
  NamesInPlay sticky = NamesInPlay.none,
}) {
  if (map == null) return '';
  final places = [
    for (final place in placesByRelevance(
      map,
      focusId: focusId,
      inPlay: inPlay,
      sticky: sticky,
    ))
      if (place.playerVisible) place,
  ].take(maxKnownPlacesInPrompt);
  if (places.isEmpty) return '';
  return [
    'Known places:',
    for (final place in places)
      _placeLine(place, map, (other) => other.playerVisible),
  ].join('\n');
}

/// The places the player does not know yet, for the engine's protected
/// instructions: [hiddenPlacesHeading] and a line for each of the first
/// [maxHiddenPlacesInPrompt] by relevance, or '' when there are none.
String hiddenPlacesText(LocationMap? map, {String? focusId}) {
  if (map == null) return '';
  final places = [
    for (final place in placesByRelevance(map, focusId: focusId))
      if (!place.playerVisible) place,
  ].take(maxHiddenPlacesInPrompt);
  if (places.isEmpty) return '';
  return [
    hiddenPlacesHeading,
    for (final place in places) _placeLine(place, map, (_) => true),
  ].join('\n');
}

/// The campaign's places for an outline's system message, hidden ones
/// included, or '' when there are none: [outlinePlacesHeading] and a line
/// for each of the first [maxPlacesInOutlinePrompt] by relevance (see
/// [placesByRelevance]).
String outlinePlacesText(LocationMap? map) {
  if (map == null) return '';
  final places = placesByRelevance(map).take(maxPlacesInOutlinePrompt);
  if (places.isEmpty) return '';
  return [
    outlinePlacesHeading,
    for (final place in places) _placeLine(place, map, (_) => true),
  ].join('\n');
}

/// Where the outline plans the active scene, for the engine's protected
/// instructions (#352), or '' when the scene has no place or it is not
/// stored. Its name goes through [promptPlaceName].
String scenePlaceText(LocationMap? map, String? placeId) {
  final place = map == null || placeId == null ? null : map[placeId];
  if (place == null) return '';
  return 'The outline plans this scene at ${promptPlaceName(place.name)}. '
      'Take the scene there when the story allows; if the player does not '
      'know it yet, reveal it only as the location contract says.';
}

/// One place as the prompt lists it, such as
/// `- The Rusty Anchor (building, tavern; also called the tavern; inside
/// Saltmarsh; the Mill to the north, near): A smoky tavern.` Other places
/// are named only when [named] allows it.
String _placeLine(
  Location place,
  LocationMap map,
  bool Function(Location other) named,
) {
  String nameOf(Location location) => promptPlaceName(location.name);
  final parent = map.parentOf(place);
  final details = [
    [place.kind, ?place.buildingType].join(', '),
    if (place.aliases.isNotEmpty)
      'also called ${[for (final alias in place.aliases) pyPromptLine(alias, _placeTextLength)].join(', ')}',
    if (parent != null && named(parent)) 'inside ${nameOf(parent)}',
    for (final route in map.routesOf(place.id))
      if (map[route.to] case final other? when named(other))
        [
          nameOf(other),
          if (route.direction case final direction?)
            ' to the ${_words(direction)}',
          if (route.distance case final distance?) ', $distance',
        ].join(),
  ];
  final description = pyPromptLine(place.description, _placeTextLength);
  return '- ${nameOf(place)} (${details.join('; ')})'
      '${description.isEmpty ? '' : ': $description'}';
}

/// A place's [name] as the prompt gives it: on one line, trimmed and cut
/// to 100 characters.
String promptPlaceName(String name) => pyPromptLine(name, _placeNameLength);
