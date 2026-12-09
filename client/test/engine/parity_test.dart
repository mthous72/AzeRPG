// The Dart engine gives the backend engine's results for every shared case
// (#262). `backend/tests/test_engine_fixtures.py` runs the same files
// against the backend, so a case that passes on both sides is one the two
// engines agree on.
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
    final found = [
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
