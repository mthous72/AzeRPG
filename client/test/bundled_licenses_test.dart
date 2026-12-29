// AzeRPG's own license (#662), the bundled fonts' licenses and the art
// credits reach Flutter's license page (#371), so an installed build shows
// them with networking off.
import 'dart:io';

import 'package:azerpg_client/services/bundled_licenses.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final pubspec = File('pubspec.yaml').readAsStringSync();
  final declared = [
    for (final match in RegExp(
      r'^\s*- (assets/\S+)\s*$',
      multiLine: true,
    ).allMatches(pubspec))
      match.group(1)!,
  ];
  String folder(FileSystemEntity entity) => entity.path.replaceAll(r'\', '/');

  test('every license text is declared as an asset', () {
    for (final license in bundledLicenses) {
      expect(declared, contains(license.asset));
      expect(File(license.asset).existsSync(), isTrue, reason: license.asset);
    }
  });

  test('AzeRPG\'s own license is listed first (#662)', () {
    final first = bundledLicenses.first;
    expect(first.packages, [appLicensePackage]);
    expect(appLicensePackage, 'AzeRPG');
    expect(first.asset, 'assets/license/LICENSE.txt');
    expect(appSourceUrl, 'https://github.com/mthous72/AzeRPG');
  });

  test('the bundled license is an exact copy of the root LICENSE (#662)', () {
    // git may check either file out with CRLF line endings on Windows
    // (core.autocrlf), so compare the text with LF line endings.
    String normalised(String path) =>
        File(path).readAsStringSync().replaceAll('\r\n', '\n');
    final root = normalised('../LICENSE');
    expect(root, contains('GNU AFFERO GENERAL PUBLIC LICENSE'));
    expect(
      normalised('assets/license/LICENSE.txt'),
      root,
      reason: 'Copy the root LICENSE to client/assets/license/LICENSE.txt',
    );
  });

  test('every bundled font folder has its license registered', () {
    final assets = bundledLicenses.map((license) => license.asset).toSet();
    final fonts = Directory('assets/fonts').listSync().whereType<Directory>();
    expect(fonts, isNotEmpty);
    for (final font in fonts) {
      expect(assets, contains('${folder(font)}/OFL.txt'));
    }
  });

  test('the art credits cover every bundled image folder', () {
    final credits = File('assets/credits/art.txt').readAsStringSync();
    final images = Directory('assets/images').listSync().whereType<Directory>();
    expect(images, isNotEmpty);
    for (final image in images) {
      expect(credits, contains(folder(image)));
    }
  });

  test('the SRD 5.2.1 attribution is registered (#406)', () {
    const asset = 'assets/srd/LICENSE.txt';
    expect(bundledLicenses.map((license) => license.asset), contains(asset));
    final text = File(asset).readAsStringSync();
    expect(text, contains('System Reference Document 5.2.1'));
    expect(text, contains('creativecommons.org/licenses/by/4.0'));
  });

  test('the free provider catalog attribution is registered (#443)', () {
    const asset = 'assets/providers/LICENSE.txt';
    final license = bundledLicenses.singleWhere(
      (license) => license.asset == asset,
    );
    expect(license.packages, [
      'Awesome Free AI APIs by @RitOnchain, CC BY 4.0',
    ]);
    final text = File(asset).readAsStringSync();
    expect(text, contains('Awesome Free AI APIs by @RitOnchain, CC BY 4.0'));
    expect(
      text,
      contains('https://github.com/RitOnchain/awesome-free-ai-apis'),
    );
    expect(text, contains('creativecommons.org/licenses/by/4.0'));
    expect(text, contains('modified copy'));
  });

  test(
    'the on-device voice notice names every credit #897 requires (#898)',
    () {
      const asset = 'assets/kokoro/NOTICE.txt';
      expect(bundledLicenses.map((license) => license.asset), contains(asset));
      final text = File(asset).readAsStringSync();
      for (final credit in [
        'Kokoro-82M',
        'Koniwa',
        'CC BY 3.0',
        'SIWIS',
        'CC BY 4.0',
        'misaki',
        'sherpa-onnx',
        'ONNX Runtime',
        'Apache License',
        'MIT License',
      ]) {
        expect(text, contains(credit));
      }
      // The GPL espeak-ng data is never shipped (#897).
      expect(text, contains('no espeak-ng'));
    },
  );

  test('the portrait check notice names the model and license (#1372)', () {
    const asset = 'assets/portrait_check/NOTICE.txt';
    expect(bundledLicenses.map((license) => license.asset), contains(asset));
    final text = File(asset).readAsStringSync();
    for (final credit in [
      'JoyTag',
      'By fpgaminer',
      'Modified:',
      'Apache License',
    ]) {
      expect(text, contains(credit));
    }
  });

  test('registering adds each license with its text', () async {
    registerBundledLicenses();

    final entries = await LicenseRegistry.licenses.toList();
    for (final license in bundledLicenses) {
      final entry = entries.singleWhere(
        (entry) => listEquals(entry.packages.toList(), license.packages),
      );
      final text = entry.paragraphs.map((p) => p.text).join('\n');
      expect(text, isNotEmpty, reason: license.asset);
      if (license.asset.startsWith('assets/fonts/')) {
        expect(text, contains('SIL Open Font License'));
      }
      if (license.packages.contains(appLicensePackage)) {
        expect(text, contains('GNU AFFERO GENERAL PUBLIC LICENSE'));
        expect(text, contains('<https://www.gnu.org/licenses/>.'));
      }
    }
  });
}
