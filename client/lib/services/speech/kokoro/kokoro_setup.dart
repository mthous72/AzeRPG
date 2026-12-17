/// What the settings and the speech service need of the on-device Kokoro
/// voice (#898), in one place: the installed files, whether this device may
/// have them, and the engine that reads with them.
// Private fields cannot be named parameters, so constructors assign them.
// ignore_for_file: prefer_initializing_formals
library;

import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

import '../../device_capacity.dart';
import '../clip_speech_engine.dart';
import '../speech_engine.dart' show speechPlatformSupported;
import 'kokoro_clip_source.dart';
import 'kokoro_engine.dart';
import 'kokoro_errors.dart';
import 'kokoro_voice_manifest.dart';
import 'kokoro_voice_store.dart';
import 'kokoro_worker.dart';

/// Starts a worker for the voice in a folder. A seam for tests.
typedef KokoroWorkerFactory = KokoroSynth Function(String folder, int threads);

KokoroSynth _realWorker(String folder, int threads) =>
    KokoroWorker(folder: folder, threads: threads);

/// A [KokoroSynth] that finds the installed voice's folder when it is first
/// asked, and starts a worker for it. The worker is made again when the
/// folder changes (the voice was removed and installed again).
class KokoroSynthHost implements KokoroSynth {
  KokoroSynthHost({
    required Future<String?> Function() folder,
    int? threads,
    KokoroWorkerFactory make = _realWorker,
  }) : _folder = folder,
       _threads = threads ?? (Platform.isAndroid ? 2 : 4),
       _make = make;

  final Future<String?> Function() _folder;
  final int _threads;
  final KokoroWorkerFactory _make;

  KokoroSynth? _worker;
  String? _workerFolder;

  @override
  Future<KokoroAudio> synthesize(
    KokoroJob job, {
    required ClipCancel cancel,
    void Function(int done, int total)? onProgress,
  }) async {
    final folder = await _folder();
    if (folder == null) {
      throw const KokoroException(KokoroProblem.notInstalled);
    }
    if (_worker == null || _workerFolder != folder) {
      await _worker?.free();
      _worker = _make(folder, _threads);
      _workerFolder = folder;
    }
    return _worker!.synthesize(job, cancel: cancel, onProgress: onProgress);
  }

  @override
  Future<void> free() async => _worker?.free();

  Future<void> dispose() async {
    final worker = _worker;
    _worker = null;
    if (worker is KokoroWorker) {
      await worker.dispose();
    } else {
      await worker?.free();
    }
  }
}

class KokoroSetup {
  KokoroSetup({
    required this.store,
    required DeviceCapacity capacity,
    required this.synth,
    bool? supported,
    ClipSpeechEngine Function(KokoroClipSource source)? makeEngine,
  }) : _capacity = capacity,
       _supported = supported ?? speechPlatformSupported,
       _makeEngine = makeEngine,
       source = KokoroClipSource(synth);

  final KokoroVoiceStore store;
  final KokoroSynth synth;
  final KokoroClipSource source;
  final DeviceCapacity _capacity;
  final bool _supported;
  final ClipSpeechEngine Function(KokoroClipSource source)? _makeEngine;

  ClipSpeechEngine? _engine;

  /// The engine that reads with the voice: made when first used, released
  /// by [dispose].
  ClipSpeechEngine engine() {
    final make = _makeEngine;
    if (make == null) {
      throw StateError('no engine factory');
    }
    return _engine ??= make(source);
  }

  /// Whether the voice is installed and may be used now.
  bool get installed => store.state is KokoroInstalled;

  /// Reads the disk, then the device: a device that cannot have the voice
  /// says why. An installed voice is left as it is.
  Future<void> refresh() async {
    await store.refresh();
    if (store.state is KokoroInstalled) return;
    final folder = await store.location();
    final reason = await KokoroAvailability(_capacity).check(
      supported: _supported && folder != null,
      folder: folder ?? '',
      downloadBytes: KokoroVoiceManifest.totalBytes,
    );
    if (reason != null) store.markUnavailable(reason);
  }

  /// Whether the connection is metered (mobile data).
  Future<bool> isMetered() => _capacity.isMetered();

  /// Frees the model, as when the play screen is closed.
  Future<void> free() async {
    try {
      await synth.free();
    } on Object catch (error) {
      debugPrint('kokoro: free failed: ${error.runtimeType}');
    }
  }

  Future<void> dispose() async {
    final engine = _engine;
    _engine = null;
    try {
      await engine?.dispose();
    } on Object {
      // Closing; nothing to report.
    }
    final host = synth;
    if (host is KokoroSynthHost) await host.dispose();
    store.dispose();
  }
}
