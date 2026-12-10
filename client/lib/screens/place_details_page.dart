import 'package:material_ui/material_ui.dart';

import '../engine/engine.dart' show Location, LocationDiscovery;
import '../services/journal/journal_service.dart';
import '../services/places/places_service.dart';
import '../services/user_messages.dart';
import '../theme/open_book.dart';
import '../theme/storybook_theme.dart';
import 'journal_entry_page.dart';
import 'widgets/director_mode.dart';
import 'widgets/messages.dart';
import 'widgets/place_labels.dart';

/// What is known of one place (#349): its kind and description, what it is
/// inside and contains, its routes, its visits and the turns played there.
/// A place, route or entry opens its own page.
///
/// It follows the campaign's director mode, which is switched on the
/// Places page: with it on, a hidden place opens too, and its director
/// notes show, marked as director only.
class PlaceDetailsPage extends StatefulWidget {
  const PlaceDetailsPage({
    required this.campaignId,
    required this.placeId,
    required this.places,
    super.key,
  });

  final String campaignId;
  final String placeId;
  final PlacesService places;

  @override
  State<PlaceDetailsPage> createState() => _PlaceDetailsPageState();
}

class _PlaceDetailsPageState extends State<PlaceDetailsPage> {
  PlaceDetails? _details;
  bool _director = false;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final director = await widget.places.directorMode.isOn(widget.campaignId);
      final details = await widget.places
          .details(widget.campaignId, widget.placeId, director: director);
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

  void _openPlace(String placeId) {
    Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => PlaceDetailsPage(
            campaignId: widget.campaignId,
            placeId: placeId,
            places: widget.places)));
  }

  void _openEntry(JournalItem item) {
    Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => JournalEntryPage(item: item)));
  }

  @override
  Widget build(BuildContext context) {
    final details = _details;
    final actions = [
      IconButton(
          onPressed: _loading ? null : _load,
          tooltip: 'Reload place',
          icon: const Icon(Icons.refresh)),
    ];
    if (_loading) {
      return OpenBook.pages(
          title: 'Place',
          actions: actions,
          left: const [Center(child: CircularProgressIndicator())]);
    }
    if (_error case final error?) {
      return OpenBook.pages(title: 'Place', actions: actions, left: [
        ErrorText(error, key: const Key('place-error')),
        const SizedBox(height: StorybookSpacing.medium),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton(onPressed: _load, child: const Text('Try again')),
        ),
      ]);
    }
    if (details == null) {
      return OpenBook.pages(title: 'Place', actions: actions, left: const [
        Text('This place is not known to the player.',
            key: Key('place-unknown')),
      ]);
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
      Text(
        switch ((details.firstVisit, details.lastVisit)) {
          (final first?, final last?) =>
            'First visit: turn $first\nLast visit: turn $last',
          _ => place.discovery == LocationDiscovery.heardOf
              ? 'Not visited yet'
              : 'No turn on record ends here',
        },
        key: const Key('place-visits'),
      ),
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
          title:
              Text(route.to.name, semanticsLabel: 'Route to ${route.to.name}'),
          subtitle: Text(routeLabel(route.direction, route.distance)),
          onTap: () => _openPlace(route.to.id),
        ),
      const _Heading('Journal'),
      if (details.entries.isEmpty)
        const Text('No turns have been played here yet.',
            key: Key('place-no-entries')),
      for (final item in details.entries)
        ListTile(
          key: Key('place-entry-${item.turnId}'),
          contentPadding: EdgeInsets.zero,
          leading: Text('${item.sequence}',
              semanticsLabel: 'Turn ${item.sequence}',
              style: theme.textTheme.titleMedium),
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
class _Heading extends StatelessWidget {
  const _Heading(this.text, {this.first = false});

  final String text;

  /// Whether it is at the top of a page, with no gap above it.
  final bool first;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(
            top: first ? 0 : StorybookSpacing.page,
            bottom: StorybookSpacing.small / 2),
        child: Semantics(
          header: true,
          child: Text(text, style: Theme.of(context).textTheme.titleMedium),
        ),
      );
}
