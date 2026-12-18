import 'package:flutter/foundation.dart';

import '../local_database.dart';
import 'advanced_features_store.dart';

/// Which mode the app opens in (#789, ADR-013).
enum StartupMode {
  /// Open in the mode used last: Simple on a first install. Named `ask`
  /// for the screen that used to ask at every launch (#789); #936 removed
  /// it, and the stored value stays.
  ask,

  /// Open in Simple mode, without asking.
  simple,

  /// Open in Advanced mode, without asking.
  advanced;

  /// The saved name; anything else, or nothing, is [ask].
  static StartupMode parse(Object? stored) => switch (stored) {
    'simple' => simple,
    'advanced' => advanced,
    _ => ask,
  };
}

/// The player's start-up mode, one setting of this device (#789).
///
/// Like [AdvancedFeaturesStore] it is kept in the local database's settings,
/// is not part of any campaign, and is not in a bundle or a backup, so a
/// restore leaves it alone. Missing or unreadable, it is [StartupMode.ask]:
/// the screen is shown, never a crash.
class StartupModeStore extends ChangeNotifier {
  StartupModeStore(this._database);

  final LocalDatabaseApi _database;

  /// The settings key. Global, not per campaign.
  static const key = 'startup_mode';

  StartupMode _mode = StartupMode.ask;
  bool _setByPlayer = false;
  bool _disposed = false;
  Future<void>? _loading;

  StartupMode get mode => _mode;

  /// Reads the saved mode once; later calls return the same future. It never
  /// fails. A [set] made before the read finishes wins over it.
  Future<void> load() => _loading ??= _read();

  Future<void> _read() async {
    Object? stored;
    try {
      stored = await _database.getSetting<Object>(key);
    } catch (error) {
      // Startup awaits this before the first frame: a bad row must not stop
      // the app, so the screen is shown.
      debugPrint('start-up mode setting unreadable: $error');
    }
    if (_setByPlayer || _disposed) return;
    final mode = StartupMode.parse(stored);
    if (mode != _mode) {
      _mode = mode;
      notifyListeners();
    }
  }

  /// Chooses the start-up mode and saves it. It applies at once, even when
  /// saving fails; the returned future reports the save.
  Future<void> set(StartupMode mode) {
    _setByPlayer = true;
    if (mode != _mode) {
      _mode = mode;
      notifyListeners();
    }
    return _database.putSetting(key, mode.name);
  }

  /// Applies a chosen default to [features]. With [StartupMode.ask] it
  /// leaves the mode as it was last used. Call after both are loaded,
  /// before the first frame.
  Future<void> applyTo(AdvancedFeaturesStore features) async {
    if (_mode == StartupMode.ask) return;
    try {
      await features.set(on: _mode == StartupMode.advanced);
    } catch (error) {
      debugPrint('start-up mode not applied: $error');
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
