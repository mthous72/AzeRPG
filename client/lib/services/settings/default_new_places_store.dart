import '../../engine/engine.dart' show NewPlaces;
import '../local_repositories.dart';

/// What new campaigns do with the new places a turn finds (#806, #788): ask
/// the player first ([NewPlaces.ask]) or put them on the map
/// ([NewPlaces.auto]). Kept on the device beside the other defaults, under
/// its own key. A new campaign copies it and keeps its own; changing the
/// default never changes a campaign already made.
///
/// With nothing saved, new campaigns **ask**. Campaigns made before this
/// setting keep adding places automatically, since they store nothing.
class DefaultNewPlacesStore {
  const DefaultNewPlacesStore(this._settings);

  /// The setting's key. Its value is a [NewPlaces] word.
  static const key = 'default_new_places';

  /// What a new campaign does when the player never chose.
  static const fallback = NewPlaces.ask;

  final SettingsRepository _settings;

  /// Whether [value] is one the setting can hold.
  static bool isChoice(Object? value) => NewPlaces.values.contains(value);

  /// The saved default; [fallback] when none is saved or it cannot be read.
  Future<String> load() async {
    try {
      final value = await _settings.read<Object>(key);
      return isChoice(value) ? value! as String : fallback;
    } catch (_) {
      return fallback;
    }
  }

  /// Saves [value]. The fallback is not written when no default was ever
  /// saved, so the settings stay as they were.
  Future<void> save(String value) async {
    if (!isChoice(value)) return;
    if (value == fallback && await _settings.read<Object>(key) == null) return;
    await _settings.save(key, value);
  }
}
