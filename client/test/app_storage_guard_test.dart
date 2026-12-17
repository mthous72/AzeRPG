import 'package:flutter_test/flutter_test.dart';

import 'support/app_storage.dart';

/// The isolated test folder must never be one the legacy migration treats as
/// a real install, or a test would move the player's saved keys (#389).
void main() {
  const fakeRoaming = r'C:\Users\p\AppData\Roaming';

  test('refuses a test folder inside the real data root', () {
    expect(
      () => checkIsolatedFolder(
        '$fakeRoaming\\io.github.mthous72\\AzeRPG',
        os: 'windows',
        environment: {'APPDATA': fakeRoaming},
      ),
      throwsStateError,
    );
    expect(
      () => checkIsolatedFolder(
        '/home/p/.local/share/azerpg-test-1',
        os: 'linux',
        environment: {'HOME': '/home/p'},
      ),
      throwsStateError,
    );
  });

  test('accepts a test folder under the temp folder', () {
    checkIsolatedFolder(
      r'C:\Users\p\AppData\Local\Temp\azerpg-test-1',
      os: 'windows',
      environment: {'APPDATA': fakeRoaming},
    );
    checkIsolatedFolder(
      '/tmp/azerpg-test-1',
      os: 'linux',
      environment: {'HOME': '/home/p'},
    );
  });
}
