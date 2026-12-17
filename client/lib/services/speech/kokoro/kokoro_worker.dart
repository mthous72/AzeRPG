/// Runs the Kokoro engine off the app's main isolate (#898).
///
/// Making speech blocks for seconds, so it must not run where the screen
/// draws. [KokoroWorker] starts one isolate when the first request comes,
/// keeps the model loaded between requests, and ends the isolate (freeing
/// the model) after it has been idle for a while. One request runs at a
/// time.
///
/// Cancel cannot be a message: the isolate is busy and would not read it.
/// Each request carries the address of a native 32-bit flag; the worker
/// reads it while it works, and [KokoroWorker.synthesize] sets it when the
/// caller cancels.
library;

import 'dart:async';
import 'dart:ffi';
import 'dart:isolate';

import 'package:ffi/ffi.dart';
import 'package:flutter/foundation.dart';

import '../clip_speech_engine.dart' show ClipCancel;
import 'kokoro_engine.dart';
import 'kokoro_errors.dart';
import 'kokoro_runtime.dart';
import 'kokoro_sherpa_runtime.dart';

/// Makes speech. [KokoroWorker] is the real one; tests use an in-process
/// engine ([InProcessKokoroSynth]) or a fake.
abstract interface class KokoroSynth {
  /// Speech for [job]. Stops soon after [cancel] is cancelled, and throws a
  /// [KokoroException] ([KokoroProblem.cancelled]) then.
  Future<KokoroAudio> synthesize(
    KokoroJob job, {
    required ClipCancel cancel,
    void Function(int done, int total)? onProgress,
  });

  /// Releases the model now, and whatever holds it.
  Future<void> free();
}

/// [KokoroSynth] on an engine in the calling isolate. For tests.
class InProcessKokoroSynth implements KokoroSynth {
  InProcessKokoroSynth(this.engine);

  final KokoroEngine engine;

  @override
  Future<KokoroAudio> synthesize(
    KokoroJob job, {
    required ClipCancel cancel,
    void Function(int done, int total)? onProgress,
  }) => engine.synthesize(
    job,
    isCancelled: () => cancel.isCancelled,
    onProgress: onProgress,
  );

  @override
  Future<void> free() async => engine.free();
}

/// How long the model stays loaded with nothing to do.
const kokoroIdleTimeout = Duration(minutes: 3);

/// Makes the runtime inside the isolate. A top-level function.
typedef KokoroRuntimeFactory = KokoroRuntime Function();

class KokoroWorker implements KokoroSynth {
  KokoroWorker({
    required this.folder,
    this.threads = 2,
    this.idle = kokoroIdleTimeout,
    this.runtimeFactory = createSherpaRuntime,
  });

  /// The installed voice's folder.
  final String folder;
  final int threads;
  final Duration idle;
  final KokoroRuntimeFactory runtimeFactory;

  Isolate? _isolate;
  SendPort? _commands;
  ReceivePort? _events;
  Future<void>? _starting;
  Timer? _idleTimer;
  Future<void> _queue = Future.value();
  int _nextJob = 0;
  final _pending = <int, _Pending>{};
  bool _disposed = false;

  /// Whether the worker isolate is running.
  bool get isRunning => _isolate != null;

  Future<void> _start() => _starting ??= _spawn();

  Future<void> _spawn() async {
    final events = ReceivePort();
    final ready = Completer<SendPort>();
    events.listen((Object? message) {
      switch (message) {
        case SendPort port:
          if (!ready.isCompleted) ready.complete(port);
        case _Progress():
          _pending[message.job]?.onProgress?.call(message.done, message.total);
        case _Done():
          _finish(message.job, (pending) {
            final bytes = message.pcm.materialize().asUint8List();
            pending.result.complete(
              KokoroAudio(pcm: bytes, sampleRate: message.sampleRate),
            );
          });
        case _Failed():
          _finish(message.job, (pending) {
            pending.result.completeError(
              KokoroException(KokoroProblem.values.byName(message.problem)),
            );
          });
        case _Stopped():
          _stopWaiter?.complete();
        case List<Object?>() when message.length == 2:
          // An error the isolate did not catch: [message, stack].
          debugPrint('kokoro worker error');
          _lost();
        case null:
          // onExit.
          _lost();
      }
    });
    _events = events;
    try {
      _isolate = await Isolate.spawn(
        _workerMain,
        _Boot(events.sendPort, folder, threads, runtimeFactory),
        onExit: events.sendPort,
        onError: events.sendPort,
        errorsAreFatal: true,
      );
      _commands = await ready.future.timeout(const Duration(seconds: 30));
    } catch (_) {
      _lost();
      throw const KokoroException(KokoroProblem.loadFailed);
    }
  }

  void _finish(int job, void Function(_Pending pending) complete) {
    final pending = _pending.remove(job);
    if (pending != null && !pending.result.isCompleted) complete(pending);
  }

  /// The isolate ended: fail what was waiting, and start fresh next time.
  void _lost() {
    final pending = List.of(_pending.values);
    _pending.clear();
    for (final request in pending) {
      if (!request.result.isCompleted) {
        request.result.completeError(
          const KokoroException(KokoroProblem.loadFailed),
        );
      }
    }
    _events?.close();
    _events = null;
    _isolate = null;
    _commands = null;
    _starting = null;
  }

  /// Runs [task] when the ones before it are over.
  Future<T> _serial<T>(Future<T> Function() task) {
    final run = _queue.then((_) => task());
    _queue = run.then<void>((_) {}, onError: (_) {});
    return run;
  }

  @override
  Future<KokoroAudio> synthesize(
    KokoroJob job, {
    required ClipCancel cancel,
    void Function(int done, int total)? onProgress,
  }) {
    if (_disposed) {
      return Future.error(const KokoroException(KokoroProblem.cancelled));
    }
    // One request at a time: this one starts when the last one is over.
    return _serial(
      () => _synthesize(job, cancel: cancel, onProgress: onProgress),
    );
  }

  Future<KokoroAudio> _synthesize(
    KokoroJob job, {
    required ClipCancel cancel,
    void Function(int done, int total)? onProgress,
  }) async {
    if (cancel.isCancelled) {
      throw const KokoroException(KokoroProblem.cancelled);
    }
    _idleTimer?.cancel();
    await _start();
    final flag = calloc<Int32>();
    var live = true;
    final id = _nextJob++;
    final pending = _Pending(onProgress);
    _pending[id] = pending;
    // The flag is freed below; a cancel that comes later must not touch it.
    cancel.onCancel(() {
      if (live) flag.value = 1;
    });
    try {
      _commands!.send(_Request(id, job.sentences, job.speaker, flag.address));
      return await pending.result.future;
    } finally {
      // Only now: the worker reads the flag until it has answered.
      live = false;
      calloc.free(flag);
      _armIdle();
    }
  }

  void _armIdle() {
    _idleTimer?.cancel();
    if (_disposed || _isolate == null) return;
    _idleTimer = Timer(idle, () => unawaited(free()));
  }

  /// Ends the isolate once the requests before it are over, freeing the
  /// model. The worker starts again on the next request.
  @override
  Future<void> free() {
    _idleTimer?.cancel();
    return _serial(_freeNow);
  }

  Completer<void>? _stopWaiter;

  Future<void> _freeNow() async {
    final commands = _commands;
    if (commands == null) return;
    final stopped = _stopWaiter = Completer<void>();
    commands.send(const _Free());
    await stopped.future.timeout(const Duration(seconds: 5), onTimeout: () {});
    _stopWaiter = null;
    _isolate?.kill(priority: Isolate.immediate);
    _lost();
  }

  /// Ends the worker for good.
  Future<void> dispose() async {
    _disposed = true;
    await free();
  }
}

class _Pending {
  _Pending(this.onProgress);

  final void Function(int done, int total)? onProgress;
  final result = Completer<KokoroAudio>();
}

// -- Messages ----------------------------------------------------------------

class _Boot {
  const _Boot(this.events, this.folder, this.threads, this.runtimeFactory);

  final SendPort events;
  final String folder;
  final int threads;
  final KokoroRuntimeFactory runtimeFactory;
}

class _Request {
  const _Request(this.job, this.sentences, this.speaker, this.cancelAddress);

  final int job;
  final List<String> sentences;
  final int speaker;
  final int cancelAddress;
}

class _Free {
  const _Free();
}

class _Progress {
  const _Progress(this.job, this.done, this.total);

  final int job;
  final int done;
  final int total;
}

class _Done {
  const _Done(this.job, this.pcm, this.sampleRate);

  final int job;
  final TransferableTypedData pcm;
  final int sampleRate;
}

class _Failed {
  const _Failed(this.job, this.problem);

  final int job;
  final String problem;
}

class _Stopped {
  const _Stopped();
}

// -- The isolate ---------------------------------------------------------------

Future<void> _workerMain(_Boot boot) async {
  final commands = ReceivePort();
  final engine = KokoroEngine(
    runtime: boot.runtimeFactory(),
    folder: boot.folder,
    threads: boot.threads,
  );
  boot.events.send(commands.sendPort);
  await for (final message in commands) {
    switch (message) {
      case _Request():
        final flag = Pointer<Int32>.fromAddress(message.cancelAddress);
        try {
          final audio = await engine.synthesize(
            KokoroJob(sentences: message.sentences, speaker: message.speaker),
            isCancelled: () => flag.value != 0,
            onProgress: (done, total) =>
                boot.events.send(_Progress(message.job, done, total)),
          );
          boot.events.send(
            _Done(
              message.job,
              TransferableTypedData.fromList([audio.pcm]),
              audio.sampleRate,
            ),
          );
        } on KokoroException catch (error) {
          boot.events.send(_Failed(message.job, error.problem.name));
        } catch (_) {
          boot.events.send(_Failed(message.job, KokoroProblem.noAudio.name));
        }
      case _Free():
        engine.free();
        boot.events.send(const _Stopped());
        commands.close();
    }
  }
}
