import 'dart:io';

import 'package:azerpg_client/services/local_database_io.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

/// The folder both smoke launches keep their database and secure-storage
/// probe in, so the second launch finds what the first one saved. It is not
/// the app's real data folder: the smoke run never touches a player's
/// campaigns or saved keys.
final smokeDirectory = Directory(
    '${Directory.systemTemp.path}${Platform.pathSeparator}azerpg-desktop-smoke');

/// The campaign the first launch creates and the second resumes.
const smokeCampaignTitle = 'Desktop smoke campaign';

/// The turn the first launch interrupts and the second retries.
const interruptedTurnId = 'desktop-smoke-interrupted-turn';

/// A secure-storage entry used only by the smoke run. It is written after
/// [useSmokeDirectory], so `flutter_secure_storage` keeps it in
/// [smokeDirectory] and the player's key file is never opened (#389).
const secureProbeKey = 'azerpg_desktop_smoke_probe';
const secureProbeValue = 'sk-or-v1-desktop-smoke-probe';

/// Points every `path_provider` folder at [smokeDirectory].
void useSmokeDirectory() {
  PathProviderPlatform.instance = _SmokePathProvider();
}

/// Deletes [smokeDirectory] if it exists, then creates it empty.
Future<void> resetSmokeDirectory() async {
  if (await smokeDirectory.exists()) {
    await smokeDirectory.delete(recursive: true);
  }
  await smokeDirectory.create(recursive: true);
}

/// The files in the player's real app-support folder [realSupport] and in
/// each older app-support folder that exists. It only lists them, without
/// recursion; missing folders are skipped.
Future<Set<String>> realDataFiles(String realSupport) async {
  final folders = [
    realSupport,
    ...LocalDatabase.legacySupportFolders(
        os: Platform.operatingSystem,
        environment: Platform.environment,
        supportFolder: realSupport),
  ];
  final files = <String>{};
  for (final folder in folders) {
    final directory = Directory(folder);
    if (!await directory.exists()) continue;
    await for (final entity in directory.list()) {
      if (entity is File) files.add(entity.path);
    }
  }
  return files;
}

/// Expects the legacy migration to be off for [smokeDirectory], so opening
/// the smoke database can never move the player's data.
void expectNoLegacyMigration() {
  expect(
      LocalDatabase.legacySupportFolders(
          os: Platform.operatingSystem,
          environment: Platform.environment,
          supportFolder: smokeDirectory.path),
      isEmpty,
      reason: "the smoke folder must never migrate the player's data");
}

class _SmokePathProvider extends PathProviderPlatform {
  @override
  Future<String?> getApplicationSupportPath() async => smokeDirectory.path;

  @override
  Future<String?> getApplicationDocumentsPath() async => smokeDirectory.path;

  @override
  Future<String?> getTemporaryPath() async => smokeDirectory.path;
}
