import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:azerpg_client/services/speech/clip_cache.dart';
import 'package:azerpg_client/services/speech/clip_player.dart';
import 'package:azerpg_client/services/speech/clip_speech_engine.dart';
import 'package:azerpg_client/services/speech/speech_engine.dart';
import 'package:azerpg_client/services/speech/wav_clip.dart';

import 'wav_fixtures.dart';

/// A clip player that records what it is asked to do (#813). The test ends
/// a clip with [complete] or fails it with [fail], naming any clip ID, so
/// it can send a late event for a clip already left behind.
class FakeClipPlayer implements AudioClipPlayer {
  FakeClipPlayer({this.decodes = true});

  /// Whether prepared clips decode.
  bool decodes;

  /// Every file prepared, in order; bytes prepared show as `<bytes>`.
  final prepared = <String>[];
  int plays = 0;
  int stops = 0;

  /// Every speed passed to [setSpeed], in order.
  final speeds = <double>[];
  bool disposed = false;
  int _clip = 0;

  /// The ID of the last clip prepared.
  int get lastClip => _clip;

  void Function(int clip)? _onCompleted;
  void Function(int clip, String message)? _onError;

  /// When set, preparing waits for it.
  Completer<void>? prepareGate;

  @override
  set onCompleted(void Function(int clip)? callback) => _onCompleted = callback;

  @override
  set onError(void Function(int clip, String message)? callback) =>
      _onError = callback;

  /// Reports the end of clip [clip], the last one by default.
  void complete([int? clip]) => _onCompleted?.call(clip ?? _clip);

  /// Reports a playback failure of clip [clip], the last one by default.
  void fail([int? clip]) => _onError?.call(clip ?? _clip, 'boom');

  Future<PreparedClip> _prepare(String what) async {
    final clip = ++_clip;
    prepared.add(what);
    await prepareGate?.future;
    if (!decodes) throw const ClipPlaybackException('not audio');
    return (clip: clip, duration: null);
  }

  @override
  Future<PreparedClip> prepareFile(String path) => _prepare(path);

  @override
  Future<PreparedClip> prepareBytes(Uint8List bytes, ClipFormat format) =>
      _prepare('<bytes>');

  @override
  Future<void> play() async => plays++;

  @override
  Future<void> stop() async => stops++;

  @override
  Future<void> setSpeed(double multiplier) async => speeds.add(multiplier);

  @override
  Future<void> dispose() async => disposed = true;
}

/// A clip source that returns fixture WAVs and counts its requests. A test
/// can hold a request with [gate], or make the next one fail.
class FixtureClipSource implements ClipSource {
  FixtureClipSource({Uint8List Function(String text)? clipFor})
    : _clipFor = clipFor ?? ((_) => kokoroWav());

  final Uint8List Function(String text) _clipFor;

  /// Every request, in order.
  final requests = <ClipRequest>[];

  /// When set, requests wait for it.
  Completer<void>? gate;

  /// Gates for the next requests, one each, taken in order.
  final gates = <Completer<void>>[];

  Object? failWith;

  @override
  ClipProfile profile = const ClipProfile(
    id: 'kokoro',
    revision: 1,
    model: 'kokoro-82m',
    voice: 'af_heart',
  );

  @override
  ClipFormat get format => ClipFormat.wav;

  @override
  Future<List<SpeechVoice>> voices() async => const [
    (name: 'af_heart', locale: 'en-US'),
    (name: 'bm_george', locale: 'en-GB'),
  ];

  @override
  Future<Uint8List> synthesize(ClipRequest request) async {
    requests.add(request);
    final wait = gates.isNotEmpty ? gates.removeAt(0) : gate;
    await wait?.future;
    if (failWith case final error?) throw error;
    return _clipFor(request.text);
  }
}

/// A file system in memory for [ClipCache] (#813). A test can hold writes
/// with [writeGate], fail renames or writes, or cap the space.
class MemoryClipFiles implements ClipFiles {
  final files = <String, Uint8List>{};
  final dirs = <String>{};

  /// When set, every write waits for it before storing anything.
  Completer<void>? writeGate;
  bool failWrites = false;
  bool failRenames = false;

  /// The most bytes the disk holds; a write past it fails.
  int? capacity;

  String _n(String path) => path.replaceAll('\\', '/');

  int get used => files.values.fold(0, (sum, f) => sum + f.length);

  @override
  Future<void> createDirectory(String path) async => dirs.add(_n(path));

  @override
  Future<void> writeBytes(String path, List<int> bytes) async {
    await writeGate?.future;
    if (failWrites) throw StateError('disk refused');
    final cap = capacity;
    if (cap != null &&
        used - (files[_n(path)]?.length ?? 0) + bytes.length > cap) {
      throw StateError('disk full');
    }
    files[_n(path)] = Uint8List.fromList(bytes);
  }

  @override
  Future<void> rename(String from, String to) async {
    if (failRenames) throw StateError('rename refused');
    final bytes = files.remove(_n(from));
    if (bytes == null) throw StateError('no file $from');
    files[_n(to)] = bytes;
  }

  @override
  Future<void> delete(String path) async => files.remove(_n(path));

  @override
  Future<void> deleteDirectory(String path) async {
    final prefix = '${_n(path)}/';
    files.removeWhere((key, _) => key.startsWith(prefix));
    dirs.removeWhere((key) => key == _n(path) || key.startsWith(prefix));
  }

  @override
  Future<int?> length(String path) async => files[_n(path)]?.length;

  @override
  Future<String?> readString(String path) async {
    final bytes = files[_n(path)];
    return bytes == null ? null : utf8.decode(bytes);
  }

  @override
  Future<List<String>> listFiles(String path) async {
    final prefix = '${_n(path)}/';
    return [
      for (final key in files.keys)
        if (key.startsWith(prefix)) key,
    ];
  }

  /// The files whose path contains [part].
  Iterable<String> named(String part) =>
      files.keys.where((key) => key.contains(part));
}
