import 'dart:math';

import '../engine/engine.dart';
import 'engine_campaign.dart' show campaignEngineRules, campaignHouseRules;
import 'local_database.dart';

/// A campaign's saved story summary (#475): the summary of its turns up to
/// the one at [throughSequence], whose ID is [throughTurnId].
class StoredStorySummary {
  const StoredStorySummary({
    required this.summary,
    required this.throughSequence,
    required this.throughTurnId,
  });

  final String summary;
  final int throughSequence;
  final String throughTurnId;
}

/// A campaign's failed story summary attempts (#500): [failures] in a row,
/// the last made when the latest turn's stored sequence was
/// [lastAttemptSequence]. Kept in the story summary's row, so a restart
/// keeps them and a restore keeps or drops them with the row.
class StorySummaryAttempts {
  const StorySummaryAttempts({
    required this.failures,
    required this.lastAttemptSequence,
  });

  /// No failed attempt since the last saved summary.
  static const none = StorySummaryAttempts(failures: 0, lastAttemptSequence: 0);

  final int failures;
  final int lastAttemptSequence;
}

/// A campaign's engine state in the local database: its outlines, each
/// NPC's state, each character's mechanical state, the journal (schema v4),
/// its memories, relationships and world facts (schema v5), its places
/// (schema v6) and its story summary (schema v7), in [EngineTables]. From
/// schema v8 a campaign fact's row also keeps its pin state (#487).
///
/// What is read is validated, as the backend validates what it loads, so a
/// number stored as `0` is read as `0.0` and a stored row that no longer
/// fits its model fails with a [ValidationError] instead of being used.
class EngineStateStore {
  EngineStateStore(this._database);

  final LocalDatabaseApi _database;

  /// The row of one outline version. Its `campaign_id` and `version` are
  /// the outline's own.
  static LocalRow outlineRow(OutlineDraft outline) {
    final campaignId = outline.campaignId;
    final id = '$campaignId:${outline.version}';
    return (
      table: EngineTables.outlines,
      id: id,
      payload: {
        'id': id,
        'campaign_id': campaignId,
        'version': outline.version,
        'outline': outline.json,
      },
    );
  }

  /// The key of an NPC state row that holds the relationship's
  /// [RelationshipStanding] (#1148). It is beside the state and not in it, so
  /// that an older app, which refuses a state with a field it does not know,
  /// still imports the campaign.
  static const relationshipStandingKey = 'relationship_standing';

  /// The key of an NPC state row that holds what the two are to each other
  /// (#1146, one of [RelationshipStatus]'s). Beside the state, as
  /// [relationshipStandingKey] is.
  static const relationshipStatusKey = 'relationship_status';

  /// The row of an NPC's state in a campaign, with where the journal has
  /// their relationship and what its [status] is, when they have one.
  static LocalRow npcStateRow(
    String campaignId,
    NpcState state, {
    RelationshipStanding? standing,
    String? status,
  }) {
    final row = _stateRow(
      EngineTables.npcStates,
      campaignId,
      state.characterId,
      state.json,
    );
    if (standing == null && status == null) return row;
    return (
      table: row.table,
      id: row.id,
      payload: {
        ...row.payload,
        relationshipStandingKey: ?standing?.toJson(),
        relationshipStatusKey: ?status,
      },
    );
  }

  /// The row of a character's mechanical state in a campaign.
  static LocalRow mechanicalStateRow(
    String campaignId,
    String characterId,
    MechanicalState state,
  ) => _stateRow(
    EngineTables.mechanicalStates,
    campaignId,
    characterId,
    state.json,
  );

  /// The row of a journal entry: the entry itself.
  static LocalRow journalEntryRow(JournalEntry entry) =>
      (table: EngineTables.journalEntries, id: entry.id, payload: entry.json);

  /// The row of a campaign fact: the fact itself.
  static LocalRow campaignFactRow(CampaignFact fact) => (
    table: EngineTables.campaignFacts,
    id: fact.rowId,
    payload: fact.toJson(),
  );

  /// The row of a place in a campaign (see [LocationRows]).
  static LocalRow locationRow(String campaignId, Location location) =>
      LocationRows.of(campaignId, location);

  /// The row ID of a campaign's story summary: one per campaign.
  static String storySummaryId(String campaignId) =>
      '$campaignId:story-summary';

  /// The row of a campaign's story summary. It is not part of a
  /// [SnapshotState]: a restore drops it by its sequence instead.
  static LocalRow storySummaryRow(
    String campaignId,
    StoredStorySummary summary,
  ) {
    final id = storySummaryId(campaignId);
    return (
      table: EngineTables.storySummaries,
      id: id,
      payload: {
        'id': id,
        'campaign_id': campaignId,
        'summary': summary.summary,
        'through_sequence': summary.throughSequence,
        'through_turn_id': summary.throughTurnId,
      },
    );
  }

  /// The keys of a story summary row that keep its failed attempts (#500).
  static const storySummaryAttemptKeys = ['failures', 'last_attempt_sequence'];

  /// The key of a story summary row that keeps the summaries before it,
  /// oldest first, for an undo (see [restoredStorySummary]).
  static const earlierSummariesKey = 'earlier';

  /// How many turns back an undo still finds an earlier summary, where one
  /// was saved. Older ones are dropped, but for the latest of them.
  static const _earlierSummaryTurns = 10;

  /// The summaries kept in [row], oldest first; an unreadable one is left
  /// out.
  static List<Map<String, dynamic>> _earlierSummaries(
    Map<String, dynamic>? row,
  ) => [
    if (row?[earlierSummariesKey] case final List<dynamic> earlier)
      for (final one in earlier)
        if (one case {
          'summary': final String summary,
          'through_sequence': final int sequence,
          'through_turn_id': final String turnId,
        })
          {
            'summary': summary,
            'through_sequence': sequence,
            'through_turn_id': turnId,
          },
  ];

  /// The story summary [row] after a restore to turn [sequence]: as it is
  /// when it covers no removed turn, else the latest earlier summary that
  /// covers none, or null when there is none. A row that keeps only failed
  /// attempts is dropped when the last was made after the kept turns (#500).
  static Map<String, dynamic>? restoredStorySummary(
    Map<String, dynamic> row,
    int sequence,
  ) {
    final through = row['through_sequence'];
    if (through is! int || through <= sequence) {
      final attempt = row['last_attempt_sequence'];
      return row['summary'] == '' && attempt is int && attempt > sequence
          ? null
          : row;
    }
    final kept = [
      for (final one in _earlierSummaries(row))
        if ((one['through_sequence'] as int) <= sequence) one,
    ];
    if (kept.isEmpty) return null;
    final last = kept.removeLast();
    return {
      'id': row['id'],
      'campaign_id': row['campaign_id'],
      ...last,
      if (kept.isNotEmpty) earlierSummariesKey: kept,
    };
  }

  /// The story summary row a bundle carries for the stored [row]: the
  /// summary without its failed attempts and earlier summaries, or null when
  /// the row keeps only failed attempts (#500).
  static Map<String, dynamic>? bundledStorySummary(Map<String, dynamic> row) {
    final summary = row['summary'];
    if (summary is! String || summary.trim().isEmpty) return null;
    return {
      for (final entry in row.entries)
        if (!storySummaryAttemptKeys.contains(entry.key) &&
            entry.key != earlierSummariesKey)
          entry.key: entry.value,
    };
  }

  static LocalRow _stateRow(
    String table,
    String campaignId,
    String characterId,
    Map<String, dynamic> state,
  ) {
    final id = '$campaignId:$characterId';
    return (
      table: table,
      id: id,
      payload: {
        'id': id,
        'campaign_id': campaignId,
        'character_id': characterId,
        'state': state,
      },
    );
  }

  Future<void> _put(LocalRow row) =>
      _database.put(row.table, row.id, row.payload);

  /// Saves [outline] as its version of its campaign's outline.
  Future<void> saveOutline(OutlineDraft outline) => _put(outlineRow(outline));

  /// Every version of a campaign's outline, oldest first.
  Future<List<OutlineDraft>> outlines(String campaignId) async {
    final rows = await _database.listCampaignItems(
      EngineTables.outlines,
      campaignId,
    );
    return [for (final row in rows) OutlineDraft.validate(row['outline'])]
      ..sort((a, b) => a.version.compareTo(b.version));
  }

  /// The latest version of a campaign's outline, or null when it has none.
  Future<OutlineDraft?> latestOutline(String campaignId) async {
    final versions = await outlines(campaignId);
    return versions.isEmpty ? null : versions.last;
  }

  /// The outline a campaign is played by: the latest version the player
  /// accepted, or null when none is. A draft or a rejected outline does
  /// not steer play.
  Future<OutlineDraft?> approvedOutline(String campaignId) async {
    final accepted = [
      for (final outline in await outlines(campaignId))
        if (outline.reviewStatus == OutlineReviewStatus.accepted) outline,
    ];
    return accepted.isEmpty ? null : accepted.last;
  }

  /// Saves [state], keeping the relationship standing and status saved with
  /// it.
  Future<void> saveNpcState(String campaignId, NpcState state) async => _put(
    npcStateRow(
      campaignId,
      state,
      standing: await relationshipStanding(campaignId, state.characterId),
      status: await relationshipStatus(campaignId, state.characterId),
    ),
  );

  /// What NPC [characterId] and the other character of the relationship are to
  /// each other (#1146), as it is saved: `RelationshipStatus.read` says
  /// whether the campaign's kind has it. Null when none is.
  Future<String?> relationshipStatus(
    String campaignId,
    String characterId,
  ) async {
    final row = await _database.get(
      EngineTables.npcStates,
      '$campaignId:$characterId',
    );
    final status = row?[relationshipStatusKey];
    return status is String ? status : null;
  }

  /// Saves [status] with NPC [characterId]'s state; null takes it out.
  Future<void> saveRelationshipStatus(
    String campaignId,
    String characterId,
    String? status,
  ) async => _put(
    npcStateRow(
      campaignId,
      await npcState(campaignId, characterId) ??
          NpcState.validate({'character_id': characterId}),
      standing: await relationshipStanding(campaignId, characterId),
      status: status,
    ),
  );

  /// Where the journal has the relationship of NPC [characterId] in a
  /// campaign, or null when none is saved.
  Future<RelationshipStanding?> relationshipStanding(
    String campaignId,
    String characterId,
  ) async {
    final row = await _database.get(
      EngineTables.npcStates,
      '$campaignId:$characterId',
    );
    return RelationshipStanding.read(row?[relationshipStandingKey]);
  }

  /// The state of NPC [characterId] in a campaign, or null when it has
  /// none yet.
  Future<NpcState?> npcState(String campaignId, String characterId) async {
    final row = await _database.get(
      EngineTables.npcStates,
      '$campaignId:$characterId',
    );
    return row == null ? null : NpcState.validate(row['state']);
  }

  Future<void> saveMechanicalState(
    String campaignId,
    String characterId,
    MechanicalState state,
  ) => _put(mechanicalStateRow(campaignId, characterId, state));

  /// The mechanical state of [characterId] in a campaign, or null when it
  /// has none yet.
  Future<MechanicalState?> mechanicalState(
    String campaignId,
    String characterId,
  ) async {
    final row = await _database.get(
      EngineTables.mechanicalStates,
      '$campaignId:$characterId',
    );
    return row == null ? null : MechanicalState.validate(row['state']);
  }

  Future<void> saveJournalEntry(JournalEntry entry) =>
      _put(journalEntryRow(entry));

  /// A campaign's journal, oldest entry first.
  Future<List<JournalEntry>> journal(String campaignId) async {
    final rows = await _database.listCampaignItems(
      EngineTables.journalEntries,
      campaignId,
    );
    return [for (final row in rows) JournalEntry.validate(row)]..sort((a, b) {
      final byTime = compareTimestamps(a.createdAt, b.createdAt);
      return byTime != 0 ? byTime : a.id.compareTo(b.id);
    });
  }

  Future<void> saveCampaignFact(CampaignFact fact) =>
      _put(campaignFactRow(fact));

  /// A campaign's memories, relationships and world facts, in the order of
  /// their row IDs. A row that cannot be read is left out: facts add to
  /// play, so one damaged row does not stop it.
  Future<List<CampaignFact>> campaignFacts(
    String campaignId, {
    EngineEnv env = const EngineEnv(),
  }) async {
    final rows = [
      ...await _database.listCampaignItems(
        EngineTables.campaignFacts,
        campaignId,
      ),
    ]..sort((a, b) => '${a['id']}'.compareTo('${b['id']}'));
    return [for (final row in rows) ?_fact(row, env)];
  }

  static CampaignFact? _fact(Map<String, dynamic> row, EngineEnv env) {
    try {
      return CampaignFact.read(row, env);
    } on EngineValueError {
      return null;
    } on TypeError {
      return null;
    }
  }

  Future<void> saveLocation(String campaignId, Location location) =>
      _put(locationRow(campaignId, location));

  /// A campaign's places on the map, oldest first (by `created_at`, then
  /// ID), so that the map lays them out in the order the story found them.
  /// A row that cannot be read is left out, as a damaged campaign fact is.
  /// A place only suggested or skipped (#804) is not on the map: it is left
  /// out here, so nothing that reads the places sees it. See
  /// [suggestedLocations].
  ///
  /// The places are not checked against each other here: build a
  /// `LocationMap` from them for that.
  Future<List<Location>> locations(String campaignId) async => [
    for (final place in await _allLocations(campaignId))
      if (place.onMap) place,
  ];

  /// The places a turn found that the player has not added to the map
  /// (#804): those still suggested and those skipped, oldest first.
  Future<List<Location>> suggestedLocations(String campaignId) async => [
    for (final place in await _allLocations(campaignId))
      if (!place.onMap) place,
  ];

  Future<List<Location>> _allLocations(String campaignId) async {
    final rows = await _database.listCampaignItems(
      EngineTables.locations,
      campaignId,
    );
    // Places found in one turn share a creation time, so ties keep the order
    // the rows came back in (the order they were written) instead of falling
    // to their random IDs, which put them in a different order on each run.
    final read = [for (final row in rows) ?LocationRows.read(row)];
    final order = {
      for (final (index, location) in read.indexed) location: index,
    };
    return read..sort((a, b) {
      final byTime = compareTimestamps(a.createdAt, b.createdAt);
      return byTime != 0 ? byTime : order[a]!.compareTo(order[b]!);
    });
  }

  /// Saves [summary] as the campaign's story summary. The ones before it are
  /// kept in its row for an undo, back to one at least
  /// [_earlierSummaryTurns] turns older.
  Future<void> saveStorySummary(
    String campaignId,
    StoredStorySummary summary,
  ) async {
    final row = storySummaryRow(campaignId, summary);
    final before = await _database.get(row.table, row.id);
    final earlier = [
      for (final one in [
        ..._earlierSummaries(before),
        ..._earlierSummaries({
          earlierSummariesKey: [before],
        }),
      ])
        if ((one['through_sequence'] as int) < summary.throughSequence &&
            (one['summary'] as String).isNotEmpty)
          one,
    ];
    final oldEnough = earlier.lastIndexWhere(
      (one) =>
          (one['through_sequence'] as int) <=
          summary.throughSequence - _earlierSummaryTurns,
    );
    await _database.put(row.table, row.id, {
      ...row.payload,
      if (earlier.isNotEmpty)
        earlierSummariesKey: earlier.sublist(max(0, oldEnough)),
    });
  }

  /// A campaign's saved story summary, or null when there is none or it
  /// cannot be read.
  Future<StoredStorySummary?> storySummary(String campaignId) async {
    final row = await _database.get(
      EngineTables.storySummaries,
      storySummaryId(campaignId),
    );
    if (row
        case {
          'campaign_id': final String rowCampaign,
          'summary': final String summary,
          'through_sequence': final int sequence,
          'through_turn_id': final String turnId,
        }
        when rowCampaign == campaignId && summary.isNotEmpty) {
      return StoredStorySummary(
        summary: summary,
        throughSequence: sequence,
        throughTurnId: turnId,
      );
    }
    return null;
  }

  /// A campaign's failed story summary attempts since its last saved
  /// summary (#500), with or without a summary;
  /// [StorySummaryAttempts.none] when there are none or they cannot be
  /// read.
  Future<StorySummaryAttempts> storySummaryAttempts(String campaignId) async {
    final row = await _database.get(
      EngineTables.storySummaries,
      storySummaryId(campaignId),
    );
    if (row
        case {
          'campaign_id': final String rowCampaign,
          'failures': final int failures,
          'last_attempt_sequence': final int sequence,
        }
        when rowCampaign == campaignId && failures > 0) {
      return StorySummaryAttempts(
        failures: failures,
        lastAttemptSequence: sequence,
      );
    }
    return StorySummaryAttempts.none;
  }

  /// Keeps [attempts] in the campaign's story summary row (#500): with the
  /// saved summary, or, when there is none, in a row with an empty summary
  /// (`through_sequence` 0), which the summary's readers ignore. Saving a
  /// summary ([saveStorySummary]) clears them.
  Future<void> saveStorySummaryAttempts(
    String campaignId,
    StorySummaryAttempts attempts,
  ) async {
    final summary = await storySummary(campaignId);
    final earlier = _earlierSummaries(
      await _database.get(
        EngineTables.storySummaries,
        storySummaryId(campaignId),
      ),
    );
    final row = storySummaryRow(
      campaignId,
      summary ??
          const StoredStorySummary(
            summary: '',
            throughSequence: 0,
            throughTurnId: '',
          ),
    );
    await _database.put(row.table, row.id, {
      ...row.payload,
      if (earlier.isNotEmpty) earlierSummariesKey: earlier,
      'failures': attempts.failures,
      'last_attempt_sequence': attempts.lastAttemptSequence,
    });
  }

  /// The engine state to keep in a snapshot taken now. [pending] are rows
  /// about to be written with the snapshot; each replaces the stored row
  /// with its ID. [campaign] is the campaign row already read for it, if
  /// any (#575); without it the row is read.
  Future<SnapshotState> snapshotState(
    String campaignId, {
    List<LocalRow> pending = const [],
    ({Map<String, dynamic>? row})? campaign,
  }) async {
    Future<List<Map<String, dynamic>>> rows(String table) async {
      final byId = {
        for (final row in await _database.listCampaignItems(table, campaignId))
          row['id'] as String: row,
        for (final row in pending)
          if (row.table == table && row.payload['campaign_id'] == campaignId)
            row.id: row.payload,
      };
      return [for (final id in byId.keys.toList()..sort()) byId[id]!];
    }

    final row = campaign != null
        ? campaign.row
        : await _database.get('campaigns', campaignId);
    final outlines = await rows(EngineTables.outlines);
    outlines.sort(
      (a, b) => (a['version'] as int).compareTo(b['version'] as int),
    );
    final latest = outlines.isEmpty ? null : outlines.last;
    final accepted = [
      for (final row in outlines)
        if (row['outline'] case {'review_status': 'accepted'}) row,
    ];
    return SnapshotState(
      outline: latest,
      approvedOutline: accepted.isEmpty || identical(accepted.last, latest)
          ? null
          : accepted.last,
      npcStates: await rows(EngineTables.npcStates),
      mechanicalStates: await rows(EngineTables.mechanicalStates),
      campaignFacts: await rows(EngineTables.campaignFacts),
      locations: [
        for (final row in await rows(EngineTables.locations))
          if (LocationRows.rollsBack(row)) row,
      ],
      // The house rules and engine rules the turn was played under (#670).
      houseRules: campaignHouseRules(row),
      engineRules: campaignEngineRules(row),
    );
  }
}
