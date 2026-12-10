// Words and icons for a place's stored values (#349). The engine keeps the
// wire values, which prompts and storage share; these are for reading.
import 'package:material_ui/material_ui.dart';

import '../../engine/engine.dart' show BuildingType, LinkDistance, LocationKind;

/// What a place is: its building type when it has one, else its kind.
String placeKindLabel(String kind, String? buildingType) =>
    switch (buildingType) {
      BuildingType.castle => 'Castle',
      BuildingType.manor => 'Manor',
      BuildingType.house => 'House',
      BuildingType.inn => 'Inn',
      BuildingType.tavern => 'Tavern',
      _ => switch (kind) {
          LocationKind.region => 'Region',
          LocationKind.settlement => 'Settlement',
          LocationKind.building => 'Building',
          LocationKind.room => 'Room',
          LocationKind.wilderness => 'Wilderness',
          _ => 'Place',
        },
    };

/// "north-east" for `north_east`.
String directionLabel(String direction) => direction.replaceAll('_', '-');

/// How far a route is, in words: "near", "a fair way" or "far".
String distanceLabel(String distance) => switch (distance) {
      LinkDistance.near => 'near',
      LinkDistance.medium => 'a fair way',
      LinkDistance.far => 'far',
      _ => distance,
    };

/// One line for a route: "North-east, near", "Far", or "Direction not
/// known".
String routeLabel(String? direction, String? distance) {
  final parts = [
    if (direction != null) directionLabel(direction),
    if (distance != null) distanceLabel(distance),
  ];
  if (parts.isEmpty) return 'Direction not known';
  final line = parts.join(', ');
  return line[0].toUpperCase() + line.substring(1);
}

/// A Material icon per kind, so the list reads at a glance. The name and
/// kind are always shown beside it.
IconData placeKindIcon(String kind) => switch (kind) {
      LocationKind.region => Icons.public,
      LocationKind.settlement => Icons.location_city,
      LocationKind.building => Icons.home_work_outlined,
      LocationKind.room => Icons.meeting_room_outlined,
      LocationKind.wilderness => Icons.forest_outlined,
      _ => Icons.place_outlined,
    };
