// Explicit mode's code stays in lib/explicit/ (#251), so a store build
// (AZERPG_EXPLICIT_MODE=false) leaves it out of the app. One import from
// shared code would compile it in again.
import 'dart:io';

import 'package:azerpg_client/explicit_feature.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final shared = [
    for (final file in Directory('lib').listSync(recursive: true))
      if (file is File && file.path.endsWith('.dart'))
        (path: file.path.replaceAll(r'\', '/'), text: file.readAsStringSync()),
  ].where((file) => !file.path.startsWith('lib/explicit/')).toList();

  test('only the seam imports lib/explicit/', () {
    final directive = RegExp(
      r'''^\s*(?:import|export|part)\s+['"][^'"]*\bexplicit/''',
      multiLine: true,
    );
    expect(
      [
        for (final file in shared)
          if (directive.hasMatch(file.text)) file.path,
      ],
      ['lib/explicit_feature.dart'],
    );
  });

  test('shared code has no Explicit mode text of its own', () {
    expect([
      for (final file in shared)
        for (final line in file.text.split('\n'))
          if (!line.trimLeft().startsWith('//') &&
              RegExp('Explicit[- ]mode|18\\+').hasMatch(line))
            '${file.path}: ${line.trim()}',
    ], isEmpty);
  });

  test(
    tags: 'explicit-mode',
    'this build offers it, as a direct download does',
    () {
      expect(explicitFeature, isNotNull);
    },
  );
}
