import 'package:flutter/foundation.dart';

import '../campaigns/campaign_store.dart';
import '../local_database.dart';

/// Whether this device has shown the starter quests (#936).
///
/// The chooser opens by itself once, on a first install, after the player's
/// key is saved. This remembers that it has, so it does not open again; the
/// player finds it later under Tools › Starter quests. Like the other
/// device settings it is kept in the local database's settings, is not part
/// of any campaign, and an unreadable value means "not shown yet" (the
/// chooser is offered, never a crash).
class StarterQuestsStore {
  StarterQuestsStore(this._database);

  final LocalDatabaseApi _database;

  /// The settings key. Global, not per campaign.
  static const key = 'starter_quests_shown';

  /// Whether the chooser has been shown on this device. Unreadable is false.
  Future<bool> get shown async {
    try {
      return await _database.getSetting<Object>(key) == true;
    } catch (error) {
      debugPrint('starter quests setting unreadable: $error');
      return false;
    }
  }

  /// Records that the chooser was shown. Never throws: a failed save only
  /// means it may be offered once more.
  Future<void> markShown() async {
    try {
      await _database.putSetting(key, true);
    } catch (error) {
      debugPrint('starter quests setting not saved: $error');
    }
  }

  /// Whether this is a first install: the chooser has not been shown and
  /// there is no campaign yet. An install that already has campaigns, such
  /// as one updated from an earlier version, is never taken for new.
  Future<bool> isFirstRun(CampaignStore campaigns) async {
    if (await shown) return false;
    try {
      return (await campaigns.listCampaigns()).isEmpty;
    } catch (error) {
      debugPrint('campaigns unreadable for the first-run check: $error');
      return false;
    }
  }
}
