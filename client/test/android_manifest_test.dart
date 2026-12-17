// The Android project is committed (#368). A release build gets only what the
// main manifest declares: Flutter adds INTERNET to debug and profile builds.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final manifest = File('android/app/src/main/AndroidManifest.xml')
      .readAsStringSync();

  test('the release manifest asks for network access', () {
    expect(
      manifest,
      contains('<uses-permission android:name="android.permission.INTERNET"/>'),
    );
  });

  test('the app is named AzeRPG', () {
    expect(manifest, contains('android:label="AzeRPG"'));
  });
}
