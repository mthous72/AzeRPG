// Shared checks for one proposed place.
// Part of location_proposals.dart.

part of 'location_proposals.dart';

const _notValid = ProposalRejection(notValidChange);

/// A proposal that changes nothing. What it got wrong still counts.
const _unchanged = ProposalRejection('it changes nothing', keepsParts: true);

bool _any(Location place) => true;

/// Who proposes places, and the rules that follow from it.
class _Origin {
  const _Origin({
    required this.source,
    this.sourceTurnId,
    required this.changesPlayFields,
    required this.holdsLinksOnPlay,
    this.usable = _any,
    this.newVisibility,
  });

  /// The `source` of a place it creates.
  final String source;

  /// The `source_turn_id` of a place it creates.
  final String? sourceTurnId;

  /// Whether an update of a place from play may change its kind, building
  /// type and description, and give it a parent when it has none.
  final bool changesPlayFields;

  /// Whether a new link with a play place on one side is held by that place.
  final bool holdsLinksOnPlay;

  /// Which known places a name may resolve to (the place itself, a parent
  /// or a link).
  final bool Function(Location place) usable;

  /// The visibility of a place it creates, or null to read it from the
  /// proposal. When set, a proposal's visibility is never read.
  final String? newVisibility;
}

/// The known place [name] means, when [origin] may use it.
Location? _find(LocationMap map, String name, _Origin origin) {
  final found = map.find(name);
  return found != null && origin.usable(found) ? found : null;
}

/// What one proposal does: [place] as it is to be saved, [others] the
/// places whose links it changed.
typedef _Change = ({
  Location place,
  bool created,
  bool changed,
  bool revealed,
  bool layOut,
  List<Location> others,
});

_Change _change(
  _Origin origin,
  String proposalId,
  Map<String, dynamic> payload,
  LocationMap map,
  EngineEnv env,
  List<DroppedLocationPart> dropped,
  List<LocationContradiction> contradictions,
) {
  if (!payload.keys.every(_proposalFields.contains)) {
    throw const ProposalRejection('it has fields a place does not');
  }
  final name = payload['name'];
  if (name is! String || pyStrip(name).isEmpty) {
    throw const ProposalRejection('it names no place');
  }
  void drop(String part, String problem) =>
      dropped.add(DroppedLocationPart(proposalId, part, problem));

  final old = _find(map, name, origin);
  final base =
      old ??
      Location.validate({
        'name': name,
        for (final key in const [
          'kind',
          'building_type',
          'description',
          'visibility',
          'discovery',
        ])
          if (payload.containsKey(key) &&
              !(key == 'visibility' && origin.newVisibility != null))
            key: payload[key],
        'visibility': ?origin.newVisibility,
        'source': origin.source,
        'source_turn_id': origin.sourceTurnId,
      }, env);
  final fromPlay = base.source == LocationSource.play;

  // Aliases: one another place has is left out; one the place already has
  // is simply not added again.
  final aliases = [...base.aliases];
  final own = {
    locationKey(base.name),
    for (final alias in base.aliases) locationKey(alias),
  };
  final proposedAliases = payload['aliases'];
  if (proposedAliases != null) {
    if (proposedAliases is! List) throw _notValid;
    for (final alias in proposedAliases) {
      if (alias is! String) throw _notValid;
      if (pyStrip(alias).isEmpty) continue;
      final owner = map.find(alias);
      if (owner != null && owner.id != base.id) {
        drop(LocationPart.alias, 'another place has it');
        continue;
      }
      if (own.add(locationKey(alias))) aliases.add(alias);
    }
  }

  // The parent: a known place, set on a new place, or on a place from play
  // with none when the origin may change such places.
  var parentId = base.parentId;
  final proposedParent = payload['parent'];
  if (proposedParent != null) {
    if (proposedParent is! String) throw _notValid;
    final parent = _find(map, proposedParent, origin);
    if (parent == null || parent.id == base.id) {
      drop(LocationPart.parent, 'no known place has that name');
    } else if (parent.id == base.parentId) {
      // Already so.
    } else if (old != null && !fromPlay) {
      drop(LocationPart.parent, 'the place is not from play');
    } else if (old != null && !origin.changesPlayFields) {
      drop(LocationPart.parent, 'only play changes a place from play');
    } else if (base.parentId != null) {
      drop(LocationPart.parent, 'it already has a parent');
    } else {
      parentId = parent.id;
    }
  }

  // Links: added, or filled in where the map's lacks a direction or a
  // distance. One that points another way than the map's is left out.
  final ownLinks = [
    for (final link in base.json['links'] as List)
      Map<String, dynamic>.from(link as Map),
  ];
  final otherLinks = <String, List<Map<String, dynamic>>>{};
  List<Map<String, dynamic>> linksOf(String id) => id == base.id
      ? ownLinks
      : otherLinks.putIfAbsent(
          id,
          () => [
            for (final link in map[id]!.json['links'] as List)
              Map<String, dynamic>.from(link as Map),
          ],
        );
  var linksChanged = false;
  final proposedLinks = payload['links'];
  if (proposedLinks != null) {
    if (proposedLinks is! List) throw _notValid;
    final linked = <String>{};
    for (final link in proposedLinks) {
      if (link is! Map || !link.keys.every(_linkFields.contains)) {
        throw _notValid;
      }
      final to = link['to'];
      final direction = link['direction'];
      final distance = link['distance'];
      if (to is! String ||
          (direction != null && !CompassDirection.values.contains(direction)) ||
          (distance != null && !LinkDistance.values.contains(distance))) {
        throw _notValid;
      }
      final way = direction as String?;
      final far = distance as String?;
      final target = _find(map, to, origin);
      if (target == null || target.id == base.id) {
        drop(LocationPart.link, 'no known place has that name');
        continue;
      }
      // A second link to the same place in one proposal is not read.
      if (!linked.add(target.id)) continue;
      final route = old == null ? null : map.routeBetween(base.id, target.id);
      if (route == null) {
        // Held by a place from play where one side is, so that a restore
        // takes the link away with the turn. Unless the origin's places
        // hold their own links: then a restore keeps the link.
        final onTarget =
            origin.holdsLinksOnPlay &&
            !fromPlay &&
            target.source == LocationSource.play;
        linksOf(onTarget ? target.id : base.id).add({
          'to': onTarget ? base.id : target.id,
          'direction': way == null
              ? null
              : onTarget
              ? CompassDirection.opposite(way)
              : way,
          'distance': far,
        });
        linksChanged = true;
        continue;
      }
      final stored = route.direction;
      if (stored != null && way != null && stored != way) {
        if (_compassSteps(stored, way) >= 2) {
          drop(LocationPart.link, 'it contradicts the map');
          contradictions.add(
            LocationContradiction(
              fromId: base.id,
              toId: target.id,
              stored: stored,
              proposed: way,
            ),
          );
        } else {
          drop(LocationPart.link, 'it is already on the map');
        }
        continue;
      }
      final setDirection = stored == null && way != null;
      final setDistance = route.distance == null && far != null;
      if (!setDirection && !setDistance) continue;
      final heldHere = route.heldBy == base.id;
      final held = linksOf(route.heldBy)
          .firstWhere((link) => link['to'] == (heldHere ? target.id : base.id));
      if (setDirection) {
        held['direction'] = heldHere ? way : CompassDirection.opposite(way);
      }
      if (setDistance) held['distance'] = far;
      linksChanged = true;
    }
  }

  final fields = <String, dynamic>{
    ...base.json,
    'aliases': aliases,
    'parent_id': parentId,
    'links': ownLinks,
  };
  var revealed = false;
  if (old != null) {
    if (origin.changesPlayFields && fromPlay) {
      if (payload.containsKey('kind')) fields['kind'] = payload['kind'];
      if (payload.containsKey('building_type')) {
        fields['building_type'] = payload['building_type'];
      } else if (fields['kind'] != LocationKind.building) {
        fields['building_type'] = null;
      }
      final description = payload['description'];
      if (description != null) {
        if (description is! String) throw _notValid;
        if (pyStrip(description).isNotEmpty) {
          fields['description'] = description;
        }
      }
    }
    final visibility = origin.newVisibility == null
        ? payload['visibility']
        : null;
    if (visibility != null && !Visibility.values.contains(visibility)) {
      throw _notValid;
    }
    // One way only: the player cannot un-know a place.
    if (visibility == Visibility.player && !old.playerVisible) {
      fields['visibility'] = Visibility.player;
      revealed = true;
    }
    final discovery = payload['discovery'];
    if (discovery != null && !LocationDiscovery.values.contains(discovery)) {
      throw _notValid;
    }
    if (discovery == LocationDiscovery.visited) {
      fields['discovery'] = LocationDiscovery.visited;
    }
    fields['updated_at'] = env.now();
  }
  final place = Location.validate(fields, env);
  final same = old != null && _sameExceptTime(place.json, old.json);
  if (same && otherLinks.isEmpty) throw _unchanged;
  return (
    place: same ? old : place,
    created: old == null,
    changed: !same,
    revealed: revealed,
    layOut: old == null || linksChanged,
    others: [
      for (final MapEntry(key: id, value: links) in otherLinks.entries)
        Location.validate({
          ...map[id]!.json,
          'links': links,
          'updated_at': env.now(),
        }, env),
    ],
  );
}

/// How many compass points lie between [a] and [b], the short way round:
/// 0 to 4.
int _compassSteps(String a, String b) {
  final count = CompassDirection.values.length;
  final apart =
      (CompassDirection.values.indexOf(a) - CompassDirection.values.indexOf(b))
          .abs() %
      count;
  return apart <= count ~/ 2 ? apart : count - apart;
}

/// A compass direction in words: `north-east` for `north_east`.
String _words(String direction) => direction.replaceAll('_', '-');

/// Whether two stored places are the same, but for when they changed.
bool _sameExceptTime(Map<String, dynamic> a, Map<String, dynamic> b) =>
    _sameJson({...a, 'updated_at': null}, {...b, 'updated_at': null});

bool _sameJson(Object? a, Object? b) {
  if (a is Map && b is Map) {
    return a.length == b.length &&
        a.keys.every((key) => b.containsKey(key) && _sameJson(a[key], b[key]));
  }
  if (a is List && b is List) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!_sameJson(a[i], b[i])) return false;
    }
    return true;
  }
  return a == b;
}
