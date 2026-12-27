import '../engine/engine.dart'
    show
        EngineValueError,
        Location,
        EngineRules,
        LocationSource,
        cleanHouseRules,
        moveNpcMemoriesInSnapshotState,
        withoutMissingReferences;
import 'campaign_setting_keys.dart';
import 'diagnostic_logger.dart';
import 'engine_campaign.dart'
    show
        campaignEngineRules,
        campaignHouseRules,
        campaignWithEngineRules,
        campaignWithHouseRules;

/// What every local database offers: the app's database, and the
/// in-memory one the tests use.
abstract interface class LocalDatabaseApi {
  Future<void> close();

  Future<void> put(String table, String id, Map<String, dynamic> payload);

  Future<List<Map<String, dynamic>>> list(String table);

  /// The row of [table] with [id], or null when there is none.
  Future<Map<String, dynamic>?> get(String table, String id);

  Future<List<Map<String, dynamic>>> listCampaignItems(
    String table,
    String campaignId,
  );

  /// The rows of [table] in campaign [campaignId], in the order of
  /// [listCampaignItems], each with only the top-level [fields] its payload
  /// has (#550). The rest of the payload, such as a snapshot's engine
  /// state, is not read. [fields] are names of letters, digits and
  /// underscores; others throw an [ArgumentError].
  Future<List<Map<String, dynamic>>> listCampaignFields(
    String table,
    String campaignId,
    List<String> fields,
  );

  /// The campaign of each row of [table] whose ID is one of [ids], by row
  /// ID (#557). An ID with no row is left out. Only each row's ID and
  /// campaign are read, never its payload, in queries of at most
  /// [maxIdsPerQuery] IDs ([idBatches]). [table] is one with a campaign
  /// column: `turns`, `snapshots`, `recaps` or one of [EngineTables].
  Future<Map<String, String>> campaignIdsOf(String table, Iterable<String> ids);

  /// Each stored campaign's play activity, by campaign ID (#547), read with
  /// one grouped query per table, not one per campaign.
  ///
  /// Last played is the latest save time of the campaign's turns. Only a
  /// campaign with no turns uses its own row's: changing a campaign's model
  /// or play style rewrites that row, which must not make it look played.
  Future<Map<String, CampaignActivity>> campaignActivity();

  Future<void> putSetting(String key, Object value);

  Future<T?> getSetting<T>(String key);

  /// Returns a campaign to the point after turn [sequence], in one
  /// transaction. It removes later turns, the snapshots taken after them,
  /// the journal entries of the removed turns and the stored recap, and
  /// puts back the engine state kept by the snapshot of turn [sequence]
  /// (see [SnapshotState]). Lore and the player's pin choices are kept
  /// ([CampaignFactRows], #554). The cached history and pending turn are
  /// deleted, and the player's preferences kept
  /// (`CampaignSettingKeys`, #555, #583).
  ///
  /// With [sequence] 0 and no snapshot there, the state is the campaign's
  /// [CampaignStartState], when it was saved before the campaign's current
  /// first turn (#546).
  Future<void> restoreCampaignTo(String campaignId, int sequence);

  /// Applies [changes] in one transaction: all of them, or none.
  Future<void> applyChanges(LocalChanges changes);
}

/// Throws an [ArgumentError] unless each of [fields] can name a payload
/// field in a query: letters, digits and underscores (#550).
void checkFieldNames(List<String> fields) {
  for (final field in fields) {
    if (!RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$').hasMatch(field)) {
      throw ArgumentError.value(field, 'fields', 'is not a field name');
    }
  }
}

/// The most IDs one query of [LocalDatabaseApi.campaignIdsOf] names
/// (#557): well under SQLite's limit on a statement's parameters, which
/// is 999 before SQLite 3.32.
const maxIdsPerQuery = 500;

/// [ids] without repeats, in their order, in batches of at most
/// [maxIdsPerQuery].
List<List<String>> idBatches(Iterable<String> ids) {
  final unique = ids.toSet().toList();
  return [
    for (var start = 0; start < unique.length; start += maxIdsPerQuery)
      unique.sublist(
        start,
        start + maxIdsPerQuery < unique.length
            ? start + maxIdsPerQuery
            : unique.length,
      ),
  ];
}

/// A campaign's play activity (#547): when it was last played, and how
/// many turns it has. See [LocalDatabaseApi.campaignActivity].
typedef CampaignActivity = ({DateTime lastPlayed, int turnCount});

/// One stored row: its table, id and payload.
typedef LocalRow = ({String table, String id, Map<String, dynamic> payload});

/// Writes applied together by [LocalDatabaseApi.applyChanges], in this
/// order: cleared campaigns, deleted rows, rows, deleted settings, settings.
class LocalChanges {
  const LocalChanges({
    this.clearedCampaigns = const {},
    this.deletedRows = const [],
    this.rows = const [],
    this.settings = const {},
    this.deletedSettings = const {},
  });

  /// Campaigns whose turns, snapshots, recap and engine state are deleted
  /// first.
  final Set<String> clearedCampaigns;

  /// Rows to delete, after the cleared campaigns and before [rows].
  final List<({String table, String id})> deletedRows;

  /// Rows to insert or replace, after the deletions.
  final List<LocalRow> rows;

  /// Settings to save, after [deletedSettings] are deleted.
  final Map<String, Object> settings;

  /// Settings keys to delete, before [settings] are saved. A key that is
  /// not stored is ignored.
  final Set<String> deletedSettings;

  bool get isEmpty =>
      clearedCampaigns.isEmpty &&
      deletedRows.isEmpty &&
      rows.isEmpty &&
      settings.isEmpty &&
      deletedSettings.isEmpty;
}

/// The tables that hold a campaign's engine state (schema v4, v5 for
/// [campaignFacts], v6 for [locations] and v7 for [storySummaries]). Each has the
/// `id`, `campaign_id`, `payload` and `updated_at` columns of `turns`.
abstract final class EngineTables {
  /// One row per outline version: `{id, campaign_id, version, outline}`.
  static const outlines = 'outlines';

  /// One row per NPC: `{id, campaign_id, character_id, state}`.
  static const npcStates = 'npc_states';

  /// One row per character: `{id, campaign_id, character_id, state}`.
  static const mechanicalStates = 'mechanical_states';

  /// One row per journal entry: the entry itself, which names its turn.
  static const journalEntries = 'journal_entries';

  /// One row per memory, relationship or world fact:
  /// `{id, campaign_id, kind, owner_id, record}` (see `CampaignFact`), and
  /// from schema v8 its pin state when it has one: `pinned` and
  /// `pinned_at` when pinned, `player_unpinned` when the player unpinned it
  /// (#487); from schema v9 a world fact copied from a lorebook entry has
  /// `lore`: `{source, entry, keys, character_id}` (see `FactLore`, #474).
  /// A pin the player made also has `player_pinned` (#554); a row without
  /// it reads as before.
  static const campaignFacts = 'campaign_facts';

  /// One row per place: `{id, campaign_id, location}` (see [LocationRows]).
  static const locations = 'locations';

  /// One row per campaign: `{id, campaign_id, summary, through_sequence,
  /// through_turn_id}`; `id` is `&lt;campaign&gt;:story-summary` (#475). The
  /// summary covers the turns up to the one at `through_sequence`, whose
  /// ID is `through_turn_id`. After failed attempts it also keeps
  /// `failures` and `last_attempt_sequence` (#500); with no summary yet the
  /// row has an empty `summary` and `through_sequence` 0. `earlier` keeps the
  /// summaries before it for an undo.
  static const storySummaries = 'story_summaries';

  static const all = [
    outlines,
    npcStates,
    mechanicalStates,
    journalEntries,
    campaignFacts,
    locations,
    storySummaries,
  ];
}

/// The rows of the `locations` table. A row is `{id, campaign_id,
/// location}`: its `id` is `&lt;campaign&gt;:&lt;location ID&gt;`, as a campaign
/// fact's is, and `location` is the engine's `Location`.
abstract final class LocationRows {
  /// The row of [location] in campaign [campaignId].
  static LocalRow of(String campaignId, Location location) {
    final id = '$campaignId:${location.id}';
    return (
      table: EngineTables.locations,
      id: id,
      payload: {'id': id, 'campaign_id': campaignId, 'location': location.json},
    );
  }

  /// The place in [row], validated, or null when the row is not a place
  /// stored under its own ID.
  static Location? read(Map<String, dynamic> row) {
    try {
      final location = Location.validate(row['location']);
      final campaignId = row['campaign_id'];
      return campaignId is String && row['id'] == '$campaignId:${location.id}'
          ? location
          : null;
    } on EngineValueError {
      return null;
    } on TypeError {
      return null;
    }
  }

  /// Whether a snapshot keeps [row] and a restore rolls it back: the place
  /// came from play. Places from anywhere else are left as they are.
  static bool rollsBack(Map<String, dynamic> row) => switch (row['location']) {
    {'source': LocationSource.play} => true,
    _ => false,
  };

  /// What to write after a restore has changed a campaign's places to
  /// [rows]: each readable place that names a parent or link target no
  /// longer among them, without that reference. Unreadable rows are left
  /// alone; reading leaves them out anyway.
  static List<LocalRow> repairedAfterRestore(List<Map<String, dynamic>> rows) {
    final readable = [
      for (final row in rows)
        if (read(row) case final location?) (row, location),
    ];
    final kept = withoutMissingReferences([
      for (final (_, location) in readable) location,
    ]);
    return [
      for (final (index, (row, location)) in readable.indexed)
        if (!identical(kept[index], location))
          of(row['campaign_id'] as String, kept[index]),
    ];
  }
}

/// How a restore treats the rows of the `campaign_facts` table (#554).
///
/// Lore (a row with `lore`, copied from a card or lorebook) is not made by
/// play, so a restore keeps it as it is, as it keeps places not from play;
/// it puts back a snapshot's lore only when the campaign no longer has it.
/// Every other fact rolls back to the snapshot's copy, so a fact play made
/// later is removed and a pin a proposal made later is undone. The player's
/// own pin choices on the facts that remain are kept.
abstract final class CampaignFactRows {
  static const _pinKeys = {
    'pinned',
    'pinned_at',
    'player_pinned',
    'player_unpinned',
  };

  /// Whether a restore deletes [row] and puts back the snapshot's copy:
  /// it is not lore.
  static bool rollsBack(Map<String, dynamic> row) => row['lore'] == null;

  /// The rows to write after a restore has deleted the rows of [live] that
  /// [rollsBack]: each of [snapshot]'s that rolls back, with the pin the
  /// player chose on its [live] copy, and its lore that [live] lacks.
  static List<Map<String, dynamic>> restored(
    List<Map<String, dynamic>> snapshot,
    List<Map<String, dynamic>> live,
  ) {
    final now = {for (final row in live) row['id']: row};
    return [
      for (final row in snapshot)
        if (rollsBack(row))
          _withPlayerPin(row, now[row['id']])
        else if (!now.containsKey(row['id']))
          row,
    ];
  }

  static Map<String, dynamic> _withPlayerPin(
    Map<String, dynamic> row,
    Map<String, dynamic>? live,
  ) {
    Map<String, dynamic> pin(Map<String, Object?> state) => {
      for (final MapEntry(:key, :value) in row.entries)
        if (!_pinKeys.contains(key)) key: value,
      ...state,
    };
    if (live?['player_unpinned'] == true) {
      return pin({'player_unpinned': true});
    }
    if (live?['player_pinned'] == true && live?['pinned'] == true) {
      return pin({
        'pinned': true,
        'pinned_at': live!['pinned_at'],
        'player_pinned': true,
      });
    }
    return row;
  }
}

/// The engine state a snapshot keeps, so that a restore can put it back:
/// the latest outline, the outline in play when that is an earlier
/// version, every NPC's and character's state and every campaign fact.
/// Journal entries are not
/// copied; a restore removes those of the turns it removes.
///
/// Of a campaign's places, only those from play are kept, and a restore
/// rolls back only those (see [LocationRows.rollsBack]). The rest were
/// made outside the turns, by hand or by an import, and a restore must not
/// delete them.
///
/// Other outline versions are not copied. They are history and do not
/// change, so a restore only removes the versions made afterwards. The
/// outline in play does change, as turns finish its beats, and a newer
/// draft does not stop that: so it is kept as well.
///
/// The campaign's house rules and engine rules (#670) are kept too, so
/// Undo and a restore put back the rules the removed turns were played
/// under (see [campaignAfterRestore]).
class SnapshotState {
  const SnapshotState({
    this.outline,
    this.approvedOutline,
    this.npcStates = const [],
    this.mechanicalStates = const [],
    this.campaignFacts = const [],
    this.locations = const [],
    this.houseRules,
    this.engineRules,
  });

  /// The state in [snapshot]'s `state`. A snapshot with none, as every
  /// snapshot taken before schema v4 is, holds no engine state: there was
  /// none when it was taken. Likewise one taken before schema v5 holds no
  /// campaign facts, and one taken before v6 no places.
  ///
  /// A snapshot taken before schema v14 keeps an NPC's memories in its NPC
  /// state; they are read as the campaign facts they became (#600), with
  /// their IDs, visibility and times, so a restore puts them back as facts.
  factory SnapshotState.of(Map<String, dynamic>? snapshot) {
    final stored = snapshot?['state'];
    if (stored is! Map) return const SnapshotState();
    final state = moveNpcMemoriesInSnapshotState(
      Map<String, dynamic>.from(stored),
    );
    List<Map<String, dynamic>> rows(Object? value) => [
      if (value is List)
        for (final row in value)
          if (row is Map && row['id'] is String) Map<String, dynamic>.from(row),
    ];
    Map<String, dynamic>? outline(Object? row) =>
        row is Map && row['id'] is String && row['version'] is int
        ? Map<String, dynamic>.from(row)
        : null;
    return SnapshotState(
      outline: outline(state['outline']),
      approvedOutline: outline(state['approved_outline']),
      npcStates: rows(state['npc_states']),
      mechanicalStates: rows(state['mechanical_states']),
      campaignFacts: rows(state['campaign_facts']),
      locations: rows(state['locations']),
      houseRules: houseRulesIn(state),
      engineRules: engineRulesIn(state),
    );
  }

  /// The house rules kept in a snapshot's [state]: empty in one taken
  /// before house rules (#670), when the campaign had none, and null when
  /// [state] is not a snapshot's state, which says nothing about them.
  static String? houseRulesIn(Object? state) =>
      state is Map ? cleanHouseRules(state['house_rules']) : null;

  /// The engine rules kept in a snapshot's [state]: the standard ones in
  /// one taken before engine rules (#670) or when the campaign played by
  /// them, and null when [state] is not a snapshot's state.
  static EngineRules? engineRulesIn(Object? state) =>
      state is Map ? EngineRules.fromJson(state['engine_rules']) : null;

  /// The state of [snapshot] that a restore of campaign [campaignId] puts
  /// back (#556): [SnapshotState.of] without any row of another campaign,
  /// which would overwrite that campaign's data. An import refuses such a
  /// snapshot, so one is found only in a damaged database. A skipped row
  /// is logged to [logger] by its table and count only.
  factory SnapshotState.restoring(
    Map<String, dynamic>? snapshot,
    String campaignId, {
    DiagnosticLogger logger = const DiagnosticLogger(),
  }) {
    final state = SnapshotState.of(snapshot);
    final skipped = <String, int>{};
    bool owned(String table, Map<String, dynamic> row) {
      if (row['campaign_id'] == campaignId) return true;
      skipped[table] = (skipped[table] ?? 0) + 1;
      return false;
    }

    List<Map<String, dynamic>> rows(
      String table,
      List<Map<String, dynamic>> rows,
    ) => [
      for (final row in rows)
        if (owned(table, row)) row,
    ];
    Map<String, dynamic>? outline(Map<String, dynamic>? row) =>
        row != null && owned(EngineTables.outlines, row) ? row : null;
    final restored = SnapshotState(
      outline: outline(state.outline),
      approvedOutline: outline(state.approvedOutline),
      npcStates: rows(EngineTables.npcStates, state.npcStates),
      mechanicalStates: rows(
        EngineTables.mechanicalStates,
        state.mechanicalStates,
      ),
      campaignFacts: rows(EngineTables.campaignFacts, state.campaignFacts),
      locations: rows(EngineTables.locations, state.locations),
      houseRules: state.houseRules,
      engineRules: state.engineRules,
    );
    for (final MapEntry(key: table, value: count) in skipped.entries) {
      logger.event(snapshotRowsSkippedEvent, {
        'table': table,
        'count': count,
      }, level: 'warning');
    }
    return restored;
  }

  /// The event [SnapshotState.restoring] logs for each table with rows of
  /// another campaign.
  static const snapshotRowsSkippedEvent = 'snapshot_rows_skipped';

  /// The row of the latest outline, or null when there is no outline.
  final Map<String, dynamic>? outline;

  /// The row of the outline in play (the latest accepted version) when it
  /// is not [outline], or else null. A snapshot taken before turns could
  /// move an outline has none.
  final Map<String, dynamic>? approvedOutline;

  /// The outline rows a restore puts back.
  List<Map<String, dynamic>> get outlines => [?approvedOutline, ?outline];

  /// The rows of `npc_states`.
  final List<Map<String, dynamic>> npcStates;

  /// The rows of `mechanical_states`.
  final List<Map<String, dynamic>> mechanicalStates;

  /// The rows of `campaign_facts`.
  final List<Map<String, dynamic>> campaignFacts;

  /// The rows of `locations` from play.
  final List<Map<String, dynamic>> locations;

  /// The campaign's house rules (#670), empty when it had none; null when
  /// the snapshot holds no state.
  final String? houseRules;

  /// The campaign's engine rules (#670); null when the snapshot holds no
  /// state.
  final EngineRules? engineRules;

  /// The version of [outline], or 0 when there is none.
  int get outlineVersion => outline?['version'] as int? ?? 0;

  /// The value of a snapshot's `state`. Empty house rules and the standard
  /// engine rules are left out, so a campaign with neither keeps snapshots
  /// as before #670.
  Map<String, dynamic> toJson() => {
    'outline': outline,
    'approved_outline': approvedOutline,
    'npc_states': npcStates,
    'mechanical_states': mechanicalStates,
    'campaign_facts': campaignFacts,
    'locations': locations,
    if (houseRules case final rules? when rules.isNotEmpty)
      'house_rules': rules,
    if (engineRules case final rules? when !rules.isStandard)
      'engine_rules': rules.toJson(),
  };

  /// The [campaign] row a restore to this state writes back, or null when
  /// it stays as it is (#670): with the house rules and engine rules this
  /// state kept.
  ///
  /// [latestState] is the `state` of the campaign's latest snapshot, the
  /// one taken with its last turn, before the restore removes it, or a map
  /// of just its `house_rules` and `engine_rules`; null when there is none.
  /// When the campaign's house rules differ from those it kept, the player
  /// changed them after the last turn, and the change has not been played
  /// yet: it is kept, so Regenerate plays the turn again under it. The
  /// engine rules are put back the same way, each on its own. A state with
  /// no rules recorded (null) changes nothing.
  Map<String, dynamic>? campaignAfterRestore(
    Map<String, dynamic>? campaign, {
    required Object? latestState,
  }) {
    if (campaign == null) return null;
    var row = campaign;
    final restoredText = houseRules;
    final latestText = houseRulesIn(latestState);
    final currentText = campaignHouseRules(campaign);
    if (restoredText != null &&
        (latestText == null || currentText == latestText) &&
        currentText != restoredText) {
      row = campaignWithHouseRules(row, restoredText);
    }
    final restoredEngine = engineRules;
    final latestEngine = engineRulesIn(latestState);
    final currentEngine = campaignEngineRules(campaign);
    if (restoredEngine != null &&
        (latestEngine == null || currentEngine == latestEngine) &&
        currentEngine != restoredEngine) {
      row = campaignWithEngineRules(row, restoredEngine);
    }
    return identical(row, campaign) ? null : row;
  }
}

/// A campaign's engine state from before its first turn (#546), saved with
/// that turn. Undo of the first turn, often the opening scene, restores to
/// it; without it, a restore to before the first turn would wipe the state
/// campaign creation set up.
///
/// It is a setting, in the shape of a snapshot, not a row of `snapshots`:
/// every snapshot there belongs to a turn. So it is not exported (an
/// import does accept a snapshot of sequence 0, #556), and an imported campaign cannot undo its first
/// turn, as one first played before #546 cannot. It names the first turn
/// it was saved before: one saved before another first turn, such as that
/// of a campaign replaced by an import, is not used.
abstract final class CampaignStartState {
  /// The setting's key for [campaignId].
  static String key(String campaignId) =>
      CampaignSettingKeys.startState.of(campaignId);

  /// The setting's value: [state], saved before the turn [firstTurnId].
  static Map<String, dynamic> value({
    required String firstTurnId,
    required SnapshotState state,
  }) => {
    'turn_id': firstTurnId,
    'created_at': DateTime.now().toUtc().toIso8601String(),
    'state': state.toJson(),
  };

  /// The stored [value] when it was saved before [firstTurnId], the
  /// campaign's first turn now; otherwise null. [SnapshotState.of] reads
  /// its state.
  static Map<String, dynamic>? matching(Object? value, Object? firstTurnId) =>
      value is Map<String, dynamic> &&
          firstTurnId is String &&
          value['turn_id'] == firstTurnId
      ? value
      : null;
}
