import 'package:flutter/foundation.dart';

import '../local_database.dart';

/// Whether this device shows the app's advanced features (#430, ADR-013).
///
/// Off, the app shows the simple path: import your cards and play. On, it is
/// the full app. It is one setting of this device, off until the player turns
/// it on, kept in the local database's settings so it survives a restart. It
/// is not part of any campaign: an exported bundle does not carry it, nor
/// does a full backup (#560: a restore leaves the mode the player is in),
/// and deleting a campaign keeps it.
///
/// It changes only what the screens show. Every turn saves the same memory
/// either way.
class AdvancedFeaturesStore extends ChangeNotifier {
  AdvancedFeaturesStore(this._database);

  final LocalDatabaseApi _database;

  /// The settings key. Global, not per campaign.
  static const key = 'advanced_features';

  bool _on = false;
  bool _setByPlayer = false;
  bool _disposed = false;
  Future<void>? _loading;

  /// Whether advanced features are shown. Off until [load] finds them on.
  bool get isOn => _on;

  /// Reads the saved setting once; later calls return the same future. It
  /// never fails: anything unreadable, or not exactly `true`, is off. A
  /// [set] made before the read finishes wins over it.
  Future<void> load() => _loading ??= _read();

  Future<void> _read() async {
    Object? stored;
    try {
      stored = await _database.getSetting<Object>(key);
    } catch (error) {
      // Startup awaits this before the first frame: a bad row must not stop
      // the app, so anything unreadable is off.
      debugPrint('advanced features setting unreadable: $error');
      stored = null;
    }
    if (_setByPlayer || _disposed) return;
    final on = stored == true;
    if (on != _on) {
      _on = on;
      notifyListeners();
    }
  }

  /// Turns advanced features on or off and saves it. The new value applies
  /// at once, even when saving fails; the returned future reports the save.
  Future<void> set({required bool on}) {
    _setByPlayer = true;
    if (on != _on) {
      _on = on;
      notifyListeners();
    }
    return _database.putSetting(key, on);
  }

  @override
  void dispose() {
    // A read still in flight when the app closes finds no one to tell.
    _disposed = true;
    super.dispose();
  }
}
