import 'dart:convert';

import '../card_import/local_card_parser.dart';
import '../characters/character_card.dart';
import '../characters/character_copies.dart';
import '../diagnostic_logger.dart';
import '../engine_campaign.dart';
import '../../engine/engine.dart'
    show
        CampaignType,
        ContentLimits,
        EngineRules,
        PlayStyle,
        RelationshipBand,
        SrdRules,
        StoryKind,
        characterSheetOf,
        cleanHouseRules,
        maxCampaignNpcs,
        seedRelationshipStart;
import '../engine_state_store.dart';
import '../ids.dart';
import '../json_coerce.dart';
import '../campaign_prompt_settings.dart' show CampaignPromptSettings;
import '../local_database.dart';
import '../settings/director_mode_store.dart';
import '../places/card_places_copier.dart';
import '../srd_rules_loader.dart';
import '../settings/default_prompt_settings_store.dart';
import 'campaign_cards.dart' show campaignCardCopy, characterCopiesKey;
import 'campaign_row_repository.dart';
import 'campaign_store.dart';
import 'level_up_service.dart' show cardWithSheet;

/// Campaigns, characters and snapshots kept in the local database, for the
/// offline and direct modes.
class LocalCampaignStore implements CampaignStore, GameMasterStoryStore {
  /// A store on the given repositories. [_characters] and [_snapshots] may be
  /// left out by a caller that never uses them; using one then fails.
  LocalCampaignStore({
    required this._campaigns,
    this._characters,
    this._snapshots,
    SettingsRepository? settings,
    LocalCardParser? cardParser,
    this._cardPlaces,
    this._database,
    Future<SrdRules> Function()? rules,
  }) : _rules = rules ?? SrdRulesLoader.shared.load,
       _defaults = settings == null
           ? null
           : DefaultPromptSettingsStore(settings),
       _cardParser = cardParser ?? LocalCardParser();

  /// A store on [database]. Default settings come from [settings], or from
  /// the same database when it is not given. A new campaign gets the places
  /// kept with its characters (#356), logged to [logger].
  factory LocalCampaignStore.fromDatabase(
    LocalDatabaseApi database, {
    SettingsRepository? settings,
    DiagnosticLogger logger = const DiagnosticLogger(),
  }) => LocalCampaignStore(
    campaigns: LocalCampaignRepository(database),
    characters: LocalCharacterRepository(database),
    snapshots: LocalSnapshotRepository(database),
    settings: settings ?? LocalSettingsRepository(database),
    cardPlaces: CardPlacesCopier(database, logger: logger),
    database: database,
  );

  final CampaignRepository _campaigns;
  final CharacterRepository? _characters;
  final SnapshotRepository? _snapshots;
  final DefaultPromptSettingsStore? _defaults;
  final LocalCardParser _cardParser;
  final CardPlacesCopier? _cardPlaces;
  final LocalDatabaseApi? _database;
  final Future<SrdRules> Function() _rules;

  CharacterRepository get _characterStore =>
      _characters ?? (throw StateError('No character repository was given'));

  SnapshotRepository get _snapshotStore =>
      _snapshots ?? (throw StateError('No snapshot repository was given'));

  /// With a database, each campaign has its last-played time, turn count
  /// and cast, and the list is sorted by last played, newest first (#547).
  /// It reads each table once, whatever the number of campaigns.
  @override
  Future<List<CampaignSummary>> listCampaigns() async {
    final rows = await _campaigns.list();
    final database = _database;
    if (database == null) return rows.map(CampaignSummary.fromJson).toList();
    final activity = await database.campaignActivity();
    final names = {
      for (final character in await database.list('characters'))
        if (character['id'] case final String id) id: character['name'],
    };
    final summaries = [
      for (final row in rows)
        _summary(row, activity[row['id']], (id) {
          // The campaign's own copy of a character carries its name (#515).
          final name = campaignCardCopy(row, id)?['name'] ?? names[id];
          return name is String && !isUnnamedCharacter(name)
              ? name.trim()
              : null;
        }),
    ];
    // Newest first; a campaign with no time last, and ties keep the stored
    // order.
    final order = {for (final (i, c) in summaries.indexed) c: i};
    final epoch = DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
    summaries.sort((a, b) {
      final byTime = (b.lastPlayed ?? epoch).compareTo(a.lastPlayed ?? epoch);
      return byTime != 0 ? byTime : order[a]!.compareTo(order[b]!);
    });
    return summaries;
  }

  static CampaignSummary _summary(
    Map<String, dynamic> row,
    CampaignActivity? activity,
    String? Function(String id) nameOf,
  ) {
    final summary = CampaignSummary.fromJson(row);
    final npcId = row['primary_npc_id'];
    final cast = [
      for (final id in [
        row['user_character_id'],
        if (npcId is String && npcId.isNotEmpty) npcId,
        ...additionalNpcIds(row),
      ])
        if (id is String) ?nameOf(id),
    ];
    return CampaignSummary(
      id: summary.id,
      title: summary.title,
      lastPlayed: activity?.lastPlayed,
      turnCount: activity?.turnCount,
      cast: cast,
      playStyle: campaignPlayStyle(row),
      storyKind: summary.storyKind,
    );
  }

  @override
  Future<void> renameCampaign(String campaignId, String title) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) {
      throw const CampaignApiException('A campaign needs a title.');
    }
    const notOnDevice = CampaignApiException(
      'This campaign is not on this device.',
    );
    if (_database case final database?) {
      await CampaignRowRepository(database).update(
        campaignId,
        (row) => {...row, 'title': trimmed},
        notFound: () => notOnDevice,
      );
      return;
    }
    final row = (await _campaigns.list())
        .where((row) => row['id'] == campaignId)
        .lastOrNull;
    if (row == null) throw notOnDevice;
    await _campaigns.save({...row, 'title': trimmed});
  }

  @override
  Future<CampaignSummary> createCampaign({
    required String title,
    required String premise,
    required String userCharacterId,
    String? primaryNpcId,
    List<String> additionalNpcIds = const [],
    String playStyle = PlayStyle.rules,
    String campaignType = CampaignType.adventure,
    Map<String, dynamic>? contentLimits,
    int? openingGreeting,
    int? openingUserGreeting,
    String houseRules = '',
    Map<String, dynamic>? engineRules,
    String relationshipStart = RelationshipBand.uncertain,
    String storyTone = '',
    String worldRules = '',
    Map<String, Map<String, dynamic>> characterCopies = const {},
  }) => _create(
    title: title,
    premise: premise,
    userCharacterId: userCharacterId,
    primaryNpcId: primaryNpcId,
    additionalNpcIds: additionalNpcIds,
    playStyle: playStyle,
    campaignType: campaignType,
    contentLimits: contentLimits,
    openingGreeting: openingGreeting,
    openingUserGreeting: openingUserGreeting,
    houseRules: houseRules,
    engineRules: engineRules,
    relationshipStart: relationshipStart,
    storyTone: storyTone,
    worldRules: worldRules,
    characterCopies: characterCopies,
  );

  /// Creates a game master story (#779, ADR-018): a campaign about NPCs
  /// only, with no player character. It plays [playStyle], Story (no dice)
  /// by default or D&D 5e, where its NPCs roll checks and have hit points
  /// (#784); an adventure, or a relationship with a
  /// [relationshipPartnerId]. Offered through [GameMasterStoryStore] (#781).
  /// Throws a [CampaignApiException] as [createCampaign] does.
  @override
  Future<CampaignSummary> createGameMasterStory({
    required String title,
    required String premise,
    String? primaryNpcId,
    List<String> additionalNpcIds = const [],
    Map<String, dynamic>? contentLimits,
    int? openingGreeting,
    String? relationshipPartnerId,
    String playStyle = PlayStyle.narrative,
    String houseRules = '',
    String storyTone = '',
    String worldRules = '',
    Map<String, Map<String, dynamic>> characterCopies = const {},
  }) async {
    if (relationshipPartnerId != null &&
        (relationshipPartnerId == primaryNpcId ||
            !additionalNpcIds.contains(relationshipPartnerId))) {
      throw const CampaignApiException(
        'A relationship story follows two different NPCs from its cast.',
      );
    }
    final summary = await _create(
      title: title,
      premise: premise,
      userCharacterId: null,
      storyKind: StoryKind.gameMaster,
      primaryNpcId: primaryNpcId,
      additionalNpcIds: additionalNpcIds,
      relationshipPartnerId: relationshipPartnerId,
      campaignType: relationshipPartnerId == null
          ? CampaignType.adventure
          : CampaignType.relationship,
      playStyle: playStyle,
      contentLimits: contentLimits,
      openingGreeting: openingGreeting,
      houseRules: houseRules,
      storyTone: storyTone,
      worldRules: worldRules,
      characterCopies: characterCopies,
    );
    // The game master sees the hidden layer by default (#782), as in
    // Director mode (#244); they can turn it off.
    if (_database case final database?) {
      await DirectorModeStore(database).set(summary.id, on: true);
    }
    return summary;
  }

  Future<CampaignSummary> _create({
    required String title,
    required String premise,
    // Null for a game master story, which has no player character (#779).
    required String? userCharacterId,
    String storyKind = StoryKind.player,
    String? primaryNpcId,
    List<String> additionalNpcIds = const [],
    String? relationshipPartnerId,
    String playStyle = PlayStyle.rules,
    String campaignType = CampaignType.adventure,
    Map<String, dynamic>? contentLimits,
    int? openingGreeting,
    int? openingUserGreeting,
    String houseRules = '',
    Map<String, dynamic>? engineRules,
    String relationshipStart = RelationshipBand.uncertain,
    String storyTone = '',
    String worldRules = '',
    Map<String, Map<String, dynamic>> characterCopies = const {},
  }) async {
    if (additionalNpcIds.isNotEmpty && primaryNpcId == null) {
      throw const CampaignApiException(
        'Other NPCs need a main NPC to join the campaign.',
      );
    }
    if (additionalNpcIds.length > maxCampaignNpcs - 1) {
      throw const CampaignApiException(
        'A new campaign can start with up to $maxCampaignNpcs NPCs.',
      );
    }
    final gameMaster = storyKind == StoryKind.gameMaster;
    if (!StoryKind.values.contains(storyKind)) {
      throw const CampaignApiException('This story kind is not known.');
    }
    if (gameMaster != (userCharacterId == null)) {
      throw CampaignApiException(
        gameMaster
            ? 'A game master story has no player character.'
            : 'A campaign needs a player character.',
      );
    }
    var promptSettings = await _defaults?.forNewCampaign();
    // The opening story and tone and world rules the player wrote (#718)
    // go over the default settings; a blank one keeps the default's text.
    final tone = storyTone.trim();
    final rules = worldRules.trim();
    if (tone.isNotEmpty || rules.isNotEmpty) {
      promptSettings = {
        ...(promptSettings ?? const CampaignPromptSettings().toJson()),
        if (tone.isNotEmpty) 'story_tone': tone,
        if (rules.isNotEmpty) 'world_rules': rules,
      };
    }
    final id = newLocalId();
    // A relationship is with the primary NPC, so a campaign without one is
    // an adventure whatever it was asked to be (#729).
    final type =
        CampaignType.values.contains(campaignType) &&
            (campaignType != CampaignType.relationship || primaryNpcId != null)
        ? campaignType
        : CampaignType.adventure;
    // Where the relationship starts (#648): only a relationship with a
    // primary NPC has one, and Strangers stores nothing.
    final start = type == CampaignType.relationship && primaryNpcId != null
        ? RelationshipBand.start(relationshipStart)
        : RelationshipBand.uncertain;
    final seeded = primaryNpcId == null
        ? null
        : seedRelationshipStart(null, primaryNpcId, start);
    final payload = {
      'id': id,
      'title': title,
      'premise': premise,
      'user_character_id': ?userCharacterId,
      if (gameMaster) storyKindKey: storyKind,
      'primary_npc_id': ?primaryNpcId,
      if (additionalNpcIds.isNotEmpty)
        additionalNpcIdsKey: [...additionalNpcIds],
      'prompt_settings': ?promptSettings,
      playStyleKey: PlayStyle.values.contains(playStyle)
          ? playStyle
          : PlayStyle.rules,
      campaignTypeKey: type,
      if (start != RelationshipBand.uncertain) relationshipStartKey: start,
      if (gameMaster &&
          type == CampaignType.relationship &&
          relationshipPartnerId != null)
        relationshipPartnerKey: relationshipPartnerId,
      // A new campaign keeps the limits its settings show, so the model is
      // told them (#1048). Campaigns saved before this have none stored.
      contentLimitsKey: ContentLimits.fromJson(contentLimits).toJson(),
      if (cleanHouseRules(houseRules) case final rules when rules.isNotEmpty)
        houseRulesKey: rules,
      if (EngineRules.fromJson(engineRules) case final rules
          when !rules.isStandard)
        engineRulesKey: rules.toJson(),
      // One card's greeting opens the campaign: the player's card wins.
      if (openingUserGreeting != null && openingUserGreeting >= 0)
        openingUserGreetingKey: openingUserGreeting
      else if (openingGreeting != null && openingGreeting >= 0)
        openingGreetingKey: openingGreeting,
    };
    final cardPlaces = _cardPlaces;
    final database = _database;
    // The seeded score is the primary NPC's state, kept in the database.
    final seedRow = seeded == null
        ? null
        : EngineStateStore.npcStateRow(id, seeded);
    final saved = userCharacterId == null
        ? null
        : database == null
        ? (await _characters?.list() ?? const [])
              .where((row) => row['id'] == userCharacterId)
              .firstOrNull
        : await database.get('characters', userCharacterId);
    // The cards edited on the new campaign page (#736) are the campaign's
    // own copies, under their characters' IDs; the saved rows stay as they
    // are.
    final members = {?userCharacterId, ?primaryNpcId, ...additionalNpcIds};
    final copies = <String, Map<String, dynamic>>{
      for (final MapEntry(:key, :value) in characterCopies.entries)
        if (members.contains(key)) key: {...value, 'id': key},
    };
    final userCard = copies[userCharacterId] ?? saved;
    // A lone NPC card plays as the player (#717): its copy says so.
    if (userCharacterId != null &&
        primaryNpcId == null &&
        saved?['role'] == CharacterRole.npc.wire) {
      copies[userCharacterId] = {...userCard!, 'role': CharacterRole.user.wire};
    }
    final Map<String, dynamic> campaignPayload = copies.isEmpty
        ? payload
        : {...payload, characterCopiesKey: copies};
    if (cardPlaces == null || database == null) {
      await _campaigns.save(campaignPayload);
      if (seedRow != null && database != null) {
        await database.put(seedRow.table, seedRow.id, seedRow.payload);
      }
      return CampaignSummary.fromJson(campaignPayload);
    }
    // The places (#356) and lore (#474) kept with the characters are
    // written with the campaign, so it never exists without them.
    final places = await cardPlaces.rowsFor(
      id,
      [?userCharacterId, ?primaryNpcId, ...additionalNpcIds],
      userName: jsonText(userCard?['name']),
      newCampaign: true,
      newCampaignRow: campaignPayload,
    );
    await database.applyChanges(
      LocalChanges(
        rows: [
          (table: 'campaigns', id: id, payload: campaignPayload),
          ?seedRow,
          ...places,
        ],
      ),
    );
    return CampaignSummary.fromJson(campaignPayload);
  }

  @override
  Future<CharacterCard> previewCharacter({
    required String format,
    required String content,
    required String sourceName,
  }) async {
    final preview = switch (format) {
      'png' => _cardParser.parsePng(
        base64Decode(content),
        sourceName: sourceName,
      ),
      'json' => _cardParser.parseJson(content, sourceName: sourceName),
      _ => _cardParser.parseMarkdown(content, sourceName: sourceName),
    };
    return CharacterCard.fromJson({
      ...preview,
      'character': await _withSheetValues(jsonMap(preview['character'])),
    });
  }

  /// [character] with the values its character sheet gives (#1463), so one
  /// imported and not edited plays as it was: spell slots, resources,
  /// proficiencies and equipment. Unchanged without a sheet the rules can
  /// read.
  Future<Map<String, dynamic>> _withSheetValues(
    Map<String, dynamic> character,
  ) async {
    final sheet = characterSheetOf(character);
    if (sheet == null) return character;
    try {
      return cardWithSheet(character, sheet, await _rules());
    } on Object {
      // The editor shows what is wrong with the sheet.
      return character;
    }
  }

  @override
  Future<SavedCharacter> saveCharacter({
    required Map<String, dynamic> character,
    required String expectedRole,
  }) async {
    final store = _characterStore;
    // The checks the backend makes on save.
    if (character['role'] != expectedRole) {
      throw const CampaignApiException(
        'Character role does not match the selected slot',
      );
    }
    final name = character['name'];
    if (name is! String || isUnnamedCharacter(name)) {
      throw const CampaignApiException('Character name is required');
    }
    final id = character['id'] as String? ?? newLocalId();
    final saved = Map<String, dynamic>.from(character)..['id'] = id;
    await store.save(saved);
    return SavedCharacter(saved);
  }

  @override
  Future<List<SameNamedCharacter>> charactersNamed(
    String name,
    String role,
  ) async {
    final key = name.trim().toLowerCase();
    if (key.isEmpty) return const [];
    final rows = [
      for (final row in await _characterStore.list())
        if (row['id'] case final String id when id.isNotEmpty)
          if (row['role'] == role &&
              jsonText(row['name']).trim().toLowerCase() == key)
            row,
    ]..sort(compareCopies);
    if (rows.isEmpty) return const [];
    final campaigns = await _campaigns.list();
    List<String> readBy(String id) {
      final titles = <String>[
        for (final campaign in campaigns)
          if ((campaign['user_character_id'] == id ||
                  campaign['primary_npc_id'] == id ||
                  additionalNpcIds(campaign).contains(id)) &&
              campaignCardCopy(campaign, id) == null)
            jsonText(campaign['title']).trim().isEmpty
                ? 'an untitled campaign'
                : jsonText(campaign['title']).trim(),
      ]..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
      return titles;
    }

    return [
      for (final row in rows)
        SameNamedCharacter(
          SavedCharacter(row),
          readBy: readBy(row['id'] as String),
        ),
    ];
  }

  @override
  Future<List<CampaignSnapshot>> listSnapshots(String campaignId) async {
    // The light listing: restore still reads the full snapshot (#550).
    final rows = await _snapshotStore.listEntries(campaignId);
    return rows.map(CampaignSnapshot.fromJson).toList();
  }

  @override
  Future<void> restoreSnapshot({
    required String campaignId,
    required String snapshotId,
  }) async {
    final snapshots = await _snapshotStore.listForCampaign(campaignId);
    final snapshot = snapshots.firstWhere(
      (item) => item['id'] == snapshotId,
      orElse: () => <String, dynamic>{},
    );
    final sequence = snapshot['sequence'];
    if (sequence is! int) {
      throw const CampaignApiException('Snapshot is not available locally');
    }
    // Removes later turns and the snapshots taken after them, and puts back
    // the engine state the snapshot kept.
    await _snapshotStore.restoreTo(campaignId, sequence);
  }
}
