// The map marker glyphs (#350): pubspec.yaml declares every glyph the map
// draws, each ships at every density, the art stays inside its budget, and
// each place gets the right glyph.
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart'
    show BuildingType, LocationKind;
import 'package:azerpg_client/theme/map_art.dart';
import 'package:flutter_test/flutter_test.dart';

/// The most the files under assets/images/map may total.
const mapArtBudgetBytes = 200000;

const _mapDir = 'assets/images/map';

/// The densities Flutter picks from beside the 1x file.
const _densities = ['', '2.0x/', '3.0x/'];

/// The same asset at a density folder ('' is 1x).
String _atDensity(String asset, String density) {
  final slash = asset.lastIndexOf('/');
  return '${asset.substring(0, slash + 1)}$density${asset.substring(slash + 1)}';
}

void main() {
  final pubspec = File('pubspec.yaml').readAsStringSync();

  /// The plain assets pubspec.yaml lists (not fonts).
  final declared = [
    for (final match in RegExp(
      r'^\s*- (assets/\S+)\s*$',
      multiLine: true,
    ).allMatches(pubspec))
      match.group(1)!,
  ];

  test('every glyph is declared and ships at every density', () {
    expect(MapArt.all, hasLength(11));
    expect(MapArt.all.toSet(), hasLength(11));
    for (final asset in MapArt.all) {
      expect(
        declared,
        contains(asset),
        reason: '$asset is not listed under assets: in pubspec.yaml',
      );
      for (final density in _densities) {
        final path = _atDensity(asset, density);
        expect(File(path).existsSync(), isTrue, reason: '$path is missing');
      }
    }
  });

  test('every map asset pubspec.yaml declares exists', () {
    final map = declared.where((asset) => asset.startsWith('$_mapDir/'));
    expect(map, hasLength(11));
    for (final asset in map) {
      expect(File(asset).existsSync(), isTrue, reason: '$asset is missing');
    }
  });

  test('the map art stays inside the size budget', () {
    final files = [
      for (final file in Directory(
        _mapDir,
      ).listSync(recursive: true).whereType<File>())
        file.lengthSync(),
    ];
    expect(files, isNotEmpty);
    final total = files.fold<int>(0, (sum, size) => sum + size);
    expect(
      total,
      lessThanOrEqualTo(mapArtBudgetBytes),
      reason:
          'The map art totals $total bytes; the budget is '
          '$mapArtBudgetBytes.',
    );
  });

  test('each kind of place gets its glyph', () {
    expect(MapArt.glyphFor(LocationKind.region, null), MapArt.region);
    expect(MapArt.glyphFor(LocationKind.settlement, null), MapArt.settlement);
    expect(MapArt.glyphFor(LocationKind.building, null), MapArt.building);
    expect(MapArt.glyphFor(LocationKind.room, null), MapArt.room);
    expect(MapArt.glyphFor(LocationKind.wilderness, null), MapArt.wilderness);
    expect(MapArt.glyphFor(LocationKind.other, null), MapArt.other);
    expect(MapArt.glyphFor('unknown', null), MapArt.other);
  });

  test('a building type wins over the kind', () {
    final expected = {
      BuildingType.castle: MapArt.castle,
      BuildingType.manor: MapArt.manor,
      BuildingType.house: MapArt.house,
      BuildingType.inn: MapArt.inn,
      BuildingType.tavern: MapArt.tavern,
    };
    expect(expected.keys, unorderedEquals(BuildingType.values));
    for (final MapEntry(key: type, value: glyph) in expected.entries) {
      expect(MapArt.glyphFor(LocationKind.building, type), glyph);
    }
    expect(MapArt.glyphFor(LocationKind.building, 'unknown'), MapArt.building);
  });
}
