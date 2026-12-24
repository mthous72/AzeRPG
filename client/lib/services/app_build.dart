// What build the app is, for the Credits and licenses screen (#371), so a
// pilot can report it.

/// The app's version, as in pubspec.yaml (test/app_build_test.dart checks
/// they match).
const appVersion = '0.5.5';

/// The commit a release build was made from, set by tools/check.ps1 with
/// `--dart-define=AZERPG_BUILD=<short hash>`. Empty in a development build.
const appBuild = String.fromEnvironment('AZERPG_BUILD');

/// The version line shown under the app's name.
String appVersionLabel({String build = appBuild}) => build.isEmpty
    ? 'Version $appVersion (development build)'
    : 'Version $appVersion, build $build';
