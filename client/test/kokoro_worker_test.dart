// The Kokoro worker isolate (#898): a real isolate with a fake runtime. It
// proves the parts a fake cannot: audio and progress crossing the isolate
// boundary, a cancel reaching a busy worker through shared memory, requests
// one at a time, and the isolate ending when idle.
import 'dart:io';

import 'package:azerpg_client/services/speech/clip_speech_engine.dart';
import 'package:azerpg_client/services/speech/kokoro/kokoro_engine.dart';
import 'package:azerpg_client/services/speech/kokoro/kokoro_errors.dart';
import 'package:azerpg_client/services/speech/kokoro/kokoro_runtime.dart';
import 'package:azerpg_client/services/speech/kokoro/kokoro_worker.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_kokoro.dart';

KokoroRuntime _quickRuntime() => FakeKokoroRuntime();

void main() {
  late Directory folder;
  late KokoroWorker worker;

  KokoroWorker build({
    KokoroRuntimeFactory factory = slowFakeRuntime,
    Duration idle = kokoroIdleTimeout,
  }) => worker = KokoroWorker(
    folder: folder.path,
    runtimeFactory: factory,
    idle: idle,
  );

  const job = KokoroJob(
    sentences: ['Hello world.', 'You see the door.', 'Gold.'],
    speaker: 3,
  );

  setUp(() => folder = kokoroTestFolder());

  tearDown(() async {
    await worker.dispose();
    folder.deleteSync(recursive: true);
  });

  test('makes audio in another isolate and reports progress', () async {
    build(factory: _quickRuntime);
    final seen = <(int, int)>[];
    final audio = await worker.synthesize(
      job,
      cancel: ClipCancel(),
      onProgress: (done, total) => seen.add((done, total)),
    );
    expect(worker.isRunning, isTrue);
    expect(audio.sampleRate, 24000);
    expect(audio.pcm, isNotEmpty);
    expect(audio.pcm.length.isEven, isTrue);
    expect(seen, [(0, 3), (1, 3), (2, 3), (3, 3)]);
  });

  test('requests run one at a time, in order', () async {
    build(factory: _quickRuntime);
    final order = <int>[];
    final first = worker.synthesize(
      job,
      cancel: ClipCancel(),
      onProgress: (d, t) {
        if (d == 0) order.add(1);
      },
    );
    final second = worker.synthesize(
      job,
      cancel: ClipCancel(),
      onProgress: (d, t) {
        if (d == 0) order.add(2);
      },
    );
    await Future.wait([first, second]);
    expect(order, [1, 2]);
  });

  test(
    'a cancel reaches a busy worker and stops it between sentences',
    () async {
      build(); // 300 ms a sentence
      final cancel = ClipCancel();
      final watch = Stopwatch()..start();
      final result = worker.synthesize(
        job,
        cancel: cancel,
        onProgress: (done, total) {
          if (done == 1) cancel.cancel();
        },
      );
      await expectLater(
        result,
        throwsA(
          isA<KokoroException>().having(
            (e) => e.problem,
            'problem',
            KokoroProblem.cancelled,
          ),
        ),
      );
      // Three sentences would take 900 ms; the cancel came after the first.
      expect(watch.elapsedMilliseconds, lessThan(800));
    },
  );

  test('a cancel in the middle of a sentence stops it early', () async {
    build(); // 300 ms a sentence, stopped in 5 ms steps
    final cancel = ClipCancel();
    final watch = Stopwatch()..start();
    final result = worker.synthesize(
      const KokoroJob(sentences: ['Hello world.'], speaker: 3),
      cancel: cancel,
      onProgress: (done, total) {
        // Progress 0 is sent before the sentence starts.
        if (done == 0) {
          Future<void>.delayed(const Duration(milliseconds: 60), cancel.cancel);
        }
      },
    );
    await expectLater(result, throwsA(isA<KokoroException>()));
    expect(watch.elapsedMilliseconds, lessThan(280));
  });

  test('a request already cancelled never reaches the worker', () async {
    build(factory: _quickRuntime);
    final cancel = ClipCancel()..cancel();
    await expectLater(
      worker.synthesize(job, cancel: cancel),
      throwsA(isA<KokoroException>()),
    );
    expect(worker.isRunning, isFalse);
  });

  test('a cancel after the work is over does nothing', () async {
    build(factory: _quickRuntime);
    final cancel = ClipCancel();
    await worker.synthesize(job, cancel: cancel);
    cancel.cancel(); // must not write to freed memory
    final again = await worker.synthesize(job, cancel: ClipCancel());
    expect(again.pcm, isNotEmpty);
  });

  test('a failure in the worker comes back as a problem', () async {
    build(factory: _quickRuntime);
    File('${folder.path}${Platform.pathSeparator}${KokoroFiles.lexiconUs}')
        .deleteSync();
    await expectLater(
      worker.synthesize(job, cancel: ClipCancel()),
      throwsA(
        isA<KokoroException>().having(
          (e) => e.problem,
          'problem',
          KokoroProblem.loadFailed,
        ),
      ),
    );
  });

  test(
    'the isolate ends when idle and starts again for the next request',
    () async {
      build(factory: _quickRuntime, idle: const Duration(milliseconds: 150));
      await worker.synthesize(job, cancel: ClipCancel());
      expect(worker.isRunning, isTrue);
      await Future<void>.delayed(const Duration(milliseconds: 600));
      expect(worker.isRunning, isFalse);
      final again = await worker.synthesize(job, cancel: ClipCancel());
      expect(again.pcm, isNotEmpty);
      expect(worker.isRunning, isTrue);
    },
  );

  test('free ends the isolate at once, and dispose refuses new work', () async {
    build(factory: _quickRuntime);
    await worker.synthesize(job, cancel: ClipCancel());
    await worker.free();
    expect(worker.isRunning, isFalse);
    await worker.dispose();
    await expectLater(
      worker.synthesize(job, cancel: ClipCancel()),
      throwsA(isA<KokoroException>()),
    );
  });
}
