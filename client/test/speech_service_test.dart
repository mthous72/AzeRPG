import 'dart:async';

import 'package:azerpg_client/services/settings/read_aloud_settings_store.dart';
import 'package:azerpg_client/services/speech/speech_engine.dart';
import 'package:azerpg_client/services/speech/speech_service.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_speech.dart';
import 'support/memory_database.dart';

void main() {
  late MemoryDatabase database;
  late ReadAloudSettingsStore settings;
  late FakeSpeechEngine engine;

  SpeechService service({
    FakeSpeechEngine? with_,
    bool supported = true,
    Duration timeout = const Duration(seconds: 30),
  }) {
    engine = with_ ?? FakeSpeechEngine();
    return SpeechService(
      engine: engine,
      settings: settings,
      supported: supported,
      timeoutFor: (_, __) => timeout,
      staleDone: Duration.zero,
    );
  }

  setUp(() {
    database = MemoryDatabase();
    settings = ReadAloudSettingsStore(database);
  });

  group('availability', () {
    test('available with an engine and a voice', () async {
      final speech = service();
      expect(await speech.ensureReady(), isTrue);
      expect(speech.available, isTrue);
      expect(speech.voices, hasLength(3));
    });

    test('unavailable on an unsupported platform', () async {
      final speech = service(supported: false);
      expect(await speech.ensureReady(), isFalse);
      await speech.play('a', 'Hello.');
      expect(engine.spoken, isEmpty);
    });

    test('unavailable with no engine, no voice or a failing engine', () async {
      for (final fake in [
        FakeSpeechEngine(starts: false),
        FakeSpeechEngine(voices: const []),
        FakeSpeechEngine(throwOnInit: true),
      ]) {
        final speech = service(with_: fake);
        expect(await speech.ensureReady(), isFalse);
        expect(speech.available, isFalse);
      }
    });
  });

  group('playing', () {
    test('reads the cleaned text and resets when it ends', () async {
      final speech = service();
      await speech.play('a', 'She *smiles*.');
      expect(engine.spoken, ['She smiles.']);
      expect(speech.playingKey, 'a');
      engine.finish();
      await pumpEventQueue();
      expect(speech.playingKey, isNull);
    });

    test('reads a long passage in pieces, in order', () async {
      final speech = service();
      final passage = List.filled(400, 'The cart rolled on.').join(' ');
      await speech.play('a', passage);
      var read = 0;
      while (speech.playingKey != null) {
        read++;
        engine.finish();
        await pumpEventQueue();
      }
      expect(read, greaterThan(1));
      expect(engine.spoken.every((piece) => piece.length <= 3500), isTrue);
      expect(engine.spoken.join(' '), passage);
    });

    test('starting another passage stops the first', () async {
      final speech = service();
      await speech.play('a', 'First.');
      await speech.play('b', 'Second.');
      expect(engine.stops, 1);
      expect(speech.playingKey, 'b');
      expect(engine.spoken, ['First.', 'Second.']);
    });

    test('stop resets at once and ignores a late end', () async {
      final speech = service();
      await speech.play('a', 'One. ${'x' * 3600}');
      await speech.stop();
      expect(speech.playingKey, isNull);
      expect(engine.stops, 1);
      engine.finish();
      await pumpEventQueue();
      expect(engine.spoken, hasLength(1));
    });

    test('an engine error ends the passage', () async {
      final speech = service();
      await speech.play('a', 'One. ${'x' * 3600}');
      engine.fail();
      await pumpEventQueue();
      expect(speech.playingKey, isNull);
      expect(engine.spoken, hasLength(1));
    });

    test('an end reported straight after a piece starts is ignored', () async {
      engine = FakeSpeechEngine();
      final speech = SpeechService(
        engine: engine,
        settings: settings,
        staleDone: const Duration(hours: 1),
      );
      await speech.play('a', 'Hello.');
      engine.finish();
      await pumpEventQueue();
      expect(speech.playingKey, 'a');
      await speech.stop();
    });

    test('a piece whose end is never reported times out', () {
      fakeAsync((async) {
        final speech = service(timeout: const Duration(seconds: 10));
        unawaited(speech.play('a', 'One. ${'x' * 3600}'));
        async.flushMicrotasks();
        expect(engine.spoken, hasLength(1));
        // "One.", then the long word cut into 3500 and 100 characters.
        async.elapse(const Duration(seconds: 11));
        expect(engine.spoken, hasLength(2));
        async.elapse(const Duration(seconds: 11));
        expect(engine.spoken, hasLength(3));
        async.elapse(const Duration(seconds: 11));
        expect(speech.playingKey, isNull);
      });
    });

    test('a passage with no words is not read', () async {
      final speech = service();
      await speech.play('a', '**  **');
      expect(engine.spoken, isEmpty);
      expect(speech.playingKey, isNull);
    });
  });

  group('settings', () {
    test('applies the saved voice and speed to the next passage', () async {
      final speech = service();
      await settings.setVoice((name: 'Mark', locale: 'en-US'));
      await settings.setSpeed(125);
      await speech.play('a', 'Hello.');
      expect(engine.voicesSet.last, (name: 'Mark', locale: 'en-US'));
      expect(engine.speedsSet.last, 1.25);
    });

    test(
      'a saved voice the engine no longer offers uses the default',
      () async {
        final speech = service();
        await settings.setVoice((name: 'Gone', locale: 'en-GB'));
        await speech.play('a', 'Hello.');
        expect(engine.voicesSet.last, isNull);
      },
    );

    test('turning Read new replies aloud off stops reading', () async {
      final speech = service();
      await settings.setAutoRead(true);
      await speech.playAuto('a', 'Hello.');
      await settings.setAutoRead(false);
      await pumpEventQueue();
      expect(speech.playingKey, isNull);
    });

    test('changing the speed does not stop reading', () async {
      final speech = service();
      await speech.play('a', 'Hello.');
      await settings.setSpeed(150);
      await pumpEventQueue();
      expect(speech.playingKey, 'a');
    });
  });

  group('rate mapping', () {
    test('normal speed is 0.5 on both platforms', () {
      expect(flutterTtsRate(1.0, android: true), 0.5);
      expect(flutterTtsRate(1.0, android: false), 0.5);
    });

    test('Android doubles, Windows adds a half', () {
      expect(flutterTtsRate(1.5, android: true), 0.75);
      expect(flutterTtsRate(1.5, android: false), 1.0);
      expect(flutterTtsRate(0.75, android: false), 0.25);
    });
  });

  group('safety timeout', () {
    test('twice the time at 150 words a minute, plus five seconds', () {
      final words = List.filled(150, 'word').join(' ');
      expect(
        SpeechService.safetyTimeout(words, 1.0),
        const Duration(seconds: 125),
      );
      expect(
        SpeechService.safetyTimeout(words, 1.5),
        const Duration(seconds: 85),
      );
    });
  });

  group('ReadAloudSettingsStore', () {
    test('defaults: device voice, normal speed, auto-read off', () async {
      await settings.load();
      expect(settings.voice, isNull);
      expect(settings.speedPercent, 100);
      expect(settings.autoRead, isFalse);
    });

    test('saves and reloads every setting', () async {
      await settings.setVoice((name: 'Zira', locale: 'en-US'));
      await settings.setSpeed(75);
      await settings.setAutoRead(true);
      final again = ReadAloudSettingsStore(database);
      await again.load();
      expect(again.voice, (name: 'Zira', locale: 'en-US'));
      expect(again.speedPercent, 75);
      expect(again.autoRead, isTrue);
    });

    test('clearing the voice saves the device default', () async {
      await settings.setVoice((name: 'Zira', locale: 'en-US'));
      await settings.setVoice(null);
      final again = ReadAloudSettingsStore(database);
      await again.load();
      expect(again.voice, isNull);
    });

    test('unreadable values are the defaults', () async {
      await database.putSetting(ReadAloudSettingsStore.voiceKey, 'Zira');
      await database.putSetting(ReadAloudSettingsStore.speedKey, 333);
      await database.putSetting(ReadAloudSettingsStore.autoKey, 'yes');
      await settings.load();
      expect(settings.voice, isNull);
      expect(settings.speedPercent, 100);
      expect(settings.autoRead, isFalse);
    });

    test('a change made before the load finishes wins', () async {
      await database.putSetting(ReadAloudSettingsStore.speedKey, 150);
      final loading = settings.load();
      await settings.setSpeed(75);
      await loading;
      expect(settings.speedPercent, 75);
    });
  });
}
