import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../engine/engine.dart' show Location, LocationDiscovery, NewPlaces;
import '../services/card_import/lorebook_reader.dart';
import '../services/characters/lorebook_review.dart';
import '../services/places/lorebook_importer.dart';
import '../services/places/place_editor.dart';
import '../services/places/places_service.dart';
import '../services/places/story_map_builder.dart';
import '../services/user_messages.dart';
import '../theme/open_book.dart';
import '../theme/storybook_theme.dart';
import 'place_details_page.dart';
import 'widgets/director_mode.dart';
import 'widgets/confirm_dialog.dart';
import 'widgets/lorebook_review_dialog.dart';
import 'widgets/messages.dart';
import 'widgets/new_places_field.dart';
import 'widgets/place_edit_dialogs.dart';
import 'widgets/place_labels.dart';
import 'widgets/places_view_switch.dart';
import 'widgets/selection_mode.dart';
import 'widgets/story_map_review_dialog.dart';

/// The places a campaign's story has reached or heard of (#349), each
/// under the nearest known place it is inside, with the current place
/// marked. With the campaign's director mode on, places hidden from the
/// player are listed too, marked as director only. **Import lorebook** adds
/// the places and lore of a lorebook file (#357).
class PlacesPage extends StatefulWidget {
  const PlacesPage({
    required this.campaignId,
    required this.places,
    this.pickFile,
    this.onTravel,
    this.newPlacesSetting = true,
    super.key,
  });

  final String campaignId;
  final PlacesService places;

  /// Opened from play, a place's details offer Go here (#354).
  final TravelTo? onTravel;

  /// Picks the lorebook file; the platform's file picker when null. Tests
  /// pass a fake.
  final Future<PlatformFile?> Function()? pickFile;

  /// Whether the **New places** setting and the suggested places are shown:
  /// only with Advanced features on, since Simple mode adds places by
  /// itself (#806).
  final bool newPlacesSetting;

  @override
  State<PlacesPage> createState() => _PlacesPageState();
}

class _PlacesPageState extends State<PlacesPage> {
  PlacesView? _view;
  bool _director = false;
  bool _loading = true;
  bool _saving = false;
  String? _error;
  List<Location> _suggested = const [];
  List<Location> _skipped = const [];
  String _newPlaces = NewPlaces.auto;
  final _selection = SelectionController();

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _selection.dispose();
    super.dispose();
  }

  /// Removes the selected places after one confirmation (#811): all of
  /// them, or none.
  Future<void> _removeSelected() async {
    final chosen = [
      for (final item in _view?.places ?? const <PlaceListItem>[])
        if (_selection.isSelected(item.place.id)) item.place,
    ];
    if (chosen.isEmpty) return;
    final remove = await confirm(
      context,
      title: 'Remove ${countOf(chosen.length, 'place')}?',
      message:
          '${namesSummary([for (final p in chosen) p.name])}. This '
          'removes ${chosen.length == 1 ? 'it' : 'them'} from the map, with '
          'the routes to and from ${chosen.length == 1 ? 'it' : 'them'}. '
          'Places inside stay, with no parent. A full backup made earlier '
          'still has them.',
      confirmLabel: 'Remove',
      cancelLabel: 'Keep',
      confirmKey: const Key('selection-confirm'),
    );
    if (!remove || !mounted) return;
    setState(() => _saving = true);
    try {
      await widget.places.editor.removeAll(widget.campaignId, [
        for (final p in chosen) p.id,
      ]);
      _selection.exit();
      if (mounted) {
        context.showMessage('${countOf(chosen.length, 'place')} removed.');
      }
    } catch (error) {
      if (mounted) {
        context.showMessage(
          error is PlaceEditException
              ? error.message
              : describeFailure('That did not work', error),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    if (mounted) await _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final director = await widget.places.directorMode.isOn(widget.campaignId);
      final view = await widget.places.load(
        widget.campaignId,
        director: director,
      );
      var suggested = const <Location>[];
      var skipped = const <Location>[];
      var newPlaces = NewPlaces.auto;
      if (widget.newPlacesSetting) {
        // Extra to the page: places that cannot be read here give none.
        try {
          final service = widget.places.suggestions;
          suggested = await service.suggested(widget.campaignId);
          skipped = await service.skipped(widget.campaignId);
          newPlaces = await service.newPlaces(widget.campaignId);
        } catch (_) {}
      }
      if (!mounted) return;
      setState(() {
        _view = view;
        _director = director;
        _suggested = suggested;
        _skipped = skipped;
        _newPlaces = newPlaces;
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

  /// Runs one decision about suggested places, says what it did and
  /// reloads (#806).
  Future<void> _decide(
    Future<Set<String>> Function() decision,
    String Function(int) done,
  ) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final ids = await decision();
      if (mounted) context.showMessage(done(ids.length));
    } catch (error) {
      if (mounted) {
        context.showMessage(
          error is PlaceEditException
              ? error.message
              : describeFailure('That did not work', error),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    if (mounted) await _load();
  }

  Future<void> _setNewPlaces(String value) async {
    final before = _newPlaces;
    setState(() => _newPlaces = value);
    try {
      await widget.places.suggestions.setNewPlaces(widget.campaignId, value);
    } catch (error) {
      if (!mounted) return;
      setState(() => _newPlaces = before);
      context.showMessage(
        error is PlaceEditException
            ? error.message
            : describeFailure('That did not work', error),
      );
    }
  }

  String _where(Location place) {
    final kind = placeKindLabel(place.kind, place.buildingType);
    final parentId = place.parentId;
    if (parentId == null) return kind;
    final parents = [..._suggested, ..._skipped].where((p) => p.id == parentId);
    return parents.isEmpty ? kind : '$kind\nIn ${parents.first.name}';
  }

  static String _added(int n) => 'Added ${countOf(n, 'place')} to the map.';
  static String _skippedMessage(int n) => 'Skipped ${countOf(n, 'place')}.';

  List<Widget> _suggestedSection() {
    if (_suggested.isEmpty) return const [];
    final suggestions = widget.places.suggestions;
    final id = widget.campaignId;
    return [
      Text(
        'Suggested places (${_suggested.length})',
        key: const Key('places-suggested'),
        style: Theme.of(context).textTheme.titleMedium,
      ),
      const Text('The story found these. Add one to the map, or skip it.'),
      const SizedBox(height: StorybookSpacing.small),
      Wrap(
        spacing: StorybookSpacing.small,
        children: [
          FilledButton(
            key: const Key('places-add-all'),
            onPressed: _saving
                ? null
                : () =>
                      _decide(() => suggestions.addEverySuggested(id), _added),
            child: const Text('Add all'),
          ),
          OutlinedButton(
            key: const Key('places-skip-all'),
            onPressed: _saving
                ? null
                : () => _decide(
                    () => suggestions.skipEverySuggested(id),
                    _skippedMessage,
                  ),
            child: const Text('Skip all'),
          ),
        ],
      ),
      for (final place in _suggested)
        ListTile(
          key: Key('suggested-${place.id}'),
          leading: ExcludeSemantics(child: Icon(placeKindIcon(place.kind))),
          title: Text(place.name),
          subtitle: Text(_where(place)),
          trailing: Wrap(
            children: [
              TextButton(
                key: Key('suggested-add-${place.id}'),
                onPressed: _saving
                    ? null
                    : () =>
                          _decide(() => suggestions.add(id, place.id), _added),
                child: const Text('Add'),
              ),
              TextButton(
                key: Key('suggested-skip-${place.id}'),
                onPressed: _saving
                    ? null
                    : () => _decide(
                        () => suggestions.skip(id, place.id),
                        _skippedMessage,
                      ),
                child: const Text('Skip'),
              ),
            ],
          ),
        ),
      const SizedBox(height: StorybookSpacing.medium),
    ];
  }

  List<Widget> _skippedSection() {
    if (_skipped.isEmpty) return const [];
    final suggestions = widget.places.suggestions;
    return [
      const SizedBox(height: StorybookSpacing.medium),
      Text(
        'Skipped places (${_skipped.length})',
        key: const Key('places-skipped'),
        style: Theme.of(context).textTheme.titleMedium,
      ),
      const Text('You skipped these. Add one if you change your mind.'),
      for (final place in _skipped)
        ListTile(
          key: Key('skipped-${place.id}'),
          leading: ExcludeSemantics(child: Icon(placeKindIcon(place.kind))),
          title: Text(place.name),
          subtitle: Text(_where(place)),
          trailing: TextButton(
            key: Key('skipped-add-${place.id}'),
            onPressed: _saving
                ? null
                : () => _decide(
                    () => suggestions.addSkipped(widget.campaignId, place.id),
                    _added,
                  ),
            child: const Text('Add'),
          ),
        ),
    ];
  }

  Future<void> _open(String placeId) async {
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
    // The place may have been edited, merged or removed there.
    if (mounted) await _load();
  }

  /// Adds a place by hand (#351), then opens it.
  Future<void> _add() async {
    final shown = [
      for (final item in _view?.places ?? const <PlaceListItem>[]) item.place,
    ];
    final result = await showDialog<PlaceEditResult>(
      context: context,
      builder: (_) => PlaceEditDialog(places: shown),
    );
    if (result == null || !mounted) return;
    setState(() => _saving = true);
    final String placeId;
    try {
      placeId = await widget.places.editor.add(
        widget.campaignId,
        result.fields,
        route: result.route,
      );
    } catch (error) {
      if (!mounted) return;
      context.showMessage(
        error is PlaceEditException
            ? error.message
            : describeFailure('That did not work', error),
      );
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
          content: Row(
            children: [
              CircularProgressIndicator(),
              SizedBox(width: StorybookSpacing.page),
              Expanded(child: Text('Reading the story so far…')),
            ],
          ),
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
      context.showMessage(
        error is StoryMapException
            ? error.message
            : describeFailure('That did not work', error),
      );
      return;
    }
    navigator.pop();
    if (!mounted) return;
    final kept = await showDialog<Set<int>>(
      context: context,
      builder: (_) => StoryMapReviewDialog(items: draft.items),
    );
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
      context.showMessage(
        error is StoryMapException
            ? error.message
            : describeFailure('That did not work', error),
      );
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

  Future<PlatformFile?> _pickFile() async {
    if (widget.pickFile case final pick?) return pick();
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
      withData: true,
    );
    return result?.files.single;
  }

  /// Imports a lorebook file (#357): the player picks it, sets each entry
  /// to Place, Lore or Skip, and the places and lore kept are added. The
  /// entries start as an earlier import left them, else as the model sorts
  /// them, else as lore. Nothing is saved until the player keeps the review.
  Future<void> _importLorebook() async {
    final LorebookFile book;
    try {
      final file = await _pickFile();
      if (file == null || !mounted) return;
      if (file.size > maxLorebookFileBytes) throw LorebookImporter.tooLarge;
      final bytes = file.bytes;
      if (bytes == null) throw const FormatException('Unable to read file');
      book = LorebookImporter.read(bytes, fileName: file.name);
    } on LorebookImportException catch (error) {
      if (mounted) context.showMessage(error.message);
      return;
    } catch (_) {
      if (mounted) {
        context.showMessage(
          'Could not read this file. Check the file and try again.',
        );
      }
      return;
    }
    if (!mounted) return;
    setState(() => _saving = true);
    try {
      await _reviewLorebook(book);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _reviewLorebook(LorebookFile book) async {
    final read = book.read;
    final entries = read.reviewable;
    final notes = <String>[
      if (lorebookSkippedMessage(read) case final skipped?) skipped,
      if (read.shortened > 0)
        '${read.shortened} lorebook '
            '${read.shortened == 1 ? 'entry was' : 'entries were'} '
            'shortened to fit.',
    ];
    var initial = await widget.places.lorebooks.earlierChoices(
      widget.campaignId,
      read,
    );
    if (!mounted) return;
    if (initial == null) {
      final suggester = widget.places.lorebookSuggester?.call(
        widget.campaignId,
      );
      if (suggester == null) {
        initial = StoredLorebookReview.defaultChoices(read);
      } else {
        final navigator = Navigator.of(context);
        showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (_) => const PopScope(
            canPop: false,
            child: AlertDialog(
              key: Key('lorebook-sort-progress'),
              content: Row(
                children: [
                  CircularProgressIndicator(),
                  SizedBox(width: StorybookSpacing.page),
                  Expanded(child: Text('Sorting the lorebook…')),
                ],
              ),
            ),
          ),
        );
        try {
          // The suggester reads at most [maxLorebookEntries] entries a
          // request.
          final sorted = <int, LorebookChoice>{};
          for (
            var start = 0;
            start < entries.length;
            start += maxLorebookEntries
          ) {
            sorted.addAll(
              await suggester.suggest(
                entries.skip(start).take(maxLorebookEntries).toList(),
                characterName: book.name,
              ),
            );
          }
          initial = sorted;
        } catch (_) {
          initial = StoredLorebookReview.defaultChoices(read);
          notes.add('Could not sort the entries. Choose them yourself.');
        } finally {
          navigator.pop();
        }
      }
    }
    if (!mounted) return;
    final choices = initial;
    final review = await showDialog<LorebookReview>(
      context: context,
      builder: (_) => LorebookReviewDialog(
        lorebookName: book.name,
        entries: entries,
        initial: choices,
        note: notes.isEmpty ? null : notes.join(' '),
      ),
    );
    if (review == null || !mounted) return;
    final LorebookImportResult result;
    try {
      result = await widget.places.lorebooks.keep(
        widget.campaignId,
        book,
        review,
      );
    } catch (error) {
      if (!mounted) return;
      context.showMessage(
        error is LorebookImportException
            ? error.message
            : describeFailure('That did not work', error),
      );
      return;
    }
    if (!mounted) return;
    await _load();
    if (!mounted) return;
    context.showMessage(lorebookImportMessage(result));
  }

  @override
  Widget build(BuildContext context) => SelectionScope(
    controller: _selection,
    child: ListenableBuilder(
      listenable: _selection,
      builder: (context, _) => _page(context),
    ),
  );

  Widget _page(BuildContext context) {
    final view = _view;
    final storyMap = widget.places.storyMap;
    return OpenBook.pages(
      title: 'Places',
      footer: _selection.active && view != null
          ? SelectionBar(
              controller: _selection,
              noun: 'place',
              selectable: [for (final item in view.places) item.place.id],
              onDelete: _saving ? () {} : _removeSelected,
            )
          : null,
      actions: [
        if (!_selection.active && view != null && view.places.isNotEmpty)
          TextButton.icon(
            key: const Key('places-select'),
            onPressed: _loading || _saving ? null : _selection.enter,
            icon: const Icon(Icons.checklist),
            label: const Text('Select'),
          ),
        if (storyMap != null)
          IconButton(
            key: const Key('places-build-from-story'),
            onPressed: _loading || _saving || view == null
                ? null
                : _buildFromStory,
            tooltip: 'Build map from the story so far',
            icon: const Icon(Icons.auto_stories),
          ),
        IconButton(
          key: const Key('places-import-lorebook'),
          onPressed: _loading || _saving || view == null
              ? null
              : _importLorebook,
          tooltip: 'Import lorebook',
          icon: const Icon(Icons.menu_book),
        ),
        IconButton(
          key: const Key('places-add'),
          onPressed: _loading || _saving || view == null ? null : _add,
          tooltip: 'Add place',
          icon: const Icon(Icons.add_location_alt),
        ),
        IconButton(
          onPressed: _loading ? null : _load,
          tooltip: 'Reload places',
          icon: const Icon(Icons.refresh),
        ),
      ],
      left: [
        PlacesViewSwitch(
          selected: PlacesViewKind.places,
          campaignId: widget.campaignId,
          places: widget.places,
          onTravel: widget.onTravel,
        ),
        const SizedBox(height: StorybookSpacing.medium),
        const Text(
          'The places your story has reached or heard of. Open one '
          'to read about it, its routes and the turns played there.',
        ),
        const SizedBox(height: StorybookSpacing.medium),
        DirectorModeSwitch(
          value: _director,
          onChanged: _setDirector,
          reveals: 'places hidden from the player and their director notes',
        ),
        if (widget.newPlacesSetting) ...[
          const SizedBox(height: StorybookSpacing.medium),
          NewPlacesField(
            key: const Key('places-new-places'),
            value: _newPlaces,
            enabled: !_loading && !_saving,
            onChanged: _setNewPlaces,
          ),
        ],
        if (view != null && !view.grouped) ...[
          const SizedBox(height: StorybookSpacing.medium),
          const Text(
            'Some places do not fit together, so they are listed without '
            'grouping or routes. Remove or merge a place to fix this.',
            key: Key('places-ungrouped'),
          ),
        ],
        // Separates the intro from the list when they share one page.
        const SizedBox(height: StorybookSpacing.page),
      ],
      right: _loading
          ? const [Center(child: CircularProgressIndicator())]
          : view == null
          ? [
              ErrorText(
                _error ?? 'The places could not be loaded.',
                key: const Key('places-error'),
              ),
              const SizedBox(height: StorybookSpacing.medium),
              Align(
                alignment: Alignment.centerLeft,
                child: FilledButton(
                  onPressed: _load,
                  child: const Text('Try again'),
                ),
              ),
            ]
          : [
              ..._suggestedSection(),
              if (view.places.isEmpty)
                Text(
                  storyMap == null
                      ? 'No places yet. Places are added as you play, '
                            'or add one with Add place.'
                      : 'No places yet. Places are added as you play. '
                            'Add one with Add place, or build them from '
                            'the story so far.',
                  key: const Key('places-empty'),
                ),
              for (final item in view.places) _tile(item),
              ..._skippedSection(),
            ],
    );
  }

  Widget _tile(PlaceListItem item) {
    final place = item.place;
    final selecting = _selection.active;
    final tile = ListTile(
      key: Key('place-${place.id}'),
      contentPadding: EdgeInsets.only(left: item.depth * StorybookSpacing.page),
      leading: selecting
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Checkbox(
                  key: Key('place-select-${place.id}'),
                  semanticLabel: 'Select ${place.name}',
                  value: _selection.isSelected(place.id),
                  onChanged: _saving
                      ? null
                      : (_) => _selection.toggle(place.id),
                ),
                ExcludeSemantics(child: Icon(placeKindIcon(place.kind))),
              ],
            )
          : ExcludeSemantics(child: Icon(placeKindIcon(place.kind))),
      title: Text(place.name),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            [
              placeKindLabel(place.kind, place.buildingType),
              if (item.depth > 0 && item.parentName != null)
                'In ${item.parentName}',
              if (item.current) 'You are here',
              if (place.discovery == LocationDiscovery.heardOf) 'Heard of',
            ].join('\n'),
          ),
          if (!place.playerVisible)
            const DirectorOnly('Hidden from the player'),
        ],
      ),
      onTap: selecting
          ? (_saving ? null : () => _selection.toggle(place.id))
          : () => _open(place.id),
    );
    if (selecting) return tile;
    // A long press (touch) or a right click (desktop) starts selecting.
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onLongPress: () => _selection.enter(place.id),
      onSecondaryTap: () => _selection.enter(place.id),
      child: tile,
    );
  }
}

/// What a lorebook import changed, as the message shown after it, such as
/// "Added 2 places and 3 lore entries. 1 known place gained new names."
String lorebookImportMessage(LorebookImportResult result) {
  if (!result.changed) {
    return 'The campaign already had everything kept from this lorebook.';
  }
  String count(int n, String one, String many) =>
      n == 1 ? '1 $one' : '$n $many';
  final added = [
    if (result.placesCreated > 0)
      count(result.placesCreated, 'place', 'places'),
    if (result.loreCreated > 0)
      count(result.loreCreated, 'lore entry', 'lore entries'),
  ];
  return [
    if (added.isNotEmpty) 'Added ${added.join(' and ')}.',
    if (result.placesMerged > 0)
      '${count(result.placesMerged, 'known place', 'known places')} '
          'gained new names.',
    if (result.loreUpdated > 0)
      '${count(result.loreUpdated, 'lore entry', 'lore entries')} '
          '${result.loreUpdated == 1 ? 'was' : 'were'} updated.',
  ].join(' ');
}
