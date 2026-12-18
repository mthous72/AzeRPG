/// Read-aloud through a player-configured speech server (#815).
library;

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../json_http.dart';
import 'clip_speech_engine.dart';
import 'speech_engine.dart';
import 'speech_server_errors.dart';
import 'speech_server_profile.dart';
import 'wav_clip.dart';

/// A [ClipSource] on an OpenAI-style `/audio/speech` endpoint, such as
/// Kokoro-FastAPI or Orpheus-FastAPI (#812).
///
/// - It asks for `wav` and checks the bytes that come back, because servers
///   differ: Orpheus ignores `model` and `response_format`, Kokoro answers
///   HTTP 400 for an unknown model or voice.
/// - The key, if any, is read for each request, sent only as a bearer token
///   to the profile's own address, and never kept, logged or put in an
///   error. Redirects are not followed, so a key cannot be passed on to
///   another host.
/// - Nothing is sent unless [_canUse] says the player confirmed the
///   destination.
/// - Neither the story text, the key nor a response body is logged. A
///   failed request leaves no clip: the engine caches only what this source
///   returns.
class SpeechServerClipSource implements CancellableClipSource {
  SpeechServerClipSource(
    this._client,
    this._profile,
    this._readKey,
    this._canUse, {
    this.synthesisTimeout = const Duration(minutes: 4),
    this.discoveryTimeout = const Duration(seconds: 20),
  });

  final http.Client _client;

  /// The saved profile, as it is now.
  final SpeechServerProfile? Function() _profile;
  final Future<String?> Function() _readKey;
  final bool Function() _canUse;

  /// Orpheus can take over three minutes for its first clip (#812).
  final Duration synthesisTimeout;
  final Duration discoveryTimeout;

  /// The most voices or models read from a discovery answer.
  static const _maxListed = 500;

  @override
  ClipProfile get profile {
    final current = _profile();
    return ClipProfile(
      id: 'speech-server',
      revision: 1,
      model: current?.model.trim() ?? '',
      voice: current?.voice.trim() ?? '',
      settings: {'destination': current?.destination ?? '', 'format': 'wav'},
      // Orpheus ignores `speed`, so the player applies it, and the clip
      // does not depend on it.
      playerSpeed: true,
    );
  }

  @override
  ClipFormat get format => ClipFormat.wav;

  /// The profile to use now, or a [SpeechServerException] saying why none.
  SpeechServerProfile _usable() {
    final current = _profile();
    if (current == null || !_canUse()) {
      throw const SpeechServerException(SpeechServerProblem.notConfirmed);
    }
    if (current.address.base == null) {
      throw const SpeechServerException(SpeechServerProblem.badUrl);
    }
    if (!current.isComplete) {
      throw const SpeechServerException(SpeechServerProblem.incomplete);
    }
    return current;
  }

  Future<Map<String, String>> _headers({bool json = false}) async {
    String? key;
    try {
      key = (await _readKey())?.trim();
    } catch (_) {
      key = null;
    }
    return {
      if (json) 'Content-Type': 'application/json',
      if (key != null && key.isNotEmpty) 'Authorization': 'Bearer $key',
    };
  }

  /// Sends one request without following redirects.
  Future<http.Response> _send(
    String method,
    Uri uri,
    Map<String, String> headers,
    String? body,
    Duration timeout, {
    Future<void>? abortTrigger,
  }) => sendSpeechServerRequest(() async {
    final request = http.AbortableRequest(
      method,
      uri,
      abortTrigger: abortTrigger,
    )..followRedirects = false;
    request.headers.addAll(headers);
    if (body != null) request.body = body;
    return http.Response.fromStream(await _client.send(request));
  }, timeout: timeout);

  @override
  Future<Uint8List> synthesize(ClipRequest request) => _synthesize(request);

  /// Closes the connection when [cancel] is cancelled (#816). A server may
  /// still finish a request it had already accepted.
  @override
  Future<Uint8List> synthesizeCancellable(
    ClipRequest request, {
    required ClipCancel cancel,
  }) {
    final abort = Completer<void>();
    cancel.onCancel(() {
      if (!abort.isCompleted) abort.complete();
    });
    return _synthesize(request, abortTrigger: abort.future);
  }

  Future<Uint8List> _synthesize(
    ClipRequest request, {
    Future<void>? abortTrigger,
  }) async {
    final current = _usable();
    final voice = request.voice.trim();
    final response = await _send(
      'POST',
      current.address.speechUri,
      await _headers(json: true),
      jsonEncode({
        'model': current.model.trim(),
        'input': request.text,
        'voice': voice.isEmpty ? current.voice.trim() : voice,
        'response_format': 'wav',
      }),
      synthesisTimeout,
      abortTrigger: abortTrigger,
    );
    final failure = SpeechServerException.forStatus(response.statusCode);
    if (failure != null) throw failure;
    return _checkedAudio(response);
  }

  /// The audio in [response], or the reason it is not audio. Servers
  /// answer HTTP 200 with a JSON error, with nothing, and with data that is
  /// not WAV.
  static Uint8List _checkedAudio(http.Response response) {
    final bytes = response.bodyBytes;
    if (bytes.isEmpty) {
      throw const SpeechServerException(SpeechServerProblem.emptyAudio);
    }
    final type = response.headers['content-type']?.toLowerCase() ?? '';
    var first = 0;
    while (first < bytes.length && bytes[first] <= 0x20) {
      first++;
    }
    final jsonLike =
        first < bytes.length &&
        (bytes[first] == 0x7B /* { */ || bytes[first] == 0x5B /* [ */ );
    if (type.contains('json') || jsonLike) {
      throw const SpeechServerException(SpeechServerProblem.errorBody);
    }
    try {
      validateClip(bytes, ClipFormat.wav);
    } on ClipValidationException {
      // Header only, or no sample frames: nothing to play.
      throw SpeechServerException(
        bytes.length <= 64
            ? SpeechServerProblem.emptyAudio
            : SpeechServerProblem.invalidAudio,
      );
    }
    return bytes;
  }

  /// The voices the server lists, if it lists any. Sends no story text.
  /// A server that answers in another way throws, and the player can still
  /// type a voice. Listing never marks a profile as working.
  @override
  Future<List<SpeechVoice>> voices() async {
    final current = _usable();
    final json = await _discover(current.address.voicesUri);
    final ids = <String>[];
    final list = json is Map
        ? (json['voices'] ?? json['data'])
        : json is List
        ? json
        : null;
    if (list is List) {
      for (final item in list.take(_maxListed)) {
        final id = item is String
            ? item
            : item is Map
            ? (item['id'] ?? item['voice_id'] ?? item['name'])
            : null;
        if (id is String && id.trim().isNotEmpty) ids.add(id.trim());
      }
    }
    return [for (final id in ids) (name: id, locale: '')];
  }

  /// The model IDs the server lists. Sends no story text.
  Future<List<String>> models() async {
    final current = _usable();
    final json = await _discover(current.address.modelsUri);
    final list = json is Map ? (json['data'] ?? json['models']) : json;
    final ids = <String>[];
    if (list is List) {
      for (final item in list.take(_maxListed)) {
        final id = item is String ? item : (item is Map ? item['id'] : null);
        if (id is String && id.trim().isNotEmpty) ids.add(id.trim());
      }
    }
    return ids;
  }

  Future<Object?> _discover(Uri uri) async {
    final response = await _send(
      'GET',
      uri,
      await _headers(),
      null,
      discoveryTimeout,
    );
    final failure = SpeechServerException.forStatus(response.statusCode);
    if (failure != null) throw failure;
    final json = tryDecodeJson(response.body);
    if (json == null) {
      throw const SpeechServerException(SpeechServerProblem.rejected);
    }
    return json;
  }
}
