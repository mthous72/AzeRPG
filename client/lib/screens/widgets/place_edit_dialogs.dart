// The dialogs that correct a campaign's places by hand (#351): add or edit
// a place, add or change a route, pick a place to merge, and confirm a
// merge or a remove. Each pops what the player chose, or null on Cancel.
import 'package:material_ui/material_ui.dart';

import '../../engine/engine.dart'
    show
        BuildingType,
        CompassDirection,
        LinkDistance,
        Location,
        LocationKind,
        PlaceFields,
        PlaceRouteFields;
import 'place_labels.dart';
import 'confirm_dialog.dart';

/// What the place dialog gives back: the place's fields, and for a new
/// place the route it starts with, if any.
typedef PlaceEditResult = ({PlaceFields fields, PlaceRouteFields? route});

/// What the route dialog gives back.
typedef RouteEditResult = ({String toId, String? direction, String? distance});

/// "North-east" for `north_east`.
String _directionWord(String direction) {
  final words = directionLabel(direction);
  return words[0].toUpperCase() + words.substring(1);
}

/// "Near" for `near`.
String _distanceWord(String distance) {
  final words = distanceLabel(distance);
  return words[0].toUpperCase() + words.substring(1);
}

/// Adds a place ([place] null) or edits [place]. [places] are the places
/// the player may pick as its parent or first route, in list order.
class PlaceEditDialog extends StatefulWidget {
  const PlaceEditDialog({required this.places, this.place, super.key});

  /// The place to edit, or null to add one.
  final Location? place;

  final List<Location> places;

  @override
  State<PlaceEditDialog> createState() => _PlaceEditDialogState();
}

class _PlaceEditDialogState extends State<PlaceEditDialog> {
  late final _name = TextEditingController(text: widget.place?.name);
  late final _aliases = TextEditingController(
    text: widget.place?.aliases.join('\n'),
  );
  late final _description = TextEditingController(
    text: widget.place?.description,
  );
  late String _kind = widget.place?.kind ?? LocationKind.other;
  late String? _buildingType = widget.place?.buildingType;
  late String? _parentId = widget.place?.parentId;
  String? _routeTo;
  String? _direction;
  String? _distance;
  String? _error;

  bool get _adding => widget.place == null;

  @override
  void dispose() {
    _name.dispose();
    _aliases.dispose();
    _description.dispose();
    super.dispose();
  }

  /// The places it may be inside: not itself, nor a place inside it.
  List<Location> get _parents {
    final self = widget.place?.id;
    if (self == null) return widget.places;
    final byId = {for (final place in widget.places) place.id: place};
    bool inside(Location place) {
      final seen = <String>{};
      for (
        String? next = place.id;
        next != null && seen.add(next);
        next = byId[next]?.parentId
      ) {
        if (next == self) return true;
      }
      return false;
    }

    return [
      for (final place in widget.places)
        if (!inside(place)) place,
    ];
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Give the place a name.');
      return;
    }
    final routeTo = _routeTo;
    Navigator.of(context).pop((
      fields: PlaceFields(
        name: name,
        aliases: [
          for (final line in _aliases.text.split('\n'))
            if (line.trim().isNotEmpty) line.trim(),
        ],
        kind: _kind,
        buildingType: _kind == LocationKind.building ? _buildingType : null,
        description: _description.text.trim(),
        parentId: _parentId,
      ),
      route: routeTo == null
          ? null
          : PlaceRouteFields(
              toId: routeTo,
              direction: _direction,
              distance: _distance,
            ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final parents = _parents;
    return AlertDialog(
      title: Text(_adding ? 'Add place' : 'Edit place'),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                key: const Key('place-name'),
                controller: _name,
                maxLength: 200,
                decoration: InputDecoration(
                  labelText: 'Name',
                  errorText: _error,
                ),
              ),
              TextField(
                key: const Key('place-aliases'),
                controller: _aliases,
                minLines: 1,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Other names',
                  helperText: 'One per line.',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                key: const Key('place-kind'),
                initialValue: _kind,
                decoration: const InputDecoration(labelText: 'Kind'),
                items: [
                  for (final kind in LocationKind.values)
                    DropdownMenuItem(
                      value: kind,
                      child: Text(placeKindLabel(kind, null)),
                    ),
                ],
                onChanged: (kind) {
                  if (kind != null) setState(() => _kind = kind);
                },
              ),
              if (_kind == LocationKind.building) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<String?>(
                  key: const Key('place-building-type'),
                  initialValue: _buildingType,
                  decoration: const InputDecoration(labelText: 'Building type'),
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text('No particular type'),
                    ),
                    for (final type in BuildingType.values)
                      DropdownMenuItem(
                        value: type,
                        child: Text(
                          placeKindLabel(LocationKind.building, type),
                        ),
                      ),
                  ],
                  onChanged: (type) => setState(() => _buildingType = type),
                ),
              ],
              const SizedBox(height: 12),
              TextField(
                key: const Key('place-description-field'),
                controller: _description,
                minLines: 2,
                maxLines: 6,
                maxLength: 2000,
                decoration: const InputDecoration(labelText: 'Description'),
              ),
              DropdownButtonFormField<String?>(
                key: const Key('place-parent'),
                initialValue: _parentId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Inside'),
                items: [
                  const DropdownMenuItem(value: null, child: Text('Nowhere')),
                  // A parent the player may not see is kept, unnamed.
                  if (_parentId case final id?
                      when !parents.any((place) => place.id == id))
                    DropdownMenuItem(
                      value: id,
                      child: const Text('Where it is now'),
                    ),
                  for (final place in parents)
                    DropdownMenuItem(
                      value: place.id,
                      child: Text(place.name, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (id) => setState(() => _parentId = id),
              ),
              if (_adding) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<String?>(
                  key: const Key('place-route-to'),
                  initialValue: _routeTo,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Route to',
                    helperText: 'Optional.',
                  ),
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text('No route'),
                    ),
                    for (final place in widget.places)
                      DropdownMenuItem(
                        value: place.id,
                        child: Text(
                          place.name,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (id) => setState(() => _routeTo = id),
                ),
                if (_routeTo != null)
                  _RouteFields(
                    direction: _direction,
                    distance: _distance,
                    onDirection: (value) => setState(() => _direction = value),
                    onDistance: (value) => setState(() => _distance = value),
                  ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('place-save'),
          onPressed: _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}

/// A route's direction and distance, each "Not known" first.
class _RouteFields extends StatelessWidget {
  const _RouteFields({
    required this.direction,
    required this.distance,
    required this.onDirection,
    required this.onDistance,
  });

  final String? direction;
  final String? distance;
  final ValueChanged<String?> onDirection;
  final ValueChanged<String?> onDistance;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      const SizedBox(height: 12),
      DropdownButtonFormField<String?>(
        key: const Key('route-direction'),
        initialValue: direction,
        decoration: const InputDecoration(
          labelText: 'Direction',
          helperText: 'The way to the other place from this one.',
        ),
        items: [
          const DropdownMenuItem(value: null, child: Text('Not known')),
          for (final value in CompassDirection.values)
            DropdownMenuItem(value: value, child: Text(_directionWord(value))),
        ],
        onChanged: onDirection,
      ),
      const SizedBox(height: 12),
      DropdownButtonFormField<String?>(
        key: const Key('route-distance'),
        initialValue: distance,
        decoration: const InputDecoration(labelText: 'Distance'),
        items: [
          const DropdownMenuItem(value: null, child: Text('Not known')),
          for (final value in LinkDistance.values)
            DropdownMenuItem(value: value, child: Text(_distanceWord(value))),
        ],
        onChanged: onDistance,
      ),
    ],
  );
}

/// Adds a route from [from] to a place of [places], or, with [to] given,
/// changes the route to it, filled in with [direction] and [distance].
class RouteDialog extends StatefulWidget {
  const RouteDialog({
    required this.from,
    this.places = const [],
    this.to,
    this.direction,
    this.distance,
    super.key,
  });

  /// The place the route is read from.
  final Location from;

  /// The places it may lead to, when adding.
  final List<Location> places;

  /// The place it leads to, when changing a route.
  final Location? to;
  final String? direction;
  final String? distance;

  @override
  State<RouteDialog> createState() => _RouteDialogState();
}

class _RouteDialogState extends State<RouteDialog> {
  late String? _to = widget.to?.id;
  late String? _direction = widget.direction;
  late String? _distance = widget.distance;
  String? _error;

  void _save() {
    final to = _to;
    if (to == null) {
      setState(() => _error = 'Pick the place the route leads to.');
      return;
    }
    Navigator.of(context)
        .pop((toId: to, direction: _direction, distance: _distance));
  }

  @override
  Widget build(BuildContext context) {
    final to = widget.to;
    return AlertDialog(
      title: Text(to == null ? 'Add route' : 'Change route'),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (to != null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'From ${widget.from.name} to ${to.name}',
                    key: const Key('route-places'),
                  ),
                )
              else
                DropdownButtonFormField<String>(
                  key: const Key('route-to'),
                  initialValue: _to,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'To',
                    errorText: _error,
                  ),
                  items: [
                    for (final place in widget.places)
                      if (place.id != widget.from.id)
                        DropdownMenuItem(
                          value: place.id,
                          child: Text(
                            place.name,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                  ],
                  onChanged: (id) => setState(() {
                    _to = id;
                    _error = null;
                  }),
                ),
              _RouteFields(
                direction: _direction,
                distance: _distance,
                onDirection: (value) => setState(() => _direction = value),
                onDistance: (value) => setState(() => _distance = value),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('route-save'),
          onPressed: _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}

/// Picks the place to merge into [into], from [places], then asks to
/// confirm. Returns the place picked, or null.
Future<Location?> pickPlaceToMerge(
  BuildContext context, {
  required Location into,
  required List<Location> places,
}) async {
  final choices = [
    for (final place in places)
      if (place.id != into.id) place,
  ];
  final picked = await showDialog<Location>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text('Merge a place into ${into.name}'),
      children: [
        if (choices.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: Text('There is no other place to merge.'),
          ),
        for (final place in choices)
          SimpleDialogOption(
            key: Key('merge-choice-${place.id}'),
            onPressed: () => Navigator.of(context).pop(place),
            child: Text(place.name),
          ),
      ],
    ),
  );
  if (picked == null || !context.mounted) return null;
  final confirmed = await confirm(
    context,
    dialogKey: const ValueKey('merge-places'),
    title: 'Merge ${picked.name} into ${into.name}?',
    message:
        "${picked.name}'s turns and routes move to ${into.name}, "
        'and ${picked.name} becomes another name for it.',
    confirmLabel: 'Merge',
    confirmKey: const Key('merge-confirm'),
    filledConfirm: true,
  );
  return confirmed ? picked : null;
}

/// Asks to confirm removing [place]. True when the player confirmed.
Future<bool> confirmRemovePlace(BuildContext context, Location place) =>
    confirm(
      context,
      dialogKey: const ValueKey('remove-place'),
      title: 'Remove ${place.name}?',
      message: 'Turns played there keep their text.',
      confirmLabel: 'Remove',
      cancelLabel: 'Keep',
      confirmKey: const Key('remove-confirm'),
    );
