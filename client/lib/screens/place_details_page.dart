import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../engine/engine.dart' show Location, LocationDiscovery;
import '../services/journal/journal_service.dart';
import '../services/places/place_editor.dart';
import '../services/places/places_service.dart';
import '../services/user_messages.dart';
import '../theme/open_book.dart';
import '../theme/storybook_theme.dart';
import 'journal_entry_page.dart';
import 'widgets/director_mode.dart';
import 'widgets/messages.dart';
import 'widgets/place_edit_dialogs.dart';
import 'widgets/place_labels.dart';
import 'widgets/place_move_dialog.dart';

/// What is known of one place (#349): its kind and description, what it is
/// inside and contains, its routes, its visits and the turns played there.
/// A place, route or entry opens its own page.
///
/// The player can correct the place by hand (#351): edit it, add, change
/// or remove a route, merge another place into it, or remove it. The page
/// pops `true` after a remove.
///
/// It follows the campaign's director mode, which is switched on the
/// Places page: with it on, a hidden place opens too, and its director
/// notes show, marked as director only.
///
/// Opened from play, it offers **Go here** (#354): [onTravel] takes the
/// player back to play with the journey there as their next action.
class PlaceDetailsPage extends StatefulWidget {
  const PlaceDetailsPage({
    required this.campaignId,
    required this.placeId,
    required this.places,
    this.onTravel,
    super.key,
  });

  final String campaignId;
  final String placeId;
  final PlacesService places;

  /// Starts the journey to a place; null hides Go here, as when the page
  /// is not opened from play.
  final TravelTo? onTravel;

  @override
  State<PlaceDetailsPage> createState() => _PlaceDetailsPageState();
}

class _PlaceDetailsPageState extends State<PlaceDetailsPage> {
  PlaceDetails? _details;
  bool _director = false;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  PlaceEditor get _editor => widget.places.editor;

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final director = await widget.places.directorMode.isOn(widget.campaignId);
      final details = await widget.places.details(
        widget.campaignId,
        widget.placeId,
        director: director,
      );
      if (!mounted) return;
      setState(() {
        _details = details;
        _director = director;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _details = null;
        _error = error is PlacesException
            ? error.message
            : describeFailure('That did not work', error);
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openPlace(String placeId) async {
    await Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => PlaceDetailsPage(
          campaignId: widget.campaignId,
          placeId: placeId,
          places: widget.places,
          onTravel: widget.onTravel,
        ),
      ),
    );
    // That place may have been edited, merged or removed.
    if (mounted) await _load();
  }

  /// The places the player may pick: those this page may show.
  Future<List<Location>?> _shownPlaces() async {
    try {
      final view = await widget.places.load(
        widget.campaignId,
        director: _director,
      );
      return [for (final item in view.places) item.place];
    } catch (error) {
      if (mounted) _report(error);
      return null;
    }
  }

  void _report(Object error) => context.showMessage(switch (error) {
    PlaceEditException(:final message) => message,
    PlacesException(:final message) => message,
    _ => describeFailure('That did not work', error),
  });

  /// Saves an edit, says so and shows the place again.
  Future<void> _save(Future<void> Function() edit, String done) async {
    setState(() => _saving = true);
    try {
      await edit();
    } catch (error) {
      if (mounted) _report(error);
      return;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    if (!mounted) return;
    context.showMessage(done);
    await _load();
  }

  Future<void> _edit(Location place) async {
    final shown = await _shownPlaces();
    if (shown == null || !mounted) return;
    final result = await showDialog<PlaceEditResult>(
      context: context,
      builder: (_) => PlaceEditDialog(place: place, places: shown),
    );
    if (result == null || !mounted) return;
    await _save(
      () => _editor.edit(widget.campaignId, place.id, result.fields),
      'Place saved.',
    );
  }

  Future<void> _addRoute(Location place) async {
    final shown = await _shownPlaces();
    if (shown == null || !mounted) return;
    final result = await showDialog<RouteEditResult>(
      context: context,
      builder: (_) => RouteDialog(from: place, places: shown),
    );
    if (result == null || !mounted) return;
    await _save(
      () => _editor.connect(
        widget.campaignId,
        place.id,
        result.toId,
        direction: result.direction,
        distance: result.distance,
      ),
      'Route added.',
    );
  }

  Future<void> _changeRoute(Location place, PlaceRoute route) async {
    final result = await showDialog<RouteEditResult>(
      context: context,
      builder: (_) => RouteDialog(
        from: place,
        to: route.to,
        direction: route.direction,
        distance: route.distance,
      ),
    );
    if (result == null || !mounted) return;
    await _save(
      () => _editor.connect(
        widget.campaignId,
        place.id,
        result.toId,
        direction: result.direction,
        distance: result.distance,
      ),
      'Route saved.',
    );
  }

  Future<void> _removeRoute(Location place, PlaceRoute route) => _save(
    () => _editor.disconnect(widget.campaignId, place.id, route.to.id),
    'Route removed.',
  );

  /// Moves the place on the map without dragging (#353), or returns it to
  /// the automatic layout.
  Future<void> _moveOnMap(Location place) async {
    final result = await showDialog<PlaceMoveResult>(
      context: context,
      builder: (_) => PlaceMoveDialog(place: place),
    );
    if (result == null || !mounted) return;
    if (result.unpin) {
      await _save(
        () => _editor.unpin(widget.campaignId, place.id),
        '${place.name} is back in the automatic layout.',
      );
      return;
    }
    await _save(
      () => _editor.nudge(widget.campaignId, place.id, result.dx, result.dy),
      '${place.name} moved.',
    );
  }

  Future<void> _merge(Location place) async {
    final shown = await _shownPlaces();
    if (shown == null || !mounted) return;
    final merged = await pickPlaceToMerge(context, into: place, places: shown);
    if (merged == null || !mounted) return;
    await _save(
      () => _editor.merge(
        widget.campaignId,
        keepId: place.id,
        mergeId: merged.id,
      ),
      '${merged.name} merged into ${place.name}.',
    );
  }

  Future<void> _remove(Location place) async {
    if (!await confirmRemovePlace(context, place) || !mounted) return;
    setState(() => _saving = true);
    try {
      await _editor.remove(widget.campaignId, place.id);
    } catch (error) {
      if (mounted) {
        setState(() => _saving = false);
        _report(error);
      }
      return;
    }
    if (mounted) Navigator.of(context).pop(true);
  }

  void _openEntry(JournalItem item) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => JournalEntryPage(item: item)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final details = _details;
    final place = details?.place;
    final editable = !_loading && !_saving && place != null;
    final actions = [
      IconButton(
        key: const Key('place-edit'),
        onPressed: editable ? () => _edit(place) : null,
        tooltip: 'Edit place',
        icon: const Icon(Icons.edit),
      ),
      PopupMenuButton<String>(
        key: const Key('place-more'),
        tooltip: 'More place actions',
        enabled: editable,
        onSelected: (chosen) {
          if (place == null) return;
          switch (chosen) {
            case 'route':
              unawaited(_addRoute(place));
            case 'move':
              unawaited(_moveOnMap(place));
            case 'merge':
              unawaited(_merge(place));
            case 'remove':
              unawaited(_remove(place));
          }
        },
        itemBuilder: (_) => const [
          PopupMenuItem(
            key: Key('place-add-route'),
            value: 'route',
            child: Text('Add route'),
          ),
          PopupMenuItem(
            key: Key('place-move'),
            value: 'move',
            child: Text('Move on the map'),
          ),
          PopupMenuItem(
            key: Key('place-merge'),
            value: 'merge',
            child: Text('Merge another place into this one'),
          ),
          PopupMenuItem(
            key: Key('place-remove'),
            value: 'remove',
            child: Text('Remove place'),
          ),
        ],
      ),
      IconButton(
        onPressed: _loading ? null : _load,
        tooltip: 'Reload place',
        icon: const Icon(Icons.refresh),
      ),
    ];
    if (_loading) {
      return OpenBook.pages(
        title: 'Place',
        actions: actions,
        left: const [Center(child: CircularProgressIndicator())],
      );
    }
    if (_error case final error?) {
      return OpenBook.pages(
        title: 'Place',
        actions: actions,
        left: [
          ErrorText(error, key: const Key('place-error')),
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
    if (details == null) {
      return OpenBook.pages(
        title: 'Place',
        actions: actions,
        left: const [
          Text(
            'This place is not known to the player.',
            key: Key('place-unknown'),
          ),
        ],
      );
    }
    return OpenBook.pages(
      title: details.place.name,
      actions: actions,
      left: _about(details),
      right: _routesAndEntries(details),
    );
  }

  List<Widget> _about(PlaceDetails details) {
    final place = details.place;
    final theme = Theme.of(context);
    final description = place.description.trim();
    final notes = place.directorNotes.trim();
    return [
      Text(
        [
          placeKindLabel(place.kind, place.buildingType),
          if (details.current) 'You are here',
          place.discovery == LocationDiscovery.heardOf ? 'Heard of' : 'Visited',
        ].join('\n'),
        key: const Key('place-status'),
        style: theme.textTheme.titleSmall,
      ),
      // Not to where the player is, nor to a place hidden from them.
      if (widget.onTravel case final travel?
          when !details.current && place.playerVisible) ...[
        const SizedBox(height: StorybookSpacing.medium),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            key: const Key('place-go-here'),
            onPressed: _saving ? null : () => travel(place),
            icon: const Icon(Icons.directions_walk),
            label: const Text('Go here'),
          ),
        ),
      ],
      const SizedBox(height: StorybookSpacing.medium),
      Text(
        description.isEmpty
            ? 'Nothing is written about this place yet.'
            : description,
        key: const Key('place-description'),
      ),
      if (!place.playerVisible)
        const DirectorOnly('Hidden from the player', key: Key('place-hidden')),
      if (_director && notes.isNotEmpty)
        DirectorOnly(notes, key: const Key('place-director-notes')),
      if (details.inside.isNotEmpty) ...[
        const _Heading('Inside'),
        for (final other in details.inside) _placeTile(other, 'inside'),
      ],
      if (details.contains.isNotEmpty) ...[
        const _Heading('Contains'),
        for (final other in details.contains) _placeTile(other, 'contains'),
      ],
      const _Heading('Visits'),
      Text(switch ((details.firstVisit, details.lastVisit)) {
        (final first?, final last?) =>
          'First visit: turn $first\nLast visit: turn $last',
        _ =>
          place.discovery == LocationDiscovery.heardOf
              ? 'Not visited yet'
              : 'No turn on record ends here',
      }, key: const Key('place-visits')),
      // Separates the place from its routes when they share one page.
      const SizedBox(height: StorybookSpacing.page),
    ];
  }

  List<Widget> _routesAndEntries(PlaceDetails details) {
    final theme = Theme.of(context);
    return [
      const _Heading('Routes', first: true),
      if (details.routes.isEmpty)
        const Text('No known routes.', key: Key('place-no-routes')),
      for (final route in details.routes)
        ListTile(
          key: Key('place-route-${route.to.id}'),
          contentPadding: EdgeInsets.zero,
          leading: ExcludeSemantics(child: Icon(placeKindIcon(route.to.kind))),
          title: Text(
            route.to.name,
            semanticsLabel: 'Route to ${route.to.name}',
          ),
          subtitle: Text(routeLabel(route.direction, route.distance)),
          trailing: PopupMenuButton<String>(
            key: Key('place-route-menu-${route.to.id}'),
            tooltip: 'Route to ${route.to.name}',
            enabled: !_saving,
            onSelected: (chosen) => chosen == 'change'
                ? _changeRoute(details.place, route)
                : _removeRoute(details.place, route),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'change', child: Text('Change route')),
              PopupMenuItem(value: 'remove', child: Text('Remove route')),
            ],
          ),
          onTap: () => _openPlace(route.to.id),
        ),
      const _Heading('Journal'),
      if (details.entries.isEmpty)
        const Text(
          'No turns have been played here yet.',
          key: Key('place-no-entries'),
        ),
      for (final item in details.entries)
        ListTile(
          key: Key('place-entry-${item.turnId}'),
          contentPadding: EdgeInsets.zero,
          leading: Text(
            '${item.sequence}',
            semanticsLabel: 'Turn ${item.sequence}',
            style: theme.textTheme.titleMedium,
          ),
          title: Text(item.title),
          onTap: () => _openEntry(item),
        ),
    ];
  }

  Widget _placeTile(Location other, String section) => ListTile(
    key: Key('place-$section-${other.id}'),
    contentPadding: EdgeInsets.zero,
    leading: ExcludeSemantics(child: Icon(placeKindIcon(other.kind))),
    title: Text(other.name),
    subtitle: Text(placeKindLabel(other.kind, other.buildingType)),
    onTap: () => _openPlace(other.id),
  );
}

/// A section heading on the place's pages, read as a heading.
/// Starts the player's journey to [place] (#354).
typedef TravelTo = void Function(Location place);

class _Heading extends StatelessWidget {
  const _Heading(this.text, {this.first = false});

  final String text;

  /// Whether it is at the top of a page, with no gap above it.
  final bool first;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(
      top: first ? 0 : StorybookSpacing.page,
      bottom: StorybookSpacing.small / 2,
    ),
    child: Semantics(
      header: true,
      child: Text(text, style: Theme.of(context).textTheme.titleMedium),
    ),
  );
}
