// The Dart engine gives the retired backend engine's results for every
// case in `fixtures/engine` (#262). The expected results were written by
// the backend before it was removed in #304 and are now frozen: change one
// by hand only when the engine's behaviour is meant to change.
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

const _files = [
  'constants',
  'coercion',
  'ids_and_times',
  'models',
  'text',
  'context',
  'history',
  'turn_output',
  'turns',
  'engines',
];

void main() {
  test('every fixture file is run', () {
    final found =
        [
            for (final file in fixtures.listSync())
              file.uri.pathSegments.last.replaceAll('.json', ''),
          ].where((name) => name != 'schemas' && name != 'README.md').toList()
          ..sort();
    expect(found, [..._files]..sort());
  });

  for (final file in _files) {
    group(file, () {
      for (final item in readCases(file)) {
        test(item['name'] as String, () async {
          final actual = await runMasked(item['op'] as String, item['input']);
          expect(actual, equals(item['expected']));
          expect(numberKindDifference(actual, item['expected']), isNull);
        });
      }
    });
  }
}
