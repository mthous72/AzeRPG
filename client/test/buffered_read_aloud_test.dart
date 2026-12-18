// Buffered read-aloud for a network voice (#816): the next clip is made while
// this one plays, at most one ahead; a late clip shows Buffering and waits; a
// failure or a deadline stops at that sentence with Retry, Use device voice
// and Stop; Stop cancels what is in flight. Fake source, fake player, fake
// HTTP client: nothing is sent anywhere.
import 'dart:async';
import 'dart:convert';

import 'package:azerpg_client/services/settings/read_aloud_settings_store.dart';
import 'package:azerpg_client/services/speech/clip_cache.dart';
import 'package:azerpg_client/services/speech/clip_speech_engine.dart';
import 'package:azerpg_client/services/speech/speech_server_access.dart';
import 'package:azerpg_client/services/speech/speech_server_clip_source.dart';
import 'package:azerpg_client/services/speech/speech_server_profile.dart';
import 'package:azerpg_client/services/speech/speech_service.dart';
import 'package:azerpg_client/services/speech/speech_text.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/fake_clips.dart';
import 'support/fake_speech.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/wav_fixtures.dart';

const _kokoro = SpeechServerProfile(
  name: 'Kokoro',
  baseUrl: 'http://127.0.0.1:8880/v1',
  model: 'kokoro',
  voice: 'af_heart',
);

/// A source whose requests can be cancelled, as the speech server's can.
class _CancellableSource extends FixtureClipSource
    implements CancellableClipSource {
  final cancels = <ClipCancel>[];

  @override
  Future<Uint8List> synthesizeCancellable(
    ClipRequest request, {
    required ClipCancel cancel,
  }) async {
    cancels.add(cancel);
    return synthesize(request);
  }
}

void main() {
  late List<String> logs;
  DebugPrintCallback? originalDebugPrint;

  setUp(() {
    logs = [];
    originalDebugPrint = debugPrint;
    debugPrint = (message, {wrapWidth}) => logs.add(message ?? '');
  });

  tearDown(() => debugPrint = originalDebugPrint!);

  group('the engine, one clip ahead', () {
    late _CancellableSource source;
    late FakeClipPlayer player;
    late ClipCache cache;
    late ClipSpeechEngine engine;
    late List<String> errors;
    late int done;

    setUp(() {
      source = _CancellableSource();
      player = FakeClipPlayer();
      cache = ClipCache(root: () async => 'root', files: MemoryClipFiles());
      errors = [];
      done = 0;
      engine = ClipSpeechEngine(
        source: source,
        cache: cache,
        player: player,
        prefetchAhead: true,
      )..onError = errors.add;
      engine.onDone = () => done++;
    });

    tearDown(() => engine.dispose());

    List<String> asked() => [for (final r in source.requests) r.text];

    Future<void> begin() => engine.beginPassage(
      campaignId: 'c1',
      pieces: const ['One.', 'Two.', 'Three.'],
    );

    test(
      'asks for the next piece once the first plays, and no further',
      () async {
        await begin();
        await engine.speak('One.');
        await pumpEventQueue();
        expect(player.plays, 1);
        expect(asked(), ['One.', 'Two.']);

        player.complete();
        await engine.speak('Two.');
        await pumpEventQueue();
        expect(player.plays, 2);
        // Two was not asked for twice; Three is now one ahead.
        expect(asked(), ['One.', 'Two.', 'Three.']);
        expect(done, 1);
      },
    );

    test(
      'a request in flight is shared with the piece that needs it',
      () async {
        final late = Completer<void>();
        source.gates
          ..add(Completer()..complete())
          ..add(late);
        await begin();
        await engine.speak('One.');
        await pumpEventQueue();
        player.complete();
        await engine.speak('Two.');
        await pumpEventQueue();
        expect(player.plays, 1, reason: 'Two is not ready: nothing plays');
        expect(errors, isEmpty);
        late.complete();
        await pumpEventQueue();
        expect(player.plays, 2);
        expect(asked(), ['One.', 'Two.', 'Three.']);
        expect(errors, isEmpty);
      },
    );

    test(
      'a prefetch that fails waits until its piece, and is not retried',
      () async {
        final late = Completer<void>();
        source.gates
          ..add(Completer()..complete())
          ..add(late);
        await begin();
        await engine.speak('One.');
        await pumpEventQueue();
        source.failWith = StateError('server error');
        late.complete();
        await pumpEventQueue();
        // The current clip is still playing: nothing is shown yet.
        expect(errors, isEmpty);
        expect(player.plays, 1);

        player.complete();
        await engine.speak('Two.');
        await pumpEventQueue();
        expect(errors, hasLength(1));
        expect(asked(), ['One.', 'Two.'], reason: 'not asked for again');
        expect(player.plays, 1);
      },
    );

    test('stop cancels what is in flight and nothing new starts', () async {
      final late = Completer<void>();
      source.gates
        ..add(Completer()..complete())
        ..add(late);
      await begin();
      await engine.speak('One.');
      await pumpEventQueue();
      expect(source.cancels, hasLength(2));
      expect(source.cancels.every((c) => !c.isCancelled), isTrue);

      await engine.stop();
      // The one in flight (Two) is cancelled.
      expect(source.cancels.last.isCancelled, isTrue);
      // The server answers anyway: the clip is not played, nothing is asked.
      late.complete();
      await pumpEventQueue();
      expect(player.plays, 1);
      expect(asked(), ['One.', 'Two.']);
      expect(errors, isEmpty);
    });

    test('a piece already in the cache is not asked for ahead', () async {
      await begin();
      await engine.speak('One.');
      await pumpEventQueue();
      player.complete();
      await engine.speak('Two.');
      await pumpEventQueue();
      player.complete();
      await engine.speak('Three.');
      await pumpEventQueue();
      expect(asked(), ['One.', 'Two.', 'Three.']);

      // Again, from the cache: no request at all.
      await begin();
      await engine.speak('One.');
      await pumpEventQueue();
      expect(asked(), ['One.', 'Two.', 'Three.']);
    });

    test(
      'with no prefetch the next piece is asked for only when it is due',
      () async {
        final plain = ClipSpeechEngine(
          source: source,
          cache: ClipCache(root: () async => 'r2', files: MemoryClipFiles()),
          player: player,
        );
        addTearDown(plain.dispose);
        await plain.beginPassage(
          campaignId: 'c1',
          pieces: const ['One.', 'Two.'],
        );
        await plain.speak('One.');
        await pumpEventQueue();
        expect(asked(), ['One.']);
      },
    );
  });

  group('the service with a speech server', () {
    late ReadAloudSettingsStore settings;
    late FakeClipPlayer player;
    late FakeSpeechEngine device;
    late ClipCache cache;
    late SpeechService speech;
    late List<String> inputs;

    /// How to answer the nth request (0 based): a completer to wait for and
    /// the HTTP status.
    final waits = <int, Completer<void>>{};
    final statuses = <int, int>{};

    SpeechService build({
      Duration serverPrepareTimeout = const Duration(minutes: 5),
    }) {
      device = FakeSpeechEngine();
      final keys = InMemorySecureKeyStore();
      final access = SpeechServerAccess(keys, settings);
      final source = SpeechServerClipSource(
        MockClient((request) async {
          final n = inputs.length;
          inputs.add(jsonDecode(request.body)['input'] as String);
          await waits[n]?.future;
          final status = statuses[n] ?? 200;
          return status == 200
              ? http.Response.bytes(
                  kokoroWav(),
                  200,
                  headers: {'content-type': 'audio/wav'},
                )
              : http.Response('boom', status);
        }),
        () => settings.speechServer,
        access.readKey,
        () => access.canUse,
      );
      final engine = ClipSpeechEngine(
        source: source,
        cache: cache,
        player: player,
        prefetchAhead: true,
      );
      return SpeechService(
        engine: device,
        settings: settings,
        server: access,
        serverEngine: () => engine,
        serverSource: source,
        staleDone: Duration.zero,
        serverPrepareTimeout: serverPrepareTimeout,
      );
    }

    setUp(() async {
      settings = ReadAloudSettingsStore(MemoryDatabase());
      player = FakeClipPlayer();
      cache = ClipCache(root: () async => 'root', files: MemoryClipFiles());
      inputs = [];
      waits.clear();
      statuses.clear();
      speech = build();
      await settings.saveSpeechServer(_kokoro);
      await settings.confirmServer(_kokoro);
      await settings.selectServer();
    });

    tearDown(() => speech.dispose());

    test(
      'plays before every clip is ready, each sentence once, in order',
      () async {
        await speech.play('a', 'One. Two. Three.');
        await pumpEventQueue();
        expect(player.plays, 1, reason: 'the first plays at once');
        for (var i = 0; i < 3; i++) {
          player.complete();
          await pumpEventQueue();
        }
        expect(inputs, ['One.', 'Two.', 'Three.']);
        expect(player.plays, 3);
        expect(speech.playingKey, isNull);
      },
    );

    test('a final fragment with no ending punctuation is kept', () async {
      await speech.play('a', 'One. And then the');
      await pumpEventQueue();
      player.complete();
      await pumpEventQueue();
      player.complete();
      await pumpEventQueue();
      expect(inputs, ['One.', 'And then the']);
      expect(speech.playingKey, isNull);
    });

    test(
      'a late next clip shows Buffering, and plays when it arrives',
      () async {
        final late = waits[1] = Completer();
        await speech.play('a', 'One. Two.');
        await pumpEventQueue();
        expect(speech.loadingKey, isNull);
        expect(speech.bufferingKey, isNull);

        player.complete();
        await pumpEventQueue();
        expect(speech.bufferingKey, 'a');
        expect(speech.playingKey, 'a');
        expect(inputs, ['One.', 'Two.'], reason: 'no duplicate request');

        late.complete();
        await pumpEventQueue();
        expect(speech.bufferingKey, isNull);
        expect(player.plays, 2);
      },
    );

    test('before any audio it is Loading, not Buffering', () async {
      waits[0] = Completer();
      await speech.play('a', 'One. Two.');
      await pumpEventQueue();
      expect(speech.loadingKey, 'a');
      expect(speech.bufferingKey, isNull);
    });

    test('Stop while the first clip is fetched starts nothing', () async {
      final first = waits[0] = Completer();
      await speech.play('a', 'One. Two.');
      await pumpEventQueue();
      await speech.stop();
      first.complete();
      await pumpEventQueue();
      expect(player.plays, 0);
      expect(inputs, ['One.']);
    });

    test('Stop while playing cancels the next clip', () async {
      final next = waits[1] = Completer();
      await speech.play('a', 'One. Two. Three.');
      await pumpEventQueue();
      await speech.stop();
      next.complete();
      await pumpEventQueue();
      expect(inputs, ['One.', 'Two.']);
      expect(player.plays, 1);
      expect(speech.playingKey, isNull);
    });

    test('Stop while buffering starts nothing more', () async {
      final late = waits[1] = Completer();
      await speech.play('a', 'One. Two. Three.');
      await pumpEventQueue();
      player.complete();
      await pumpEventQueue();
      expect(speech.bufferingKey, 'a');
      await speech.stop();
      late.complete();
      await pumpEventQueue();
      expect(inputs, ['One.', 'Two.']);
      expect(player.plays, 1);
      expect(speech.bufferingKey, isNull);
    });

    test(
      'a failure midway waits for the clip, then offers the choice',
      () async {
        statuses[1] = 500;
        await speech.play('a', 'One. Two. Three.');
        await pumpEventQueue();
        // The second clip failed while the first plays: nothing is shown yet.
        expect(speech.problem, isNull);
        expect(speech.playingKey, 'a');

        player.complete();
        await pumpEventQueue();
        final problem = speech.problem!;
        expect(problem.resumeAt, 1);
        expect(problem.remainder, 'Two. Three.');
        expect(speech.playingKey, isNull);
        expect(player.plays, 1);
        expect(inputs, ['One.', 'Two.'], reason: 'nothing retried by itself');
      },
    );

    test('Retry reads on from the failed sentence without replaying', () async {
      statuses[1] = 500;
      await speech.play('a', 'One. Two. Three.');
      await pumpEventQueue();
      player.complete();
      await pumpEventQueue();
      expect(speech.problem, isNotNull);

      await speech.retry();
      await pumpEventQueue();
      expect(speech.problem, isNull);
      expect(speech.playingKey, 'a');
      player.complete();
      await pumpEventQueue();
      player.complete();
      await pumpEventQueue();
      // One was not requested again; Two was tried again once.
      expect(inputs, ['One.', 'Two.', 'Two.', 'Three.']);
      expect(player.plays, 3);
      expect(speech.playingKey, isNull);
    });

    test('Use device voice reads only what was left', () async {
      statuses[1] = 500;
      await speech.play('a', 'One. Two. Three.');
      await pumpEventQueue();
      player.complete();
      await pumpEventQueue();

      await speech.useDeviceVoice();
      await pumpEventQueue();
      expect(device.spoken, ['Two. Three.']);
      expect(settings.serverSelected, isTrue);
    });

    test('a deadline fails at that sentence and never advances', () async {
      speech.dispose();
      speech = build(serverPrepareTimeout: const Duration(milliseconds: 60));
      final late = waits[1] = Completer();
      await speech.play('a', 'One. Two. Three.');
      await pumpEventQueue();
      player.complete();
      await pumpEventQueue();
      expect(speech.bufferingKey, 'a', reason: 'slow: it shows and waits');
      await Future<void>.delayed(const Duration(milliseconds: 150));
      final problem = speech.problem!;
      expect(problem.resumeAt, 1);
      expect(problem.message, 'The voice took too long to start.');
      expect(speech.playingKey, isNull);
      late.complete();
      await pumpEventQueue();
      expect(player.plays, 1, reason: 'the late clip is not played');
      expect(inputs, ['One.', 'Two.']);
    });

    test('a long first sentence is cut short for the first request', () async {
      final long =
          'The lantern light spread across the old stone floor, and '
          'shadows moved along the walls while the wind pushed at the '
          'shutters of the empty hall until the door gave way. Then, it '
          'was quiet.';
      await speech.play('a', long);
      await pumpEventQueue();
      expect(inputs.first.length, lessThanOrEqualTo(160));
      for (var i = 0; i < 4; i++) {
        player.complete();
        await pumpEventQueue();
      }
      expect(inputs.join(' '), long);
    });
  });

  group('splitFirstPiece', () {
    test('a short piece is whole', () {
      expect(splitFirstPiece('Short one.', max: 20), ['Short one.']);
    });

    test('is cut at a comma when one is in range', () {
      final text =
          'The gate stands open to the road and the hills, and the road '
          'runs on toward the sea.';
      final parts = splitFirstPiece(text, max: 70);
      expect(parts, hasLength(2));
      expect(parts.first, endsWith('hills,'));
      expect(parts.join(' '), text);
    });

    test('is cut at a space when there is no mark', () {
      final text = List.filled(30, 'word').join(' ');
      final parts = splitFirstPiece(text, max: 50);
      expect(parts.first.length, lessThanOrEqualTo(50));
      expect(parts.join(' '), text);
    });

    test('with no place to cut it is whole', () {
      expect(splitFirstPiece('x' * 100, max: 50), ['x' * 100]);
    });
  });

  group('the server request is aborted with cancel', () {
    test('closing the connection when the clip is cancelled', () async {
      final settings = ReadAloudSettingsStore(MemoryDatabase());
      await settings.saveSpeechServer(_kokoro);
      final client = _AbortClient();
      final source = SpeechServerClipSource(
        client,
        () => settings.speechServer,
        () async => null,
        () => true,
      );
      final cancel = ClipCancel();
      final result = source.synthesizeCancellable((
        text: 'One.',
        voice: 'af_heart',
        speed: 1.0,
        format: source.format,
      ), cancel: cancel);
      await pumpEventQueue();
      expect(client.sawAbortable, isTrue);
      cancel.cancel();
      await expectLater(result, throwsA(isA<http.RequestAbortedException>()));
    });
  });
}

/// A client whose request waits until it is aborted.
class _AbortClient extends http.BaseClient {
  bool sawAbortable = false;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    final done = Completer<http.StreamedResponse>();
    if (request is http.Abortable) {
      sawAbortable = true;
      unawaited(
        request.abortTrigger?.then((_) {
          if (!done.isCompleted) {
            done.completeError(http.RequestAbortedException(request.url));
          }
        }),
      );
    }
    return done.future;
  }
}
