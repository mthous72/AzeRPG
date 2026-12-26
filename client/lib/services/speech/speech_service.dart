import 'dart:async';
import 'dart:ui' show AppLifecycleState;

import 'package:flutter/foundation.dart';

import '../../engine/engine.dart' show SpeakerCast;
import '../settings/read_aloud_settings_store.dart';
import 'campaign_voices.dart';
import 'cloud_voice_access.dart';
import 'cloud_voice_provider.dart';
import 'clip_speech_engine.dart';
import 'kokoro/kokoro_clip_source.dart';
import 'kokoro/kokoro_setup.dart';
import 'speech_engine.dart';
import 'speech_server_access.dart';
import 'speech_server_clip_source.dart';
import 'speech_pieces.dart';
import 'speech_text.dart';
import 'voice_assignment.dart';

/// Reads narration aloud in a device voice (#769): one passage at a time,
/// in pieces the engine accepts, with the voice and speed of
/// [ReadAloudSettingsStore].
///
/// Its state never waits on the engine alone. A piece ends at the first of:
/// the engine reporting its end, the engine reporting an error (which ends
/// the passage), or a safety timeout well past how long the piece should
/// take. [stop] resets the state at once, and anything the engine reports
/// for a stopped passage is ignored.
///
/// A [PreparingSpeechEngine] (returned clips, #813) prepares each piece
/// before its audio begins, so its timing differs: preparation has its own
/// limit, [prepareTimeout], whose end fails the passage instead of moving
/// on, and the safety timeout starts only once the engine reports that the
/// audio began, from the clip's length when it is known ([clipTimeout]).
///
/// With cloud voices (#770), each passage is read by the device engine or by
/// the cloud engine of the chosen provider. A cloud provider that has no
/// key or no confirmation reads with the device engine. A cloud failure ends
/// the passage and is kept as [problem], which offers [useDeviceVoice].
///
/// The player's own speech server (#815) works the same way, with three
/// differences: it is used only when [SpeechServerAccess.canUse] (chosen,
/// complete and confirmed), so Read new replies aloud never sends text to
/// an unconfirmed server; its passages are cut into sentences, one request
/// each; and a machine with no device voice can still read with it.
///
/// The on-device Kokoro voice (#898) is used when chosen and installed,
/// and otherwise the device voice reads, silently. It makes each piece of
/// up to [kokoroPieceChars] characters on this device before it plays, so
/// the wait shows progress ([preparingProgress]). Its timeout is a stall
/// watchdog ([kokoroStall]): the passage fails when no progress arrives for
/// that long, counting only the time the app is in the foreground.
class SpeechService extends ChangeNotifier {
  SpeechService({
    required this._engine,
    required this._settings,
    this.cloud,
    this.cloudEngineFor,
    this.server,
    this.serverEngine,
    this.serverSource,
    this.kokoro,
    this._supported = true,
    Duration Function(String text, double speed)? timeoutFor,
    this.staleDone = const Duration(milliseconds: 250),
    this.prepareTimeout = const Duration(minutes: 2),
    this.serverPrepareTimeout = const Duration(minutes: 5),
    this.kokoroStall = const Duration(seconds: 90),
  }) : _timeoutFor = timeoutFor ?? safetyTimeout {
    _wire(_engine);
    _autoRead = _settings.autoRead;
    _settings.addListener(_settingsChanged);
  }

  /// A reported end this soon after a piece started belongs to a piece
  /// stopped before it: Windows can report an end late (#769).
  final Duration staleDone;

  /// How long a [PreparingSpeechEngine] may take to begin a piece's audio
  /// before the passage fails (#813).
  final Duration prepareTimeout;

  /// How long the speech server may take to begin a sentence's audio
  /// (#815): Orpheus took 218 seconds for its first clip (#812).
  final Duration serverPrepareTimeout;

  /// How long the on-device voice may go without progress, in foreground
  /// time, before the passage fails (#898).
  final Duration kokoroStall;

  /// The longest first piece sent to the speech server (#816): the first
  /// request is short, so playback starts sooner.
  static const serverFirstChars = 160;

  /// The on-device voice (#898); null where it is not offered.
  final KokoroSetup? kokoro;

  /// Whether the speech server may be used (#815); null where it is not
  /// offered.
  final SpeechServerAccess? server;

  /// The engine of the speech server. The same engine each time.
  final PreparingSpeechEngine Function()? serverEngine;

  /// The speech server's source, for listing its voices and models.
  final SpeechServerClipSource? serverSource;

  /// Whether a cloud voice may be used (#770); null for device voices only.
  final CloudVoiceAccess? cloud;

  /// The engine of a cloud provider. The same engine for the same provider
  /// each time.
  final PreparingSpeechEngine Function(CloudVoiceProvider)? cloudEngineFor;

  final SpeechEngine _engine;
  final ReadAloudSettingsStore _settings;
  final bool _supported;
  final Duration Function(String text, double speed) _timeoutFor;

  /// How long a piece may take before it is treated as finished: twice the
  /// time at 150 words a minute times [speed], plus five seconds.
  static Duration safetyTimeout(String text, double speed) {
    final words = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
    final seconds = words / (150 * speed) * 60;
    return Duration(milliseconds: (seconds * 2000).round() + 5000);
  }

  /// How long a clip of [length] may play before it is treated as finished
  /// (#813): one and a half times its length, plus five seconds.
  static Duration clipTimeout(Duration length) =>
      length * 1.5 + const Duration(seconds: 5);

  Future<bool>? _ready;
  bool _available = false;
  List<SpeechVoice> _voices = const [];
  String? _playingKey;
  List<String> _pieces = const [];

  /// The voice of each piece, when the passage has a voice for each (#772).
  List<SpeechVoice?>? _pieceVoices;
  SpeechVoices? _voicesOfPassage;
  SpeechVoice? _lastVoice;
  bool _voiceSet = false;
  int _next = 0;
  int _generation = 0;
  Timer? _timer;
  bool _disposed = false;
  bool _wasAuto = false;
  bool _autoRead = false;
  bool _serverUsable = false;
  final Stopwatch _sinceSpeak = Stopwatch();

  /// With a [PreparingSpeechEngine]: whether the current piece's audio has
  /// begun.
  bool _started = false;

  /// Whether a piece of the passage has begun to play. A wait after that is
  /// buffering (#816).
  bool _playedAny = false;

  /// The engine reading the current passage, once chosen.
  SpeechEngine? _active;
  CloudVoiceProvider? _activeCloud;

  /// Whether the passage is read by the speech server.
  bool _activeServer = false;

  /// Whether the passage is read by the on-device voice (#898).
  bool _activeKokoro = false;
  bool _foreground = true;
  ({int done, int total})? _progress;
  String? _notice;
  final _wired = Set<SpeechEngine>.identity();
  String _narration = '';
  String? _campaignId;
  SpeechProblem? _problem;
  int _problemId = 0;

  bool get _preparing => _active is PreparingSpeechEngine;

  /// Sends [engine]'s events here while it is the active engine.
  void _wire(SpeechEngine engine) {
    if (!_wired.add(engine)) return;
    bool mine() => identical(engine, _active);
    engine.onDone = () {
      if (mine()) _pieceDone();
    };
    engine.onError = (message) {
      if (mine()) _pieceFailed(message);
    };
    if (engine case final PreparingSpeechEngine preparing) {
      preparing.onStarted = (length) {
        if (mine()) _pieceStarted(length);
      };
    }
    if (engine case final ClipSpeechEngine clips) {
      clips.onProgress = (done, total) {
        if (mine()) _progressed(done, total);
      };
    }
  }

  /// Sentences made and the total, while the on-device voice prepares a
  /// piece of the passage being read; null otherwise (#898).
  ({int done, int total})? get preparingProgress =>
      _activeKokoro && _playingKey != null && !_started ? _progress : null;

  /// Whether the on-device voice is preparing a piece of the passage being
  /// read (#898).
  bool get preparingKokoro => _activeKokoro && _playingKey != null && !_started;

  /// Whether the on-device voice is chosen and installed.
  bool get kokoroUsable =>
      kokoro != null && _settings.kokoroSelected && kokoro!.installed;

  /// A message for the player that belongs to no passage, shown once
  /// (#898: the voice may have stopped the app last time).
  String? get notice => _notice;

  void setNotice(String message) {
    _notice = message;
    if (!_disposed) notifyListeners();
  }

  void clearNotice() {
    if (_notice == null) return;
    _notice = null;
    if (!_disposed) notifyListeners();
  }

  /// Tells the service whether the app is in the foreground. The stall
  /// watchdog counts foreground time only: on Android the work freezes in
  /// the background and resumes with nothing lost (#898).
  void appLifecycleChanged(AppLifecycleState state) {
    final foreground = state == AppLifecycleState.resumed;
    if (foreground == _foreground) return;
    _foreground = foreground;
    if (!(_activeKokoro && _playingKey != null && !_started)) return;
    if (foreground) {
      _armStall(_generation);
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  void _progressed(int done, int total) {
    if (_playingKey == null) return;
    _progress = (done: done, total: total);
    notifyListeners();
    _armStall(_generation);
  }

  /// Starts (or restarts) the stall watchdog for the current piece.
  void _armStall(int generation) {
    _timer?.cancel();
    _timer = null;
    if (!_foreground || _disposed) return;
    _timer = Timer(kokoroStall, () {
      if (generation != _generation) return;
      unawaited(_active?.stop().catchError((Object _) {}));
      _pieceFailed(
        'the on-device voice made no progress',
        shown: 'The Kokoro voice stopped responding.',
      );
    });
  }

  /// Frees the on-device model, as when the play screen is closed (#898).
  Future<void> releaseKokoro() async => kokoro?.free();

  /// The passage being read while its audio has not begun (a cloud voice is
  /// loading), otherwise null.
  String? get loadingKey =>
      _playingKey != null && _preparing && !_started ? _playingKey : null;

  /// The passage being read while it waits for its next clip after audio
  /// has already played (#816), otherwise null. [loadingKey] is the same
  /// wait before the first audio.
  String? get bufferingKey => _playedAny ? loadingKey : null;

  /// The last cloud voice failure, not yet dismissed (#770).
  SpeechProblem? get problem => _problem;

  /// Dismisses [problem].
  void clearProblem() {
    if (_problem == null) return;
    _problem = null;
    if (!_disposed) notifyListeners();
  }

  /// The voices of [provider], for the settings. Throws a
  /// [SpeechFailure] when they cannot be read.
  Future<List<SpeechVoice>> cloudVoicesFor(CloudVoiceProvider provider) async {
    final make = cloudEngineFor;
    if (make == null) return const [];
    return make(provider).voices();
  }

  /// Reads what [problem] left unread once with the device voice, and
  /// leaves the voice provider as it is (#770). A passage that failed
  /// partway is read from the piece that failed, not from its start (#816).
  Future<void> useDeviceVoice([SpeechProblem? problem]) async {
    final failed = problem ?? _problem;
    if (failed == null) return;
    _problem = null;
    final partway = failed.resumeAt > 0 && failed.remainder.isNotEmpty;
    await _play(
      failed.passageKey,
      partway ? failed.remainder : failed.narration,
      auto: failed.auto,
      campaignId: failed.campaignId,
      forceDevice: true,
      // The remainder has lost the tags that tell the speakers apart.
      voices: partway ? null : failed.voices,
    );
  }

  /// Tries the piece that failed again, and reads on from it (#816). The
  /// pieces before it are not read again. The player chooses this; nothing
  /// retries a request by itself.
  Future<void> retry([SpeechProblem? problem]) async {
    final failed = problem ?? _problem;
    if (failed == null) return;
    _problem = null;
    await _play(
      failed.passageKey,
      failed.narration,
      auto: failed.auto,
      campaignId: failed.campaignId,
      voices: failed.voices,
      startAt: failed.resumeAt,
    );
  }

  /// Whether the device can read aloud. False until [ensureReady] finds an
  /// engine with at least one voice.
  bool get available => _available;

  /// Whether something can read a passage now: a device voice, or the
  /// speech server (#815). The settings do not wait for this.
  bool get canRead => _available || (server?.canUse ?? false) || kokoroUsable;

  /// Whether the speech server is offered on this device.
  bool get serverOffered => server != null && serverEngine != null;

  /// The voices the speech server lists (#815). Throws a [SpeechFailure]
  /// when it cannot be asked. Sends no story text.
  Future<List<SpeechVoice>> serverVoices() async =>
      serverSource?.voices() ?? const [];

  /// The models the speech server lists (#815).
  Future<List<String>> serverModels() async =>
      serverSource?.models() ?? const [];

  /// The engine's voices, as [ensureReady] found them.
  List<SpeechVoice> get voices => _voices;

  /// The passage being read, as given to [play]. Null when none is.
  String? get playingKey => _playingKey;

  /// Starts the engine and reads its voices, once. Never fails: an engine
  /// that is missing or fails to start leaves [available] false.
  Future<bool> ensureReady() => _ready ??= _start();

  Future<bool> _start() async {
    if (!_supported) return false;
    try {
      if (!await _engine.init()) return false;
      _voices = await _engine.voices();
      _available = _voices.isNotEmpty;
    } catch (error) {
      debugPrint('read aloud unavailable: $error');
      _available = false;
    }
    if (!_disposed) notifyListeners();
    return _available;
  }

  /// Reads [narration] aloud as the passage [key], stopping any other. Does
  /// nothing when read-aloud is unavailable or the text has no words.
  /// [campaignId] scopes the clips of a [PreparingSpeechEngine] (#813).
  ///
  /// With [voices] (#772), the narrator and each NPC are read in their own
  /// voice. Without it the passage is read in one voice, as before.
  Future<void> play(
    String key,
    String narration, {
    String? campaignId,
    SpeechVoices? voices,
  }) => _play(
    key,
    narration,
    auto: false,
    campaignId: campaignId,
    voices: voices,
  );

  /// Reads a new reply because **Read new replies aloud** is on.
  Future<void> playAuto(
    String key,
    String narration, {
    String? campaignId,
    SpeechVoices? voices,
  }) =>
      _play(key, narration, auto: true, campaignId: campaignId, voices: voices);

  Future<void> _play(
    String key,
    String narration, {
    required bool auto,
    String? campaignId,
    bool forceDevice = false,
    SpeechVoices? voices,
    ({SpeechVoice? voice})? asVoice,
    int startAt = 0,
  }) async {
    final deviceReady = await ensureReady();
    if (_disposed) return;
    // The speech server needs no device voice (#815).
    final serverWanted =
        !forceDevice &&
        server != null &&
        serverEngine != null &&
        _settings.serverSelected;
    final kokoroWanted = !forceDevice && !serverWanted && kokoroUsable;
    if (!deviceReady &&
        !(serverWanted && (server?.canUse ?? false)) &&
        !kokoroWanted) {
      return;
    }
    final text = speechText(narration);
    var pieces = speechChunks(text);
    if (pieces.isEmpty) return;
    await _halt();
    final generation = ++_generation;
    // Nothing an engine reports counts until this passage's engine is chosen.
    _active = null;
    _activeCloud = null;
    _activeServer = false;
    _activeKokoro = false;
    _progress = null;
    _playedAny = false;
    _playingKey = key;
    _wasAuto = auto;
    _pieces = pieces;
    _next = 0;
    _narration = narration;
    _campaignId = campaignId;
    _voicesOfPassage = voices;
    _pieceVoices = null;
    _problem = null;
    notifyListeners();
    SpeechEngine? engine;
    CloudVoiceProvider? provider;
    var useServer = false;
    var useKokoro = false;
    // Only a confirmed server is used; otherwise the device voice reads, or
    // nothing does, and nothing is sent (#815).
    if (serverWanted && (server?.canUse ?? false)) {
      engine = serverEngine!();
      useServer = true;
      pieces = speechSentences(text);
    }
    if (!useServer && kokoroWanted && kokoro != null) {
      engine = kokoro!.engine();
      useKokoro = true;
      pieces = speechChunks(text, max: kokoroPieceChars);
    }
    final chosen = _settings.provider;
    final access = cloud;
    final make = cloudEngineFor;
    if (!useServer &&
        !useKokoro &&
        !forceDevice &&
        chosen != null &&
        access != null &&
        make != null) {
      var allowed = false;
      try {
        allowed = await access.canUse(chosen);
      } catch (error) {
        debugPrint('read aloud: cloud voice check failed: $error');
      }
      if (generation != _generation) return;
      if (allowed) {
        engine = make(chosen);
        provider = chosen;
      }
    }
    if (engine == null) {
      if (!deviceReady) {
        _finish();
        return;
      }
      engine = _engine;
    }
    // The voice every piece is read in, as before per-speaker voices. The
    // speech server's voice is in its profile.
    final base = asVoice != null
        ? asVoice.voice
        : _baseVoice(
            provider: provider,
            useServer: useServer,
            useKokoro: useKokoro,
          );
    List<SpeechVoice?>? pieceVoices;
    if (voices != null && !voices.cast.isEmpty) {
      try {
        final voiced = await _voicedPieces(
          narration,
          voices,
          base: base,
          provider: provider,
          useServer: useServer,
          useKokoro: useKokoro,
        );
        if (generation != _generation) return;
        if (voiced.isNotEmpty) {
          pieces = [for (final piece in voiced) piece.text];
          pieceVoices = [for (final piece in voiced) piece.voice];
        }
      } catch (error) {
        // A voice that cannot be chosen never stops the reading.
        debugPrint('read aloud: story voices not applied: $error');
      }
    }
    if (useServer) {
      // The first request is short, so playback starts sooner (#816).
      final cut = splitFirstPiece(pieces.first, max: serverFirstChars);
      if (cut.length > 1) {
        pieces = [...cut, ...pieces.skip(1)];
        if (pieceVoices != null) {
          pieceVoices = [pieceVoices.first, ...pieceVoices];
        }
      }
    }
    // Resuming at the piece that failed (#816).
    final first = startAt.clamp(0, pieces.length - 1);
    _pieces = pieces;
    _next = first;
    _pieceVoices = pieceVoices;
    _voiceSet = pieceVoices != null;
    _lastVoice = pieceVoices?.first;
    _wire(engine);
    _active = engine;
    _activeCloud = provider;
    _activeServer = useServer;
    _activeKokoro = useKokoro;
    try {
      await engine.setVoice(pieceVoices != null ? pieceVoices.first : base);
      await engine.setSpeed(_settings.speed);
    } catch (error) {
      debugPrint('read aloud settings not applied: $error');
    }
    if (generation != _generation) return;
    if (engine case final PreparingSpeechEngine preparing) {
      try {
        await preparing.beginPassage(
          campaignId: campaignId,
          pieces: pieces,
          voices: pieceVoices,
          startAt: first,
        );
      } catch (error) {
        debugPrint('read aloud passage not prepared: $error');
      }
      if (generation != _generation) return;
    }
    await _speakNext(generation);
  }

  /// The saved voice when the engine still offers it, otherwise null (the
  /// engine's default).
  SpeechVoice? _voiceToUse() {
    final saved = _settings.voice;
    return saved != null && _voices.contains(saved) ? saved : null;
  }

  /// The voice chosen for [provider]; Gemini has a default, ElevenLabs none.
  SpeechVoice? _cloudVoiceToUse(CloudVoiceProvider provider) {
    final saved = _settings.cloudVoice(provider);
    if (saved != null && saved.isNotEmpty) return (name: saved, locale: '');
    return provider == CloudVoiceProvider.gemini
        ? (name: CloudVoiceProvider.geminiVoices.first, locale: '')
        : null;
  }

  /// The passage's pieces, each with the voice of its speaker (#772). The
  /// voices come from [assignVoices] on the voices of the provider in use.
  /// The narrator keeps the player's single voice setting (or the engine's
  /// default when there is none), so a passage with no NPC line, or a player
  /// who never chooses a story voice, hears what they did before.
  Future<List<({String text, SpeechVoice? voice})>> _voicedPieces(
    String narration,
    SpeechVoices voices, {
    required SpeechVoice? base,
    required CloudVoiceProvider? provider,
    required bool useServer,
    required bool useKokoro,
  }) async {
    final voicePieces = speechPieces(
      narration,
      voices.cast,
      max: useKokoro ? kokoroPieceChars : null,
      sentences: useServer,
    );
    final choices = await _resolveVoices(
      voices,
      base: base,
      provider: provider,
      useServer: useServer,
      useKokoro: useKokoro,
    );
    return [
      for (final piece in voicePieces)
        (
          text: piece.text,
          voice: piece.speaker == narratorVoiceKey
              ? choices.narrator
              : choices.assignment.npcs[piece.speaker] ?? choices.narrator,
        ),
    ];
  }

  /// The voices to choose from and the picks for [voices] on the provider
  /// given by [provider], [useServer] and [useKokoro].
  Future<StoryVoiceChoices> _resolveVoices(
    SpeechVoices voices, {
    required SpeechVoice? base,
    required CloudVoiceProvider? provider,
    required bool useServer,
    required bool useKokoro,
  }) async {
    final providerId = useServer
        ? 'server'
        : useKokoro
        ? 'kokoro'
        : provider?.id ?? 'device';
    var available = <SpeechVoice>[];
    VoiceGroup? group;
    var narratorDefault = base;
    if (useServer) {
      available = await _cachedVoices('server', serverVoices);
      final profile = _settings.speechServer;
      if (profile != null && profile.voice.trim().isNotEmpty) {
        narratorDefault = (name: profile.voice.trim(), locale: '');
      }
    } else if (useKokoro) {
      available = [
        for (final voice in kokoroEnglishVoices)
          (name: voice.name, locale: voice.locale),
      ];
      group = kokoroVoiceGroup;
    } else if (provider == CloudVoiceProvider.gemini) {
      available = [
        for (final name in CloudVoiceProvider.geminiVoices)
          (name: name, locale: ''),
      ];
    } else if (provider != null) {
      available = await _cachedVoices(
        providerId,
        () => cloudVoicesFor(provider),
      );
    } else {
      available = offeredVoices(_voices, voices.language, base);
      group = localeVoiceGroup;
    }
    final overrides = voices.overrides.overridesFor(providerId);
    final castIds = [for (final s in voices.cast.speakers) s.characterId];
    final assignment = assignVoices(
      available: available,
      narratorDefault: narratorDefault,
      castIds: castIds,
      overrides: overrides,
      groupOf: group,
    );
    final narrator =
        overrides[narratorVoiceKey] != null || narratorDefault != null
        ? assignment.narrator
        : null;
    return StoryVoiceChoices(
      providerId: providerId,
      available: available,
      assignment: assignment,
      narrator: narrator,
    );
  }

  /// The voices on offer for [voices]'s speakers with the provider that
  /// would read now, and the automatic picks (#772). For the settings: it
  /// follows the same checks as reading, and sends no story text.
  Future<StoryVoiceChoices> storyVoiceChoices(SpeechVoices voices) async {
    await ensureReady();
    final useServer =
        server != null &&
        serverEngine != null &&
        _settings.serverSelected &&
        (server?.canUse ?? false);
    final useKokoro = !useServer && kokoroUsable;
    CloudVoiceProvider? provider;
    final chosen = _settings.provider;
    final access = cloud;
    if (!useServer &&
        !useKokoro &&
        chosen != null &&
        access != null &&
        cloudEngineFor != null) {
      try {
        if (await access.canUse(chosen)) provider = chosen;
      } catch (error) {
        debugPrint('read aloud: cloud voice check failed: $error');
      }
    }
    return _resolveVoices(
      voices,
      base: _baseVoice(
        provider: provider,
        useServer: useServer,
        useKokoro: useKokoro,
      ),
      provider: provider,
      useServer: useServer,
      useKokoro: useKokoro,
    );
  }

  /// The voice the passage is read in with no per-speaker voices.
  SpeechVoice? _baseVoice({
    required CloudVoiceProvider? provider,
    required bool useServer,
    required bool useKokoro,
  }) => useServer
      ? null
      : useKokoro
      ? (name: _settings.kokoroVoice, locale: '')
      : provider == null
      ? _voiceToUse()
      : _cloudVoiceToUse(provider);

  final _voiceLists = <String, List<SpeechVoice>>{};

  /// A provider's voices, kept for the life of the service; a failure gives
  /// none (the saved voice then reads everyone) and is not kept.
  Future<List<SpeechVoice>> _cachedVoices(
    String id,
    Future<List<SpeechVoice>> Function() load,
  ) async {
    final known = _voiceLists[id];
    if (known != null) return known;
    try {
      final loaded = await load();
      if (loaded.isNotEmpty) _voiceLists[id] = loaded;
      return loaded;
    } catch (error) {
      debugPrint('read aloud: voice list unavailable: ${error.runtimeType}');
      return const [];
    }
  }

  Future<void> _speakNext(int generation) async {
    if (generation != _generation || _disposed) return;
    if (_next >= _pieces.length) {
      _finish();
      return;
    }
    final at = _next++;
    final piece = _pieces[at];
    if (_pieceVoices case final voices?) {
      final voice = voices[at];
      if (!_voiceSet || voice != _lastVoice) {
        try {
          await _active?.setVoice(voice);
        } catch (error) {
          // The piece is read in the engine's current voice.
          debugPrint('read aloud: voice not applied: $error');
        }
        _lastVoice = voice;
        _voiceSet = true;
        if (generation != _generation || _disposed) return;
      }
    }
    _timer?.cancel();
    if (_preparing) {
      // The safety timeout starts when the audio does (_pieceStarted); a
      // piece that never starts fails the passage rather than being skipped.
      _started = false;
      _progress = null;
      notifyListeners();
      if (_activeKokoro) {
        _armStall(generation);
      } else {
        _timer = Timer(
          _activeServer ? serverPrepareTimeout : prepareTimeout,
          () {
            if (generation != _generation) return;
            unawaited(_active?.stop().catchError((Object _) {}));
            _pieceFailed(
              'the clip was not ready in time',
              shown: 'The voice took too long to start.',
            );
          },
        );
      }
    } else {
      _startSafetyTimer(generation, _timeoutFor(piece, _settings.speed));
    }
    _sinceSpeak
      ..reset()
      ..start();
    try {
      await _active?.speak(piece);
    } catch (error) {
      if (generation == _generation) {
        _pieceFailed(
          '$error',
          shown: error is SpeechFailure ? error.userMessage : null,
        );
      }
    }
  }

  void _startSafetyTimer(int generation, Duration timeout) {
    _timer?.cancel();
    _timer = Timer(timeout, () {
      if (generation != _generation) return;
      debugPrint('read aloud: no end reported, moving on');
      unawaited(_active?.stop().catchError((Object _) {}));
      unawaited(_speakNext(generation));
    });
  }

  void _pieceStarted(Duration? length) {
    if (_playingKey == null || _started) return;
    _started = true;
    _playedAny = true;
    notifyListeners();
    final piece = _pieces.isEmpty ? '' : _pieces[_next - 1];
    _startSafetyTimer(
      _generation,
      length == null
          ? _timeoutFor(piece, _settings.speed)
          : clipTimeout(length),
    );
  }

  void _pieceDone() {
    if (_playingKey == null) return;
    if (_preparing) {
      // The engine drops ends of stopped clips; an end before the audio
      // began is not this piece's.
      if (!_started) return;
      _started = false;
    } else if (_sinceSpeak.elapsed < staleDone) {
      return;
    }
    unawaited(_speakNext(_generation));
  }

  void _pieceFailed(String message, {String? shown}) {
    final key = _playingKey;
    if (key == null) return;
    debugPrint('read aloud failed: $message');
    if (_activeCloud != null || _activeServer || _activeKokoro) {
      // The piece that failed was the last one started (#816).
      final at = (_next - 1).clamp(0, _pieces.length);
      _problem = (
        id: ++_problemId,
        message: shown ?? message,
        passageKey: key,
        narration: _narration,
        campaignId: _campaignId,
        auto: _wasAuto,
        voices: _voicesOfPassage,
        resumeAt: at,
        remainder: _pieces.skip(at).join(' '),
      );
    }
    _generation++;
    _finish();
  }

  void _finish() {
    _timer?.cancel();
    _timer = null;
    _pieces = const [];
    _started = false;
    _progress = null;
    if (_playingKey == null) return;
    _playingKey = null;
    if (!_disposed) notifyListeners();
  }

  /// Stops reading. Safe to call when nothing is read.
  Future<void> stop() async {
    if (_playingKey == null) return;
    await _halt();
  }

  Future<void> _halt() async {
    _generation++;
    final was = _playingKey;
    _finish();
    if (was == null) return;
    final engine = _active;
    _active = null;
    try {
      await engine?.stop();
    } catch (error) {
      debugPrint('read aloud: stop failed: $error');
    }
  }

  /// Reads [sample] with the current settings, as **Try it** does.
  Future<void> preview(String sample) => play('preview', sample);

  /// Reads [sample] in this device's voice, whatever is chosen (#1166).
  /// [key] is `preview` followed by a suffix.
  Future<void> previewDevice(String key, String sample) =>
      _play(key, sample, auto: false, forceDevice: true);

  /// Reads [sample] in [voice] (null for the engine's default) of the
  /// provider that reads now, as **Try it** does for one story voice
  /// (#772). [key] names the passage, `preview` followed by a suffix.
  Future<void> previewVoice(String key, String sample, SpeechVoice? voice) =>
      _play(key, sample, auto: false, asVoice: (voice: voice));

  void _settingsChanged() {
    // Turning Read new replies aloud off stops what is read.
    final was = _autoRead;
    _autoRead = _settings.autoRead;
    if (was && !_autoRead && _playingKey != null) unawaited(stop());
    // Whether the speech server can read decides if the play screen offers
    // read-aloud when no device voice exists (#815).
    final canUse = server?.canUse ?? false;
    if (canUse != _serverUsable) {
      _serverUsable = canUse;
      if (!_disposed) notifyListeners();
    }
  }

  /// Whether the passage being read was started by Read new replies aloud.
  @visibleForTesting
  bool get playingAuto => _playingKey != null && _wasAuto;

  @override
  void dispose() {
    _disposed = true;
    _settings.removeListener(_settingsChanged);
    _generation++;
    _timer?.cancel();
    if (_playingKey != null) {
      unawaited(_active?.stop().catchError((Object _) {}));
    }
    for (final engine in _wired) {
      engine.onDone = null;
      engine.onError = null;
      if (engine case final PreparingSpeechEngine preparing) {
        preparing.onStarted = null;
      }
      if (engine case final ClipSpeechEngine clips) clips.onProgress = null;
    }
    super.dispose();
  }
}

/// A cloud voice failure, with what **Use device voice** needs to read the
/// passage again (#770).
typedef SpeechProblem = ({
  int id,
  String message,
  String passageKey,
  String narration,
  String? campaignId,
  bool auto,
  SpeechVoices? voices,

  /// The index of the piece that failed (#816): **Retry** reads on from it.
  int resumeAt,

  /// What was not read, from that piece on, as plain text: what **Use device
  /// voice** reads.
  String remainder,
});

/// The voices a story's speakers can take with the provider that reads now,
/// and the automatic picks among them (#772).
class StoryVoiceChoices {
  const StoryVoiceChoices({
    required this.providerId,
    required this.available,
    required this.assignment,
    required this.narrator,
  });

  /// `device`, `gemini`, `elevenlabs`, `server` or `kokoro`.
  final String providerId;

  /// The voices a speaker can be given.
  final List<SpeechVoice> available;

  final VoiceAssignment assignment;

  /// The narrator's voice as reading uses it: null for the engine's default
  /// when the player chose none.
  final SpeechVoice? narrator;

  /// The voice [speaker] (`narrator` or a character ID) reads in now.
  SpeechVoice? voiceOf(String speaker) => speaker == narratorVoiceKey
      ? narrator
      : assignment.npcs[speaker] ?? narrator;
}

/// What a passage needs to be read in several voices (#772): the story's
/// speakers as the prompt tagged them, the voices the player chose, and the
/// app's language for filtering device voices.
class SpeechVoices {
  const SpeechVoices({
    required this.cast,
    this.overrides = const CampaignVoices(),
    this.language = 'en',
  });

  final SpeakerCast cast;
  final CampaignVoices overrides;
  final String language;
}
