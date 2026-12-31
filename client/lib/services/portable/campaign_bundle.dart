import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import '../campaigns/player_switch.dart';
import '../../engine/engine.dart' as engine;
import '../campaign_prompt_settings.dart';
import '../custom_providers.dart' show CustomProviderStore;
import '../../engine/engine.dart'
    show
        CampaignType,
        PlayStyle,
        RelationshipKind,
        RelationshipPace,
        isContentLimitsJson;
import '../engine_campaign.dart'
    show
        additionalNpcIdsKey,
        followedNpcIdsKey,
        campaignTypeKey,
        contentLimitsKey,
        relationshipKindKey,
        relationshipPaceKey,
        engineRulesKey,
        houseRulesKey,
        isGameMasterStory,
        playStyleKey,
        storyKindKey,
        storyKindProblem;
import '../campaigns/campaign_cards.dart' show characterCopiesKey;
import '../local_database_api.dart' show LocationRows;
import '../portraits/portrait_ref.dart' show portraitIdsIn;
import '../portraits/portrait_image.dart' show isStoredPortrait;
import '../portraits/portrait_store.dart' show PortraitStore;
import '../speech/campaign_voices.dart';
import '../settings/default_engine_rules_store.dart';
import '../settings/default_new_places_store.dart';
import '../settings/default_house_rules_store.dart';
import '../settings/favorite_characters_store.dart';
import '../settings/read_aloud_settings_store.dart';
import '../settings/story_text_size_store.dart';
import '../settings/theme_choice_store.dart';
import '../snapshot_chain.dart' show SnapshotChainException, wholeSnapshots;

/// A portable campaign bundle: one or more campaigns with everything needed
/// to play them on another device. The format is documented in
/// docs/architecture/portable-bundle.md.
///
/// A bundle is canonical JSON (object keys sorted, no spaces) in UTF-8. Its
/// `checksum` is the SHA-256 of the canonical encoding of `content`, so the
/// same campaigns always give the same content and checksum, and any change
/// to the content is detected.
class CampaignBundle {
  CampaignBundle({
    required this.campaigns,
    this.settings = const {},
    this.exportedAt,
    this.backup = false,
    this.characters = const [],
    this.portraits = const {},
  });

  /// Identifies the file as an AzeRPG bundle.
  static const format = 'azerpg-campaign-bundle';

  /// The bundle format this app writes. Older versions are upgraded when
  /// read; newer ones are refused. Version 2 added each campaign's engine
  /// state; version 3 its memories, relationships and world facts;
  /// version 4 its other NPCs; version 5 its places; version 6 its story
  /// summary (#475); version 7 the pin state of its campaign facts (#487);
  /// version 8 the lore of its campaign facts (#474); version 9 its own
  /// copies of its characters (#515); version 10 the full backup (#560):
  /// [backup], its library [characters] and [backupSettings]; version 11
  /// snapshots kept as changes (#757), as the device keeps them (#564);
  /// version 12 game master stories (#779): a campaign with a `story_kind`
  /// and no player character; version 13 the read-aloud voices chosen for a
  /// campaign's narrator and NPCs (#772): a campaign with `read_aloud_voices`;
  /// version 14 the characters' [portraits] (#1365).
  static const formatVersion = 14;

  /// The version a bundle with [portraits] (#1365) is written as, so an app
  /// from before them refuses it instead of dropping them without a word. A
  /// bundle whose characters have none keeps its older version.
  static const portraitsFormatVersion = 14;

  /// The version a bundle with a campaign that has chosen read-aloud voices
  /// (#772) is written as. An app from before #772 refuses it with the
  /// message for a newer file. A campaign without voices keeps its older
  /// version, so older apps still import it.
  static const readAloudVoicesFormatVersion = 13;

  /// The version a bundle with a game master story is written as. An app
  /// from before #779 refuses it with the message for a newer file, instead
  /// of reading a campaign with no player character as damaged.
  static const gameMasterFormatVersion = 12;

  /// The version a bundle whose snapshots keep only their changes (#757) is
  /// written as, when it has no game master story.
  static const snapshotChangesFormatVersion = 11;

  /// The version a [backup] whose snapshots are all whole is written as.
  /// Such a file holds nothing version 11 added, so an app from before #757
  /// still imports it.
  static const backupFormatVersion = 10;

  /// The version a bundle that is not a [backup], with whole snapshots, is
  /// written as. Such a file holds nothing version 10 or 11 added, so an
  /// app from before #560 still imports it.
  static const campaignsFormatVersion = 9;

  /// The suggested file-name ending.
  static const fileExtension = '.azerpg.json';

  /// Larger files are refused before they are read, and an export never
  /// writes one (#552).
  static const maxBytes = 64 * 1024 * 1024;

  /// The settings a bundle may carry: the default campaign settings and
  /// the custom providers (#447; their keys stay in secure storage).
  /// Anything else in the settings table (cached campaign lists,
  /// conversation history, pending turns) belongs to the device and is
  /// never exported or imported. An older app ignores settings it does not
  /// know, so the custom providers need no new format version.
  static const portableSettings = {
    defaultCampaignPromptSettingsKey,
    CustomProviderStore.key,
  };

  /// The settings only a [backup] carries (#560), besides the default
  /// models in its default campaign settings: the theme, the story text
  /// size, the default house rules (#670), the default engine rules
  /// (#683), the starred characters (#787), and the read-aloud speed and toggle (#769; not the voice,
  /// which differs from one device to another). Like [portableSettings], never a key and never per-device
  /// state (cached lists, conversation history, pending turns).
  static const backupSettings = {
    ThemeChoiceStore.key,
    StoryTextSizeStore.key,
    DefaultHouseRulesStore.key,
    DefaultEngineRulesStore.key,
    DefaultNewPlacesStore.key,
    ReadAloudSettingsStore.speedKey,
    ReadAloudSettingsStore.autoKey,
    FavoriteCharactersStore.key,
  };

  final List<BundledCampaign> campaigns;

  /// Settings by key: [portableSettings], and in a [backup] also
  /// [backupSettings].
  final Map<String, Object> settings;
  final DateTime? exportedAt;

  /// Whether this is a full backup (#560, format 10): every campaign and
  /// library character of a device, and its settings worth keeping, the
  /// default models among them. A backup may have no campaigns.
  final bool backup;

  /// A [backup]'s library characters that none of its [campaigns] uses,
  /// sorted by ID. Empty in any other bundle.
  final List<Map<String, dynamic>> characters;

  /// The pictures of its characters (#1365), by the ID their cards name.
  /// One that is not on the exporting device is left out.
  final Map<String, Uint8List> portraits;

  /// The portraits its characters and character copies name.
  Set<String> get portraitIds => portraitIdsIn(
    characters: [
      ...characters,
      for (final campaign in campaigns) ...campaign.characters,
    ],
    campaigns: [for (final campaign in campaigns) campaign.campaign],
  );

  /// This bundle without its [portraits].
  CampaignBundle withoutPortraits() => CampaignBundle(
    campaigns: campaigns,
    settings: settings,
    exportedAt: exportedAt,
    backup: backup,
    characters: characters,
  );

  /// The format version this bundle is written as: the oldest that holds
  /// what it has. [portraitsFormatVersion] when it has portraits (#1365),
  /// else [readAloudVoicesFormatVersion] when a campaign has chosen
  /// voices (#772), else [gameMasterFormatVersion] when a campaign is a game master
  /// story (#779), else [snapshotChangesFormatVersion] when a snapshot keeps
  /// only its changes (#757), else [backupFormatVersion] for a [backup],
  /// else [campaignsFormatVersion].
  int get version => portraits.isNotEmpty
      ? portraitsFormatVersion
      : campaigns.any((campaign) => hasReadAloudVoices(campaign.campaign))
      ? readAloudVoicesFormatVersion
      : campaigns.any((campaign) => isGameMasterStory(campaign.campaign))
      ? gameMasterFormatVersion
      : campaigns.any(
          (campaign) =>
              campaign.snapshots.any((snapshot) => snapshot['changes'] != null),
        )
      ? snapshotChangesFormatVersion
      : backup
      ? backupFormatVersion
      : campaignsFormatVersion;

  /// The `content` object the checksum covers. A bundle that is not a
  /// [backup] has the content it had before #560.
  Map<String, dynamic> get content => {
    if (backup) 'backup': true,
    'campaigns': [for (final c in campaigns) c.toJson()],
    if (backup) 'characters': characters,
    if (portraits.isNotEmpty)
      'portraits': {
        for (final MapEntry(:key, :value) in portraits.entries)
          key: base64Encode(value),
      },
    'settings': settings,
  };

  /// The checksum of [content], as `sha256:<hex>`.
  String get checksum => checksumOf(content);

  static String checksumOf(Object? content) =>
      'sha256:${sha256.convert(utf8.encode(canonicalJson(content)))}';

  /// The bundle as file bytes. [databaseSchema] is the schema version of
  /// the database it was exported from (`LocalDatabase.schemaVersion`).
  Uint8List encode({required int databaseSchema}) {
    final document = {
      'format': format,
      'format_version': version,
      'database_schema': databaseSchema,
      if (exportedAt case final at?)
        'exported_at': at.toUtc().toIso8601String(),
      'checksum': checksum,
      'content': content,
    };
    return Uint8List.fromList(utf8.encode(canonicalJson(document)));
  }

  /// Reads and checks a whole bundle. Throws a [BundleException] naming
  /// the problems when the file is not a complete, valid bundle; nothing
  /// is returned for a bundle that is only partly valid.
  static CampaignBundle decode(List<int> bytes) {
    if (bytes.length > maxBytes) {
      throw const BundleException(
        'This file is too large to be an AzeRPG campaign export.',
      );
    }
    final Object? document;
    try {
      document = jsonDecode(utf8.decode(bytes));
    } on FormatException {
      throw const BundleException(
        'This file is not an AzeRPG campaign export, or it is damaged.',
      );
    }
    if (document is! Map<String, dynamic> || document['format'] != format) {
      throw const BundleException(
        'This file is not an AzeRPG campaign export.',
      );
    }
    final version = document['format_version'];
    if (version is! int || version < 1) {
      throw const BundleException(
        'This campaign export has no valid format version.',
      );
    }
    if (version > formatVersion) {
      throw const BundleException(
        'This campaign export was made by a newer '
        'version of AzeRPG. Update the app to import it.',
      );
    }
    final content = document['content'];
    if (content is! Map<String, dynamic>) {
      throw const BundleException('This campaign export is incomplete.');
    }
    if (document['checksum'] != checksumOf(content)) {
      throw const BundleException(
        'This campaign export is damaged or was '
        'changed after it was exported (its checksum does not match).',
      );
    }
    final schema = document['database_schema'];
    final upgraded = upgrade(
      content,
      from: version,
      schema: schema is int ? schema : 0,
    );
    final problems = <String>[];
    final bundle = _read(upgraded, problems);
    if (problems.isNotEmpty) throw BundleException.invalid(problems);
    final exportedAt = document['exported_at'];
    return CampaignBundle(
      campaigns: bundle.campaigns,
      settings: bundle.settings,
      exportedAt: exportedAt is String ? DateTime.tryParse(exportedAt) : null,
      backup: bundle.backup,
      characters: bundle.characters,
      portraits: _readPortraits(upgraded['portraits']),
    );
  }

  /// The readable portraits of [raw] (#1365). One that is not a small JPEG
  /// under its own ID is dropped, and its character shows initials: a
  /// picture never stops a campaign from being imported.
  static Map<String, Uint8List> _readPortraits(Object? raw) {
    final portraits = <String, Uint8List>{};
    if (raw is! Map) return portraits;
    for (final MapEntry(:key, :value) in raw.entries) {
      if (value is! String) continue;
      try {
        final bytes = base64Decode(value);
        if (isStoredPortrait(bytes) && PortraitStore.idOf(bytes) == key) {
          portraits['$key'] = bytes;
        }
      } on FormatException {
        continue;
      }
    }
    return portraits;
  }

  /// [content] written in bundle format [from], brought up to
  /// [formatVersion]. Each format change adds a step here.
  ///
  /// Version 1 has no engine state. Nothing is added for it: a campaign
  /// with no `engine_state` is read as having none, as it had on the
  /// device that exported it. Version 2 has no campaign facts, and nothing
  /// is added for it either: a campaign with no `campaign_facts` has none.
  /// Version 3 has no other NPCs: a campaign with no `additional_npc_ids`
  /// has none. Version 4 has no places: a campaign with no `locations` in
  /// its engine state has none. Version 5 has no story summary: a campaign
  /// with no `story_summaries` in its engine state has none. Version 6 has
  /// no pin state: a fact row with none is not pinned, so nothing is pinned
  /// (not even a memory of high importance, as the database upgrade pins).
  /// Version 7 has no lore: its world facts import as story facts, and
  /// nothing is added. Version 8 has no character copies (#515): a campaign
  /// with no `character_copies` plays the saved characters, and nothing is
  /// added. Version 9 and older are never a backup (#560): their content
  /// has no `backup`, so they are read as campaigns only. Version 10 and
  /// older keep every snapshot whole (#757): nothing is added. Version 11
  /// and older have no game master stories (#779): a campaign with no
  /// `story_kind` is a player story, and nothing is added. Version 12 and
  /// older have no read-aloud voices (#772): a campaign with no
  /// `read_aloud_voices` reads in the automatic voices, and nothing is added.
  /// Version 13 and older have no portraits (#1365): its characters show
  /// their initials.
  ///
  /// Every version may keep a primary NPC's memories in its NPC
  /// state, in the campaign and in each snapshot (#600). The format number
  /// does not change (a file written now is read by every earlier version):
  /// the memories are moved into the campaign facts when the campaign is
  /// read, as the database upgrade to schema 14 does.
  ///
  /// However a file keeps its snapshots, [decode] returns each whole, as
  /// every version before 11 wrote them.
  ///
  /// Every version also accepts content from older databases: campaigns
  /// without a recap (database schema 2) and default settings under their
  /// key from before #159, which are converted. A file from a database
  /// [schema] before the default model last changed left a blank model to the
  /// default of then: it is written in, as the database upgrades do (#1192,
  /// #1478).
  static Map<String, dynamic> upgrade(
    Map<String, dynamic> content, {
    required int from,
    required int schema,
  }) {
    final upgraded = Map<String, dynamic>.from(content);
    if (from < 10) {
      upgraded
        ..remove('backup')
        ..remove('characters');
    }
    if (from < portraitsFormatVersion) upgraded.remove('portraits');
    final settings = upgraded['settings'];
    if (settings is Map<String, dynamic> &&
        !settings.containsKey(defaultCampaignPromptSettingsKey) &&
        settings[legacyCampaignPromptSettingsKey] is Map<String, dynamic>) {
      final legacy =
          settings[legacyCampaignPromptSettingsKey] as Map<String, dynamic>;
      upgraded['settings'] = {
        ...settings,
        defaultCampaignPromptSettingsKey: unsetLegacyModelDefaults(legacy),
      };
    }
    if (previousDefaultModelAt(schema) case final model?) {
      _keepPreviousDefault(upgraded, model);
    }
    return upgraded;
  }

  static void _keepPreviousDefault(Map<String, dynamic> content, String model) {
    if (content['campaigns'] case final List<Object?> campaigns) {
      content['campaigns'] = [
        for (final bundled in campaigns)
          if (bundled case {'campaign': final Map<String, dynamic> campaign})
            {
              ...Map<String, dynamic>.from(bundled),
              'campaign': {
                ...campaign,
                'prompt_settings': pinPreviousDefault(
                  campaign['prompt_settings'],
                  model,
                ),
              },
            }
          else
            bundled,
      ];
    }
    if (content['settings'] case final Map<String, dynamic> settings
        when settings[defaultCampaignPromptSettingsKey] is Map) {
      content['settings'] = {
        ...settings,
        defaultCampaignPromptSettingsKey: pinPreviousDefaultBackups(
          settings[defaultCampaignPromptSettingsKey],
          model,
        ),
      };
    }
  }

  static CampaignBundle _read(
    Map<String, dynamic> content,
    List<String> problems,
  ) {
    final rawBackup = content['backup'];
    if (rawBackup != null && rawBackup != true) {
      problems.add('It is not readable.');
    }
    final backup = rawBackup == true;
    final rawCampaigns = content['campaigns'];
    // A backup of a device with no campaigns has none (#560).
    if (rawCampaigns is! List || (rawCampaigns.isEmpty && !backup)) {
      problems.add('It has no campaigns.');
      return CampaignBundle(campaigns: const []);
    }
    final campaigns = <BundledCampaign>[];
    final campaignIds = <String>{};
    final rowIds = <String>{};
    for (final (index, raw) in rawCampaigns.indexed) {
      final campaign = BundledCampaign._read(raw, index + 1, problems);
      if (campaign == null) continue;
      if (!campaignIds.add(campaign.id)) {
        problems.add('Campaign ${campaign.id} appears more than once.');
      }
      for (final row in [
        ...campaign.turns,
        ...campaign.snapshots,
        ...campaign.engineState.rows,
      ]) {
        if (!rowIds.add('${row['id']}')) {
          problems.add('ID ${row['id']} is used more than once.');
        }
      }
      campaigns.add(campaign);
    }
    final characters = backup
        ? _readCharacters(content['characters'], {
            for (final campaign in campaigns)
              for (final character in campaign.characters) character['id'],
          }, problems)
        : const <Map<String, dynamic>>[];
    final settings = <String, Object>{};
    final rawSettings = content['settings'] ?? const <String, dynamic>{};
    if (rawSettings is! Map<String, dynamic>) {
      problems.add('Its settings are not readable.');
    } else {
      // A file that is not a backup is read as before #560: the settings
      // only a backup carries are ignored, as any other this app does not
      // know.
      for (final key in {...portableSettings, if (backup) ...backupSettings}) {
        final value = rawSettings[key];
        if (value == null) continue;
        if (readsSetting(key, value)) {
          settings[key] = value as Object;
        } else {
          problems.add('Setting $key is not readable.');
        }
      }
    }
    return CampaignBundle(
      campaigns: campaigns,
      settings: settings,
      backup: backup,
      characters: characters,
    );
  }

  /// Whether [value] is one the setting [key] can hold.
  static bool readsSetting(String key, Object? value) => switch (key) {
    ThemeChoiceStore.key => ThemeChoiceStore.isChoice(value),
    StoryTextSizeStore.key => StoryTextSize.steps.contains(value),
    DefaultHouseRulesStore.key => value is String,
    ReadAloudSettingsStore.speedKey => ReadAloudSpeed.isStep(value),
    ReadAloudSettingsStore.autoKey => value is bool,
    // The IDs of the starred characters (#787).
    FavoriteCharactersStore.key => FavoriteCharactersStore.isFavorites(value),
    // The rules that differ from the 5e rules, by key.
    DefaultEngineRulesStore.key => value is Map<String, dynamic>,
    DefaultNewPlacesStore.key => DefaultNewPlacesStore.isChoice(value),
    _ => value is Map<String, dynamic>,
  };

  /// A backup's library characters (#560): each with an ID none of
  /// [campaignCharacterIds] is, and a name, and each ID once.
  static List<Map<String, dynamic>> _readCharacters(
    Object? raw,
    Set<Object?> campaignCharacterIds,
    List<String> problems,
  ) {
    final characters = BundledCampaign._maps(
      raw,
      'library characters',
      (text) => problems.add('Its library characters are not readable.'),
    );
    final ids = <String>{};
    for (final character in characters) {
      final id = character['id'];
      final name = character['name'];
      if (id is! String || id.isEmpty) {
        problems.add('A library character has no ID.');
      } else if (!ids.add(id) || campaignCharacterIds.contains(id)) {
        problems.add('Library character $id is listed more than once.');
      }
      if (name is! String || name.trim().isEmpty) {
        problems.add('A library character has no name.');
      }
    }
    return characters;
  }
}

/// A campaign's engine state in a bundle (format 2, 3 for [campaignFacts],
/// 5 for [locations] and 6 for [storySummaries]): the rows of the engine's tables, as the local
/// database stores them.
class BundledEngineState {
  const BundledEngineState({
    this.outlines = const [],
    this.npcStates = const [],
    this.mechanicalStates = const [],
    this.journalEntries = const [],
    this.campaignFacts = const [],
    this.locations = const [],
    this.storySummaries = const [],
  });

  /// Every outline version, oldest first: `{id, campaign_id, version,
  /// outline}`.
  final List<Map<String, dynamic>> outlines;

  /// `{id, campaign_id, character_id, state}`, sorted by ID.
  final List<Map<String, dynamic>> npcStates;

  /// `{id, campaign_id, character_id, state}`, sorted by ID.
  final List<Map<String, dynamic>> mechanicalStates;

  /// The journal, oldest entry first.
  final List<Map<String, dynamic>> journalEntries;

  /// Memories, relationships and world facts: `{id, campaign_id, kind,
  /// owner_id, record}`, sorted by ID.
  final List<Map<String, dynamic>> campaignFacts;

  /// Places: `{id, campaign_id, location}`, sorted by ID. Every place,
  /// whatever its source.
  final List<Map<String, dynamic>> locations;

  /// The story summary (#475), when the campaign has one: `{id,
  /// campaign_id, summary, through_sequence, through_turn_id}`.
  final List<Map<String, dynamic>> storySummaries;

  /// Every row, whatever its table.
  List<Map<String, dynamic>> get rows => [
    ...outlines,
    ...npcStates,
    ...mechanicalStates,
    ...journalEntries,
    ...campaignFacts,
    ...locations,
    ...storySummaries,
  ];

  bool get isEmpty => rows.isEmpty;

  /// This state with the memories of its NPC states moved into its campaign
  /// facts (#600; see `moveNpcMemories`): a bundle from before schema v14
  /// keeps them in the NPC state. The same state when there are none.
  BundledEngineState _withNpcMemoriesAsFacts() {
    final known = {for (final fact in campaignFacts) fact['id'] as String};
    final rows = <Map<String, dynamic>>[];
    final added = <Map<String, dynamic>>[];
    var changed = false;
    for (final row in npcStates) {
      final moved = engine.moveNpcMemories(row, knownFactIds: known);
      if (identical(moved.npcState, row)) {
        rows.add(row);
        continue;
      }
      changed = true;
      rows.add(moved.npcState);
      added.addAll(moved.facts);
      known.addAll([for (final fact in moved.facts) fact['id'] as String]);
    }
    if (!changed) return this;
    return BundledEngineState(
      outlines: outlines,
      npcStates: rows,
      mechanicalStates: mechanicalStates,
      journalEntries: journalEntries,
      campaignFacts: [...campaignFacts, ...added]
        ..sort((a, b) => '${a['id']}'.compareTo('${b['id']}')),
      locations: locations,
      storySummaries: storySummaries,
    );
  }

  Map<String, dynamic> toJson() => {
    'outlines': outlines,
    'npc_states': npcStates,
    'mechanical_states': mechanicalStates,
    'journal_entries': journalEntries,
    'campaign_facts': campaignFacts,
    'locations': locations,
    'story_summaries': storySummaries,
  };

  /// Reads and checks a campaign's `engine_state`. Every row must belong
  /// to campaign [id] and hold a model the engine can read, so that a file
  /// which imports is a file which plays.
  ///
  /// A snapshot's `state` is checked with the same reader (#556; see
  /// [_checkSnapshotState]). It keeps only the places from play, which may
  /// sit in places it does not keep, so [placesFit] is false for it.
  static BundledEngineState _read(
    Object? raw,
    String id,
    List<Map<String, dynamic>> turns,
    void Function(String) problem, {
    bool placesFit = true,
  }) {
    if (raw == null) return const BundledEngineState();
    final turnIds = {for (final turn in turns) turn['id']};
    if (raw is! Map<String, dynamic>) {
      problem('its engine state is not readable.');
      return const BundledEngineState();
    }
    List<Map<String, dynamic>> rows(String key, String name) {
      final rows = BundledCampaign._maps(raw[key], name, problem);
      final seen = <Object?>{};
      for (final row in rows) {
        final rowId = row['id'];
        if (rowId is! String || rowId.isEmpty || row['campaign_id'] != id) {
          problem('has $name that do not belong to it.');
          return const [];
        }
        if (!seen.add(rowId)) {
          problem('lists one of its $name more than once.');
          return const [];
        }
      }
      return rows;
    }

    /// Whether the engine reads [value] as the model [validate] is for.
    bool reads(Object? value, void Function(Object?) validate) {
      try {
        validate(value);
        return true;
      } on engine.ValidationError {
        return false;
      }
    }

    final outlines = rows('outlines', 'outlines');
    final versions = <Object?>{};
    for (final row in outlines) {
      final outline = row['outline'];
      if (!reads(outline, engine.OutlineDraft.validate) ||
          row['version'] != (outline as Map)['version'] ||
          outline['campaign_id'] != id ||
          !versions.add(row['version'])) {
        problem('has an outline that cannot be read.');
        break;
      }
    }
    List<Map<String, dynamic>> states(
      String key,
      String name,
      void Function(Object?) validate,
    ) {
      final states = rows(key, name);
      for (final row in states) {
        if (row['character_id'] is! String || !reads(row['state'], validate)) {
          problem('has $name that cannot be read.');
          break;
        }
      }
      return states;
    }

    final npcStates = states(
      'npc_states',
      'NPC states',
      engine.NpcState.validate,
    );
    for (final row in npcStates) {
      final state = row['state'];
      if (state is Map && state['character_id'] != row['character_id']) {
        problem('has NPC states that cannot be read.');
        break;
      }
    }
    final mechanicalStates = states(
      'mechanical_states',
      'mechanical states',
      engine.MechanicalState.validate,
    );
    final journalEntries = rows('journal_entries', 'journal entries');
    for (final entry in journalEntries) {
      if (!reads(entry, engine.JournalEntry.validate)) {
        problem('has journal entries that cannot be read.');
        break;
      }
      if (!turnIds.contains(entry['turn_id'])) {
        problem('has a journal entry of a turn it does not have.');
        break;
      }
    }
    final campaignFacts = rows('campaign_facts', 'campaign facts');
    for (final row in campaignFacts) {
      if (!_readsFact(row)) {
        problem('has campaign facts that cannot be read.');
        break;
      }
    }
    // Each place must be readable, and the places must fit together: a
    // parent or route to a place the file does not have would not play.
    final locations = rows('locations', 'places');
    final places = [for (final row in locations) ?LocationRows.read(row)];
    if (places.length != locations.length) {
      problem('has places that cannot be read.');
    } else if (placesFit && engine.locationProblems(places).isNotEmpty) {
      problem('has places that do not fit together.');
    }
    // The story summary covers the turns up to one the file has.
    final storySummaries = rows('story_summaries', 'story summaries');
    if (storySummaries.length > 1) {
      problem('has more than one story summary.');
    }
    for (final row in storySummaries) {
      final through = row['through_sequence'];
      final summary = row['summary'];
      if (row['id'] != '$id:story-summary' ||
          summary is! String ||
          summary.trim().isEmpty ||
          through is! int ||
          through < 1 ||
          through > turns.length ||
          row['through_turn_id'] != turns[through - 1]['id']) {
        problem('has a story summary that does not match its turns.');
        break;
      }
    }
    return BundledEngineState(
      outlines: outlines,
      npcStates: npcStates,
      mechanicalStates: mechanicalStates,
      journalEntries: journalEntries,
      campaignFacts: campaignFacts,
      locations: locations,
      storySummaries: storySummaries,
    );
  }

  /// Checks the `state` of [snapshot], a snapshot of campaign [id], with
  /// [_read] (#556): a restore writes its rows into play, so each must
  /// belong to the campaign and be readable. A snapshot with no state, as
  /// one taken before database schema v4 has, holds none.
  static void _checkSnapshotState(
    Map<String, dynamic> snapshot,
    String id,
    List<Map<String, dynamic>> turns,
    void Function(String) problem,
  ) {
    final state = snapshot['state'];
    if (state == null) return;
    final label = _snapshotLabel(snapshot['sequence']);
    if (state is! Map<String, dynamic>) {
      problem('$label cannot be read.');
      return;
    }
    // The snapshot's outline rows, as SnapshotState.outlines lists them.
    final outlines = [
      for (final key in const ['approved_outline', 'outline']) ?state[key],
    ];
    _read(
      {
        'outlines': outlines,
        for (final key in const [
          'npc_states',
          'mechanical_states',
          'campaign_facts',
          'locations',
        ])
          key: state[key],
      },
      id,
      turns,
      (text) => problem(
        '$label is damaged: ${text.startsWith('its ') ? text : 'it $text'}',
      ),
      placesFit: false,
    );
  }

  /// How a problem names the snapshot at [sequence].
  static String _snapshotLabel(Object? sequence) => sequence == 0
      ? 'its snapshot from before the first turn'
      : 'its snapshot of turn $sequence';

  /// Whether [row] is a campaign fact the engine reads, stored under its
  /// own ID. Its pin state (#487) and its lore (#474) must be readable too.
  static bool _readsFact(Map<String, dynamic> row) {
    try {
      return engine.CampaignFact.read(row).rowId == row['id'];
    } on engine.EngineValueError {
      return false;
    } on TypeError {
      return false;
    }
  }
}

/// One campaign in a bundle: the campaign, its two characters, its turns
/// and snapshots in sequence order, its latest recap and its engine state.
/// Every turn is bundled, but only the latest snapshots
/// (`CampaignPorter.exportedSnapshots`, #552).
class BundledCampaign {
  BundledCampaign({
    required this.campaign,
    required this.characters,
    this.turns = const [],
    this.snapshots = const [],
    this.recap,
    this.engineState = const BundledEngineState(),
  });

  final Map<String, dynamic> campaign;
  final List<Map<String, dynamic>> characters;
  final List<Map<String, dynamic>> turns;
  final List<Map<String, dynamic>> snapshots;

  /// `summary` and `through_sequence`, or null when none is stored (it is
  /// rebuilt from the turns when needed).
  final Map<String, dynamic>? recap;

  /// The outline, NPC state, mechanical state and journal. Empty for a
  /// campaign that has none, and for every campaign of a format 1 bundle.
  final BundledEngineState engineState;

  String get id => campaign['id'] as String;
  String get title => campaign['title'] as String;

  Map<String, dynamic> toJson() => {
    'campaign': campaign,
    'characters': characters,
    'turns': turns,
    'snapshots': snapshots,
    'recap': recap,
    'engine_state': engineState.toJson(),
  };

  static BundledCampaign? _read(
    Object? raw,
    int position,
    List<String> problems,
  ) {
    var label = 'Campaign $position';
    void problem(String text) => problems.add('$label: $text');
    if (raw is! Map<String, dynamic>) {
      problem('is not readable.');
      return null;
    }
    final campaign = raw['campaign'];
    if (campaign is! Map<String, dynamic>) {
      problem('has no campaign details.');
      return null;
    }
    final id = campaign['id'];
    final title = campaign['title'];
    if (id is! String || id.isEmpty) {
      problem('has no ID.');
      return null;
    }
    if (title is String && title.trim().isNotEmpty) label = '"$title"';
    final before = problems.length;
    if (title is! String || title.trim().isEmpty) problem('has no title.');
    // A voice setting of a shape this app does not know is dropped, never
    // the campaign (#772).
    if (campaign.containsKey(readAloudVoicesKey)) {
      final voices = CampaignVoices.fromJson(campaign[readAloudVoicesKey]);
      if (voices.isEmpty) {
        campaign.remove(readAloudVoicesKey);
      } else {
        campaign[readAloudVoicesKey] = voices.toJson();
      }
    }

    final characters = _maps(raw['characters'], 'characters', problem);
    final byId = <String, Map<String, dynamic>>{};
    for (final character in characters) {
      final characterId = character['id'];
      final name = character['name'];
      if (characterId is! String || characterId.isEmpty) {
        problem('has a character with no ID.');
      } else if (byId.containsKey(characterId)) {
        problem('lists character $characterId more than once.');
      } else {
        byId[characterId] = character;
      }
      if (name is! String || name.trim().isEmpty) {
        problem('has a character with no name.');
      }
    }
    // A game master story (#779) has no player character, and in this
    // version plays the Story (no dice) style as an adventure.
    if (campaign[storyKindKey] != null) {
      if (storyKindProblem(campaign) case final text?) problem('$text.');
    }
    final gameMaster = isGameMasterStory(campaign);
    for (final (key, role) in const [
      ('user_character_id', 'user'),
      ('primary_npc_id', 'npc'),
    ]) {
      // A simple-mode campaign may have no primary NPC (#432).
      if (role == 'npc' && campaign[key] == null) continue;
      if (role == 'user' && gameMaster) continue;
      final characterId = campaign[key];
      final character = byId[characterId];
      if (characterId is! String || character == null) {
        problem(
          'is missing its ${role == 'user' ? 'player character' : 'main NPC'}.',
        );
      } else if (character['role'] case final String r when r != role) {
        // A campaign with only an NPC card plays it as the player (#717):
        // the saved card stays an NPC, and the campaign's own copy of it
        // has the player's role.
        final promoted =
            role == 'user' &&
            r == 'npc' &&
            campaign[characterCopiesKey] is Map &&
            ((campaign[characterCopiesKey] as Map)[characterId]
                    as Map?)?['role'] ==
                'user';
        if (!promoted) {
          problem('character ${character['name']} has the wrong role.');
        }
      }
    }
    // A campaign with no play style is played with rules.
    if (campaign[playStyleKey] case final style?
        when !PlayStyle.values.contains(style)) {
      problem('its play style is not one this app knows.');
    }
    // A campaign with no type is an adventure.
    if (campaign[campaignTypeKey] case final type?
        when !CampaignType.values.contains(type)) {
      problem('its campaign type is not one this app knows.');
    }
    // A campaign with no relationship pace is steady (#1050).
    if (campaign[relationshipPaceKey] case final pace?
        when !RelationshipPace.values.contains(pace)) {
      problem('its relationship pace is not one this app knows.');
    }
    // A campaign with no kind of relationship is open (#1146).
    if (campaign[relationshipKindKey] case final kind?
        when !RelationshipKind.values.contains(kind)) {
      problem('its kind of relationship is not one this app knows.');
    }
    // A campaign with no content limits has only the adults-only rule.
    if (campaign[contentLimitsKey] case final limits?
        when !isContentLimitsJson(limits)) {
      problem('its content limits are not readable.');
    }
    // A campaign with no house rules (#670) plays its style as written.
    if (campaign[houseRulesKey] case final rules? when rules is! String) {
      problem('its house rules are not readable.');
    }
    // A campaign with no engine rules (#670) plays by the standard ones.
    // Within them, an unknown key or value is ignored when they are read.
    if (campaign[engineRulesKey] case final rules? when rules is! Map) {
      problem('its engine rules are not readable.');
    }
    // The characters followed besides the main NPC (#1158).
    if (campaign[followedNpcIdsKey] case final followed?
        when followed is! List || followed.any((item) => item is! String)) {
      problem('its followed characters are not readable.');
    }
    // Each of the campaign's other NPCs is one of its characters, an NPC,
    // and neither of the two above.
    final others = campaign[additionalNpcIdsKey];
    if (others != null) {
      if (others is! List || others.any((item) => item is! String)) {
        problem('its other NPCs are not readable.');
      } else {
        for (final characterId in others) {
          final character = byId[characterId];
          if (character == null) {
            problem('is missing one of its other NPCs.');
          } else if (!isNpcOfCampaign(
            campaign,
            characterId,
            character['role'],
          )) {
            problem('character ${character['name']} has the wrong role.');
          } else if (characterId == campaign['primary_npc_id'] ||
              characterId == campaign['user_character_id']) {
            problem('lists one of its two main characters as another NPC.');
          }
        }
      }
    }

    // The campaign's own copies of its characters (#515): each is one of
    // its characters, with that character's ID and role.
    final copies = campaign[characterCopiesKey];
    if (copies != null) {
      final roles = <Object?, String>{
        if (campaign['user_character_id'] case final String id) id: 'user',
        if (campaign['primary_npc_id'] case final String id) id: 'npc',
        if (others is List)
          for (final id in others)
            if (id is String) id: 'npc',
      };
      final readable =
          copies is Map<String, dynamic> &&
          copies.entries.every(
            (entry) =>
                byId.containsKey(entry.key) &&
                roles[entry.key] != null &&
                entry.value is Map<String, dynamic> &&
                (entry.value as Map)['id'] == entry.key &&
                (entry.value as Map)['role'] == roles[entry.key],
          );
      if (!readable) problem('has character copies that cannot be read.');
    }

    final turns = _maps(raw['turns'], 'turns', problem);
    for (final (index, turn) in turns.indexed) {
      final expected = index + 1;
      if (turn['id'] is! String || (turn['id'] as String).isEmpty) {
        problem('turn $expected has no ID.');
      }
      if (turn['campaign_id'] != id) {
        problem('turn $expected belongs to another campaign.');
      }
      if (turn['sequence'] != expected) {
        problem('its turns are not numbered 1 to ${turns.length} in order.');
        break;
      }
      if (turn['player_input'] is! String || turn['narration'] is! String) {
        problem('turn $expected is missing its text.');
      }
    }
    // An export carries only a campaign's latest snapshots (#552), so they
    // may start at any turn, and restore offers only those. Sequence 0 is
    // the state from before the first turn (#546). A restore takes one
    // snapshot per sequence and writes its state into play, so sequences
    // are unique and each state is checked as the engine state is (#556).
    // From format 11 a snapshot may keep only its changes from the one
    // after it (#757): each state is rebuilt, then checked, and the
    // snapshots are read whole.
    var snapshots = _maps(raw['snapshots'], 'snapshots', problem);
    final sequences = <int>{};
    final snapshotsFrom = problems.length;
    for (final snapshot in snapshots) {
      final sequence = snapshot['sequence'];
      if (snapshot['id'] is! String || snapshot['campaign_id'] != id) {
        problem('has a snapshot that does not belong to it.');
      } else if (sequence is! int || sequence < 0 || sequence > turns.length) {
        problem('has a snapshot of a turn it does not have.');
      } else if (!sequences.add(sequence)) {
        problem('has more than one snapshot of turn $sequence.');
      } else if (snapshot['created_at'] is! String ||
          DateTime.tryParse(snapshot['created_at'] as String) == null) {
        problem('has a snapshot with no time.');
      } else if ((snapshot['state'] != null &&
              snapshot['state'] is! Map<String, dynamic>) ||
          (snapshot['changes'] != null &&
              (snapshot['changes'] is! Map<String, dynamic> ||
                  snapshot['changes_from'] is! String ||
                  snapshot['state'] != null))) {
        problem(
          '${BundledEngineState._snapshotLabel(sequence)} cannot be read.',
        );
      }
    }
    if (problems.length == snapshotsFrom) {
      try {
        snapshots = wholeSnapshots(snapshots);
      } on SnapshotChainException {
        problem('its snapshots cannot be rebuilt from their changes.');
      } on TypeError {
        problem('its snapshots cannot be rebuilt from their changes.');
      } on FormatException {
        problem('its snapshots cannot be rebuilt from their changes.');
      }
    }
    if (problems.length == snapshotsFrom) {
      for (final snapshot in snapshots) {
        BundledEngineState._checkSnapshotState(snapshot, id, turns, problem);
      }
    }
    final recap = raw['recap'];
    if (recap != null) {
      final through = recap is Map ? recap['through_sequence'] : null;
      if (recap is! Map<String, dynamic> ||
          recap['summary'] is! String ||
          through is! int ||
          through < 1 ||
          through > turns.length) {
        problem('has a recap that does not match its turns.');
      }
    }
    final engineState = BundledEngineState._read(
      raw['engine_state'],
      id,
      turns,
      problem,
    );
    if (problems.length > before) return null;
    // A bundle from before schema v14 keeps an NPC's memories in its NPC
    // state, in the campaign and in each snapshot; they are read as the
    // campaign facts they became (#600). A bundle written now has none left
    // there, so this changes nothing for it.
    return BundledCampaign(
      campaign: campaign,
      characters: characters,
      turns: turns,
      snapshots: [
        for (final snapshot in snapshots)
          if (snapshot['state'] case final Map<String, dynamic> state)
            if (engine.moveNpcMemoriesInSnapshotState(state) case final moved
                when !identical(moved, state))
              {...snapshot, 'state': moved}
            else
              snapshot
          else
            snapshot,
      ],
      recap: recap as Map<String, dynamic>?,
      engineState: engineState._withNpcMemoriesAsFacts(),
    );
  }

  static List<Map<String, dynamic>> _maps(
    Object? raw,
    String name,
    void Function(String) problem,
  ) {
    if (raw == null) return const [];
    if (raw is! List || raw.any((item) => item is! Map<String, dynamic>)) {
      problem('its $name are not readable.');
      return const [];
    }
    return raw.cast<Map<String, dynamic>>();
  }
}

/// A file that is not a complete, valid bundle. [message] is shown to the
/// player.
class BundleException implements Exception {
  const BundleException(this.message);

  /// A bundle with [problems]; the first few are named.
  factory BundleException.invalid(List<String> problems) {
    const shown = 3;
    final more = problems.length - shown;
    return BundleException(
      'This campaign export cannot be imported. '
      '${problems.take(shown).join(' ')}'
      '${more > 0 ? ' ($more more problems.)' : ''}',
    );
  }

  final String message;

  @override
  String toString() => message;
}

/// [value] as JSON with object keys sorted and no spaces, so equal values
/// always give the same text.
String canonicalJson(Object? value) => jsonEncode(_sorted(value));

Object? _sorted(Object? value) => switch (value) {
  Map() => {
    for (final key in (value.keys.map((k) => '$k').toList()..sort()))
      key: _sorted(value[key]),
  },
  List() => [for (final item in value) _sorted(item)],
  _ => value,
};
