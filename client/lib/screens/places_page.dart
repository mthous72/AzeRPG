import 'package:material_ui/material_ui.dart';

import '../engine/engine.dart' show LocationDiscovery;
import '../services/places/place_editor.dart';
import '../services/places/places_service.dart';
import '../services/places/story_map_builder.dart';
import '../services/user_messages.dart';
import '../theme/open_book.dart';
import '../theme/storybook_theme.dart';
import 'place_details_page.dart';
import 'widgets/director_mode.dart';
import 'widgets/messages.dart';
import 'widgets/place_edit_dialogs.dart';
import 'widgets/place_labels.dart';
import 'widgets/places_view_switch.dart';
import 'widgets/story_map_review_dialog.dart';

/// The places a campaign's story has reached or heard of (#349), each
/// under the nearest known place it is inside, with the current place
/// marked. With the campaign's director mode on, places hidden from the
/// player are listed too, marked as director only.
class PlacesPage extends StatefulWidget {
  const PlacesPage({required this.campaignId, required this.places, super.key});

  final String campaignId;
  final PlacesService places;

  @override
  State<PlacesPage> createState() => _PlacesPageState();
}

class _PlacesPageState extends State<PlacesPage> {
  PlacesView? _view;
  bool _director = false;
  bool _loading = true;
  bool _saving = false;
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
      final view =
          await widget.places.load(widget.campaignId, director: director);
      if (!mounted) return;
      setState(() {
        _view = view;
        _director = director;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _view = null;
        _error = error is PlacesException
            ? error.message
            : describeFailure('That did not work', error);
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _setDirector(bool on) async {
    try {
      await widget.places.directorMode.set(widget.campaignId, on: on);
    } catch (error) {
      if (!mounted) return;
      context.showMessage(describeFailure('That did not work', error));
      return;
    }
    if (mounted) await _load();
  }

  Future<void> _open(String placeId) async {
    await Navigator.of(context).push(MaterialPageRoute<bool>(
        builder: (_) => PlaceDetailsPage(
            campaignId: widget.campaignId,
            placeId: placeId,
            places: widget.places)));
    // The place may have been edited, merged or removed there.
    if (mounted) await _load();
  }

  /// Adds a place by hand (#351), then opens it.
  Future<void> _add() async {
    final shown = [
      for (final item in _view?.places ?? const <PlaceListItem>[]) item.place
    ];
    final result = await showDialog<PlaceEditResult>(
        context: context, builder: (_) => PlaceEditDialog(places: shown));
    if (result == null || !mounted) return;
    setState(() => _saving = true);
    final String placeId;
    try {
      placeId = await widget.places.editor
          .add(widget.campaignId, result.fields, route: result.route);
    } catch (error) {
      if (!mounted) return;
      context.showMessage(error is PlaceEditException
          ? error.message
          : describeFailure('That did not work', error));
      return;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    if (!mounted) return;
    await _load();
    if (mounted) await _open(placeId);
  }

  /// Builds the map from the story so far (#355): a model reads the
  /// journal, the player reviews the places it found, and the ones kept
  /// are added. Nothing is saved until then.
  Future<void> _buildFromStory() async {
    final storyMap = widget.places.storyMap;
    if (storyMap == null) return;
    setState(() => _saving = true);
    // The request cannot be cancelled, so neither can this.
    final navigator = Navigator.of(context);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const PopScope(
        canPop: false,
        child: AlertDialog(
          key: Key('story-map-progress'),
          content: Row(children: [
            CircularProgressIndicator(),
            SizedBox(width: StorybookSpacing.page),
            Expanded(child: Text('Reading the story so far…')),
          ]),
        ),
      ),
    );
    final StoryMapDraft draft;
    try {
      draft = await storyMap.propose(widget.campaignId);
    } catch (error) {
      navigator.pop();
      if (!mounted) return;
      setState(() => _saving = false);
      context.showMessage(error is StoryMapException
          ? error.message
          : describeFailure('That did not work', error));
      return;
    }
    navigator.pop();
    if (!mounted) return;
    final kept = await showDialog<Set<int>>(
        context: context,
        builder: (_) => StoryMapReviewDialog(items: draft.items));
    if (!mounted) return;
    if (kept == null) {
      setState(() => _saving = false);
      return;
    }
    final StoryMapResult result;
    try {
      result = await storyMap.keep(widget.campaignId, draft, kept);
    } catch (error) {
      if (!mounted) return;
      context.showMessage(error is StoryMapException
          ? error.message
          : describeFailure('That did not work', error));
      return;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    if (!mounted) return;
    await _load();
    if (!mounted) return;
    context.showMessage(switch (result.created) {
      0 => 'The map already had these places.',
      1 => 'Added 1 place to the map.',
      final count => 'Added $count places to the map.',
    });
  }

  @override
  Widget build(BuildContext context) {
    final view = _view;
    final storyMap = widget.places.storyMap;
    return OpenBook.pages(
      title: 'Places',
      actions: [
        if (storyMap != null)
          IconButton(
              key: const Key('places-build-from-story'),
              onPressed:
                  _loading || _saving || view == null ? null : _buildFromStory,
              tooltip: 'Build map from the story so far',
              icon: const Icon(Icons.auto_stories)),
        IconButton(
            key: const Key('places-add'),
            onPressed: _loading || _saving || view == null ? null : _add,
            tooltip: 'Add place',
            icon: const Icon(Icons.add_location_alt)),
        IconButton(
            onPressed: _loading ? null : _load,
            tooltip: 'Reload places',
            icon: const Icon(Icons.refresh)),
      ],
      left: [
        PlacesViewSwitch(
            selected: PlacesViewKind.places,
            campaignId: widget.campaignId,
            places: widget.places),
        const SizedBox(height: StorybookSpacing.medium),
        const Text('The places your story has reached or heard of. Open one '
            'to read about it, its routes and the turns played there.'),
        const SizedBox(height: StorybookSpacing.medium),
        DirectorModeSwitch(
          value: _director,
          onChanged: _setDirector,
          reveals: 'places hidden from the player and their director notes',
        ),
        if (view != null && !view.grouped) ...[
          const SizedBox(height: StorybookSpacing.medium),
          const Text(
              'Some places do not fit together, so they are listed without '
              'grouping or routes. Remove or merge a place to fix this.',
              key: Key('places-ungrouped')),
        ],
        // Separates the intro from the list when they share one page.
        const SizedBox(height: StorybookSpacing.page),
      ],
      right: _loading
          ? const [Center(child: CircularProgressIndicator())]
          : view == null
              ? [
                  ErrorText(_error ?? 'The places could not be loaded.',
                      key: const Key('places-error')),
                  const SizedBox(height: StorybookSpacing.medium),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton(
                        onPressed: _load, child: const Text('Try again')),
                  ),
                ]
              : [
                  if (view.places.isEmpty)
                    Text(
                        storyMap == null
                            ? 'No places yet. Places are added as you play, '
                                'or add one with Add place.'
                            : 'No places yet. Places are added as you play. '
                                'Add one with Add place, or build them from '
                                'the story so far.',
                        key: const Key('places-empty')),
                  for (final item in view.places) _tile(item),
                ],
    );
  }

  Widget _tile(PlaceListItem item) {
    final place = item.place;
    return ListTile(
      key: Key('place-${place.id}'),
      contentPadding: EdgeInsets.only(left: item.depth * StorybookSpacing.page),
      leading: ExcludeSemantics(child: Icon(placeKindIcon(place.kind))),
      title: Text(place.name),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text([
            placeKindLabel(place.kind, place.buildingType),
            if (item.depth > 0 && item.parentName != null)
              'In ${item.parentName}',
            if (item.current) 'You are here',
            if (place.discovery == LocationDiscovery.heardOf) 'Heard of',
          ].join('\n')),
          if (!place.playerVisible)
            const DirectorOnly('Hidden from the player'),
        ],
      ),
      onTap: () => _open(place.id),
    );
  }
}
