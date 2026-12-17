import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:azerpg_client/services/speech/clip_speech_engine.dart';
import 'package:azerpg_client/services/speech/kokoro/kokoro_engine.dart';
import 'package:azerpg_client/services/speech/kokoro/kokoro_errors.dart';
import 'package:azerpg_client/services/speech/kokoro/kokoro_runtime.dart';
import 'package:azerpg_client/services/speech/kokoro/kokoro_worker.dart';

/// A Kokoro runtime that makes a steady tone per sentence and records what
/// it is asked. No native library is loaded.
class FakeKokoroRuntime implements KokoroRuntime {
  FakeKokoroRuntime({this.workMillis = 0});

  /// How long each sentence "takes", in milliseconds of blocking work that
  /// is cut short when [generate]'s `shouldStop` says so.
  final int workMillis;

  /// Sentences that make no sound.
  final silent = <String>{};

  /// Sentences that make the engine throw.
  final broken = <String>{};

  /// Makes [load] throw.
  bool failLoad = false;

  /// Called at the start of each [generate], with the sentence.
  void Function(String sentence)? onGenerate;

  final generated = <String>[];
  final speakers = <int>[];
  final loadedLexicons = <List<String>>[];

  /// Whether the loading marker was on disk at each load.
  final markerAtLoad = <bool>[];
  int freed = 0;
  bool _loaded = false;

  @override
  int get sampleRate => 24000;

  @override
  bool get isLoaded => _loaded;

  @override
  void load({
    required String folder,
    required int threads,
    required List<String> lexicons,
  }) {
    markerAtLoad.add(
      File('$folder${Platform.pathSeparator}${KokoroFiles.loadingMarker}')
          .existsSync(),
    );
    if (failLoad) throw StateError('no model');
    loadedLexicons.add(List.of(lexicons));
    _loaded = true;
  }

  @override
  Float32List generate(
    String sentence, {
    required int speaker,
    required bool Function() shouldStop,
  }) {
    generated.add(sentence);
    speakers.add(speaker);
    onGenerate?.call(sentence);
    if (broken.contains(sentence)) throw StateError('engine failed');
    final until = DateTime.now().add(Duration(milliseconds: workMillis));
    while (DateTime.now().isBefore(until)) {
      if (shouldStop()) return Float32List(0);
      sleep(const Duration(milliseconds: 5));
    }
    if (silent.contains(sentence)) return Float32List(0);
    // 0.1 s of a constant 0.5 per started 10 characters.
    final samples = 2400 * ((sentence.length + 9) ~/ 10);
    return Float32List(samples)..fillRange(0, samples, 0.5);
  }

  @override
  void free() {
    if (_loaded) freed++;
    _loaded = false;
  }
}

/// A runtime for a worker isolate (top-level, so it can be sent): every
/// sentence takes 300 ms unless stopped.
KokoroRuntime slowFakeRuntime() => FakeKokoroRuntime(workMillis: 300);

/// A folder like an installed voice, with small word lists. Delete it with
/// `deleteSync(recursive: true)`.
Directory kokoroTestFolder() {
  final dir = Directory.systemTemp.createTempSync('azerpg-kokoro-test-');
  void write(String name, String text) =>
      File('${dir.path}${Platform.pathSeparator}$name').writeAsStringSync(text);
  write(
    KokoroFiles.lexiconUs,
    [
      'the ð i',
      'door d ˈ ɔ ɹ',
      'opens ˈ O p ə n z',
      'dragon d ˈ ɹ æ ɡ ə n',
      'cat k ˈ æ t',
      'fox f ˈ ɑ k s',
      'rolls ɹ ˈ O l z',
      'gold ɡ ˈ O l d',
      'hello h ə l ˈ O',
      'world w ˈ ɜ ɹ l d',
      'you j ˈ u',
      'see s ˈ i',
      'a A',
    ].join('\n'),
  );
  write(KokoroFiles.lexiconGb, ['tavern t ˈ æ v ə n'].join('\n'));
  return dir;
}

/// A [KokoroSynth] that returns a fixed clip and records what it is asked.
class FakeKokoroSynth implements KokoroSynth {
  final jobs = <KokoroJob>[];
  int freed = 0;

  /// When set, requests wait for it.
  Completer<void>? gate;

  /// Reports this progress for each request: sentences done of the job.
  bool reportProgress = true;

  @override
  Future<KokoroAudio> synthesize(
    KokoroJob job, {
    required ClipCancel cancel,
    void Function(int done, int total)? onProgress,
  }) async {
    jobs.add(job);
    if (reportProgress) {
      for (var i = 0; i <= job.sentences.length; i++) {
        onProgress?.call(i, job.sentences.length);
      }
    }
    await gate?.future;
    return KokoroAudio(pcm: Uint8List(4800), sampleRate: 24000);
  }

  @override
  Future<void> free() async => freed++;
}

/// A [KokoroSynth] that makes 0.1 s of tone per sentence without an engine,
/// records its jobs, and can be held with [gate] to show progress, a stall
/// or a cancel.
class GatedKokoroSynth implements KokoroSynth {
  final jobs = <KokoroJob>[];

  /// The progress callback of the latest job, so a test can report more.
  void Function(int done, int total)? progress;
  final cancels = <ClipCancel>[];
  int freed = 0;

  /// While set, a job waits for it (after reporting [reportProgress]).
  Completer<void>? gate;

  /// Progress reported at the start of a job, as (done, total).
  final reportProgress = <(int, int)>[];

  /// Makes the next job throw this.
  Object? failWith;

  @override
  Future<KokoroAudio> synthesize(
    KokoroJob job, {
    required ClipCancel cancel,
    void Function(int done, int total)? onProgress,
  }) async {
    jobs.add(job);
    progress = onProgress;
    cancels.add(cancel);
    if (failWith case final error?) throw error;
    for (final (done, total) in reportProgress) {
      onProgress?.call(done, total);
    }
    final wait = gate;
    if (wait != null) {
      final stopped = Completer<void>();
      cancel.onCancel(stopped.complete);
      await Future.any([wait.future, stopped.future]);
      if (cancel.isCancelled) {
        throw const KokoroException(KokoroProblem.cancelled);
      }
    }
    final samples = 2400 * job.sentences.length;
    final pcm = Uint8List(samples * 2);
    final view = ByteData.sublistView(pcm);
    for (var i = 0; i < samples; i++) {
      view.setInt16(i * 2, i.isEven ? 8000 : -8000, Endian.little);
    }
    onProgress?.call(job.sentences.length, job.sentences.length);
    return KokoroAudio(pcm: pcm, sampleRate: 24000);
  }

  @override
  Future<void> free() async => freed++;
}
