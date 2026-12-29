import '../campaigns/campaign_cards.dart';
import '../../engine/engine.dart';
import '../content_guard.dart' show sexualCampaignProblem;
import '../diagnostic_logger.dart';
import '../engine_campaign.dart';
import '../engine_state_store.dart';
import '../journal/journal_service.dart';
import '../local_database.dart';
import '../inference_client.dart';
import '../model_router.dart';
import '../turns/current_place.dart';

/// The event logged when the model has proposed places (#355).
const storyMapProposedEvent = 'story_map_proposed';

/// The event logged when the player's chosen places are saved.
const storyMapKeptEvent = 'story_map_kept';

/// A map could not be built from the story. [message] is safe to show the
/// player; [code] is the category for diagnostics: one of the codes here,
/// `story_map_invalid_reply`, or an [InferenceException]'s code.
class StoryMapException implements Exception {
  const StoryMapException(this.message, {required this.code, this.httpStatus});

  /// The campaign is not in the local database.
  static const campaignNotFound = 'campaign_not_found';

  /// The stored campaign is not in a form the engine can read.
  static const campaignInvalid = 'campaign_invalid';

  /// The campaign has no turns, so there is no story to read.
  static const noTurns = 'story_map_no_turns';

  /// The model found no place that could be added or matched.
  static const noPlaces = 'story_map_no_places';

  final String message;
  final String code;

  /// OpenRouter's status, when one arrived.
  final int? httpStatus;

  @override
  String toString() => 'StoryMapException($code): $message';
}

/// One proposed place, as the review dialog shows it. It is never a place
/// hidden from the player.
class StoryMapItem {
  const StoryMapItem({
    required this.index,
    required this.name,
    required this.kind,
    required this.description,
    required this.turnCount,
    required this.onMap,
    this.buildingType,
    this.parentName,
  });

  /// The index of its proposal in [StoryMapDraft.proposals].
  final int index;

  final String name;

  /// One of `LocationKind.values`.
  final String kind;

  /// One of `BuildingType.values`, or null.
  final String? buildingType;
  final String description;

  /// The place it is inside: another proposed place or one the player
  /// knows. Null when there is none.
  final String? parentName;

  /// The turns with no place that would be linked to it.
  final int turnCount;

  /// Whether it is a place already on the map, which only gains other
  /// names and routes.
  final bool onMap;
}

/// The places the model proposed, for the player to review.
class StoryMapDraft {
  const StoryMapDraft({required this.proposals, required this.items});

  /// Every place the reply proposed, in its order.
  final List<StoryPlaceProposal> proposals;

  /// The proposals the engine would apply, in the reply's order.
  final List<StoryMapItem> items;
}

/// What keeping the chosen places saved.
class StoryMapResult {
  const StoryMapResult({
    required this.created,
    required this.updated,
    required this.turnsLinked,
  });

  /// The new places.
  final int created;

  /// The places already on the map that changed.
  final int updated;

  /// The turns with no place that were linked to one.
  final int turnsLinked;
}

/// Builds a campaign's map from the story so far (#355, ADR-011): a model
/// reads the journal and proposes places, the player reviews them, and the
/// ones kept are saved as story places.
///
/// Only in direct mode. Nothing is saved until [keep], and then in one
/// transaction. Logs carry counts only, never names or journal text.
class StoryMapBuilder {
  StoryMapBuilder({
    required LocalDatabaseApi database,
    ChatClient? openRouter,
    TaskModels? models,
    this._logger = const DiagnosticLogger(),
    this.env = const EngineEnv(),
    this.explicitModeAllowed = explicitModeBuild,
  }) : assert(openRouter != null || models != null),
       _database = database,
       _models = models ?? SingleClientModels(openRouter!),
       _state = EngineStateStore(database),
       _journal = JournalService(database);

  final LocalDatabaseApi _database;

  /// Picks the campaign's provider and model: a story map is read with
  /// the campaign's own choice, as its turns are (#446).
  final TaskModels _models;
  final DiagnosticLogger _logger;
  final EngineStateStore _state;
  final JournalService _journal;
  final EngineEnv env;

  /// Whether this build offers Explicit mode (#676); without it, a
  /// campaign with it on is read with the default limits.
  final bool explicitModeAllowed;

  /// Asks the model for the places of [campaignId]'s story, and gives those
  /// the engine would apply, for review. Nothing is saved.
  ///
  /// Throws a [StoryMapException] when the campaign cannot be read, has no
  /// turns, the model cannot be reached or its reply cannot be used, or it
  /// proposes no usable place.
  Future<StoryMapDraft> propose(String campaignId) async {
    final watch = Stopwatch()..start();
    final fields = <String, Object?>{};
    try {
      final draft = await _propose(campaignId, fields);
      _logProposed(fields, watch, outcome: 'ok');
      return draft;
    } on StoryMapException catch (error) {
      _logProposed(
        fields,
        watch,
        outcome: 'error',
        category: error.code,
        httpStatus: error.httpStatus,
      );
      rethrow;
    } catch (error) {
      _logProposed(
        fields,
        watch,
        outcome: 'error',
        category: 'client_unexpected',
      );
      rethrow;
    }
  }

  Future<StoryMapDraft> _propose(
    String campaignId,
    Map<String, Object?> fields,
  ) async {
    final campaign = await _campaign(campaignId);
    if (await sexualCampaignProblem(
          _database,
          campaignId,
          explicitModeAllowed: explicitModeAllowed,
        )
        case final problem?) {
      throw StoryMapException(problem, code: sexualContentCode);
    }
    final List<JournalItem> journal;
    try {
      journal = await _journal.load(campaignId);
    } on JournalException catch (error) {
      throw StoryMapException(error.message, code: error.code);
    }
    if (journal.isEmpty) {
      throw const StoryMapException(
        'Play a turn first. There is no story to read yet.',
        code: StoryMapException.noTurns,
      );
    }
    final places = await _places(campaignId);
    LocationMap? map;
    try {
      map = LocationMap(places);
    } on LocationMapError {
      map = null;
    }
    final row = await _database.get('campaigns', campaignId);
    final message = storyMapUserMessage([
      for (final item in journal)
        StoryTurn(
          sequence: item.sequence,
          title: item.title,
          summary: item.summary,
        ),
    ], map: map);
    fields['turns_read'] = message.sent;
    fields['turns_left_out'] = message.leftOut;

    final TaskModel task;
    try {
      task = await _models.forCampaign(campaignId, ModelTask.turns);
    } on InferenceException catch (error) {
      throw StoryMapException(
        error.message,
        code: error.code,
        httpStatus: error.httpStatus,
      );
    }
    // A story map has no scene to be absent from, so any child in the
    // campaign keeps it from being Explicit.
    final ages = await CampaignCards(_database).ages(row);
    final client = task.client;
    final settings = effectiveModelSettings(
      campaign,
      defaults: ModelOverrides(
        model: task.defaultModel,
        temperature: client.temperature,
        maxOutputTokens: client.maxOutputTokens,
      ),
    );
    fields['model'] = settings.model;
    final StoryMapReply reply;
    try {
      // Streamed, so a long reply is held to the idle timeout, not to the
      // timeout of one whole request, and a cut-off reply is reported.
      final raw = StringBuffer();
      await for (final chunk in client.streamChat(
        messages: [
          {
            'role': 'system',
            'content': storyMapSystemPrompt(
              campaign,
              contentLimits: contentLimitsText(
                limitsForAges(
                  campaignContentLimits(
                    row,
                    explicitModeAllowed: explicitModeAllowed,
                  ),
                  ages,
                  childInScene: ages.minors.isNotEmpty,
                ),
              ),
            ),
          },
          {'role': 'user', 'content': message.text},
        ],
        model: settings.model,
        temperature: settings.temperature,
        // A list of places is far longer than a turn's reply.
        maxOutputTokens: settings.maxOutputTokens > storyMapOutputTokens
            ? settings.maxOutputTokens
            : storyMapOutputTokens,
      )) {
        raw.write(chunk);
      }
      reply = parseStoryMapReply(raw.toString());
    } on StoryMapReplyError catch (error) {
      throw StoryMapException(error.message, code: error.code);
    } on InferenceException catch (error) {
      // A free limit's message names the provider's limits (#448).
      throw StoryMapException(
        (await task.explain(error)).message,
        code: error.code,
        httpStatus: error.httpStatus,
      );
    }
    fields['places_proposed'] = reply.places.length;
    fields['items_skipped'] = reply.skipped;

    // A dry run: the player is shown only what the engine would apply.
    final dry = applyStoryPlaces(
      reply.places,
      existing: places,
      turns: await _turnRefs(campaignId),
      env: env,
    );
    final items = _items(dry);
    fields['hidden_matches'] = _count(dry, StoryPlaceOutcome.hidden);
    fields['proposals_rejected'] = _count(dry, StoryPlaceOutcome.rejected);
    fields['items_shown'] = items.length;
    if (items.isEmpty) {
      throw const StoryMapException(
        'The model found no new places in the story.',
        code: StoryMapException.noPlaces,
      );
    }
    return StoryMapDraft(proposals: reply.places, items: items);
  }

  static int _count(StoryMapChanges changes, String outcome) => [
    for (final item in changes.outcomes)
      if (item.outcome == outcome) item,
  ].length;

  /// The applied proposals of [dry], as the review shows them.
  static List<StoryMapItem> _items(StoryMapChanges dry) {
    final map = dry.map;
    if (map == null) return const [];
    final turns = <String, int>{};
    for (final placeId in dry.turnPlaces.values) {
      turns[placeId] = (turns[placeId] ?? 0) + 1;
    }
    return [
      for (final (index, outcome) in dry.outcomes.indexed)
        if (outcome.placeId case final placeId?)
          if (map[placeId] case final place? when place.playerVisible)
            StoryMapItem(
              index: index,
              name: place.name,
              kind: place.kind,
              buildingType: place.buildingType,
              description: place.description,
              parentName: switch (map.parentOf(place)) {
                final parent? when parent.playerVisible => parent.name,
                _ => null,
              },
              turnCount: turns[placeId] ?? 0,
              onMap: outcome.outcome != StoryPlaceOutcome.created,
            ),
    ];
  }

  /// Saves the places of [draft] whose indexes are in [kept], in one
  /// transaction, and links the turns with no place that ended there.
  ///
  /// The places and turns are read again, so a turn played since [propose]
  /// is counted. Nothing is written when nothing changes. Throws a
  /// [StoryMapException] when the campaign cannot be read.
  Future<StoryMapResult> keep(
    String campaignId,
    StoryMapDraft draft,
    Set<int> kept,
  ) async {
    if (await _database.get('campaigns', campaignId) == null) {
      throw _notFound;
    }
    final places = await _places(campaignId);
    final turnRows = await _turnRows(campaignId);
    final indexes = [
      for (final index in kept)
        if (index >= 0 && index < draft.proposals.length) index,
    ]..sort();
    final changes = applyStoryPlaces(
      [for (final index in indexes) draft.proposals[index]],
      existing: places,
      turns: [for (final row in turnRows) _turnRef(row)],
      env: env,
    );
    final local = LocalChanges(
      rows: [
        for (final place in changes.rows) LocationRows.of(campaignId, place),
        for (final row in turnRows)
          if (changes.turnPlaces[row['id']] case final placeId?)
            (
              table: 'turns',
              id: row['id'] as String,
              payload: {...row, placeKey: placeId},
            ),
      ],
    );
    if (!local.isEmpty) await _database.applyChanges(local);
    _logger.event(storyMapKeptEvent, {
      'places_kept': indexes.length,
      'places_created': changes.created.length,
      'places_updated': changes.updated.length,
      'parts_dropped': changes.dropped.length,
      'location_contradictions': changes.contradictions.length,
      'turns_linked': changes.turnPlaces.length,
      'turns_unclear': changes.turnsUnclear,
    });
    return StoryMapResult(
      created: changes.created.length,
      updated: changes.updated.length,
      turnsLinked: changes.turnPlaces.length,
    );
  }

  void _logProposed(
    Map<String, Object?> fields,
    Stopwatch watch, {
    required String outcome,
    String? category,
    int? httpStatus,
  }) {
    _logger.event(storyMapProposedEvent, {
      'outcome': outcome,
      'category': category,
      'http_status': httpStatus,
      'model': fields['model'],
      'turns_read': fields['turns_read'],
      'turns_left_out': fields['turns_left_out'],
      'places_proposed': fields['places_proposed'],
      'items_skipped': fields['items_skipped'],
      'hidden_matches': fields['hidden_matches'],
      'proposals_rejected': fields['proposals_rejected'],
      'items_shown': fields['items_shown'],
      'duration_ms': watch.elapsedMilliseconds,
    }, level: outcome == 'ok' ? 'info' : 'warning');
  }

  Future<Campaign> _campaign(String campaignId) async {
    final Campaign? campaign;
    try {
      campaign = await loadEngineCampaign(_database, campaignId, env: env);
    } on EngineValueError {
      throw _unreadable;
    } on TypeError {
      throw _unreadable;
    }
    if (campaign == null) throw _notFound;
    return campaign;
  }

  Future<List<Location>> _places(String campaignId) async {
    try {
      return await _state.locations(campaignId);
    } on EngineValueError {
      throw _unreadable;
    } on TypeError {
      throw _unreadable;
    }
  }

  /// The campaign's turn rows, oldest first.
  Future<List<Map<String, dynamic>>> _turnRows(String campaignId) async => [
    for (final turn in await _database.listCampaignItems('turns', campaignId))
      if (turn['id'] is String && turn['sequence'] is int) turn,
  ]..sort((a, b) => (a['sequence'] as int).compareTo(b['sequence'] as int));

  Future<List<StoryTurnRef>> _turnRefs(String campaignId) async => [
    for (final row in await _turnRows(campaignId)) _turnRef(row),
  ];

  static StoryTurnRef _turnRef(Map<String, dynamic> row) => (
    id: row['id'] as String,
    sequence: row['sequence'] as int,
    placeId: switch (row[placeKey]) {
      final String id => id,
      _ => null,
    },
  );

  static const _notFound = StoryMapException(
    'This campaign is not on this device.',
    code: StoryMapException.campaignNotFound,
  );

  static const _unreadable = StoryMapException(
    "This campaign's saved data could not be read.",
    code: StoryMapException.campaignInvalid,
  );
}
