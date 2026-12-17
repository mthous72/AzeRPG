import 'dart:io';

import 'package:azerpg_client/services/app_build.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the app version matches pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final version = RegExp(
      r'^version: ([^+\s]+)',
      multiLine: true,
    ).firstMatch(pubspec);
    expect(version?.group(1), appVersion);
  });

  test('the version line names the build, or says it is a development one', () {
    expect(
      appVersionLabel(build: ''),
      'Version $appVersion (development build)',
    );
    expect(
      appVersionLabel(build: 'abc1234'),
      'Version $appVersion, build abc1234',
    );
  });
}
