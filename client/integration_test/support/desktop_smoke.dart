import 'dart:io';

import 'package:azerpg_client/services/local_database.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

/// The folder both smoke launches keep their database and secure-storage
/// file in, so the second launch finds what the first one saved. It is not
/// the app's real data folder: the smoke run never touches a player's
/// campaigns or saved keys.
final smokeDirectory = Directory(
    '${Directory.systemTemp.path}${Platform.pathSeparator}azerpg-desktop-smoke');

/// The campaign the first launch creates and the second resumes.
const smokeCampaignTitle = 'Desktop smoke campaign';

/// The turn the first launch interrupts and the second retries.
const interruptedTurnId = 'desktop-smoke-interrupted-turn';

/// A secure-storage entry used only by the smoke run. It is kept in the
/// smoke folder's `flutter_secure_storage.dat`, so the player's saved
/// OpenRouter key is never read, replaced or deleted.
const secureProbeKey = 'azerpg_desktop_smoke_probe';
const secureProbeValue = 'sk-or-v1-desktop-smoke-probe';

/// Points every `path_provider` folder at [smokeDirectory], so the database
/// and the secure-storage file are kept there, and stops
/// [LocalDatabase.open] looking in the folders earlier builds used (#391).
void useSmokeDirectory() {
  PathProviderPlatform.instance = _SmokePathProvider();
  LocalDatabase.legacyFoldersOverride = const [];
}

class _SmokePathProvider extends PathProviderPlatform {
  @override
  Future<String?> getApplicationSupportPath() async => smokeDirectory.path;

  @override
  Future<String?> getApplicationDocumentsPath() async => smokeDirectory.path;

  @override
  Future<String?> getTemporaryPath() async => smokeDirectory.path;
}
