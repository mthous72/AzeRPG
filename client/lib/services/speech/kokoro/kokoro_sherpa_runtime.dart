/// [KokoroRuntime] on `sherpa_onnx` (#898). Only code that runs in the
/// worker isolate imports this, so the native library loads nowhere else.
library;

import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

import 'kokoro_runtime.dart';

/// Makes the real runtime. A top-level function, so it can be sent to an
/// isolate.
KokoroRuntime createSherpaRuntime() => SherpaKokoroRuntime();

class SherpaKokoroRuntime implements KokoroRuntime {
  /// [libraryDir] is the folder of the engine's native libraries, for a
  /// program that does not carry them beside its executable (a test run by
  /// `flutter test`). The app leaves it null: its build puts them beside
  /// the executable.
  SherpaKokoroRuntime({this.libraryDir});

  final String? libraryDir;
  sherpa.OfflineTts? _tts;
  static bool _bound = false;

  @override
  bool get isLoaded => _tts != null;

  @override
  int get sampleRate => _tts?.sampleRate ?? 24000;

  @override
  void load({
    required String folder,
    required int threads,
    required List<String> lexicons,
  }) {
    free();
    // Each isolate binds the native library for itself.
    if (!_bound) {
      final dir = libraryDir;
      if (dir != null && Platform.isWindows) {
        // Windows looks in System32 before PATH, and a Windows ML copy of
        // onnxruntime.dll there is too old. A library already loaded by name
        // is the one its dependents use, so load ours first, by path.
        DynamicLibrary.open('$dir\\onnxruntime.dll');
      }
      sherpa.initBindings(dir);
      _bound = true;
    }
    String path(String name) => p.join(folder, name);
    _tts = sherpa.OfflineTts(
      sherpa.OfflineTtsConfig(
        model: sherpa.OfflineTtsModelConfig(
          kokoro: sherpa.OfflineTtsKokoroModelConfig(
            model: path(KokoroFiles.model),
            voices: path(KokoroFiles.voices),
            tokens: path(KokoroFiles.tokens),
            lexicon: lexicons.map(path).join(','),
            // No espeak-ng data and no Chinese dictionary (#897).
          ),
          numThreads: threads,
          provider: 'cpu',
        ),
      ),
    );
  }

  @override
  Float32List generate(
    String sentence, {
    required int speaker,
    required bool Function() shouldStop,
  }) {
    final tts = _tts;
    if (tts == null) throw StateError('the voice is not loaded');
    final audio = tts.generateWithConfig(
      text: sentence,
      config: sherpa.OfflineTtsGenerationConfig(sid: speaker),
      // Returning 0 asks the engine to stop.
      onProgress: (samples, progress) => shouldStop() ? 0 : 1,
    );
    return audio.samples;
  }

  @override
  void free() {
    _tts?.free();
    _tts = null;
  }
}
