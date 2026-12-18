import 'dart:io';

import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

/// The folder both smoke launches keep their database and secure-storage
/// file in, so the second launch finds what the first one saved. It is not
/// the app's real data folder.
final smokeDirectory = Directory(
  '${Directory.systemTemp.path}${Platform.pathSeparator}azerpg-desktop-smoke',
);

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
/// and the secure-storage file are kept there (#391).
///
/// A test that is not part of the first and second launch passes its own
/// [folder], so it cannot delete what the first launch saved for the second
/// (#930).
void useSmokeDirectory([Directory? folder]) {
  PathProviderPlatform.instance = _SmokePathProvider(
    (folder ?? smokeDirectory).path,
  );
}

class _SmokePathProvider extends PathProviderPlatform {
  _SmokePathProvider(this._path);

  final String _path;

  @override
  Future<String?> getApplicationSupportPath() async => _path;

  @override
  Future<String?> getApplicationDocumentsPath() async => _path;

  @override
  Future<String?> getTemporaryPath() async => _path;
}
