/// The engine behind the on-device Kokoro voice (#898), as far as the app
/// needs to see it. The real one wraps `sherpa_onnx`
/// (`kokoro_sherpa_runtime.dart`); tests use a fake, so no test loads the
/// native library.
library;

import 'dart:typed_data';

/// The files of an installed voice, by name. All sit in one folder.
abstract final class KokoroFiles {
  static const model = 'model.int8.onnx';
  static const voices = 'voices.bin';
  static const tokens = 'tokens.txt';
  static const lexiconUs = 'lexicon-us-en.txt';
  static const lexiconGb = 'lexicon-gb-en.txt';

  /// Entries the app adds for words the engine does not know. Not part of
  /// the download.
  static const lexiconApp = 'lexicon-app.txt';

  /// Written before the model loads and removed after, so a start-up that
  /// finds it knows the last load did not finish.
  static const loadingMarker = 'loading.marker';

  /// The word lists the engine ships with.
  static const lexicons = [lexiconUs, lexiconGb];
}

abstract interface class KokoroRuntime {
  /// The sample rate of what [generate] returns. Valid once loaded.
  int get sampleRate;

  /// Whether a model is loaded.
  bool get isLoaded;

  /// Loads the model in [folder] with [threads] threads, giving the engine
  /// the word lists named in [lexicons] (file names in [folder]). Throws
  /// when it cannot.
  void load({
    required String folder,
    required int threads,
    required List<String> lexicons,
  });

  /// One sentence as samples in -1 to 1, or none when the engine made no
  /// sound. [shouldStop] is asked while it works; when it says true the
  /// engine stops early and the result is not used.
  Float32List generate(
    String sentence, {
    required int speaker,
    required bool Function() shouldStop,
  });

  /// Releases the model. Safe to call twice.
  void free();
}
