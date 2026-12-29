// Measures the portrait check (#1372) on a folder of kept portraits (JPEGs of
// at most 512 by 768). Not part of the test suite:
//
//   PORTRAIT_MODEL=<model.onnx> PORTRAITS=<folder> ONNX_LIBRARY=<runtime> \
//     flutter test tool/measure/portrait_check_test.dart
//
// It prints each file's verdict and the time taken. A Google Play build's
// model.onnx is in assets/portrait_check/ after prepare_assets.dart.
import 'dart:io';

import 'package:azerpg_client/services/portraits/portrait_check.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final env = Platform.environment;
  test('the portrait check', () async {
    final check = ModelPortraitCheck(
      loadModel: File(env['PORTRAIT_MODEL']!).readAsBytes,
      library: env['ONNX_LIBRARY'],
    );
    final files =
        Directory(env['PORTRAITS']!).listSync().whereType<File>().toList()
          ..sort((a, b) => a.path.compareTo(b.path));
    final pictures = [for (final file in files) file.readAsBytesSync()];
    final one = Stopwatch()..start();
    await check.check([pictures.first]);
    one.stop();
    final all = Stopwatch()..start();
    final verdicts = await check.check(pictures);
    all.stop();
    for (final (i, file) in files.indexed) {
      stdout.writeln('${verdicts[i].name} ${file.uri.pathSegments.last}');
    }
    stdout.writeln(
      'One picture: ${one.elapsedMilliseconds} ms. '
      '${files.length} together: ${all.elapsedMilliseconds} ms.',
    );
  }, timeout: Timeout.none);
}
