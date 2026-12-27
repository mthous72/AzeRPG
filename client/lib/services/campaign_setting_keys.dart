/// The settings kept per campaign, and what each operation does with them
/// (#583). Pure Dart, so every store and the database layer can import it
/// without a cycle.
///
/// A new per-campaign setting is declared here, with an effect for every
/// [CampaignKeyOperation]; the registry test fails until it is.
library;

/// An operation that touches a campaign's settings.
enum CampaignKeyOperation {
  /// The campaign is deleted from this device.
  delete,

  /// An import replaces the campaign on this device.
  replace,

  /// The campaign is restored to a snapshot.
  restore,

  /// A safety copy of the campaign is taken and later brought back.
  safetyCopy,
}

/// What an operation does with one key.
enum CampaignKeyEffect {
  /// The setting is deleted.
  clear,

  /// The setting is left as it is.
  keep,

  /// The setting is saved with a safety copy and written back with it.
  /// Only [CampaignKeyOperation.safetyCopy] carries.
  carry,
}

/// One per-campaign settings key: its format and its effect per operation.
class CampaignSettingKey {
  CampaignSettingKey({required this.of, required this.effects})
    : assert(
        CampaignKeyOperation.values.every(effects.containsKey),
        'every operation needs an effect',
      ),
      assert(
        effects.entries.every(
          (e) =>
              e.value != CampaignKeyEffect.carry ||
              e.key == CampaignKeyOperation.safetyCopy,
        ),
        'only a safety copy carries',
      );

  /// The settings key for a campaign id.
  final String Function(String campaignId) of;

  /// What each operation does with the key.
  final Map<CampaignKeyOperation, CampaignKeyEffect> effects;
}

/// Every per-campaign settings key.
abstract final class CampaignSettingKeys {
  /// The conversation history, cleared when the turns it described go.
  static final history = CampaignSettingKey(
    of: (id) => 'campaign_history_$id',
    effects: _playEffects,
  );

  /// The pending turn, cleared when the turns it followed go.
  static final pending = CampaignSettingKey(
    of: (id) => 'campaign_pending_$id',
    effects: _playEffects,
  );

  /// Director mode, a preference: only a delete clears it.
  static final directorMode = CampaignSettingKey(
    of: (id) => 'director_mode:$id',
    effects: _preferenceEffects,
  );

  /// Whether the campaign drew what its NPCs do before each turn (#835).
  /// Nothing reads it since the draw was removed; kept so that a delete still
  /// clears what an earlier version stored.
  static final npcIntent = CampaignSettingKey(
    of: (id) => 'npc_intent:$id',
    effects: _preferenceEffects,
  );

  /// Whether the campaign varies its narration, a preference.
  static final narrationVariety = CampaignSettingKey(
    of: (id) => 'narration_variety:$id',
    effects: _preferenceEffects,
  );

  /// Whether each finished turn is judged (#1185), a preference.
  static final outlineJudge = CampaignSettingKey(
    of: (id) => 'outline_judge:$id',
    effects: _preferenceEffects,
  );

  /// Whether the story is compared with the dice (#1111), a preference.
  static final narrationCheck = CampaignSettingKey(
    of: (id) => 'narration_check:$id',
    effects: _preferenceEffects,
  );

  /// Whether the campaign has random encounters, a preference.
  static final encounters = CampaignSettingKey(
    of: (id) => 'encounters:$id',
    effects: _preferenceEffects,
  );

  /// Whether the player asked for an encounter on the next turn: cleared
  /// with the turns it would follow.
  static final encounterRequest = CampaignSettingKey(
    of: (id) => 'encounter_request:$id',
    effects: _playEffects,
  );

  /// The "Don't ask" dismissal of the default models, a preference.
  static final defaultsDismissed = CampaignSettingKey(
    of: (id) => 'model_defaults_dismissed:$id',
    effects: _preferenceEffects,
  );

  /// The state from before the first turn (#546): kept by Replace and
  /// restore, and carried by a safety copy.
  static final startState = CampaignSettingKey(
    of: (id) => 'campaign_start_state_$id',
    effects: const {
      CampaignKeyOperation.delete: CampaignKeyEffect.clear,
      CampaignKeyOperation.replace: CampaignKeyEffect.keep,
      CampaignKeyOperation.restore: CampaignKeyEffect.keep,
      CampaignKeyOperation.safetyCopy: CampaignKeyEffect.carry,
    },
  );

  /// All keys.
  static final List<CampaignSettingKey> all = [
    history,
    pending,
    directorMode,
    npcIntent,
    narrationVariety,
    outlineJudge,
    narrationCheck,
    encounters,
    encounterRequest,
    defaultsDismissed,
    startState,
  ];

  /// The keys [operation] deletes for [campaignId].
  static Set<String> clearedBy(
    CampaignKeyOperation operation,
    String campaignId,
  ) => {
    for (final key in all)
      if (key.effects[operation] == CampaignKeyEffect.clear) key.of(campaignId),
  };

  /// The keys a safety copy saves and brings back.
  static List<CampaignSettingKey> get carriedBySafetyCopy => [
    for (final key in all)
      if (key.effects[CampaignKeyOperation.safetyCopy] ==
          CampaignKeyEffect.carry)
        key,
  ];

  static const _playEffects = {
    CampaignKeyOperation.delete: CampaignKeyEffect.clear,
    CampaignKeyOperation.replace: CampaignKeyEffect.clear,
    CampaignKeyOperation.restore: CampaignKeyEffect.clear,
    CampaignKeyOperation.safetyCopy: CampaignKeyEffect.keep,
  };

  static const _preferenceEffects = {
    CampaignKeyOperation.delete: CampaignKeyEffect.clear,
    CampaignKeyOperation.replace: CampaignKeyEffect.keep,
    CampaignKeyOperation.restore: CampaignKeyEffect.keep,
    CampaignKeyOperation.safetyCopy: CampaignKeyEffect.keep,
  };
}
