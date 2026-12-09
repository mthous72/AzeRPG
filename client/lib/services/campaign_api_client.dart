import 'package:http/http.dart' as http;

import 'campaigns/campaign_store.dart';
import 'campaigns/http_campaign_store.dart';
import 'campaigns/local_campaign_store.dart';
import 'local_database.dart';

export 'campaigns/campaign_store.dart'
    show CampaignApiException, CampaignSnapshot, CampaignStore, CampaignSummary;

/// The campaign store the screens use: local or the backend, chosen once.
class CampaignApiClient implements CampaignStore {
  /// A client on the local database when [localDatabase] or any campaign,
  /// character or snapshot repository is given; otherwise on the backend at
  /// [baseUrl]. Either way, new campaigns get the default settings in
  /// [settingsRepository].
  CampaignApiClient({
    required String baseUrl,
    http.Client? httpClient,
    LocalDatabase? localDatabase,
    CampaignRepository? campaignRepository,
    CharacterRepository? characterRepository,
    SettingsRepository? settingsRepository,
    SnapshotRepository? snapshotRepository,
    Duration timeout = const Duration(seconds: 15),
  }) : this.withStore(
          localDatabase != null ||
                  campaignRepository != null ||
                  characterRepository != null ||
                  snapshotRepository != null
              ? LocalCampaignStore(
                  campaigns: campaignRepository ??
                      _required(localDatabase, LocalCampaignRepository.new),
                  characters: characterRepository ??
                      _optional(localDatabase, LocalCharacterRepository.new),
                  snapshots: snapshotRepository ??
                      _optional(localDatabase, LocalSnapshotRepository.new),
                  settings: settingsRepository,
                )
              : HttpCampaignStore(
                  baseUrl: baseUrl,
                  httpClient: httpClient ?? http.Client(),
                  settings: settingsRepository,
                  timeout: timeout,
                ),
        );

  /// A client on [store].
  CampaignApiClient.withStore(CampaignStore store) : _store = store;

  final CampaignStore _store;

  static T? _optional<T>(
          LocalDatabase? database, T Function(LocalDatabase) create) =>
      database == null ? null : create(database);

  static T _required<T>(
          LocalDatabase? database, T Function(LocalDatabase) create) =>
      _optional(database, create) ??
      (throw ArgumentError('A local campaign store needs a database or a '
          'campaign repository'));

  @override
  Future<List<CampaignSummary>> listCampaigns() => _store.listCampaigns();

  @override
  Future<CampaignSummary> createCampaign({
    required String title,
    required String premise,
    required String userCharacterId,
    required String primaryNpcId,
  }) =>
      _store.createCampaign(
        title: title,
        premise: premise,
        userCharacterId: userCharacterId,
        primaryNpcId: primaryNpcId,
      );

  @override
  Future<Map<String, dynamic>> previewCharacter({
    required String format,
    required String content,
    required String sourceName,
  }) =>
      _store.previewCharacter(
          format: format, content: content, sourceName: sourceName);

  @override
  Future<Map<String, dynamic>> repairCharacter({
    required Map<String, dynamic> card,
    required String name,
    required String description,
  }) =>
      _store.repairCharacter(card: card, name: name, description: description);

  @override
  Future<Map<String, dynamic>> saveCharacter({
    required Map<String, dynamic> character,
    required String expectedRole,
  }) =>
      _store.saveCharacter(character: character, expectedRole: expectedRole);

  @override
  Future<List<CampaignSnapshot>> listSnapshots(String campaignId) =>
      _store.listSnapshots(campaignId);

  @override
  Future<void> restoreSnapshot({
    required String campaignId,
    required String snapshotId,
  }) =>
      _store.restoreSnapshot(campaignId: campaignId, snapshotId: snapshotId);
}
