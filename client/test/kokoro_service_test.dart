// Read-aloud with the on-device Kokoro voice (#898), as SpeechService uses
// it: the choice and the install gate it, long replies are read in pieces,
// the wait shows progress and can be stopped, a stall fails the passage, and
// a failure offers the device voice. Fake synth, fake player, in-memory
// cache: no model and no network.
import 'dart:async';
import 'dart:io';

import 'package:azerpg_client/services/settings/read_aloud_settings_store.dart';
import 'package:azerpg_client/services/speech/clip_cache.dart';
import 'package:azerpg_client/services/speech/clip_speech_engine.dart';
import 'package:azerpg_client/services/speech/kokoro/kokoro_clip_source.dart';
import 'package:azerpg_client/services/speech/kokoro/kokoro_errors.dart';
import 'package:azerpg_client/services/speech/kokoro/kokoro_setup.dart';
import 'package:azerpg_client/services/speech/kokoro/kokoro_voice_store.dart';
import 'package:azerpg_client/services/speech/speech_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_clips.dart';
import 'support/fake_device_capacity.dart';
import 'support/fake_kokoro.dart';
import 'support/fake_speech.dart';
import 'support/memory_database.dart';

void main() {
  late Directory root;
  late MemoryDatabase database;
  late ReadAloudSettingsStore settings;
  late FakeSpeechEngine device;
  late FakeClipPlayer player;
  late ClipCache cache;
  late GatedKokoroSynth synth;
  late KokoroSetup setup;
  late SpeechService speech;
  DebugPrintCallback? originalDebugPrint;

  SpeechService build({Duration stall = const Duration(seconds: 90)}) {
    device = FakeSpeechEngine();
    return SpeechService(
      engine: device,
      settings: settings,
      kokoro: setup,
      staleDone: Duration.zero,
      kokoroStall: stall,
    );
  }

  Future<void> installed() async {
    await setup.store.install();
    expect(setup.installed, isTrue);
  }

  /// Plays [text] and lets the work that does not wait on anything finish.
  Future<void> play(String text, {String key = 'k'}) async {
    unawaited(speech.play(key, text, campaignId: 'c1'));
    await pumpEventQueue();
  }

  setUp(() async {
    root = await Directory.systemTemp.createTemp('kokoro_service_');
    database = MemoryDatabase();
    settings = ReadAloudSettingsStore(database);
    await settings.load();
    player = FakeClipPlayer();
    cache = ClipCache(root: () async => 'root', files: MemoryClipFiles());
    synth = GatedKokoroSynth();
    setup = KokoroSetup(
      store: KokoroVoiceStore(root: () async => root.path, files: const []),
      capacity: FakeDeviceCapacity(),
      synth: synth,
      supported: true,
      makeEngine: (source) =>
          ClipSpeechEngine(source: source, cache: cache, player: player),
    );
    originalDebugPrint = debugPrint;
    debugPrint = (message, {wrapWidth}) {};
    speech = build();
  });

  tearDown(() async {
    debugPrint = originalDebugPrint!;
    speech.dispose();
    await setup.dispose();
    if (root.existsSync()) await root.delete(recursive: true);
  });

  group('which voice reads', () {
    test(
      'chosen and installed: Kokoro reads, the device voice does not',
      () async {
        await installed();
        await settings.selectKokoro();
        await play('The door opens.');

        expect(synth.jobs, hasLength(1));
        expect(player.plays, 1);
        expect(device.spoken, isEmpty);
        expect(speech.canRead, isTrue);
      },
    );

    test(
      'chosen but not installed: the device voice reads, nothing is prepared',
      () async {
        await settings.selectKokoro();
        await play('The door opens.');

        expect(synth.jobs, isEmpty);
        expect(device.spoken, ['The door opens.']);
        expect(speech.kokoroUsable, isFalse);
        expect(speech.problem, isNull);
      },
    );

    test('installed but not chosen: the device voice reads', () async {
      await installed();
      await play('The door opens.');
      expect(synth.jobs, isEmpty);
      expect(device.spoken, ['The door opens.']);
    });

    test('the chosen voice name reaches the engine as its speaker', () async {
      await installed();
      await settings.selectKokoro();
      await settings.setKokoroVoice('bm_george');
      await play('The door opens.');
      expect(synth.jobs.single.speaker, 26);
    });

    test('with no device voice, Kokoro can still read', () async {
      speech.dispose();
      device = FakeSpeechEngine(voices: const []);
      speech = SpeechService(
        engine: device,
        settings: settings,
        kokoro: setup,
        staleDone: Duration.zero,
      );
      await installed();
      await settings.selectKokoro();
      await play('The door opens.');
      expect(synth.jobs, hasLength(1));
      expect(speech.available, isFalse);
    });
  });

  group('a long reply', () {
    String sentences(int count) => List.generate(
      count,
      (i) =>
          'The traveller ${String.fromCharCode(97 + i % 26)}${String.fromCharCode(97 + i ~/ 26)} walks on.',
    ).join(' ');

    test('is read in pieces of at most 1,000 characters, each made in turn and cached', () async {
      await installed();
      await settings.selectKokoro();
      final reply = sentences(95);
      expect(reply.length, greaterThan(2400));
      await play(reply);

      final pieces = <String>[];
      for (var i = 0; i < 3; i++) {
        expect(synth.jobs, hasLength(i + 1));
        pieces.add(synth.jobs[i].sentences.join(' '));
        player.complete();
        await pumpEventQueue();
      }
      expect(synth.jobs, hasLength(3));
      expect(speech.playingKey, isNull);
      for (final piece in pieces) {
        expect(piece.length, lessThanOrEqualTo(kokoroPieceChars));
      }
      // Every piece ends a sentence.
      expect(pieces.every((p) => p.endsWith('.')), isTrue);

      // A replay is all cache hits: no new work.
      await play(reply);
      for (var i = 0; i < 3; i++) {
        player.complete();
        await pumpEventQueue();
      }
      expect(synth.jobs, hasLength(3));
      expect(player.plays, 6);
    });
  });

  group('the wait', () {
    test('shows progress, and a tap to stop cancels the work', () async {
      await installed();
      await settings.selectKokoro();
      synth
        ..gate = Completer<void>()
        ..reportProgress.add((2, 5));
      await play('One. Two. Three. Four. Five.');

      expect(speech.loadingKey, 'k');
      expect(speech.preparingKokoro, isTrue);
      expect(speech.preparingProgress, (done: 2, total: 5));

      await speech.stop();
      await pumpEventQueue();
      expect(synth.cancels.single.isCancelled, isTrue);
      expect(speech.playingKey, isNull);
      expect(speech.preparingProgress, isNull);
      expect(speech.problem, isNull);
      expect(player.plays, 0);
    });
  });

  group('the stall watchdog', () {
    const stall = Duration(milliseconds: 80);

    Future<void> wait(Duration d) async {
      await Future<void>.delayed(d);
      await pumpEventQueue();
    }

    test(
      'fails the passage when no progress arrives, and offers the device voice',
      () async {
        speech.dispose();
        speech = build(stall: stall);
        await installed();
        await settings.selectKokoro();
        synth.gate = Completer<void>();
        await play('The door opens.');
        expect(speech.playingKey, 'k');

        await wait(stall * 3);
        expect(speech.playingKey, isNull);
        final problem = speech.problem!;
        expect(problem.message, 'The Kokoro voice stopped responding.');
        expect(synth.cancels.single.isCancelled, isTrue);

        await speech.useDeviceVoice();
        await pumpEventQueue();
        expect(device.spoken, ['The door opens.']);
      },
    );

    test('is not failed while progress keeps arriving', () async {
      const slow = Duration(milliseconds: 300);
      speech.dispose();
      speech = build(stall: slow);
      await installed();
      await settings.selectKokoro();
      synth
        ..gate = Completer<void>()
        ..reportProgress.add((1, 9));
      await play('The door opens.');
      // Five reports 100 ms apart: 500 ms in all, over the 300 ms limit.
      for (var i = 2; i < 7; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
        synth.progress?.call(i, 9);
      }
      expect(speech.playingKey, 'k');
      expect(speech.problem, isNull);
      expect(speech.preparingProgress, (done: 6, total: 9));
      synth.gate!.complete();
      await pumpEventQueue();
    });

    test('does not count the time the app is in the background', () async {
      speech.dispose();
      speech = build(stall: stall);
      await installed();
      await settings.selectKokoro();
      synth.gate = Completer<void>();
      await play('The door opens.');

      speech.appLifecycleChanged(AppLifecycleState.paused);
      await wait(stall * 4);
      expect(speech.playingKey, 'k');
      expect(speech.problem, isNull);

      // Back in the foreground the 80 ms start again, and run out.
      speech.appLifecycleChanged(AppLifecycleState.resumed);
      await wait(stall ~/ 2);
      expect(speech.playingKey, 'k');
      await wait(stall * 2);
      expect(speech.playingKey, isNull);
      expect(speech.problem, isNotNull);
    });

    test('a piece that starts playing is not failed by it', () async {
      speech.dispose();
      speech = build(stall: stall);
      await installed();
      await settings.selectKokoro();
      await play('The door opens.');
      await wait(stall * 3);
      expect(speech.playingKey, 'k');
      expect(speech.problem, isNull);
    });
  });

  group('failures', () {
    test(
      'a model that will not load ends the passage and offers the device voice',
      () async {
        await installed();
        await settings.selectKokoro();
        synth.failWith = const KokoroException(KokoroProblem.loadFailed);
        await play('The door opens.');

        expect(speech.playingKey, isNull);
        expect(
          speech.problem!.message,
          'The Kokoro voice could not start on this device.',
        );
        expect(device.spoken, isEmpty);

        await speech.useDeviceVoice();
        await pumpEventQueue();
        expect(device.spoken, ['The door opens.']);
      },
    );

    test('a piece that makes no audio says so', () async {
      await installed();
      await settings.selectKokoro();
      synth.failWith = const KokoroException(KokoroProblem.noAudio);
      await play('The door opens.');
      expect(
        speech.problem!.message,
        'The Kokoro voice could not read this passage.',
      );
    });
  });

  group('leaving the play screen', () {
    test('frees the model', () async {
      await installed();
      await settings.selectKokoro();
      await play('The door opens.');
      await speech.stop();
      await speech.releaseKokoro();
      expect(synth.freed, 1);
    });
  });

  group('the start-up notice', () {
    test('is kept until it is cleared', () {
      var told = 0;
      speech.addListener(() => told++);
      speech.setNotice('The voice stopped the app.');
      expect(speech.notice, 'The voice stopped the app.');
      expect(told, 1);
      speech.clearNotice();
      expect(speech.notice, isNull);
      expect(told, 2);
    });
  });

  group('the settings', () {
    test(
      'choosing Kokoro and a voice round trips, and others clear it',
      () async {
        await settings.selectKokoro();
        await settings.setKokoroVoice('bm_george');
        expect(database.settings[ReadAloudSettingsStore.providerKey], 'kokoro');

        final again = ReadAloudSettingsStore(database);
        await again.load();
        expect(again.kokoroSelected, isTrue);
        expect(again.kokoroVoice, 'bm_george');
        expect(again.provider, isNull);
        expect(again.serverSelected, isFalse);

        await again.setProvider(null);
        expect(again.kokoroSelected, isFalse);
        await again.selectKokoro();
        await again.selectServer();
        expect(again.kokoroSelected, isFalse);
      },
    );

    test('the voice defaults to af_heart', () async {
      expect(settings.kokoroVoice, kokoroDefaultVoice);
    });
  });
}
