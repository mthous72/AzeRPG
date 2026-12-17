// Desktop app identity (#369). The gate builds Windows and Linux from generated
// folders, so these checks keep the organization the build scripts set.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The organization of the Android application ID (#251). It names the
/// desktop data folders, so changing it moves the player's data.
const organization = 'io.github.mthous72';

String read(String path) => File(path).readAsStringSync();

void main() {
  test('the Windows runner gets the organization as its company name', () {
    final script = read('tool/configure_windows_runner.ps1');
    expect(script, contains("[string]\$Company = '$organization'"));
    expect(script, contains('VALUE "CompanyName"'));
    expect(
      read('../tools/check.ps1'),
      contains('flutter create --org $organization --platforms=windows .'),
    );
  });

  test('the Linux build gets the final application ID', () {
    final script = read('../tools/build_linux.sh');
    expect(
      script,
      contains('flutter create --org $organization --platforms=linux .'),
    );
    expect(script, contains('set(APPLICATION_ID "$organization.azerpg")'));
  });
}
