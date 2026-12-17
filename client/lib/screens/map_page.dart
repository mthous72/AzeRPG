import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../services/places/place_editor.dart';
import '../services/places/places_service.dart';
import '../services/user_messages.dart';
import '../theme/open_book.dart';
import '../theme/storybook_theme.dart';
import 'place_details_page.dart';
import 'widgets/director_mode.dart';
import 'widgets/map_view.dart';
import 'widgets/messages.dart';
import 'widgets/places_view_switch.dart';

/// The map of a campaign's places (#350): the places the reader may know at
/// their laid-out positions, with the routes between them. Tapping a place
/// opens its details.
///
/// It follows the campaign's director mode, which is switched on the
/// Places page: with it on, hidden places are drawn too.
///
/// Opened from play, a place's details offer Go here ([onTravel], #354).
class MapPage extends StatefulWidget {
  const MapPage({
    required this.campaignId,
    required this.places,
    this.onTravel,
    super.key,
  });

  final String campaignId;
  final PlacesService places;
  final TravelTo? onTravel;

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  final _mapKey = GlobalKey<MapViewState>();
  PlacesMap? _map;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final director = await widget.places.directorMode.isOn(widget.campaignId);
      final map = await widget.places.map(
        widget.campaignId,
        director: director,
      );
      if (!mounted) return;
      setState(() {
        _map = map;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _map = null;
        _error = error is PlacesException
            ? error.message
            : describeFailure('That did not work', error);
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _open(String placeId) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PlaceDetailsPage(
          campaignId: widget.campaignId,
          placeId: placeId,
          places: widget.places,
          onTravel: widget.onTravel,
        ),
      ),
    );
    if (mounted) await _load();
  }

  /// Saves a place the player dragged (#353): pinned where they dropped it.
  Future<void> _move(String placeId, double x, double y) async {
    try {
      await widget.places.editor.move(widget.campaignId, placeId, x, y);
    } catch (error) {
      if (mounted) {
        context.showMessage(switch (error) {
          PlaceEditException(:final message) => message,
          _ => describeFailure('That did not work', error),
        });
      }
    }
    // Shown again either way: where the place is, as saved.
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final map = _map;
    final canMove = !_loading && map != null && map.places.isNotEmpty;
    return OpenBook.canvas(
      title: 'Map',
      actions: [
        IconButton(
          onPressed: canMove ? () => _mapKey.currentState?.zoomIn() : null,
          tooltip: 'Zoom in',
          icon: const Icon(Icons.zoom_in),
        ),
        IconButton(
          onPressed: canMove ? () => _mapKey.currentState?.zoomOut() : null,
          tooltip: 'Zoom out',
          icon: const Icon(Icons.zoom_out),
        ),
        IconButton(
          onPressed: canMove ? () => _mapKey.currentState?.resetView() : null,
          tooltip: 'Reset view',
          icon: const Icon(Icons.center_focus_strong_outlined),
        ),
        IconButton(
          onPressed: _loading ? null : _load,
          tooltip: 'Reload map',
          icon: const Icon(Icons.refresh),
        ),
      ],
      left: [
        PlacesViewSwitch(
          selected: PlacesViewKind.map,
          campaignId: widget.campaignId,
          places: widget.places,
          onTravel: widget.onTravel,
        ),
        const SizedBox(height: StorybookSpacing.medium),
        Text(
          widget.onTravel == null
              ? 'Tap a place to read about it. Touch and hold a place, then '
                    'drag it, to move it. Pinch or use the zoom buttons to look '
                    'closer.'
              : 'Tap a place to read about it, or to go there. Touch and hold '
                    'a place, then drag it, to move it. Pinch or use the zoom '
                    'buttons to look closer.',
        ),
        if (map != null && map.director) ...[
          const SizedBox(height: StorybookSpacing.small),
          const DirectorOnly('Hidden places are shown.'),
        ],
        if (map != null && !map.grouped) ...[
          const SizedBox(height: StorybookSpacing.small),
          const Text(
            'Some places do not fit together, so the map has no '
            'routes.',
            key: Key('map-ungrouped'),
          ),
        ],
        if (map != null && map.unplaced > 0) ...[
          const SizedBox(height: StorybookSpacing.small),
          Text(
            map.unplaced == 1
                ? '1 place is not on the map yet. The Places list has '
                      'them all.'
                : '${map.unplaced} places are not on the map yet. The '
                      'Places list has them all.',
            key: const Key('map-unplaced'),
          ),
        ],
      ],
      canvas: _canvas(map),
    );
  }

  Widget _canvas(PlacesMap? map) {
    // A reload keeps the map shown, so its view is kept.
    if (map == null && _loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (map == null) {
      return ListView(
        primary: false,
        children: [
          ErrorText(
            _error ?? 'The map could not be loaded.',
            key: const Key('map-error'),
          ),
          const SizedBox(height: StorybookSpacing.medium),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton(
              onPressed: _load,
              child: const Text('Try again'),
            ),
          ),
        ],
      );
    }
    if (map.places.isEmpty) {
      return ListView(
        primary: false,
        children: const [
          Text(
            'No places yet. Places are added as you play: when the story '
            'names a place or moves to one, it appears here.',
            key: Key('map-empty'),
          ),
        ],
      );
    }
    return MapView(key: _mapKey, map: map, onOpen: _open, onMove: _move);
  }
}
