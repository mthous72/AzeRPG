import 'package:material_ui/material_ui.dart';

import '../local_database.dart';

/// The app's theme on this device (#466): follow the system, always
/// storybook (light) or always candlelight (dark).
///
/// It is one setting of this device, used by every campaign, kept in the
/// local database's settings so it survives a restart. It is not part of any
/// campaign: a campaign export does not carry it (a full backup does, #560),
/// and deleting a campaign keeps it. The app in `main.dart` passes it as its `themeMode`.
class ThemeChoiceStore extends ChangeNotifier {
  ThemeChoiceStore(this._database);

  final LocalDatabaseApi _database;

  /// The settings key. Global, not per campaign.
  static const key = 'theme_mode';

  /// Whether [value] is a theme as saved: one of the [ThemeMode] names.
  static bool isChoice(Object? value) =>
      ThemeMode.values.any((mode) => mode.name == value);

  ThemeMode _mode = ThemeMode.system;
  bool _setByPlayer = false;
  bool _disposed = false;
  Future<void>? _loading;

  /// The chosen theme. [ThemeMode.system] until [load] finds another.
  ThemeMode get mode => _mode;

  /// Reads the saved choice once; later calls return the same future. It
  /// never fails: anything unreadable or unknown is [ThemeMode.system]. A
  /// [set] made before the read finishes wins over it.
  Future<void> load() => _loading ??= _read();

  /// Reads the saved choice again, after something other than [set] saved
  /// it, such as a restore from a backup (#560). It never fails.
  Future<void> reload() {
    _setByPlayer = false;
    return _loading = _read();
  }

  Future<void> _read() async {
    Object? stored;
    try {
      stored = await _database.getSetting<Object>(key);
    } catch (error) {
      // Startup awaits this before the first frame: a bad row must not stop
      // the app, so anything unreadable follows the system.
      debugPrint('theme setting unreadable: $error');
      stored = null;
    }
    if (_setByPlayer || _disposed) return;
    final mode =
        ThemeMode.values.where((mode) => mode.name == stored).firstOrNull ??
            ThemeMode.system;
    if (mode != _mode) {
      _mode = mode;
      notifyListeners();
    }
  }

  /// Chooses the theme and saves it. The new theme applies at once, even
  /// when saving fails; the returned future reports the save.
  Future<void> set(ThemeMode mode) {
    _setByPlayer = true;
    if (mode != _mode) {
      _mode = mode;
      notifyListeners();
    }
    return _database.putSetting(key, mode.name);
  }

  @override
  void dispose() {
    // A read still in flight when the app closes finds no one to tell.
    _disposed = true;
    super.dispose();
  }
}
