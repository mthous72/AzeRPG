// The map marker glyphs (#350). See docs/art/m8/README.md.
import '../engine/engine.dart' show BuildingType, LocationKind;

/// The map marker glyphs (#350), one per kind of place and per building
/// type. See docs/art/m8/README.md.
abstract final class MapArt {
  static const _dir = 'assets/images/map';
  static const region = '$_dir/region.png';
  static const settlement = '$_dir/settlement.png';
  static const building = '$_dir/building.png';
  static const room = '$_dir/room.png';
  static const wilderness = '$_dir/wilderness.png';
  static const other = '$_dir/other.png';
  static const castle = '$_dir/castle.png';
  static const manor = '$_dir/manor.png';
  static const house = '$_dir/house.png';
  static const inn = '$_dir/inn.png';
  static const tavern = '$_dir/tavern.png';

  /// Every glyph (test/map_art_test.dart checks each is declared in
  /// pubspec.yaml).
  static const all = [
    region,
    settlement,
    building,
    room,
    wilderness,
    other,
    castle,
    manor,
    house,
    inn,
    tavern,
  ];

  /// The glyph's logical size on the map. The art is a 24 px canvas; the
  /// owner asked for 32 so building silhouettes separate.
  static const double glyphSize = 32;

  static const _byKind = {
    LocationKind.region: region,
    LocationKind.settlement: settlement,
    LocationKind.building: building,
    LocationKind.room: room,
    LocationKind.wilderness: wilderness,
    LocationKind.other: other,
  };

  static const _byBuildingType = {
    BuildingType.castle: castle,
    BuildingType.manor: manor,
    BuildingType.house: house,
    BuildingType.inn: inn,
    BuildingType.tavern: tavern,
  };

  /// The glyph for a place: its building type when it has one, else its
  /// kind. Unknown values get [other].
  static String glyphFor(String kind, String? buildingType) =>
      _byBuildingType[buildingType] ?? _byKind[kind] ?? other;
}
