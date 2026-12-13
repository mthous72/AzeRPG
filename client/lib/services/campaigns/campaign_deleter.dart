import '../conversation/conversation_cache.dart';
import '../local_database.dart';
import '../settings/director_mode_store.dart';
import 'default_models_service.dart';

/// Deletes a campaign from this device for good (#413): its row, turns,
/// snapshots, recap, engine state and the settings kept for it, such as its
/// state from before its first turn (#546), in one
/// transaction. Its characters stay; other campaigns may use them.
class CampaignDeleter {
  CampaignDeleter(this._database);

  final LocalDatabaseApi _database;

  /// Deletes campaign [campaignId]: all of it, or, if that fails, none.
  Future<void> delete(String campaignId) =>
      _database.applyChanges(changesFor(campaignId));

  /// The changes that delete campaign [campaignId].
  static LocalChanges changesFor(String campaignId) => LocalChanges(
        clearedCampaigns: {campaignId},
        deletedRows: [(table: 'campaigns', id: campaignId)],
        deletedSettings: {
          ...ConversationCache.playKeys(campaignId),
          DirectorModeStore.key(campaignId),
          DefaultModelsService.dismissedKey(campaignId),
          CampaignStartState.key(campaignId),
        },
      );
}
