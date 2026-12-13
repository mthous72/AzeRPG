import '../conversation/conversation_cache.dart';
import '../local_database.dart';
import '../portable/safety_copies.dart';
import '../settings/director_mode_store.dart';
import 'default_models_service.dart';

/// Deletes a campaign from this device for good (#413): its row, turns,
/// snapshots, recap, engine state and the settings kept for it, such as its
/// state from before its first turn (#546), in one
/// transaction. Its characters stay; other campaigns may use them.
///
/// With [SafetyCopies], a safety copy of the campaign is kept in the same
/// transaction (#562), so it can be brought back.
class CampaignDeleter {
  CampaignDeleter(this._database, {SafetyCopies? safetyCopies})
      : _safetyCopies = safetyCopies;

  final LocalDatabaseApi _database;
  final SafetyCopies? _safetyCopies;

  /// Whether a delete keeps a safety copy (#562).
  bool get keepsSafetyCopies => _safetyCopies != null;

  /// Deletes campaign [campaignId]: all of it, or, if that fails, none.
  /// With safety copies, a copy is kept with it, unless [withoutCopy];
  /// throws a [SafetyCopyException], having changed nothing, when the copy
  /// cannot be made.
  Future<void> delete(String campaignId, {bool withoutCopy = false}) async {
    final changes = changesFor(campaignId);
    final safety = withoutCopy ? null : _safetyCopies;
    if (safety == null) return _database.applyChanges(changes);
    final copy =
        await safety.changesToKeep([campaignId], SafetyCopyReason.delete);
    await _database.applyChanges(LocalChanges(
      clearedCampaigns: changes.clearedCampaigns,
      deletedRows: changes.deletedRows,
      deletedSettings: {...changes.deletedSettings, ...copy.deletedSettings},
      settings: copy.settings,
    ));
  }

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
