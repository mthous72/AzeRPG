import 'dart:convert';

import '../card_import/local_card_parser.dart';
import '../characters/character_card.dart';
import '../ids.dart';
import '../local_database.dart';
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
  })  : _campaigns = campaigns,
        _characters = characters,
        _snapshots = snapshots,
        _defaults =
            settings == null ? null : DefaultPromptSettingsStore(settings),
        _cardParser = cardParser ?? LocalCardParser();

  /// A store on [database]. Default settings come from [settings], or from
  /// the same database when it is not given.
  factory LocalCampaignStore.fromDatabase(LocalDatabase database,
          {SettingsRepository? settings}) =>
      LocalCampaignStore(
        campaigns: LocalCampaignRepository(database),
        characters: LocalCharacterRepository(database),
        snapshots: LocalSnapshotRepository(database),
        settings: settings ?? LocalSettingsRepository(database),
      );

  final CampaignRepository _campaigns;
  final CharacterRepository? _characters;
  final SnapshotRepository? _snapshots;
  final DefaultPromptSettingsStore? _defaults;
  final LocalCardParser _cardParser;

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
    required String primaryNpcId,
  }) async {
    final promptSettings = await _defaults?.forNewCampaign();
    final id = newLocalId();
    final payload = {
      'id': id,
      'title': title,
      'premise': premise,
      'user_character_id': userCharacterId,
      'primary_npc_id': primaryNpcId,
      if (promptSettings != null) 'prompt_settings': promptSettings,
    };
    await _campaigns.save(payload);
    return CampaignSummary.fromJson(payload);
  }

  @override
  Future<Map<String, dynamic>> previewCharacter({
    required String format,
    required String content,
    required String sourceName,
  }) async =>
      switch (format) {
        'png' =>
          _cardParser.parsePng(base64Decode(content), sourceName: sourceName),
        'json' => _cardParser.parseJson(content, sourceName: sourceName),
        _ => _cardParser.parseMarkdown(content, sourceName: sourceName),
      };

  @override
  Future<Map<String, dynamic>> repairCharacter({
    required Map<String, dynamic> card,
    required String name,
    required String description,
  }) async {
    final updated = Map<String, dynamic>.from(
      card['character'] is Map<String, dynamic>
          ? card['character'] as Map<String, dynamic>
          : card,
    );
    updated['name'] = name.trim();
    updated['description'] = description.trim();
    final result = Map<String, dynamic>.from(card);
    result['character'] = updated;
    // A reviewed name resolves only the missing-name diagnostic. Errors in
    // the source card (invalid JSON, damaged PNG) must still block saving.
    result['diagnostics'] = [
      for (final d in (card['diagnostics'] as List<dynamic>? ?? const []))
        if (!(name.trim().isNotEmpty &&
            d is Map &&
            CardDiagnostic.fromJson(d).isMissingName))
          d,
    ];
    return result;
  }

  @override
  Future<Map<String, dynamic>> saveCharacter({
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
    return saved;
  }

  @override
  Future<List<CampaignSnapshot>> listSnapshots(String campaignId) async {
    final rows = await _snapshotStore.listForCampaign(campaignId);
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
    // Offline, a campaign's state is its turns, so removing later turns
    // (and the snapshots taken after them) restores it.
    await _snapshotStore.restoreTo(campaignId, sequence);
  }
}
