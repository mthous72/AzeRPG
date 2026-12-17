// The daily update check (#776): when the home screen shows, if the last
// successful check was more than a day ago, ask the update service (#774)
// once and keep a newer release for the home banner.
import 'package:flutter/foundation.dart';

import '../local_database_api.dart';
import 'update_checker.dart';

/// Checks for updates by itself, at most once a day, and holds the update to
/// offer. It is a few settings of this device, kept in the local database's
/// settings like the advanced features setting: not part of a campaign, a bundle
/// or a backup.
///
/// A failed check shows nothing and is not recorded, so the next launch
/// tries again. Off for builds that do not check ([UpdateChecker.enabled]).
class AutomaticUpdateCheck extends ChangeNotifier {
  AutomaticUpdateCheck(
    this._database,
    this._checker, {
    DateTime Function() now = DateTime.now,
  }) : _now = now;

  final LocalDatabaseApi _database;
  final UpdateChecker _checker;
  final DateTime Function() _now;

  /// The settings keys. Global, not per campaign.
  static const automaticKey = 'update_check_automatic';
  static const lastCheckKey = 'update_check_last';
  static const skippedKey = 'update_check_skipped_tag';

  /// How long a successful check holds off the next one.
  static const interval = Duration(hours: 24);

  bool _automatic = true;
  bool _setByPlayer = false;
  String? _skippedTag;
  UpdateAvailable? _offered;
  bool _attempted = false;
  bool _disposed = false;
  Future<void>? _loading;

  /// Whether the app checks by itself. On until the player turns it off.
  bool get automatic => _automatic;

  /// The update the home banner offers, or null.
  UpdateAvailable? get offered => _offered;

  /// Whether this build can check at all, for the Tools setting.
  bool get available => _checker.enabled;

  /// Reads the saved values once. It never fails: anything unreadable is
  /// the default (on, nothing skipped, never checked).
  Future<void> load() => _loading ??= _read();

  Future<void> _read() async {
    Object? automatic;
    Object? skipped;
    try {
      automatic = await _database.getSetting<Object>(automaticKey);
      skipped = await _database.getSetting<Object>(skippedKey);
    } catch (error) {
      debugPrint('update check settings unreadable: $error');
    }
    if (_disposed) return;
    if (!_setByPlayer) _automatic = automatic != false;
    _skippedTag = skipped is String && skipped.isNotEmpty ? skipped : null;
    notifyListeners();
  }

  /// Turns the daily check on or off and saves it. The new value applies at
  /// once, even when saving fails; the returned future reports the save.
  Future<void> setAutomatic({required bool on}) {
    _setByPlayer = true;
    if (on != _automatic) {
      _automatic = on;
      if (!on) _offered = null;
      notifyListeners();
    }
    return _database.putSetting(automaticKey, on);
  }

  /// Checks now when the setting is on, the build checks, no attempt was made
  /// since the app started and the last successful check was over a day ago.
  /// Never throws and never waits on the screen: call it without awaiting.
  Future<void> runIfDue() async {
    if (_attempted || !_checker.enabled) return;
    _attempted = true;
    try {
      await load();
      if (!_automatic || _disposed) return;
      final last = await _lastCheck();
      if (last != null && _now().difference(last) < interval) return;
      final result = await _checker.check();
      if (_disposed) return;
      switch (result) {
        case UpToDate():
          await _recordCheck();
        case UpdateAvailable():
          await _recordCheck();
          if (result.tag != _skippedTag && _automatic) {
            _offered = result;
            notifyListeners();
          }
        case UpdateCheckFailed() || UpdateCheckOff():
          break;
      }
    } catch (error) {
      // Nothing is shown; the next launch tries again.
      debugPrint('automatic update check failed: $error');
    }
  }

  Future<DateTime?> _lastCheck() async {
    try {
      final stored = await _database.getSetting<Object>(lastCheckKey);
      return stored is String ? DateTime.tryParse(stored) : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> _recordCheck() async {
    try {
      await _database.putSetting(
        lastCheckKey,
        _now().toUtc().toIso8601String(),
      );
    } catch (error) {
      debugPrint('update check time not saved: $error');
    }
  }

  /// Skip this version: the banner goes, and this tag is not offered again
  /// automatically. A newer one is, and a manual check still shows it.
  Future<void> skip() async {
    final tag = _offered?.tag;
    _offered = null;
    notifyListeners();
    if (tag == null) return;
    _skippedTag = tag;
    try {
      await _database.putSetting(skippedKey, tag);
    } catch (error) {
      debugPrint('skipped version not saved: $error');
    }
  }

  /// Later: the banner goes until a daily check finds an update again.
  void later() {
    if (_offered == null) return;
    _offered = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
