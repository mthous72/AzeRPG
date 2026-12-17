// The on-device Kokoro voice (#898) inside the real app, on Windows or
// Android: the engine's native libraries are found the way the packaged app
// finds them (no library folder is passed), the model loads, and a short
// passage becomes audio that passes the clip checks.
//
// Skipped unless AZERPG_KOKORO_DIR names a folder with the six voice files.
// On Windows this is the check that the app's own onnxruntime.dll, beside
// the exe, is the one loaded and not C:\Windows\System32\onnxruntime.dll
// (Windows ML, an older version that stops the engine with "API version [28]
// not available"):
//
//   $env:AZERPG_KOKORO_DIR = 'C:\voices\kokoro-v1_0-int8'
//   flutter test integration_test/kokoro_voice_test.dart -d windows
//
// On Android the voice files must be readable by the app (push them to the
// app's files folder and name that path), so this is run by hand there.
import 'dart:io';

import 'package:azerpg_client/services/speech/kokoro/kokoro_clip_source.dart';
import 'package:azerpg_client/services/speech/kokoro/kokoro_runtime.dart';
import 'package:azerpg_client/services/speech/kokoro/kokoro_worker.dart';
import 'package:azerpg_client/services/speech/wav_clip.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final source = Platform.environment['AZERPG_KOKORO_DIR'];
  final skip = source == null || source.isEmpty
      ? 'set AZERPG_KOKORO_DIR to run against the real model'
      : null;

  testWidgets(
    'the packaged app loads its own engine libraries and reads a passage',
    (tester) async {
      final folder = Directory.systemTemp.createTempSync('azerpg-kokoro-app-');
      addTearDown(() => folder.deleteSync(recursive: true));
      for (final name in [
        KokoroFiles.model,
        KokoroFiles.voices,
        KokoroFiles.tokens,
        ...KokoroFiles.lexicons,
      ]) {
        File('$source${Platform.pathSeparator}$name')
            .copySync('${folder.path}${Platform.pathSeparator}$name');
      }
      // The default runtime factory: no library folder, as in the app.
      final worker = KokoroWorker(folder: folder.path, threads: 4);
      addTearDown(worker.dispose);
      final clip = await tester.runAsync(
        () => KokoroClipSource(worker).synthesize((
          text: 'The door opens. Thrandor rolls a d20 and hits for 12 damage.',
          voice: 'af_heart',
          speed: 1.0,
          format: ClipFormat.wav,
        )),
      );
      final valid = validateClip(clip!, ClipFormat.wav);
      expect(valid.duration, greaterThan(const Duration(seconds: 3)));
    },
    skip: skip != null,
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
