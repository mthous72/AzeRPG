// Applying story-map places.
// Part of location_proposals.dart.

part of 'location_proposals.dart';

/// What happened to one story-map proposal (see [applyStoryPlaces]).
abstract final class StoryPlaceOutcome {
  /// A new story place.
  static const created = 'created';

  /// It matched a place the player knows, and added to it.
  static const known = 'known';

  /// It matched a place the player knows, and had nothing to add.
  static const unchanged = 'unchanged';

  /// It matched a place hidden from the player, which is left alone.
  static const hidden = 'hidden';

  /// The checks refused it.
  static const rejected = 'rejected';
}

/// A turn of the campaign, as [applyStoryPlaces] links it to a place.
typedef StoryTurnRef = ({String id, int sequence, String? placeId});

/// What the places kept from "Build map from the story so far" changed.
class StoryMapChanges {
  const StoryMapChanges({
    required this.outcomes,
    this.created = const [],
    this.updated = const [],
    this.rows = const [],
    this.turnPlaces = const {},
    this.dropped = const [],
    this.contradictions = const [],
    this.turnsUnclear = 0,
    this.map,
  });

  /// Per proposal, in the order given: its outcome (see
  /// [StoryPlaceOutcome]) and, unless it was rejected or hidden, the ID of
  /// its place.
  final List<({String outcome, String? placeId})> outcomes;

  /// The places created, as they are saved.
  final List<Location> created;

  /// The known places changed, as they are saved.
  final List<Location> updated;

  /// The places to save, as [LocationChanges.rows].
  final List<Location> rows;

  /// Turn ID to place ID, only for turns that had no place.
  final Map<String, String> turnPlaces;

  final List<DroppedLocationPart> dropped;
  final List<LocationContradiction> contradictions;

  /// The turns two unrelated places claimed, left with no place.
  final int turnsUnclear;

  /// The campaign's places after the change, or null when the stored places
  /// do not fit together.
  final LocationMap? map;
}

/// The places [proposals] give, from a story-map reply the player reviewed,
/// checked against [existing], the campaign's stored places, and the
/// [turns] of the campaign they say ended at each place.
///
/// The rules are a turn's (see [applyLocationProposals]), except:
///
/// - A new place is from the story, has no turn, and is player-visible. It
///   is visited when the proposal says so or a turn is linked to it.
/// - A proposal that names a place hidden from the player, by its name or an
///   alias, is left out ([StoryPlaceOutcome.hidden]). A parent or link that
///   names one is dropped, as if no place had that name.
/// - A known place only gains aliases, links and a visit. Its kind,
///   building type, description and parent never change, wherever it came
///   from.
/// - A new link is held by the place the proposal is about, so a restore
///   does not take it away.
/// - There is no cap but the reply's. A proposal comes after the one its
///   parent names, and links to later proposals are added once those exist.
///
/// A turn that has no place is linked to the place whose proposal names it,
/// unless that place is from play. A turn two places claim goes to the one
/// inside the other, or else stays with no place ([StoryMapChanges.turnsUnclear]).
///
/// Places that are new or have no position are laid out once at the end.
/// This never throws for a bad proposal.
StoryMapChanges applyStoryPlaces(
  List<StoryPlaceProposal> proposals, {
  List<Location> existing = const [],
  List<StoryTurnRef> turns = const [],
  EngineEnv env = const EngineEnv(),
}) {
  final outcomes = <({String outcome, String? placeId})>[
    for (final _ in proposals)
      (outcome: StoryPlaceOutcome.rejected, placeId: null),
  ];
  LocationMap map;
  try {
    map = LocationMap(existing);
  } on LocationMapError {
    // The engine never builds on a map it cannot check.
    return StoryMapChanges(outcomes: outcomes);
  }
  const origin = _Origin(
    source: LocationSource.story,
    changesPlayFields: false,
    holdsLinksOnPlay: false,
    usable: _playerVisible,
    newVisibility: Visibility.player,
  );

  List<String> namesOf(StoryPlaceProposal proposal) => [
    proposal.name,
    if (proposal.updates['aliases'] case final List aliases)
      for (final alias in aliases)
        if (alias is String) alias,
  ];

  // Proposals that name a hidden place are left out.
  final open = <int>[];
  for (var i = 0; i < proposals.length; i++) {
    final hidden = namesOf(proposals[i])
        .any((name) => map.find(name)?.playerVisible == false);
    if (hidden) {
      outcomes[i] = (outcome: StoryPlaceOutcome.hidden, placeId: null);
    } else {
      open.add(i);
    }
  }

  // Each proposal after the one its parent names, else in reply order.
  final byKey = <String, int>{};
  for (final i in open) {
    for (final name in namesOf(proposals[i])) {
      byKey.putIfAbsent(locationKey(name), () => i);
    }
  }
  final order = <int>[];
  final visiting = <int>{};
  void visit(int i) {
    if (order.contains(i) || !visiting.add(i)) return;
    if (proposals[i].updates['parent'] case final String parent) {
      final before = byKey[locationKey(parent)];
      if (before != null && before != i) visit(before);
    }
    order.add(i);
  }

  open.forEach(visit);

  // Links to a later proposal wait until it is applied.
  final deferred = <int, List<Object?>>{};
  final payloads = <int, Map<String, dynamic>>{};
  for (var at = 0; at < order.length; at++) {
    final i = order[at];
    final later = {
      for (final j in order.skip(at + 1))
        for (final name in namesOf(proposals[j])) locationKey(name),
    };
    final updates = proposals[i].updates;
    final links = updates['links'];
    if (links is! List) {
      payloads[i] = updates;
      continue;
    }
    bool waits(Object? link) {
      if (link is Map && link['to'] is String) {
        final to = link['to'] as String;
        return map.find(to) == null && later.contains(locationKey(to));
      }
      return false;
    }

    final now = [
      for (final link in links)
        if (!waits(link)) link,
    ];
    final wait = [
      for (final link in links)
        if (waits(link)) link,
    ];
    if (wait.isNotEmpty) deferred[i] = wait;
    payloads[i] = {...updates, 'links': now};
  }

  final createdIds = <String>[];
  final updatedIds = <String>[];
  final dropped = <DroppedLocationPart>[];
  final contradictions = <LocationContradiction>[];
  var layOut = false;

  /// Applies [payload]; returns the outcome, or null when it was refused.
  ({String outcome, String? placeId})? apply(
    String proposalId,
    Map<String, dynamic> payload,
  ) {
    final parts = <DroppedLocationPart>[];
    final found = <LocationContradiction>[];
    final name = payload['name'];
    final matched = name is String ? _find(map, name, origin) : null;
    try {
      final change = _change(
        origin,
        proposalId,
        payload,
        map,
        env,
        parts,
        found,
      );
      final replaced = {
        change.place.id: change.place,
        for (final other in change.others) other.id: other,
      };
      try {
        map = LocationMap([
          for (final location in map.locations)
            replaced[location.id] ?? location,
          if (change.created) change.place,
        ]);
      } on LocationMapError {
        return null;
      }
      if (change.created) createdIds.add(change.place.id);
      for (final place in [
        if (change.changed && !change.created) change.place,
        ...change.others,
      ]) {
        if (!createdIds.contains(place.id) && !updatedIds.contains(place.id)) {
          updatedIds.add(place.id);
        }
      }
      layOut = layOut || change.layOut;
      dropped.addAll(parts);
      contradictions.addAll(found);
      return (
        outcome: change.created
            ? StoryPlaceOutcome.created
            : StoryPlaceOutcome.known,
        placeId: change.place.id,
      );
    } on ProposalRejection catch (rejection) {
      if (rejection.keepsParts) {
        dropped.addAll(parts);
        contradictions.addAll(found);
      }
      return identical(rejection, _unchanged) && matched != null
          ? (outcome: StoryPlaceOutcome.unchanged, placeId: matched.id)
          : null;
    } on EngineValueError {
      return null;
    }
  }

  for (final i in order) {
    if (apply('story-$i', payloads[i]!) case final result?) {
      outcomes[i] = result;
    }
  }
  for (final MapEntry(key: i, value: links) in deferred.entries) {
    final placeId = outcomes[i].placeId;
    final place = placeId == null ? null : map[placeId];
    if (place == null) continue;
    final result = apply('story-$i', {'name': place.name, 'links': links});
    if (result != null && outcomes[i].outcome == StoryPlaceOutcome.unchanged) {
      outcomes[i] = (outcome: StoryPlaceOutcome.known, placeId: place.id);
    }
  }

  // Turns with no place, linked to the places that claim them.
  final claims = <int, Set<String>>{};
  for (var i = 0; i < proposals.length; i++) {
    final placeId = outcomes[i].placeId;
    final place = placeId == null ? null : map[placeId];
    if (place == null || place.source == LocationSource.play) continue;
    for (final sequence in proposals[i].turns) {
      (claims[sequence] ??= {}).add(place.id);
    }
  }
  final turnPlaces = <String, String>{};
  var turnsUnclear = 0;
  for (final turn in turns) {
    final claimed = claims[turn.sequence];
    if (claimed == null || (turn.placeId ?? '').isNotEmpty) continue;
    // The one place inside all the others.
    final inner = claimed.where((id) {
      final inside = {for (final a in map.ancestorsOf(map[id]!)) a.id};
      return claimed.every((other) => other == id || inside.contains(other));
    });
    if (inner.length == 1) {
      turnPlaces[turn.id] = inner.single;
    } else {
      turnsUnclear++;
    }
  }

  // A new place a turn ended at was visited.
  final visited = {
    for (final placeId in turnPlaces.values)
      if (createdIds.contains(placeId) &&
          map[placeId]!.discovery != LocationDiscovery.visited)
        placeId,
  };
  if (visited.isNotEmpty) {
    map = LocationMap([
      for (final location in map.locations)
        visited.contains(location.id)
            ? location.copyWith({'discovery': LocationDiscovery.visited})
            : location,
    ]);
  }

  final placed = <String>{};
  if (layOut) {
    final layout = layOutMap(map);
    map = layout.map;
    placed.addAll([for (final location in layout.placed) location.id]);
  }
  final saved = {...createdIds, ...updatedIds, ...placed};
  final finalMap = map;
  return StoryMapChanges(
    outcomes: outcomes,
    created: [for (final id in createdIds) finalMap[id]!],
    updated: [for (final id in updatedIds) finalMap[id]!],
    rows: [
      for (final location in finalMap.locations)
        if (saved.contains(location.id)) location,
    ],
    turnPlaces: turnPlaces,
    dropped: dropped,
    contradictions: contradictions,
    turnsUnclear: turnsUnclear,
    map: finalMap,
  );
}
