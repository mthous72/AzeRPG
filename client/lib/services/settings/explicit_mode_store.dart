import '../local_database_api.dart';

/// Whether this build offers Explicit mode (#676). Set at build time with
/// `--dart-define=AZERPG_EXPLICIT_MODE=false` for a store build that cannot
/// allow explicit content (Google Play, #251). On by default.
///
/// Read only where the app is put together ([AppServices] and the services'
/// defaults); screens and the engine are given it, so tests can set it.
const explicitModeBuild = bool.fromEnvironment(
  'AZERPG_EXPLICIT_MODE',
  defaultValue: true,
);

/// Which wording Explicit mode's heat text uses in this build: `standard`
/// (the default), `lean` or `craft`, set with
/// `--dart-define=AZERPG_HEAT_STYLE=lean`.
/// For comparing models in a test run; there is no setting for it. An
/// unknown value is `standard` (see `HeatStyle.parse`).
const heatStyleBuild = String.fromEnvironment(
  'AZERPG_HEAT_STYLE',
  defaultValue: 'standard',
);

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

  /// The confirmation's question.
  static const question =
      'Explicit mode is for adults only. Are you 18 or older?';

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
