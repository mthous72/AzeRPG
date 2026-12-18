/// Read-aloud in returned audio clips (#813): a [SpeechEngine] that gets a
/// clip for each piece from a [ClipSource], keeps it in a [ClipCache] and
/// plays it with an [AudioClipPlayer].
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

import 'clip_cache.dart';
import 'clip_player.dart';
import 'speech_engine.dart';
import 'wav_clip.dart';

/// What a [ClipSource] speaks with. Its [revision] changes whenever
/// anything in the profile that changes the sound does, so older clips are
/// misses. Never holds a secret.
@immutable
class ClipProfile {
  const ClipProfile({
    required this.id,
    required this.revision,
    required this.model,
    required this.voice,
    this.settings = const {},
    this.playerSpeed = false,
  });

  final String id;
  final int revision;
  final String model;

  /// The voice used when the player has chosen none.
  final String voice;

  /// Synthesis settings, as JSON values.
  final Map<String, Object?> settings;

  /// Whether the player applies the speed (#770): the clip does not depend
  /// on it, so it is left out of the cache key.
  final bool playerSpeed;
}

/// One clip to make: the [text], in [voice], at [speed] times normal.
typedef ClipRequest = ({
  String text,
  String voice,
  double speed,
  ClipFormat format,
});

/// Makes clips: a speech provider (#815) or cloud voices (#770). Tests use
/// fixture WAVs.
abstract interface class ClipSource {
  ClipProfile get profile;

  /// The format of the clips [synthesize] returns.
  ClipFormat get format;

  /// The voices offered. Empty when there are none.
  Future<List<SpeechVoice>> voices();

  /// The clip's bytes. Throws when there are none.
  Future<Uint8List> synthesize(ClipRequest request);
}

/// A request to stop work on a clip (#898). [ClipSpeechEngine] cancels it
/// when the player stops, or moves on to another piece.
class ClipCancel {
  bool _cancelled = false;
  final _listeners = <VoidCallback>[];

  bool get isCancelled => _cancelled;

  /// Asks the work to stop. Calls each listener once. Safe to call twice.
  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    final listeners = List.of(_listeners);
    _listeners.clear();
    for (final listener in listeners) {
      listener();
    }
  }

  /// Calls [listener] when cancelled, or at once if it already is.
  void onCancel(VoidCallback listener) {
    if (_cancelled) {
      listener();
    } else {
      _listeners.add(listener);
    }
  }
}

/// A [ClipSource] that takes long enough to show progress and to stop (the
/// on-device voice, #898). When the source is one, [ClipSpeechEngine] passes
/// a [ClipCancel] and reports the progress.
abstract interface class ProgressiveClipSource implements ClipSource {
  /// Like [ClipSource.synthesize], but calls [onProgress] with the sentences
  /// done and the total, and stops soon after [cancel] is cancelled. A
  /// cancelled request throws and returns nothing.
  Future<Uint8List> synthesizeWithProgress(
    ClipRequest request, {
    required ClipCancel cancel,
    void Function(int done, int total)? onProgress,
  });
}

/// A [ClipSource] whose request can be stopped on the network (#816): the
/// connection is closed when [cancel] is cancelled, so the server stops
/// work it has not finished where it allows that. A server may still finish
/// a request it already accepted.
abstract interface class CancellableClipSource implements ClipSource {
  /// Like [ClipSource.synthesize]. A cancelled request throws and returns
  /// nothing.
  Future<Uint8List> synthesizeCancellable(
    ClipRequest request, {
    required ClipCancel cancel,
  });
}

/// A clip being fetched, shared by the piece that waits for it and the
/// prefetch that started it (#816).
class _Fetch {
  _Fetch(this.cancel, this.result);

  final ClipCancel cancel;
  final Future<({ValidClip clip, CachedClip? kept})> result;
}

/// [PreparingSpeechEngine] on returned clips (#813).
///
/// For each piece: the cached clip, or else a new one from [ClipSource],
/// checked with [validateClip] and cached; then it is decoded and played.
/// A clip that cannot be kept in the cache is played from its bytes, so a
/// full or broken cache does not stop speech. A clip that fails to decode
/// is removed from the cache and the passage fails: nothing is skipped.
///
/// With [prefetchAhead] (#816), the clip of the next piece is requested as
/// soon as the current one begins to play, so the next sentence is usually
/// ready when this one ends. At most one clip is ahead. A request is never
/// made twice for a piece: the next piece waits for the one in flight. A
/// prefetch that fails is not retried: its error waits until its piece is
/// reached, so the current clip finishes first. [stop] and a new passage
/// cancel and discard whatever is in flight.
class ClipSpeechEngine implements PreparingSpeechEngine {
  ClipSpeechEngine({
    required this._source,
    required this._cache,
    required this._player,
    this.freshPreviews = false,
    this.prefetchAhead = false,
  }) {
    _player.onCompleted = _clipCompleted;
    _player.onError = _clipFailed;
  }

  final ClipSource _source;
  final ClipCache _cache;
  final AudioClipPlayer _player;

  /// Whether a passage with no campaign (**Try it**) drops its cached clips
  /// first, so it asks the server again. A preview that replays a saved clip
  /// says nothing about the server (#815).
  final bool freshPreviews;

  /// Whether the next piece's clip is requested while this one plays
  /// (#816). Not for a [ProgressiveClipSource]: it shares this device's
  /// processor with playback.
  final bool prefetchAhead;

  VoidCallback? _onDone;
  void Function(String message)? _onError;
  void Function(Duration? length)? _onStarted;
  void Function(int done, int total)? _onProgress;

  /// The clip being made by a [ProgressiveClipSource], to stop it.
  ClipCancel? _work;

  SpeechVoice? _voice;
  double _speed = 1.0;
  String? _campaignId;
  List<String> _pieces = const [];
  List<String> _rawPieces = const [];

  /// Clips being fetched or fetched ahead, by the digest of their key.
  final _fetches = <String, _Fetch>{};

  /// Raised by every [beginPassage] and [stop]; a prefetch for an older
  /// value is dropped.
  int _passage = 0;

  /// The voice of each piece of the passage, when it has a voice for each
  /// (#772); null when the whole passage is read in one voice.
  List<SpeechVoice?>? _pieceVoices;
  List<String> _passageClips = const [];
  int _nextPiece = 0;

  /// Raised by every [speak] and [stop]; work for an older value is
  /// dropped.
  int _session = 0;

  /// The clip being played for the current session, once it plays.
  int? _clip;
  String? _pinned;

  @override
  set onDone(VoidCallback? callback) => _onDone = callback;

  @override
  set onError(void Function(String message)? callback) => _onError = callback;

  @override
  set onStarted(void Function(Duration? length)? callback) =>
      _onStarted = callback;

  /// Called with the sentences done and the total while a
  /// [ProgressiveClipSource] makes a clip (#898).
  set onProgress(void Function(int done, int total)? callback) =>
      _onProgress = callback;

  @override
  Future<bool> init() async => true;

  @override
  Future<List<SpeechVoice>> voices() => _source.voices();

  @override
  Future<void> setVoice(SpeechVoice? voice) async => _voice = voice;

  @override
  Future<void> setSpeed(double multiplier) async => _speed = multiplier;

  ClipKey _keyFor(String text) => _keyWith(text, _voice);

  ClipKey _keyWith(String text, SpeechVoice? voice) {
    final profile = _source.profile;
    return ClipKey(
      campaignId: _campaignId,
      text: text,
      profileId: profile.id,
      profileRevision: profile.revision,
      model: profile.model,
      voice: voice?.name ?? profile.voice,
      settings: {
        ...profile.settings,
        if (!profile.playerSpeed) 'speed': _speed,
      },
      format: _source.format,
    );
  }

  @override
  Future<void> beginPassage({
    required String? campaignId,
    required List<String> pieces,
    List<SpeechVoice?>? voices,
    int startAt = 0,
  }) async {
    assert(voices == null || voices.length == pieces.length);
    _cancelFetches();
    _campaignId = campaignId;
    _rawPieces = List.of(pieces);
    _pieces = [for (final piece in pieces) normalizeSpokenText(piece)];
    _pieceVoices = voices;
    _nextPiece = startAt.clamp(0, pieces.length);
    final keys = [
      for (var i = 0; i < pieces.length; i++)
        _keyWith(pieces[i], voices == null ? _voice : voices[i]).digest,
    ];
    if (freshPreviews && campaignId == null) {
      for (final digest in keys) {
        await _cache.removeDigest(digest);
      }
    }
    _passageClips = keys;
    // The passage as a whole, with the same scope as its clips.
    // With a voice for each piece, the voices are part of the passage's
    // identity, so a changed choice never replays an old manifest (#772).
    final passage = _keyFor(
      voices == null
          ? _pieces.join('\n')
          : '${_pieces.join('\n')}\u0000${[for (final v in voices) v?.name ?? ''].join('|')}',
    ).digest;
    final known = await _cache.manifest(passage);
    if (known != null && known.length == keys.length) {
      _passageClips = known;
    } else {
      await _cache.putManifest(campaignId, passage, keys);
    }
  }

  @override
  Future<void> speak(String text) async {
    final session = ++_session;
    _abandon();
    _release();
    final key = _keyFor(text);
    // The passage's own clip for this piece, from its manifest.
    var digest = key.digest;
    final spoken = normalizeSpokenText(text);
    final voices = _pieceVoices;
    for (var i = _nextPiece; i < _pieces.length; i++) {
      // The same text in another voice is another piece (#772).
      if (_pieces[i] == spoken &&
          (voices == null || voices[i]?.name == _voice?.name)) {
        digest = _passageClips[i];
        _nextPiece = i + 1;
        break;
      }
    }
    unawaited(_prepare(session, key, digest));
  }

  bool _current(int session) => session == _session;

  Future<void> _prepare(int session, ClipKey key, String digest) async {
    String? cachedAs;
    try {
      final cached = await _cache.lookupDigest(digest);
      if (!_current(session)) return;
      PreparedClip prepared;
      Duration length;
      if (cached != null) {
        cachedAs = digest;
        _pin(digest);
        prepared = await _player.prepareFile(cached.path);
        length = cached.duration;
      } else {
        final source = _source;
        final ValidClip clip;
        final CachedClip? kept;
        if (source is ProgressiveClipSource) {
          final request = (
            text: key.text,
            voice: key.voice,
            speed: _speed,
            format: _source.format,
          );
          final Uint8List bytes;
          final cancel = _work = ClipCancel();
          try {
            bytes = await source.synthesizeWithProgress(
              request,
              cancel: cancel,
              onProgress: (done, total) {
                if (_current(session)) _onProgress?.call(done, total);
              },
            );
          } finally {
            if (identical(_work, cancel)) _work = null;
          }
          clip = validateClip(bytes, _source.format);
          kept = await _cache.put(key, clip);
        } else {
          // The clip may already be on its way, fetched ahead (#816).
          final fetch = _fetchFor(key);
          final fetched = await fetch.result;
          if (identical(_fetches[key.digest], fetch)) {
            _fetches.remove(key.digest);
          }
          clip = fetched.clip;
          kept = fetched.kept;
        }
        if (!_current(session)) return;
        if (kept != null) {
          cachedAs = key.digest;
          _pin(key.digest);
          prepared = await _player.prepareFile(kept.path);
        } else {
          prepared = await _player.prepareBytes(clip.bytes, clip.format);
        }
        length = clip.duration;
      }
      if (!_current(session)) return;
      _clip = prepared.clip;
      if (_source.profile.playerSpeed) await _player.setSpeed(_speed);
      await _player.play();
      if (!_current(session)) return;
      _onStarted?.call(length);
      _prefetchNext();
    } catch (error) {
      if (error is ClipPlaybackException && cachedAs != null) {
        // A clip that does not decode is not played again from the cache.
        unawaited(_cache.removeDigest(cachedAs));
      }
      if (!_current(session)) return;
      _end();
      debugPrint('clip failed: ${error.runtimeType}');
      _onError?.call(
        error is SpeechFailure
            ? error.userMessage
            : 'The voice returned audio that could not be played.',
      );
    }
  }

  /// The fetch of [key]'s clip: the one in flight, or a new one. Never
  /// starts a second request for the same clip (#816).
  _Fetch _fetchFor(ClipKey key) {
    final known = _fetches[key.digest];
    if (known != null) return known;
    final cancel = ClipCancel();
    final request = (
      text: key.text,
      voice: key.voice,
      speed: _speed,
      format: _source.format,
    );
    final fetch = _Fetch(cancel, _download(key, request, cancel));
    // An error is raised where the piece is reached, not here.
    fetch.result.ignore();
    _fetches[key.digest] = fetch;
    return fetch;
  }

  Future<({ValidClip clip, CachedClip? kept})> _download(
    ClipKey key,
    ClipRequest request,
    ClipCancel cancel,
  ) async {
    final source = _source;
    final bytes = source is CancellableClipSource
        ? await source.synthesizeCancellable(request, cancel: cancel)
        : await source.synthesize(request);
    final clip = validateClip(bytes, _source.format);
    return (clip: clip, kept: await _cache.put(key, clip));
  }

  /// Starts the clip of the next piece, once the current one plays (#816).
  void _prefetchNext() {
    if (!prefetchAhead || _source is ProgressiveClipSource) return;
    final at = _nextPiece;
    if (at >= _rawPieces.length) return;
    unawaited(_prefetch(_passage, at));
  }

  Future<void> _prefetch(int passage, int at) async {
    try {
      final voice = _pieceVoices == null ? _voice : _pieceVoices![at];
      final key = _keyWith(_rawPieces[at], voice);
      if (_fetches.containsKey(key.digest)) return;
      if (await _cache.lookupDigest(_passageClips[at]) != null) return;
      if (passage != _passage || _fetches.containsKey(key.digest)) return;
      _fetchFor(key);
    } catch (error) {
      debugPrint('clip prefetch skipped: ${error.runtimeType}');
    }
  }

  /// Cancels every fetch and drops what they returned.
  void _cancelFetches() {
    _passage++;
    final fetches = List.of(_fetches.values);
    _fetches.clear();
    for (final fetch in fetches) {
      fetch.cancel.cancel();
    }
  }

  void _pin(String digest) {
    _release();
    _cache.pin(digest);
    _pinned = digest;
  }

  void _release() {
    final pinned = _pinned;
    _pinned = null;
    if (pinned != null) _cache.unpin(pinned);
  }

  void _end() {
    _session++;
    _clip = null;
    _abandon();
    _release();
  }

  /// Stops the clip being made, if any (#898).
  void _abandon() {
    final work = _work;
    _work = null;
    work?.cancel();
  }

  void _clipCompleted(int clip) {
    if (clip != _clip) return;
    _end();
    _onDone?.call();
  }

  void _clipFailed(int clip, String message) {
    if (clip != _clip) return;
    _end();
    debugPrint('clip playback failed: $message');
    _onError?.call('The voice returned audio that could not be played.');
  }

  @override
  Future<void> stop() async {
    _cancelFetches();
    _end();
    await _player.stop();
  }

  /// Releases the player.
  Future<void> dispose() async {
    _cancelFetches();
    _end();
    _onDone = null;
    _onError = null;
    _onStarted = null;
    _onProgress = null;
    await _player.dispose();
  }
}
