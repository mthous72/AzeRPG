import 'dart:convert';

import '../card_import/local_card_parser.dart';
import '../characters/character_card.dart';
import '../diagnostic_logger.dart';
import '../engine_campaign.dart';
import '../../engine/engine.dart'
    show CampaignType, ContentLimits, PlayStyle, maxCampaignNpcs;
import '../ids.dart';
import '../json_coerce.dart';
import '../local_database.dart';
import '../places/card_places_copier.dart';
import '../settings/default_prompt_settings_store.dart';
import 'campaign_store.dart';

/// Campaigns, characters and snapshots kept in the local database, for the
/// offline and direct modes.
class LocalCampaignStore implements CampaignStore {
  /// A store on the given repositories. [characters] and [snapshots] may be
  /// left out by a caller that never uses them; using one then fails.
  LocalCampaignStore({
    required CampaignRepository campaigns,
    CharacterRepository? characters,
    SnapshotRepository? snapshots,
    SettingsRepository? settings,
    LocalCardParser? cardParser,
    CardPlacesCopier? cardPlaces,
    LocalDatabaseApi? database,
  })  : _campaigns = campaigns,
        _characters = characters,
        _snapshots = snapshots,
        _cardPlaces = cardPlaces,
        _database = database,
        _defaults =
            settings == null ? null : DefaultPromptSettingsStore(settings),
        _cardParser = cardParser ?? LocalCardParser();

  /// A store on [database]. Default settings come from [settings], or from
  /// the same database when it is not given. A new campaign gets the places
  /// kept with its characters (#356), logged to [logger].
  factory LocalCampaignStore.fromDatabase(LocalDatabaseApi database,
          {SettingsRepository? settings,
          DiagnosticLogger logger = const DiagnosticLogger()}) =>
      LocalCampaignStore(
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

  CharacterRepository get _characterStore =>
      _characters ?? (throw StateError('No character repository was given'));

  SnapshotRepository get _snapshotStore =>
      _snapshots ?? (throw StateError('No snapshot repository was given'));

  @override
  Future<List<CampaignSummary>> listCampaigns() async {
    final rows = await _campaigns.list();
    return rows.map(CampaignSummary.fromJson).toList();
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
  }) async {
    if (additionalNpcIds.isNotEmpty && primaryNpcId == null) {
      throw const CampaignApiException(
          'Other NPCs need a main NPC to join the campaign.');
    }
    if (additionalNpcIds.length > maxCampaignNpcs - 1) {
      throw const CampaignApiException(
          'A new campaign can start with up to $maxCampaignNpcs NPCs.');
    }
    final promptSettings = await _defaults?.forNewCampaign();
    final id = newLocalId();
    final payload = {
      'id': id,
      'title': title,
      'premise': premise,
      'user_character_id': userCharacterId,
      if (primaryNpcId != null) 'primary_npc_id': primaryNpcId,
      if (additionalNpcIds.isNotEmpty)
        additionalNpcIdsKey: [...additionalNpcIds],
      if (promptSettings != null) 'prompt_settings': promptSettings,
      playStyleKey:
          PlayStyle.values.contains(playStyle) ? playStyle : PlayStyle.rules,
      campaignTypeKey: CampaignType.values.contains(campaignType)
          ? campaignType
          : CampaignType.adventure,
      if (contentLimits != null)
        contentLimitsKey: ContentLimits.fromJson(contentLimits).toJson(),
      // One card's greeting opens the campaign: the player's card wins.
      if (openingUserGreeting != null && openingUserGreeting >= 0)
        openingUserGreetingKey: openingUserGreeting
      else if (openingGreeting != null && openingGreeting >= 0)
        openingGreetingKey: openingGreeting,
    };
    final cardPlaces = _cardPlaces;
    final database = _database;
    if (cardPlaces == null || database == null) {
      await _campaigns.save(payload);
      return CampaignSummary.fromJson(payload);
    }
    // The places (#356) and lore (#474) kept with the characters are
    // written with the campaign, so it never exists without them.
    final user = await database.get('characters', userCharacterId);
    final places = await cardPlaces.rowsFor(
        id,
        [
          userCharacterId,
          if (primaryNpcId != null) primaryNpcId,
          ...additionalNpcIds,
        ],
        userName: jsonText(user?['name']),
        newCampaign: true);
    await database.applyChanges(LocalChanges(rows: [
      (table: 'campaigns', id: id, payload: payload),
      ...places,
    ]));
    return CampaignSummary.fromJson(payload);
  }

  @override
  Future<CharacterCard> previewCharacter({
    required String format,
    required String content,
    required String sourceName,
  }) async =>
      CharacterCard.fromJson(switch (format) {
        'png' =>
          _cardParser.parsePng(base64Decode(content), sourceName: sourceName),
        'json' => _cardParser.parseJson(content, sourceName: sourceName),
        _ => _cardParser.parseMarkdown(content, sourceName: sourceName),
      });

  @override
  Future<SavedCharacter> saveCharacter({
    required Map<String, dynamic> character,
    required String expectedRole,
  }) async {
    final store = _characterStore;
    // The checks the backend makes on save.
    if (character['role'] != expectedRole) {
      throw const CampaignApiException(
          'Character role does not match the selected slot');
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
    final snapshot = snapshots.firstWhere((item) => item['id'] == snapshotId,
        orElse: () => <String, dynamic>{});
    final sequence = snapshot['sequence'];
    if (sequence is! int) {
      throw const CampaignApiException('Snapshot is not available locally');
    }
    // Removes later turns and the snapshots taken after them, and puts back
    // the engine state the snapshot kept.
    await _snapshotStore.restoreTo(campaignId, sequence);
  }
}
