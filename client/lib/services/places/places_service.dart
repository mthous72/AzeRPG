import '../../engine/engine.dart';
import '../characters/lorebook_suggester.dart';
import '../diagnostic_logger.dart';
import '../engine_state_store.dart';
import '../journal/journal_service.dart';
import '../local_database.dart';
import '../settings/director_mode_store.dart';
import '../turns/current_place.dart';
import 'lorebook_importer.dart';
import 'place_editor.dart';
import 'story_map_builder.dart';
import 'suggested_places.dart';

/// A campaign's places could not be shown. [message] is safe to show the
/// player; [code] is the category for diagnostics.
class PlacesException implements Exception {
  const PlacesException(this.message, {required this.code});

  /// The campaign is not in the local database.
  static const campaignNotFound = 'campaign_not_found';

  /// The campaign's places are stored in a form that cannot be read.
  static const campaignInvalid = 'campaign_invalid';

  final String message;
  final String code;

  @override
  String toString() => 'PlacesException($code): $message';
}

/// One place in the Places list, at its depth in the tree.
class PlaceListItem {
  const PlaceListItem({
    required this.place,
    required this.depth,
    required this.parentName,
    required this.current,
  });

  final Location place;

  /// 0 at the top level, 1 under a top-level place, and so on.
  final int depth;

  /// The name of the nearest shown place this one is inside, or null at the
  /// top level. Read aloud, since indentation is not.
  final String? parentName;

  /// Whether the story is at this place now.
  final bool current;
}

/// The Places list of a campaign.
class PlacesView {
  const PlacesView({
    required this.places,
    required this.grouped,
    required this.director,
  });

  /// The shown places, depth first, each level oldest first.
  final List<PlaceListItem> places;

  /// False when the stored places do not fit together: the list is then
  /// flat, and details have no parents, contents or routes.
  final bool grouped;

  /// Whether the list was made for the director, so also holds hidden
  /// places.
  final bool director;
}

/// A route from a place, with the place at the other end.
class PlaceRoute {
  const PlaceRoute({required this.to, this.direction, this.distance});

  /// The place at the other end.
  final Location to;

  /// One of [CompassDirection.values], the way from the place read from,
  /// or null when it is not known.
  final String? direction;

  /// One of [LinkDistance.values], or null when it is not known.
  final String? distance;
}

/// What a reader may know of one place.
class PlaceDetails {
  const PlaceDetails({
    required this.place,
    required this.current,
    required this.grouped,
    this.inside = const [],
    this.contains = const [],
    this.routes = const [],
    this.firstVisit,
    this.lastVisit,
    this.entries = const [],
  });

  final Location place;

  /// Whether the story is at this place now.
  final bool current;

  /// See [PlacesView.grouped].
  final bool grouped;

  /// The shown places this one is inside, nearest first.
  final List<Location> inside;

  /// The shown places whose nearest shown parent is this one, oldest first.
  final List<Location> contains;

  /// Its routes, only to shown places.
  final List<PlaceRoute> routes;

  /// The number of the first and last turn that ended here, or null when
  /// no turn on record did.
  final int? firstVisit;
  final int? lastVisit;

  /// The journal entries of the turns that ended here, oldest first.
  final List<JournalItem> entries;
}

/// One place on the map, at its position in map units.
class MapPlace {
  const MapPlace({
    required this.place,
    required this.x,
    required this.y,
    required this.current,
  });

  final Location place;

  /// Map units: x grows east, y grows south.
  final double x;
  final double y;

  /// Whether the story is at this place now.
  final bool current;
}

/// A route drawn between two shown places, as one line.
class MapRoute {
  const MapRoute({required this.from, required this.to});

  /// The IDs of the place that holds the link and the place it leads to.
  final String from;
  final String to;
}

/// What the map draws.
class PlacesMap {
  const PlacesMap({
    required this.places,
    required this.routes,
    required this.unplaced,
    required this.grouped,
    required this.director,
  });

  /// Shown places with a position, in stored order.
  final List<MapPlace> places;

  /// Routes whose two ends are both in [places], each once.
  final List<MapRoute> routes;

  /// Shown places with no position. Only when not [grouped]: otherwise
  /// every place is laid out.
  final int unplaced;

  /// See [PlacesView.grouped]. When false the map has no routes.
  final bool grouped;

  /// Whether the map was made for the director, so also holds hidden
  /// places.
  final bool director;
}

/// Reads a campaign's places for the Places pages (#349) and the map
/// (#350).
///
/// This is the one place that decides what a reader may see of the places.
/// Unless [director] is set, a place hidden from the player is never named:
/// it is not listed, not given as a parent, not drawn on the map, and
/// routes to it are left out.
class PlacesService {
  PlacesService(
    LocalDatabaseApi database, {
    this.storyMap,
    this.lorebookSuggester,
    DiagnosticLogger logger = const DiagnosticLogger(),
  }) : _database = database,
       _state = EngineStateStore(database),
       _journal = JournalService(database),
       directorMode = DirectorModeStore(database),
       editor = PlaceEditor(database),
       suggestions = SuggestedPlaces(database),
       lorebooks = LorebookImporter(database, logger: logger);

  /// Each campaign's director mode: whether the Places pages also show
  /// hidden places and director notes.
  final DirectorModeStore directorMode;

  /// Saves the player's hand edits to the places (#351).
  final PlaceEditor editor;

  /// The places a turn found that the player has not added to the map
  /// (#804): add, skip, add all, skip all, and add one skipped earlier.
  final SuggestedPlaces suggestions;

  /// Builds a map from the story so far (#355). Null in offline mode.
  final StoryMapBuilder? storyMap;

  /// Imports lorebook files into a campaign (#357).
  final LorebookImporter lorebooks;

  /// Sorts a lorebook file's entries for a campaign with the model chosen
  /// for character cards (#357). Null when no model is asked.
  final LorebookSuggester? Function(String campaignId)? lorebookSuggester;

  /// The setting that remembers which of Map and Places was shown last.
  static const lastViewKey = 'places_last_view';

  /// The name of the view last shown, or null when none was or it cannot be
  /// read (#950). The page switch records it; the play screen's one entry
  /// opens it.
  Future<String?> lastView() async {
    try {
      final value = await _database.getSetting<Object>(lastViewKey);
      return value is String ? value : null;
    } catch (_) {
      return null;
    }
  }

  /// Records [view] as the one shown last. A failed save only means the
  /// entry opens on the default view next time.
  Future<void> rememberView(String view) async {
    try {
      await _database.putSetting(lastViewKey, view);
    } catch (_) {}
  }

  static const _invalid = PlacesException(
    "This campaign's places could not be read.",
    code: PlacesException.campaignInvalid,
  );

  final LocalDatabaseApi _database;
  final EngineStateStore _state;
  final JournalService _journal;

  /// The places of [campaignId] the reader may know, as a tree.
  ///
  /// Throws a [PlacesException]: `campaign_not_found` when the campaign is
  /// not on this device, `campaign_invalid` when its places cannot be read.
  Future<PlacesView> load(String campaignId, {bool director = false}) async {
    final read = await _read(campaignId, director: director);
    final current = latestPlaceId(await _turns(campaignId));
    return PlacesView(
      places: [
        for (final (place, depth) in read.tree())
          PlaceListItem(
            place: place,
            depth: depth,
            parentName: read.nearestParent(place)?.name,
            current: place.id == current,
          ),
      ],
      grouped: read.map != null,
      director: director,
    );
  }

  /// What the reader may know of the place [placeId] of [campaignId]. Null
  /// when there is no such place, or it is hidden and [director] is not
  /// set.
  ///
  /// Throws a [PlacesException], as [load] does.
  Future<PlaceDetails?> details(
    String campaignId,
    String placeId, {
    bool director = false,
  }) async {
    final read = await _read(campaignId, director: director);
    final place = read.byId[placeId];
    if (place == null) return null;
    final turns = await _turns(campaignId);
    final visits = [
      for (final turn in turns)
        if (turn[placeKey] == placeId) turn['sequence'] as int,
    ];
    final map = read.map;
    return PlaceDetails(
      place: place,
      current: latestPlaceId(turns) == placeId,
      grouped: map != null,
      inside: read.shownAncestors(place),
      contains: [
        for (final other in read.shown)
          if (read.nearestParent(other)?.id == placeId) other,
      ],
      routes: map == null
          ? const []
          : [
              for (final route in map.routesOf(placeId))
                if (read.byId[route.to] case final to?)
                  PlaceRoute(
                    to: to,
                    direction: route.direction,
                    distance: route.distance,
                  ),
            ],
      firstVisit: visits.isEmpty ? null : visits.first,
      lastVisit: visits.isEmpty ? null : visits.last,
      entries: [
        for (final item in await _entries(campaignId, director: director))
          if (item.placeId == placeId) item,
      ],
    );
  }

  /// The places of [campaignId] the reader may know, laid out for the map.
  ///
  /// Places with no saved position are laid out now with [layOutMap], from
  /// all places, so they sit where the next turn would put them. Those
  /// positions are not saved. When the places do not fit together, only
  /// places with a saved position are drawn, with no routes.
  ///
  /// Throws a [PlacesException], as [load] does.
  Future<PlacesMap> map(String campaignId, {bool director = false}) async {
    final read = await _read(campaignId, director: director);
    final current = latestPlaceId(await _turns(campaignId));
    // Over all places, hidden ones too, so the positions match what a turn
    // would save; hidden places are left out after.
    final laidOut = read.map == null ? null : layOutMap(read.map!).map;
    final placed = <MapPlace>[];
    var unplaced = 0;
    for (final shown in read.shown) {
      final place = laidOut?[shown.id] ?? shown;
      final position = place.position;
      if (position == null) {
        unplaced++;
        continue;
      }
      placed.add(
        MapPlace(
          place: place,
          x: position.x,
          y: position.y,
          current: place.id == current,
        ),
      );
    }
    final onMap = {for (final item in placed) item.place.id};
    return PlacesMap(
      places: placed,
      // A link is held by one end only, so each route is listed once.
      routes: read.map == null
          ? const []
          : [
              for (final item in placed)
                for (final link in item.place.links)
                  if (onMap.contains(link.to))
                    MapRoute(from: item.place.id, to: link.to),
            ],
      unplaced: unplaced,
      grouped: read.map != null,
      director: director,
    );
  }

  /// The campaign's places, those shown, and the map when they fit.
  Future<_Places> _read(String campaignId, {required bool director}) async {
    if (await _database.get('campaigns', campaignId) == null) {
      throw const PlacesException(
        'This campaign is not on this device.',
        code: PlacesException.campaignNotFound,
      );
    }
    final List<Location> all;
    try {
      all = await _state.locations(campaignId);
    } on EngineValueError {
      throw _invalid;
    } on TypeError {
      throw _invalid;
    }
    LocationMap? map;
    try {
      map = LocationMap(all);
    } on LocationMapError {
      map = null;
    }
    return _Places(
      map: map,
      shown: [
        for (final place in all)
          if (director || place.playerVisible) place,
      ],
    );
  }

  /// The campaign's turn rows, oldest first.
  Future<List<Map<String, dynamic>>> _turns(String campaignId) async => [
    for (final turn in await _database.listCampaignItems('turns', campaignId))
      if (turn['id'] is String && turn['sequence'] is int) turn,
  ]..sort((a, b) => (a['sequence'] as int).compareTo(b['sequence'] as int));

  /// The campaign's journal. Entries are extra: a journal that cannot be
  /// read gives none, and the place still shows.
  Future<List<JournalItem>> _entries(
    String campaignId, {
    required bool director,
  }) async {
    try {
      return await _journal.load(campaignId, director: director);
    } on JournalException {
      return const [];
    }
  }
}

/// A campaign's places as one reader may see them.
class _Places {
  _Places({required this.map, required this.shown})
    : byId = {for (final place in shown) place.id: place};

  /// Null when the places do not fit together.
  final LocationMap? map;

  /// The places the reader may see, oldest first.
  final List<Location> shown;
  final Map<String, Location> byId;

  /// The shown places [place] is inside, nearest first.
  List<Location> shownAncestors(Location place) => [
    for (final ancestor in map?.ancestorsOf(place) ?? const <Location>[])
      if (byId.containsKey(ancestor.id)) ancestor,
  ];

  /// The nearest shown place [place] is inside, or null.
  Location? nearestParent(Location place) {
    final ancestors = shownAncestors(place);
    return ancestors.isEmpty ? null : ancestors.first;
  }

  /// The shown places depth first, each with its depth: each place followed
  /// by those whose nearest shown parent it is, in stored order.
  List<(Location, int)> tree() {
    final children = <String?, List<Location>>{};
    for (final place in shown) {
      (children[nearestParent(place)?.id] ??= []).add(place);
    }
    final ordered = <(Location, int)>[];
    void visit(String? parentId, int depth) {
      for (final place in children[parentId] ?? const <Location>[]) {
        ordered.add((place, depth));
        visit(place.id, depth + 1);
      }
    }

    visit(null, 0);
    return ordered;
  }
}
