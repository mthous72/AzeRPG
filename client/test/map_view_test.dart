// The map's arithmetic (#350): where places sit in the world, and the view
// a map opens at.
import 'package:azerpg_client/engine/engine.dart' show Location, LocationSource;
import 'package:azerpg_client/screens/widgets/map_view.dart';
import 'package:azerpg_client/services/places/places_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

var _made = 0;

MapPlace place(double x, double y) {
  _made++;
  return MapPlace(
    place: Location.validate({
      'id': '00000000-0000-4000-8000-${_made.toString().padLeft(12, '0')}',
      'name': 'Place $_made',
      'source': LocationSource.card,
    }),
    x: x,
    y: y,
    current: false,
  );
}

/// Where the world point [point] shows in the viewport under [matrix].
Offset shown(Matrix4 matrix, Offset point) =>
    MatrixUtils.transformPoint(matrix, point);

void main() {
  group('MapWorld', () {
    test('the westmost and northmost places sit at the padding', () {
      final west = place(-3, 1);
      final north = place(2, -2);
      final east = place(5, 4);
      final world = MapWorld.of([west, north, east]);

      expect(world.at(west).dx, mapWorldPadding);
      expect(world.at(north).dy, mapWorldPadding);
      expect(
        world.at(east),
        Offset(
          8 * mapUnitPixels + mapWorldPadding,
          6 * mapUnitPixels + mapWorldPadding,
        ),
      );
      expect(
        world.size,
        Size(
          8 * mapUnitPixels + 2 * mapWorldPadding,
          6 * mapUnitPixels + 2 * mapWorldPadding,
        ),
      );
    });

    test('one place gives a square of twice the padding', () {
      final only = place(7, -7);
      final world = MapWorld.of([only]);

      expect(world.size, const Size.square(2 * mapWorldPadding));
      expect(world.at(only), const Offset(mapWorldPadding, mapWorldPadding));
    });

    test('worlds with the same extent are equal', () {
      expect(
        MapWorld.of([place(0, 0), place(1, 1)]),
        MapWorld.of([place(1, 1), place(0, 0)]),
      );
      expect(
        MapWorld.of([place(0, 0), place(1, 1)]),
        isNot(MapWorld.of([place(0, 0), place(2, 1)])),
      );
    });
  });

  group('openingView', () {
    const viewport = Size(400, 600);

    test('a small map opens at zoom 1, not above', () {
      const world = Size(200, 200);
      final view = openingView(world, viewport, null);

      expect(view.matrix.getMaxScaleOnAxis(), 1);
      expect(view.minScale, lessThanOrEqualTo(1));
      expect(
        shown(view.matrix, world.center(Offset.zero)),
        viewport.center(Offset.zero),
      );
    });

    test('a larger map opens fitted', () {
      const world = Size(600, 600);
      final view = openingView(world, viewport, null);

      final fit = 400 / 600;
      expect(view.matrix.getMaxScaleOnAxis(), closeTo(fit, 1e-9));
      expect(view.minScale, lessThanOrEqualTo(fit + 1e-9));
    });

    test('a large map opens at the floor, and can still zoom out to fit', () {
      const world = Size(4000, 4000);
      final view = openingView(world, viewport, null);

      expect(view.matrix.getMaxScaleOnAxis(), mapOpeningFloor);
      expect(view.minScale, lessThanOrEqualTo(400 / 4000));
    });

    test('the focus lands at the middle of the viewport', () {
      const world = Size(4000, 4000);
      const focus = Offset(3500, 300);
      final view = openingView(world, viewport, focus);

      final at = shown(view.matrix, focus);
      expect(at.dx, closeTo(200, 1e-9));
      expect(at.dy, closeTo(300, 1e-9));
    });
  });
}
