import 'dart:io';

import 'package:azerpg_client/services/local_database.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

/// The folder both smoke launches keep their database and secure-storage
/// file in, so the second launch finds what the first one saved. It is not
/// the app's real data folder.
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

/// Tells [LocalDatabase] this process is the desktop smoke, so it lists no
/// earlier folders to move data from and only opens a database inside the
/// temp folder. `flutter test` sets `FLUTTER_TEST` only for unit tests, not
/// for the app it launches here (#397). Each smoke file calls it first in
/// `main()`.
void markSmokeRun() {
  LocalDatabase.underIntegrationTest = true;
}

/// Points every `path_provider` folder at [smokeDirectory], so the database
/// and the secure-storage file are kept there (#391), and marks the smoke
/// run (#397).
void useSmokeDirectory() {
  markSmokeRun();
  PathProviderPlatform.instance = _SmokePathProvider();
}

class _SmokePathProvider extends PathProviderPlatform {
  @override
  Future<String?> getApplicationSupportPath() async => smokeDirectory.path;

  @override
  Future<String?> getApplicationDocumentsPath() async => smokeDirectory.path;

  @override
  Future<String?> getTemporaryPath() async => smokeDirectory.path;
}
