// Android release configuration (#251). The gate never builds Android, so these
// checks keep the settings a release build depends on.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Permanent once the app is on Google Play.
const applicationId = 'io.github.mthous72.azerpg';

String read(String path) => File(path).readAsStringSync();

void main() {
  test('the app has its final application ID and namespace', () {
    final gradle = read('android/app/build.gradle.kts');
    expect(gradle, contains('applicationId = "$applicationId"'));
    expect(gradle, contains('namespace = "$applicationId"'));
    expect(gradle, isNot(contains('com.example')));
  });

  test('MainActivity is in the namespace package', () {
    final activity = read(
      'android/app/src/main/kotlin/io/github/mthous72/azerpg/MainActivity.kt',
    );
    expect(
      activity,
      matches(RegExp(r'^package io\.github\.mthous72\.azerpg\r?\n')),
    );
    expect(Directory('android/app/src/main/kotlin/com').existsSync(), isFalse);
  });

  group('automatic backup copies the campaign database only', () {
    const database = [
      '<include domain="root" path="app_flutter/azerpg.sqlite3"/>',
      '<include domain="root" path="app_flutter/azerpg.sqlite3-wal"/>',
      '<include domain="root" path="app_flutter/azerpg.sqlite3-journal"/>',
    ];
    // Only the included paths are backed up, so flutter_secure_storage's files
    // are left out by construction. Lint rejects an exclude outside an included
    // path, so the rules must not name the secure-storage files at all.
    void expectRules(String rules) {
      for (final line in database) {
        expect(rules, contains(line));
      }
      expect(RegExp('<include').allMatches(rules), hasLength(database.length));
      expect(rules, isNot(contains('domain="sharedpref"')));
    }

    test('the manifest lets the app find the speech engine (#769)', () {
      final manifest = read('android/app/src/main/AndroidManifest.xml');
      expect(
        manifest,
        contains('<action android:name="android.intent.action.TTS_SERVICE"/>'),
      );
    });

    test('the manifest turns backup on with both rule files', () {
      final manifest = read('android/app/src/main/AndroidManifest.xml');
      expect(manifest, contains('android:allowBackup="true"'));
      expect(
        manifest,
        contains('android:fullBackupContent="@xml/backup_rules"'),
      );
      expect(
        manifest,
        contains('android:dataExtractionRules="@xml/data_extraction_rules"'),
      );
    });

    test('Android 11 and older', () {
      expectRules(read('android/app/src/main/res/xml/backup_rules.xml'));
    });

    test('Android 12 and later, cloud backup and device transfer', () {
      final rules = read(
        'android/app/src/main/res/xml/data_extraction_rules.xml',
      );
      for (final section in ['cloud-backup', 'device-transfer']) {
        final body = RegExp(
          '<$section>(.*?)</$section>',
          dotAll: true,
        ).firstMatch(rules)!.group(1)!;
        expectRules(body);
      }
    });
  });

  test('the launcher icon is adaptive on Android 8 and later', () {
    final icon = read(
      'android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml',
    );
    expect(icon, contains('@mipmap/ic_launcher_foreground'));
    expect(icon, contains('@color/ic_launcher_background'));
    for (final density in ['mdpi', 'hdpi', 'xhdpi', 'xxhdpi', 'xxxhdpi']) {
      final folder = 'android/app/src/main/res/mipmap-$density';
      expect(File('$folder/ic_launcher.png').existsSync(), isTrue);
      expect(File('$folder/ic_launcher_foreground.png').existsSync(), isTrue);
    }
  });
}
