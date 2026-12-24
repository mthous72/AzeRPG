// The map of a campaign's places (#350): a pan-and-zoom view of the places
// the reader may know, at their laid-out positions, with the routes
// between them. See docs/features/play-and-story.md.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../engine/engine.dart' show LocationDiscovery;
import '../../services/places/places_service.dart';
import '../../theme/map_art.dart';
import '../../theme/storybook_theme.dart';
import 'place_labels.dart';

/// Logical pixels per map unit at zoom 1. A child ring (1.25 units) is
/// 60 px apart; a near link (4 units) 192 px.
const mapUnitPixels = 48.0;

/// Space kept round the outermost places, so their markers fit.
const mapWorldPadding = 96.0;

/// The zoom a map never opens below (it can still be zoomed out to fit).
const mapOpeningFloor = 0.5;

/// The closest a map can be zoomed in.
const mapMaxScale = 4.0;

/// How much one press of `Zoom in` or `Zoom out` zooms.
const mapZoomStep = 1.5;

/// Where every place is in the world (the [InteractiveViewer]'s child),
/// and the world's size, in logical pixels at zoom 1.
@immutable
class MapWorld {
  const MapWorld._(this.size, this._left, this._top);

  /// The world that holds [places], with [mapWorldPadding] round them.
  factory MapWorld.of(List<MapPlace> places) {
    if (places.isEmpty) {
      return const MapWorld._(
        Size(2 * mapWorldPadding, 2 * mapWorldPadding),
        0,
        0,
      );
    }
    var left = places.first.x, right = left;
    var top = places.first.y, bottom = top;
    for (final place in places) {
      left = math.min(left, place.x);
      right = math.max(right, place.x);
      top = math.min(top, place.y);
      bottom = math.max(bottom, place.y);
    }
    return MapWorld._(
      Size(
        (right - left) * mapUnitPixels + 2 * mapWorldPadding,
        (bottom - top) * mapUnitPixels + 2 * mapWorldPadding,
      ),
      left,
      top,
    );
  }

  final Size size;

  /// The westmost and northmost map units, at [mapWorldPadding].
  final double _left;
  final double _top;

  /// Where [place] is drawn in the world.
  Offset at(MapPlace place) => Offset(
    (place.x - _left) * mapUnitPixels + mapWorldPadding,
    (place.y - _top) * mapUnitPixels + mapWorldPadding,
  );

  @override
  bool operator ==(Object other) =>
      other is MapWorld &&
      other.size == size &&
      other._left == _left &&
      other._top == _top;

  @override
  int get hashCode => Object.hash(size, _left, _top);
}

/// The view a map opens at: the scale that fits [world] in [viewport] (at
/// most 1, at least [mapOpeningFloor]), centred on [focus] (the current
/// place, else the world centre). Also gives `minScale`: the fit scale, or
/// less, so the whole map can always be seen.
({Matrix4 matrix, double minScale}) openingView(
  Size world,
  Size viewport,
  Offset? focus,
) {
  final fit = world.isEmpty || viewport.isEmpty
      ? 1.0
      : math.min(viewport.width / world.width, viewport.height / world.height);
  final scale = fit.clamp(mapOpeningFloor, 1.0);
  final centre = focus ?? world.center(Offset.zero);
  final matrix = Matrix4.diagonal3Values(scale, scale, scale)
    ..setTranslationRaw(
      viewport.width / 2 - centre.dx * scale,
      viewport.height / 2 - centre.dy * scale,
      0,
    );
  // Never 0: InteractiveViewer needs a positive scale.
  return (matrix: matrix, minScale: math.max(0.01, math.min(fit, scale)));
}

/// The map: places at their positions, each with its marker, and the routes
/// between them. Drag to pan; pinch or scroll to zoom. Markers keep their
/// size at every zoom, so only the space between them changes.
///
/// Touch and hold a place, then drag it, to move it (#353): [onMove] is
/// given its new position. A place can be moved from its page too.
///
/// The page calls [MapViewState.zoomIn], [MapViewState.zoomOut] and
/// [MapViewState.resetView] through a `GlobalKey<MapViewState>`.
class MapView extends StatefulWidget {
  const MapView({
    required this.map,
    required this.onOpen,
    this.onMove,
    super.key,
  });

  final PlacesMap map;

  /// Opens the place with the given ID.
  final ValueChanged<String> onOpen;

  /// Called with a place's ID and its new position, in map units, when the
  /// player lets go of a place they dragged. Null: places cannot be
  /// dragged.
  final void Function(String id, double x, double y)? onMove;

  @override
  State<MapView> createState() => MapViewState();
}

class MapViewState extends State<MapView> {
  final _controller = TransformationController();

  /// The zoom. Only a change of zoom notifies, never a pan, so panning
  /// rebuilds nothing.
  final _scale = ValueNotifier<double>(1);

  late MapWorld _world;
  late List<MapPlace> _ordered;
  late List<Offset> _points;
  late List<MapRouteLine> _lines;

  /// Each route's two place IDs, in the order of [_lines].
  late List<(String, String)> _routeEnds;

  /// The place being dragged and how far it has moved, in world pixels at
  /// zoom 1 (#353). Null when none is.
  final _drag = ValueNotifier<({String id, Offset delta})?>(null);

  /// One marker per place in [_ordered], built once per map, so a zoom
  /// changes only where they are put.
  late List<Widget> _markers;

  Size? _viewport;
  Matrix4? _opening;
  double _minScale = mapOpeningFloor;

  /// Whether the opening view must be set at the next layout.
  bool _needsOpening = true;

  /// Whether a view has been set, so the world may be painted.
  bool _ready = false;

  /// The transformation the map shows (for tests).
  @visibleForTesting
  TransformationController get controller => _controller;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTransform);
    _prepare();
  }

  @override
  void didUpdateWidget(MapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.map == widget.map) return;
    final before = _world;
    // The moved place is where the new map has it.
    _drag.value = null;
    _prepare();
    // A reload keeps the view unless the map's extent changed.
    if (_world != before) _needsOpening = true;
  }

  @override
  void dispose() {
    _controller.dispose();
    _scale.dispose();
    _drag.dispose();
    super.dispose();
  }

  void _prepare() {
    final places = widget.map.places;
    _world = MapWorld.of(places);
    bool heardOf(MapPlace place) =>
        place.place.discovery == LocationDiscovery.heardOf;
    // Heard-of places under visited ones, the current place on top.
    _ordered = [
      for (final place in places)
        if (!place.current && heardOf(place)) place,
      for (final place in places)
        if (!place.current && !heardOf(place)) place,
      for (final place in places)
        if (place.current) place,
    ];
    _points = [for (final place in _ordered) _world.at(place)];
    final byId = {for (final place in places) place.place.id: place};
    _routeEnds = [];
    _lines = [
      for (final route in widget.map.routes)
        if ((byId[route.from], byId[route.to]) case (final from?, final to?))
          MapRouteLine(
            from: _world.at(from),
            to: _world.at(to),
            faded: heardOf(from) || heardOf(to),
            bendLeft: route.from.compareTo(route.to) < 0,
          ),
    ];
    for (final route in widget.map.routes) {
      if (byId.containsKey(route.from) && byId.containsKey(route.to)) {
        _routeEnds.add((route.from, route.to));
      }
    }
    final movable = widget.onMove != null;
    _markers = [
      for (final place in _ordered)
        MapMarker(
          key: ValueKey(place.place.id),
          place: place,
          onOpen: () => widget.onOpen(place.place.id),
          onDragStart: movable
              ? () => _drag.value = (id: place.place.id, delta: Offset.zero)
              : null,
          onDragUpdate: movable
              ? (offset) => _drag.value = (
                  id: place.place.id,
                  delta: offset / _controller.value.getMaxScaleOnAxis(),
                )
              : null,
          onDragEnd: movable ? () => _endDrag(place) : null,
          onDragCancel: movable ? () => _drag.value = null : null,
        ),
    ];
  }

  /// Lets go of [place]: where it was dropped is its new position.
  void _endDrag(MapPlace place) {
    final drag = _drag.value;
    if (drag == null || drag.id != place.place.id) return;
    final delta = drag.delta;
    if (delta.distance < 1) {
      _drag.value = null;
      return;
    }
    // The marker stays where it was dropped until the map is loaded again.
    widget.onMove?.call(
      place.place.id,
      place.x + delta.dx / mapUnitPixels,
      place.y + delta.dy / mapUnitPixels,
    );
  }

  /// The routes with the dragged place's ends moved by [drag].
  List<MapRouteLine> _linesFor(({String id, Offset delta})? drag) {
    if (drag == null) return _lines;
    return [
      for (final (index, line) in _lines.indexed)
        MapRouteLine(
          from: _routeEnds[index].$1 == drag.id
              ? line.from + drag.delta
              : line.from,
          to: _routeEnds[index].$2 == drag.id ? line.to + drag.delta : line.to,
          faded: line.faded,
          bendLeft: line.bendLeft,
        ),
    ];
  }

  void _onTransform() {
    final scale = _controller.value.getMaxScaleOnAxis();
    if ((scale - _scale.value).abs() > 0.001) _scale.value = scale;
  }

  /// [base], the point of the place at [index] in [_ordered], moved when
  /// that place is the one being dragged.
  Offset _shifted(Offset base, int index, ({String id, Offset delta})? drag) =>
      drag != null && _ordered[index].place.id == drag.id
      ? base + drag.delta
      : base;

  /// The current place's point, or null when it is not on the map.
  Offset? get _focus {
    for (final (index, place) in _ordered.indexed) {
      if (place.current) return _points[index];
    }
    return null;
  }

  void _setOpening() {
    final viewport = _viewport;
    if (!mounted || viewport == null) return;
    final opening = openingView(_world.size, viewport, _focus);
    _controller.value = opening.matrix.clone();
    setState(() {
      _opening = opening.matrix;
      _minScale = opening.minScale;
      _needsOpening = false;
      _ready = true;
    });
  }

  /// Zooms in one step about the middle of the view.
  void zoomIn() => _zoomBy(mapZoomStep);

  /// Zooms out one step about the middle of the view.
  void zoomOut() => _zoomBy(1 / mapZoomStep);

  /// Goes back to the view the map opened at.
  void resetView() {
    final opening = _opening;
    if (opening != null) _controller.value = opening.clone();
  }

  void _zoomBy(double factor) {
    final viewport = _viewport;
    if (viewport == null) return;
    final current = _controller.value.getMaxScaleOnAxis();
    final target = (current * factor).clamp(_minScale, mapMaxScale);
    final step = target / current;
    final centre = viewport.center(Offset.zero);
    // Scales by [step] about the centre: p -> centre + step * (p - centre).
    final about = Matrix4.diagonal3Values(step, step, step)
      ..setTranslationRaw(centre.dx * (1 - step), centre.dy * (1 - step), 0);
    _controller.value = about.multiplied(_controller.value);
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.map.places.length;
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      container: true,
      label:
          'Map of $count ${count == 1 ? 'place' : 'places'}. '
          'The Places list has the same places.',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final viewport = constraints.biggest;
          if (_needsOpening || viewport != _viewport) {
            _viewport = viewport;
            _needsOpening = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (_needsOpening) _setOpening();
            });
          }
          // Not painted until the opening view is set, so it never shows
          // unfitted.
          if (!_ready) return const SizedBox.expand();
          return InteractiveViewer(
            transformationController: _controller,
            constrained: false,
            minScale: _minScale,
            maxScale: mapMaxScale,
            boundaryMargin: EdgeInsets.all(viewport.longestSide),
            child: RepaintBoundary(
              key: const Key('map-world'),
              child: SizedBox.fromSize(
                size: _world.size,
                child: ListenableBuilder(
                  listenable: Listenable.merge([_scale, _drag]),
                  builder: (context, _) {
                    final scale = _scale.value;
                    final drag = _drag.value;
                    return Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned.fill(
                          child: CustomPaint(
                            painter: MapRoutesPainter(
                              lines: _linesFor(drag),
                              color: colors.outline,
                              scale: scale,
                            ),
                          ),
                        ),
                        for (final (index, base) in _points.indexed)
                          Positioned(
                            left:
                                _shifted(base, index, drag).dx -
                                MapMarker.anchor.dx / scale,
                            top:
                                _shifted(base, index, drag).dy -
                                MapMarker.anchor.dy / scale,
                            child: Transform.scale(
                              scale: 1 / scale,
                              alignment: Alignment.topLeft,
                              child: _markers[index],
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// One route as drawn: its two ends in the world.
@immutable
class MapRouteLine {
  const MapRouteLine({
    required this.from,
    required this.to,
    required this.faded,
    required this.bendLeft,
  });

  final Offset from;
  final Offset to;

  /// Whether an end is only heard of: drawn at half strength.
  final bool faded;

  /// Which side the line bends to, fixed by the two places' IDs so it does
  /// not change between loads.
  final bool bendLeft;
}

/// The routes: gentle ink curves between places. Their width stays the
/// same on screen at every zoom.
class MapRoutesPainter extends CustomPainter {
  const MapRoutesPainter({
    required this.lines,
    required this.color,
    required this.scale,
  });

  final List<MapRouteLine> lines;
  final Color color;
  final double scale;

  /// How far a route bends, as a share of its length.
  static const bend = 0.08;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2 / scale;
    for (final line in lines) {
      final delta = line.to - line.from;
      final length = delta.distance;
      if (length == 0) continue;
      final normal = Offset(-delta.dy, delta.dx) / length;
      final control =
          line.from +
          delta / 2 +
          normal * (length * bend * (line.bendLeft ? 1 : -1));
      paint.color = line.faded ? color.withValues(alpha: color.a * 0.5) : color;
      canvas.drawPath(
        Path()
          ..moveTo(line.from.dx, line.from.dy)
          ..quadraticBezierTo(control.dx, control.dy, line.to.dx, line.to.dy),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(MapRoutesPainter oldDelegate) =>
      !identical(lines, oldDelegate.lines) ||
      color != oldDelegate.color ||
      scale != oldDelegate.scale;

  // The routes are decoration; the markers take taps.
  @override
  bool? hitTest(Offset position) => false;
}

/// One place on the map: its glyph, its name on a plaque, and what state it
/// is in. Tapping it, or Enter on it, opens the place.
class MapMarker extends StatelessWidget {
  const MapMarker({
    required this.place,
    required this.onOpen,
    this.onDragStart,
    this.onDragUpdate,
    this.onDragEnd,
    this.onDragCancel,
    super.key,
  });

  final MapPlace place;
  final VoidCallback onOpen;

  /// Touch and hold, then drag, moves the place (#353). [onDragUpdate] is
  /// given how far the finger is from where it began, in screen pixels.
  /// All null: the marker cannot be dragged.
  final VoidCallback? onDragStart;
  final ValueChanged<Offset>? onDragUpdate;
  final VoidCallback? onDragEnd;
  final VoidCallback? onDragCancel;

  /// The marker's width.
  static const double width = 128;

  /// The glyph's centre in the marker, which is put on the place.
  static const anchor = Offset(width / 2, 24);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final text = theme.textTheme;
    final location = place.place;
    final heardOf = location.discovery == LocationDiscovery.heardOf;
    final hidden = !location.playerVisible;
    final night = colors.brightness == Brightness.dark;

    Widget glyph = Image.asset(
      MapArt.glyphFor(location.kind, location.buildingType),
      width: MapArt.glyphSize,
      height: MapArt.glyphSize,
      // The glyphs are dark ink, which would vanish on the candlelit page.
      color: night ? colors.onSurface : null,
      colorBlendMode: night ? BlendMode.srcIn : null,
    );
    if (heardOf) glyph = Opacity(opacity: 0.45, child: glyph);

    final label = [
      location.name,
      placeKindLabel(location.kind, location.buildingType),
      if (place.current) 'you are here',
      if (heardOf) 'heard of',
      if (hidden) 'director only: hidden from the player',
    ].join(', ');

    return SizedBox(
      width: width,
      child: Align(
        alignment: Alignment.topCenter,
        heightFactor: 1,
        child: MergeSemantics(
          key: Key('map-place-${location.id}'),
          child: Semantics(
            button: true,
            label: label,
            child: GestureDetector(
              onLongPressStart: onDragStart == null
                  ? null
                  : (_) => onDragStart!(),
              onLongPressMoveUpdate: onDragUpdate == null
                  ? null
                  : (details) => onDragUpdate!(details.offsetFromOrigin),
              onLongPressEnd: onDragEnd == null ? null : (_) => onDragEnd!(),
              onLongPressCancel: onDragCancel,
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: onOpen,
                  borderRadius: const BorderRadius.all(StorybookRadii.small),
                  child: ExcludeSemantics(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox.square(
                            dimension: 48,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                if (place.current)
                                  Container(
                                    width: 46,
                                    height: 46,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: colors.onSurface,
                                        width: 2,
                                      ),
                                    ),
                                  ),
                                glyph,
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: colors.surfaceContainerLowest,
                              border: Border.all(color: colors.outline),
                              borderRadius: const BorderRadius.all(
                                StorybookRadii.small,
                              ),
                            ),
                            child: Text(
                              location.name,
                              textAlign: TextAlign.center,
                              style: text.labelLarge?.copyWith(
                                color: colors.onSurface,
                              ),
                            ),
                          ),
                          if (place.current)
                            Container(
                              margin: const EdgeInsets.only(top: 2),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: colors.inverseSurface,
                                borderRadius: const BorderRadius.all(
                                  StorybookRadii.small,
                                ),
                              ),
                              child: Text(
                                'You are here',
                                style: text.labelMedium?.copyWith(
                                  color: colors.onInverseSurface,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ),
                          if (heardOf)
                            Text(
                              'Heard of',
                              style: text.labelMedium?.copyWith(
                                color: colors.onSurfaceVariant,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          if (hidden)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.visibility_off_outlined,
                                  size: 14,
                                  color: colors.tertiary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Hidden',
                                  style: text.labelMedium?.copyWith(
                                    color: colors.tertiary,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
