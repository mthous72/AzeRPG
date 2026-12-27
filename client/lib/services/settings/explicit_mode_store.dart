import '../local_database_api.dart';

export '../../engine/engine.dart' show explicitModeBuild;

/// This device's answer to Explicit mode's 18+ confirmation (#676).
///
/// It is one setting of this device, not of any campaign: an exported
/// bundle or a full backup does not carry it. It is asked the first time a
/// player turns Explicit mode on, and an imported campaign keeps Explicit
/// mode on only once it has been given.
class ExplicitModeStore {
  ExplicitModeStore(this._database);

  final LocalDatabaseApi _database;

  /// The settings key. Global, not per campaign.
  static const key = 'explicit_mode_adult_confirmed';

  /// Whether this device has had the 18+ confirmation. Anything unreadable,
  /// or not exactly `true`, is no.
  Future<bool> isConfirmed() => confirmedIn(_database);

  /// Remembers that this device has had the 18+ confirmation.
  Future<void> confirm() => _database.putSetting(key, true);

  /// Whether [database]'s device has had the 18+ confirmation.
  static Future<bool> confirmedIn(LocalDatabaseApi database) async {
    try {
      return await database.getSetting<Object>(key) == true;
    } catch (_) {
      return false;
    }
  }
}
