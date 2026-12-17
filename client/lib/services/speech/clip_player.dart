import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path/path.dart' as p;

import 'wav_clip.dart';

/// A clip made ready by [AudioClipPlayer]: its ID, which every later
/// callback about it carries, and its length as the decoder reports it
/// (null when it does not).
typedef PreparedClip = ({int clip, Duration? duration});

/// Why a clip could not be prepared or played.
class ClipPlaybackException implements Exception {
  const ClipPlaybackException(this.message);

  final String message;

  @override
  String toString() => 'ClipPlaybackException: $message';
}

/// Plays one audio clip at a time (#813). Tests use a fake.
///
/// Preparing and playing are separate steps with separate signals:
/// [prepareFile] or [prepareBytes] completes once the clip is decoded and
/// ready, and [onCompleted] reports the end of its playback. Each prepare
/// gives a new clip ID; [onCompleted] and [onError] name the clip they are
/// about, so a caller can ignore one from a clip it has moved on from.
abstract interface class AudioClipPlayer {
  /// Loads the clip in the file at [path], replacing any other. Throws a
  /// [ClipPlaybackException] when it cannot be decoded.
  Future<PreparedClip> prepareFile(String path);

  /// Loads a clip of [format] from [bytes], replacing any other.
  Future<PreparedClip> prepareBytes(Uint8List bytes, ClipFormat format);

  /// Starts the prepared clip. Returns once it has started.
  Future<void> play();

  /// Stops at once. Nothing more is reported for the clip that played.
  Future<void> stop();

  /// Sets the playback speed of clips, 1.0 being normal (#770). It applies
  /// to the clip prepared next and the one prepared now.
  Future<void> setSpeed(double multiplier);

  set onCompleted(void Function(int clip)? callback);

  set onError(void Function(int clip, String message)? callback);

  Future<void> dispose();
}

/// [AudioClipPlayer] on `just_audio` (ADR-020): ExoPlayer on Android, the
/// WinRT media player on Windows through `just_audio_windows`.
///
/// A clip is always played from a file; bytes are written to a scratch
/// file first. `just_audio`'s byte sources run through a local HTTP proxy
/// that Android refuses without cleartext settings.
///
/// Loading gives up after [prepareTimeout]: on Windows a file that is not
/// audio never finishes loading and never fails (found for #813).
class JustAudioClipPlayer implements AudioClipPlayer {
  JustAudioClipPlayer({
    AudioPlayer Function()? create,
    Directory? scratch,
    this.prepareTimeout = const Duration(seconds: 15),
  }) : _create = create ?? AudioPlayer.new,
       _scratchDir = scratch ?? Directory.systemTemp;

  /// How long loading a clip may take.
  final Duration prepareTimeout;

  final AudioPlayer Function() _create;
  final Directory _scratchDir;
  AudioPlayer? _player;
  final List<StreamSubscription<Object?>> _subscriptions = [];
  void Function(int clip)? _onCompleted;
  void Function(int clip, String message)? _onError;
  int _clip = 0;
  bool _active = false;
  File? _scratch;
  int _scratchCount = 0;
  double _speed = 1.0;

  @override
  set onCompleted(void Function(int clip)? callback) => _onCompleted = callback;

  @override
  set onError(void Function(int clip, String message)? callback) =>
      _onError = callback;

  AudioPlayer get _audio => _player ??= _start();

  AudioPlayer _start() {
    final player = _create();
    _subscriptions
      ..add(
        player.processingStateStream.listen((state) {
          // The state is read again when the event arrives: an end queued
          // before a stop or a new clip is then no longer the state.
          if (state != ProcessingState.completed ||
              !_active ||
              player.processingState != ProcessingState.completed) {
            return;
          }
          _active = false;
          final clip = _clip;
          unawaited(player.stop().catchError((Object _) {}));
          _onCompleted?.call(clip);
        }),
      )
      ..add(
        player.playbackEventStream.listen(
          null,
          onError: (Object error, StackTrace _) {
            if (!_active) return;
            _active = false;
            _onError?.call(_clip, '$error');
          },
        ),
      );
    return player;
  }

  @override
  Future<PreparedClip> prepareFile(String path) async {
    final clip = ++_clip;
    _active = false;
    final player = _audio;
    try {
      final duration = await player.setFilePath(path).timeout(prepareTimeout);
      // A new source can reset the speed; set it again (#770).
      if (_speed != 1.0) {
        try {
          await player.setSpeed(_speed);
        } catch (error) {
          debugPrint('clip player: speed not set: $error');
        }
      }
      return (clip: clip, duration: duration);
    } on TimeoutException {
      unawaited(player.stop().catchError((Object _) {}));
      throw const ClipPlaybackException('the clip did not load in time');
    } catch (error) {
      throw ClipPlaybackException('the clip could not be loaded: $error');
    }
  }

  @override
  Future<PreparedClip> prepareBytes(Uint8List bytes, ClipFormat format) async {
    await _deleteScratch();
    final file = File(
      p.join(
        _scratchDir.path,
        'azerpg-clip-$pid-${_scratchCount++}.${format.extension}',
      ),
    );
    try {
      await file.writeAsBytes(bytes, flush: true);
    } catch (error) {
      throw ClipPlaybackException('the clip could not be written: $error');
    }
    _scratch = file;
    return prepareFile(file.path);
  }

  @override
  Future<void> play() async {
    final player = _audio;
    _active = true;
    final clip = _clip;
    // play() completes only when playback pauses or stops, so it is not
    // awaited; its failure is the clip's error.
    unawaited(
      player.play().catchError((Object error) {
        if (!_active || clip != _clip) return;
        _active = false;
        _onError?.call(clip, '$error');
      }),
    );
  }

  @override
  Future<void> setSpeed(double multiplier) async {
    _speed = multiplier;
    final player = _player;
    if (player == null) return;
    try {
      await player.setSpeed(multiplier);
    } catch (error) {
      debugPrint('clip player: speed not set: $error');
    }
  }

  @override
  Future<void> stop() async {
    _active = false;
    _clip++;
    final player = _player;
    if (player == null) return;
    try {
      await player.stop();
    } catch (error) {
      debugPrint('clip player: stop failed: $error');
    }
  }

  Future<void> _deleteScratch() async {
    final file = _scratch;
    _scratch = null;
    if (file == null) return;
    try {
      if (await file.exists()) await file.delete();
    } catch (error) {
      debugPrint('clip player: scratch file kept: $error');
    }
  }

  @override
  Future<void> dispose() async {
    _active = false;
    _onCompleted = null;
    _onError = null;
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    _subscriptions.clear();
    final player = _player;
    _player = null;
    if (player != null) await player.dispose();
    await _deleteScratch();
  }
}
