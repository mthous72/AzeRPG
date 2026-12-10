/// What every local database offers, so the native database and the web
/// stub cannot drift apart.
abstract interface class LocalDatabaseApi {
  Future<void> close();

  Future<void> put(String table, String id, Map<String, dynamic> payload);

  Future<List<Map<String, dynamic>>> list(String table);

  /// The row of [table] with [id], or null when there is none.
  Future<Map<String, dynamic>?> get(String table, String id);

  Future<List<Map<String, dynamic>>> listCampaignItems(
      String table, String campaignId);

  Future<void> putSetting(String key, Object value);

  Future<T?> getSetting<T>(String key);

  /// Returns a campaign to the point after turn [sequence], in one
  /// transaction. It removes later turns, the snapshots taken after them,
  /// the journal entries of the removed turns and the stored recap, and
  /// puts back the engine state kept by the snapshot of turn [sequence]
  /// (see [SnapshotState]).
  Future<void> restoreCampaignTo(String campaignId, int sequence);

  /// Applies [changes] in one transaction: all of them, or none.
  Future<void> applyChanges(LocalChanges changes);
}

/// One stored row: its table, id and payload.
typedef LocalRow = ({String table, String id, Map<String, dynamic> payload});

/// Writes applied together by [LocalDatabaseApi.applyChanges].
class LocalChanges {
  const LocalChanges({
    this.clearedCampaigns = const {},
    this.rows = const [],
    this.settings = const {},
  });

  /// Campaigns whose turns, snapshots, recap and engine state are deleted
  /// first.
  final Set<String> clearedCampaigns;

  /// Rows to insert or replace, after the deletions.
  final List<LocalRow> rows;

  /// Settings to save.
  final Map<String, Object> settings;

  bool get isEmpty =>
      clearedCampaigns.isEmpty && rows.isEmpty && settings.isEmpty;
}

/// The tables that hold a campaign's engine state (schema v4, and v5 for
/// [campaignFacts]). Each has the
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
  /// `{id, campaign_id, kind, owner_id, record}` (see `CampaignFact`).
  static const campaignFacts = 'campaign_facts';

  static const all = [
    outlines,
    npcStates,
    mechanicalStates,
    journalEntries,
    campaignFacts,
  ];
}

/// The engine state a snapshot keeps, so that a restore can put it back:
/// the latest outline, the outline in play when that is an earlier
/// version, every NPC's and character's state and every campaign fact.
/// Journal entries are not
/// copied; a restore removes those of the turns it removes.
///
/// Other outline versions are not copied. They are history and do not
/// change, so a restore only removes the versions made afterwards. The
/// outline in play does change, as turns finish its beats, and a newer
/// draft does not stop that: so it is kept as well.
class SnapshotState {
  const SnapshotState({
    this.outline,
    this.approvedOutline,
    this.npcStates = const [],
    this.mechanicalStates = const [],
    this.campaignFacts = const [],
  });

  /// The state in [snapshot]'s `state`. A snapshot with none, as every
  /// snapshot taken before schema v4 is, holds no engine state: there was
  /// none when it was taken. Likewise one taken before schema v5 holds no
  /// campaign facts.
  factory SnapshotState.of(Map<String, dynamic>? snapshot) {
    final state = snapshot?['state'];
    if (state is! Map) return const SnapshotState();
    List<Map<String, dynamic>> rows(Object? value) => [
          if (value is List)
            for (final row in value)
              if (row is Map && row['id'] is String)
                Map<String, dynamic>.from(row),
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
    );
  }

  /// The row of the latest outline, or null when there is no outline.
  final Map<String, dynamic>? outline;

  /// The row of the outline in play (the latest accepted version) when it
  /// is not [outline], or else null. A snapshot taken before turns could
  /// move an outline has none.
  final Map<String, dynamic>? approvedOutline;

  /// The outline rows a restore puts back.
  List<Map<String, dynamic>> get outlines => [
        if (approvedOutline case final row?) row,
        if (outline case final row?) row,
      ];

  /// The rows of `npc_states`.
  final List<Map<String, dynamic>> npcStates;

  /// The rows of `mechanical_states`.
  final List<Map<String, dynamic>> mechanicalStates;

  /// The rows of `campaign_facts`.
  final List<Map<String, dynamic>> campaignFacts;

  /// The version of [outline], or 0 when there is none.
  int get outlineVersion => outline?['version'] as int? ?? 0;

  /// The value of a snapshot's `state`.
  Map<String, dynamic> toJson() => {
        'outline': outline,
        'approved_outline': approvedOutline,
        'npc_states': npcStates,
        'mechanical_states': mechanicalStates,
        'campaign_facts': campaignFacts,
      };
}
