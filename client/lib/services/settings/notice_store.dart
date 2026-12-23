import 'package:flutter/foundation.dart';

import '../local_database.dart';

/// The notices a player can hide, each by its settings key.
enum Notice {
  /// Provider costs are the player's (#1059).
  providerCosts('provider_cost_notice_hidden'),

  /// Carrier data rates may apply to a download (#1059).
  dataRates('data_rate_notice_hidden');

  const Notice(this.key);

  final String key;
}

/// Which notices the player chose not to see again, settings of this device
/// kept in the local database. Unreadable, a notice is shown; a failed save
/// still hides it until the app closes.
class NoticeStore {
  NoticeStore(this._database);

  final LocalDatabaseApi _database;
  final Set<Notice> _hidden = {};

  Future<bool> isHidden(Notice notice) async {
    if (_hidden.contains(notice)) return true;
    try {
      return await _database.getSetting<Object>(notice.key) == true;
    } catch (error) {
      debugPrint('notice setting ${notice.key} unreadable: $error');
      return false;
    }
  }

  Future<void> hide(Notice notice) async {
    _hidden.add(notice);
    try {
      await _database.putSetting(notice.key, true);
    } catch (error) {
      debugPrint('notice setting ${notice.key} not saved: $error');
    }
  }
}
