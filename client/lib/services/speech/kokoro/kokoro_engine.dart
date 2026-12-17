/// Makes speech from sentences with a [KokoroRuntime] (#898). It runs inside
/// the worker isolate (`kokoro_worker.dart`), or in the calling isolate in
/// tests.
library;

import 'dart:io';
import 'dart:typed_data';

import 'kokoro_errors.dart';
import 'kokoro_lexicon.dart';
import 'kokoro_runtime.dart';

/// What to say: sentences already prepared by `prepareKokoroText`, in the
/// voice with speaker number [speaker].
class KokoroJob {
  const KokoroJob({required this.sentences, required this.speaker});

  final List<String> sentences;
  final int speaker;
}

/// Speech as 16-bit little-endian mono samples.
class KokoroAudio {
  const KokoroAudio({required this.pcm, required this.sampleRate});

  final Uint8List pcm;
  final int sampleRate;
}

/// Sentences get this much quiet between them: each is made on its own, so
/// the engine adds none.
const kokoroSentenceGap = Duration(milliseconds: 180);

/// What a sentence that made no sound (only punctuation) becomes, so no
/// sentence is skipped without a trace.
const kokoroSilence = Duration(milliseconds: 200);

class KokoroEngine {
  KokoroEngine({required this.runtime, required this.folder, this.threads = 2});

  final KokoroRuntime runtime;

  /// The installed voice's folder.
  final String folder;
  final int threads;

  KokoroLexicon? _lexicon;
  bool _appListChanged = false;

  String _path(String name) => '$folder${Platform.pathSeparator}$name';

  /// Words the engine was given entries for since this engine started.
  int addedWords = 0;

  /// How many times the model was loaded.
  int loads = 0;

  List<String> _listTexts() => [
    for (final name in KokoroFiles.lexicons)
      File(_path(name)).readAsStringSync(),
  ];

  Future<KokoroLexicon> _readLexicon() async {
    final texts = _listTexts();
    final app = File(_path(KokoroFiles.lexiconApp));
    if (await app.exists()) texts.add(await app.readAsString());
    return KokoroLexicon.fromTexts(texts);
  }

  /// Loads the model, with the app's own word list when there is one.
  Future<void> _load() async {
    final marker = File(_path(KokoroFiles.loadingMarker));
    try {
      await marker.writeAsString('loading');
      final app = await File(_path(KokoroFiles.lexiconApp)).exists();
      runtime.load(
        folder: folder,
        threads: threads,
        lexicons: [...KokoroFiles.lexicons, if (app) KokoroFiles.lexiconApp],
      );
      loads++;
      _appListChanged = false;
      // Only a load that finished clears the marker; a start-up that finds
      // it knows the last load did not.
      if (await marker.exists()) await marker.delete();
    } catch (_) {
      if (await marker.exists()) await marker.delete();
      runtime.free();
      throw const KokoroException(KokoroProblem.loadFailed);
    }
  }

  /// Gives the engine an entry for each word in [sentences] it does not
  /// know, and reloads it if any were added.
  Future<void> _teachWords(List<String> sentences) async {
    try {
      final lexicon = _lexicon ??= await _readLexicon();
      final tokens = <String>{
        for (final sentence in sentences) ...kokoroWordsIn(sentence),
      };
      final lines = kokoroEntriesFor(tokens, lexicon, _listTexts);
      if (lines.isEmpty) return;
      await File(_path(KokoroFiles.lexiconApp)).writeAsString(
        '${lines.join('\n')}\n',
        mode: FileMode.append,
        flush: true,
      );
      for (final line in lines) {
        lexicon.add(line.substring(0, line.indexOf(' ')));
      }
      addedWords += lines.length;
      _appListChanged = true;
    } on KokoroException {
      rethrow;
    } on FileSystemException {
      // Without the word lists nothing can be said anyway; loading fails.
      throw const KokoroException(KokoroProblem.loadFailed);
    }
  }

  /// Speech for [job]. [isCancelled] is asked between sentences and while
  /// the engine works; when it says true the work stops and this throws a
  /// [KokoroProblem.cancelled]. [onProgress] gets the sentences done and the
  /// total, before the first and after each.
  Future<KokoroAudio> synthesize(
    KokoroJob job, {
    required bool Function() isCancelled,
    void Function(int done, int total)? onProgress,
  }) async {
    void checkCancelled() {
      if (isCancelled()) throw const KokoroException(KokoroProblem.cancelled);
    }

    checkCancelled();
    await _teachWords(job.sentences);
    checkCancelled();
    if (!runtime.isLoaded || _appListChanged) await _load();
    checkCancelled();

    final rate = runtime.sampleRate;
    final total = job.sentences.length;
    final samples = <Float32List>[];
    var spoken = 0;
    onProgress?.call(0, total);
    for (var i = 0; i < total; i++) {
      checkCancelled();
      Float32List audio;
      try {
        audio = runtime.generate(
          job.sentences[i],
          speaker: job.speaker,
          shouldStop: isCancelled,
        );
      } catch (_) {
        checkCancelled();
        throw const KokoroException(KokoroProblem.noAudio);
      }
      // A stopped sentence is partial: never use it.
      checkCancelled();
      if (audio.isEmpty) {
        audio = Float32List((rate * kokoroSilence.inMilliseconds) ~/ 1000);
      } else {
        spoken++;
      }
      if (i > 0) {
        samples.add(
          Float32List((rate * kokoroSentenceGap.inMilliseconds) ~/ 1000),
        );
      }
      samples.add(audio);
      onProgress?.call(i + 1, total);
    }
    if (spoken == 0) throw const KokoroException(KokoroProblem.noAudio);
    return KokoroAudio(pcm: _pcm16(samples), sampleRate: rate);
  }

  /// Releases the model.
  void free() => runtime.free();
}

Uint8List _pcm16(List<Float32List> parts) {
  var count = 0;
  for (final part in parts) {
    count += part.length;
  }
  final out = Uint8List(count * 2);
  final view = ByteData.sublistView(out);
  var at = 0;
  for (final part in parts) {
    for (final sample in part) {
      final clamped = sample < -1 ? -1.0 : (sample > 1 ? 1.0 : sample);
      view.setInt16(at, (clamped * 32767).round(), Endian.little);
      at += 2;
    }
  }
  return out;
}
