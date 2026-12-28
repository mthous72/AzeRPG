import 'package:flutter/foundation.dart';

import '../campaign_setting_keys.dart';
import '../characters/hidden_characters.dart';
import '../local_database.dart';
import '../portable/safety_copies.dart';
import '../speech/clip_cache.dart';

/// Deletes a campaign from this device for good (#413): its row, turns,
/// snapshots, recap, engine state and the settings kept for it, such as its
/// state from before its first turn (#546), in one
/// transaction. Its characters stay in the library. One the player deleted
/// there goes now, unless another campaign uses it ([HiddenCharacters]).
///
/// With [SafetyCopies], a safety copy of the campaign is kept in the same
/// transaction (#562), so it can be brought back.
///
/// With a [ClipCache], the campaign's spoken clips are purged once the
/// delete has committed (#813). They are only a cache: a safety copy does
/// not keep them, and a failed purge does not fail the delete.
class CampaignDeleter {
  CampaignDeleter(
    this._database, {
    this._safetyCopies,
    this._clipCache,
    this._forget,
  });

  /// Removes what else is kept for a campaign outside the database: the
  /// memory model's vectors (#1088).
  final Future<void> Function(String campaignId)? _forget;

  final LocalDatabaseApi _database;
  final SafetyCopies? _safetyCopies;
  final ClipCache? _clipCache;

  Future<void> _purgeClips(Iterable<String> campaignIds) async {
    for (final id in campaignIds) {
      await _clipCache?.purgeCampaign(id);
      await _forget?.call(id);
    }
  }

  /// The campaigns are gone: what fails here is tried again at the next start.
  Future<void> _purgeCharacters() async {
    try {
      await HiddenCharacters(_database).purge();
    } catch (error) {
      debugPrint('deleted characters not purged: ${error.runtimeType}');
    }
  }

  /// Whether a delete keeps a safety copy (#562).
  bool get keepsSafetyCopies => _safetyCopies != null;

  /// Deletes campaign [campaignId]: all of it, or, if that fails, none.
  /// With safety copies, a copy is kept with it, unless [withoutCopy];
  /// throws a [SafetyCopyException], having changed nothing, when the copy
  /// cannot be made.
  Future<void> delete(String campaignId, {bool withoutCopy = false}) async {
    final changes = changesFor(campaignId);
    final safety = withoutCopy ? null : _safetyCopies;
    if (safety == null) {
      await _database.applyChanges(changes);
    } else {
      final copy = await safety.changesToKeep([
        campaignId,
      ], SafetyCopyReason.delete);
      await _database.applyChanges(
        LocalChanges(
          clearedCampaigns: changes.clearedCampaigns,
          deletedRows: changes.deletedRows,
          deletedSettings: {
            ...changes.deletedSettings,
            ...copy.deletedSettings,
          },
          settings: copy.settings,
        ),
      );
    }
    await _purgeCharacters();
    await _purgeClips([campaignId]);
  }

  /// Deletes the campaigns [campaignIds] (#786, #810): all of them, or, if
  /// that fails, none, in one transaction. With safety copies, one copy
  /// holds every one of them, unless [withoutCopy]; throws a
  /// [SafetyCopyException], having changed nothing, when the copy cannot be
  /// made. A missing campaign is not an error.
  Future<void> deleteAll(
    Iterable<String> campaignIds, {
    bool withoutCopy = false,
  }) async {
    final ids = campaignIds.toSet().toList();
    if (ids.isEmpty) return;
    final all = [for (final id in ids) changesFor(id)];
    final changes = LocalChanges(
      clearedCampaigns: {for (final c in all) ...c.clearedCampaigns},
      deletedRows: [for (final c in all) ...c.deletedRows],
      deletedSettings: {for (final c in all) ...c.deletedSettings},
    );
    final safety = withoutCopy ? null : _safetyCopies;
    if (safety == null) {
      await _database.applyChanges(changes);
    } else {
      final copy = await safety.changesToKeep(ids, SafetyCopyReason.delete);
      await _database.applyChanges(
        LocalChanges(
          clearedCampaigns: changes.clearedCampaigns,
          deletedRows: changes.deletedRows,
          deletedSettings: {
            ...changes.deletedSettings,
            ...copy.deletedSettings,
          },
          settings: copy.settings,
        ),
      );
    }
    await _purgeCharacters();
    await _purgeClips(ids);
  }

  /// The changes that delete campaign [campaignId].
  static LocalChanges changesFor(String campaignId) => LocalChanges(
    clearedCampaigns: {campaignId},
    deletedRows: [(table: 'campaigns', id: campaignId)],
    deletedSettings: CampaignSettingKeys.clearedBy(
      CampaignKeyOperation.delete,
      campaignId,
    ),
  );
}
