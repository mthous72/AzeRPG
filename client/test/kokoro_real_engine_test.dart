// The real on-device engine (#898), through the worker isolate and the real
// text pipeline. Skipped unless AZERPG_KOKORO_DIR names a folder with the
// six voice files (model.int8.onnx, voices.bin, tokens.txt, the two English
// lexicons and LICENSE), so the normal gate never loads the native library.
//
// A test run by `flutter test` has no app folder to hold the engine's DLLs,
// so AZERPG_SHERPA_DLL_DIR names the `sherpa_onnx_windows` package's
// `windows/x64` folder. Example:
//
//   $env:AZERPG_KOKORO_DIR = 'C:\voices\kokoro-v1_0-int8'
//   $env:AZERPG_SHERPA_DLL_DIR = "$pubCache\hosted\pub.dev\sherpa_onnx_windows-2.0.4\windows\x64"
//   flutter test test/kokoro_real_engine_test.dart
//
// It prints the real-time factor and the stop latency, the numbers the plan
// asks for (#898 Phase 1).
import 'dart:io';

import 'package:azerpg_client/services/speech/clip_speech_engine.dart';
import 'package:azerpg_client/services/speech/kokoro/kokoro_clip_source.dart';
import 'package:azerpg_client/services/speech/kokoro/kokoro_engine.dart';
import 'package:azerpg_client/services/speech/kokoro/kokoro_errors.dart';
import 'package:azerpg_client/services/speech/kokoro/kokoro_runtime.dart';
import 'package:azerpg_client/services/speech/kokoro/kokoro_sherpa_runtime.dart';
import 'package:azerpg_client/services/speech/kokoro/kokoro_worker.dart';
import 'package:azerpg_client/services/speech/wav_clip.dart';
import 'package:flutter_test/flutter_test.dart';

/// The real runtime, finding the engine's DLLs through AZERPG_SHERPA_DLL_DIR.
/// A top-level function, so the worker can send it to its isolate.
KokoroRuntime _runtimeFromEnvironment() => SherpaKokoroRuntime(
  libraryDir: Platform.environment['AZERPG_SHERPA_DLL_DIR'],
);

void main() {
  final source = Platform.environment['AZERPG_KOKORO_DIR'];
  final skip = source == null || source.isEmpty
      ? 'set AZERPG_KOKORO_DIR to run against the real model'
      : null;

  late Directory folder;
  late KokoroWorker worker;
  late KokoroClipSource clipSource;

  ClipRequest request(String text, {String voice = 'af_heart'}) =>
      (text: text, voice: voice, speed: 1.0, format: ClipFormat.wav);

  setUpAll(() {
    if (skip != null) return;
    // A copy, so the engine's marker and app word list land here and not in
    // the folder that was given.
    folder = Directory.systemTemp.createTempSync('azerpg-kokoro-real-');
    for (final name in [
      KokoroFiles.model,
      KokoroFiles.voices,
      KokoroFiles.tokens,
      ...KokoroFiles.lexicons,
    ]) {
      File('$source${Platform.pathSeparator}$name')
          .copySync('${folder.path}${Platform.pathSeparator}$name');
    }
    worker = KokoroWorker(
      folder: folder.path,
      threads: 4,
      runtimeFactory: _runtimeFromEnvironment,
    );
    clipSource = KokoroClipSource(worker);
  });

  tearDownAll(() async {
    if (skip != null) return;
    await worker.dispose();
    folder.deleteSync(recursive: true);
  });

  String appList() =>
      File('${folder.path}${Platform.pathSeparator}${KokoroFiles.lexiconApp}')
          .readAsStringSync();

  test(
    'reads a passage with names, numbers, dice and possessives',
    () async {
      const text =
          'Thrandor rolls a d20 for 15 HP. The dragon\'s gold is in '
          "Eldrinwyn's tavern. You see 3 doors at 3:15 pm.";
      final watch = Stopwatch()..start();
      final seen = <(int, int)>[];
      final bytes = await clipSource.synthesizeWithProgress(
        request(text),
        cancel: ClipCancel(),
        onProgress: (done, total) => seen.add((done, total)),
      );
      watch.stop();
      final clip = validateClip(bytes, ClipFormat.wav);
      final audioSeconds = clip.duration.inMilliseconds / 1000;
      final workSeconds = watch.elapsedMilliseconds / 1000;
      // ignore: avoid_print
      print(
        'REAL: ${audioSeconds.toStringAsFixed(2)} s of audio in '
        '${workSeconds.toStringAsFixed(2)} s, '
        'real-time factor ${(workSeconds / audioSeconds).toStringAsFixed(2)} '
        '(includes the first load)',
      );
      expect(audioSeconds, greaterThan(6));
      expect(seen.first, (0, 3));
      expect(seen.last, (3, 3));
      final app = appList();
      expect(app, contains('thrandor '));
      expect(app, contains("eldrinwyn's "));
      expect(app, contains("dragon's "));
      // Known words are never put in the app list.
      expect(app, isNot(contains('doors ')));
    },
    skip: skip,
    timeout: const Timeout(Duration(minutes: 5)),
  );

  test(
    'a sentence that is only a made-up name still makes sound',
    () async {
      final bytes = await clipSource.synthesize(request('Zyxothar.'));
      final clip = validateClip(bytes, ClipFormat.wav);
      expect(clip.duration, greaterThan(const Duration(milliseconds: 300)));
    },
    skip: skip,
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test(
    'dialogue quotes, brackets and dashes do not cost the words inside them',
    () async {
      const text = '"Hello world," she said (quietly)—and left.';
      // Sent as it is, the engine drops "Hello", "(quietly)" and "door-and".
      final raw = await worker.synthesize(
        const KokoroJob(sentences: [text], speaker: 3),
        cancel: ClipCancel(),
      );
      final prepared = await clipSource.synthesize(request(text));
      final rawSeconds = raw.pcm.length / 2 / raw.sampleRate;
      final preparedSeconds =
          validateClip(prepared, ClipFormat.wav).duration.inMilliseconds / 1000;
      // ignore: avoid_print
      print('REAL: raw $rawSeconds s, prepared $preparedSeconds s');
      expect(preparedSeconds, greaterThan(rawSeconds + 0.5));
    },
    skip: skip,
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test(
    'every English voice makes sound',
    () async {
      for (final voice in kokoroEnglishVoices) {
        final bytes = await clipSource.synthesize(
          request('Hello.', voice: voice.name),
        );
        expect(
          validateClip(bytes, ClipFormat.wav).duration,
          greaterThan(const Duration(milliseconds: 200)),
          reason: voice.name,
        );
      }
    },
    skip: skip,
    timeout: const Timeout(Duration(minutes: 5)),
  );

  test(
    'stopping between sentences, and inside one: how long it takes',
    () async {
      // Many short sentences: the stop should land within one sentence.
      final many = List.filled(12, 'The door opens slowly.').join(' ');
      var cancel = ClipCancel();
      var watch = Stopwatch()..start();
      var stoppedAt = Duration.zero;
      var stopRequested = Duration.zero;
      var run = clipSource.synthesizeWithProgress(
        request(many),
        cancel: cancel,
        onProgress: (done, total) {
          if (done == 2 && !cancel.isCancelled) {
            stopRequested = watch.elapsed;
            cancel.cancel();
          }
        },
      );
      await expectLater(run, throwsA(isA<KokoroException>()));
      stoppedAt = watch.elapsed;
      final between = stoppedAt - stopRequested;
      // ignore: avoid_print
      print('REAL: stop between sentences took ${between.inMilliseconds} ms');

      // One long sentence with commas and no full stop: the engine sees it
      // as one piece, so this shows whether a stop can land inside it.
      final long = '${List.filled(40, 'the old door creaks open').join(', ')}.';
      cancel = ClipCancel();
      watch = Stopwatch()..start();
      run = clipSource.synthesizeWithProgress(
        request(long),
        cancel: cancel,
        onProgress: (done, total) {
          if (done == 0) {
            Future<void>.delayed(const Duration(seconds: 1), cancel.cancel);
          }
        },
      );
      Object? caught;
      try {
        await run;
      } catch (error) {
        caught = error;
      }
      final whole = watch.elapsed;
      // ignore: avoid_print
      print(
        'REAL: long sentence, stop asked at 1.0 s, ended at '
        '${whole.inMilliseconds / 1000} s '
        '(${caught == null ? "NOT stopped: it finished" : "stopped"})',
      );
      expect(between, lessThan(const Duration(seconds: 15)));
    },
    skip: skip,
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
