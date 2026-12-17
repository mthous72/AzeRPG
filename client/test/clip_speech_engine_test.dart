// Returned clips behind the read-aloud controls (#813): SpeechService owns
// the passage, ClipSpeechEngine prepares and plays each clip, and nothing a
// stopped clip reports reaches the next session. Fake player, fake files.
import 'dart:async';

import 'package:azerpg_client/services/settings/read_aloud_settings_store.dart';
import 'package:azerpg_client/services/speech/clip_cache.dart';
import 'package:azerpg_client/services/speech/clip_speech_engine.dart';
import 'package:azerpg_client/services/speech/speech_service.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_clips.dart';
import 'support/memory_database.dart';
import 'support/wav_fixtures.dart';

void main() {
  late FixtureClipSource source;
  late FakeClipPlayer player;
  late MemoryClipFiles files;
  late ClipCache cache;
  late ClipSpeechEngine engine;
  late SpeechService speech;
  late List<Duration?> started;

  SpeechService build({
    Duration prepareTimeout = const Duration(minutes: 2),
    ClipCache? withCache,
  }) {
    engine = _WatchedEngine(
      started,
      source: source,
      cache: withCache ?? cache,
      player: player,
    );
    return SpeechService(
      engine: engine,
      settings: ReadAloudSettingsStore(MemoryDatabase()),
      prepareTimeout: prepareTimeout,
    );
  }

  setUp(() {
    source = FixtureClipSource();
    player = FakeClipPlayer();
    files = MemoryClipFiles();
    cache = ClipCache(root: () async => 'root', files: files);
    started = [];
    speech = build();
  });

  tearDown(() => speech.dispose());

  /// Lets the engine's preparation run.
  Future<void> settle() => pumpEventQueue();

  group('a fixture WAV', () {
    test('plays once, stops at once, and plays again from the cache', () async {
      await speech.play('a', 'The door creaks open.', campaignId: 'c1');
      await settle();
      expect(source.requests, hasLength(1));
      expect(player.plays, 1);
      expect(speech.playingKey, 'a');
      // Stop on user action: the state resets at once.
      await speech.stop();
      expect(speech.playingKey, isNull);
      expect(player.stops, 1);

      await speech.play('a', 'The door creaks open.', campaignId: 'c1');
      await settle();
      expect(source.requests, hasLength(1), reason: 'no new request');
      expect(player.prepared, hasLength(2));
      expect(player.prepared.last, player.prepared.first);
      player.complete();
      await settle();
      expect(speech.playingKey, isNull);
    });

    test('plays once to its end and the passage finishes', () async {
      await speech.play('a', 'One.', campaignId: 'c1');
      await settle();
      player.complete();
      await settle();
      expect(speech.playingKey, isNull);
      expect(player.plays, 1);
    });

    test('a long passage plays its pieces in order', () async {
      final passage = 'One. ${'x' * 3600}';
      await speech.play('a', passage, campaignId: 'c1');
      for (var i = 0; i < 3; i++) {
        await settle();
        player.complete();
      }
      await settle();
      expect(source.requests.map((r) => r.text.length), [4, 3500, 100]);
      expect(speech.playingKey, isNull);
    });

    test('a replay follows the passage manifest', () async {
      final passage = 'One. ${'x' * 3600}';
      await speech.play('a', passage, campaignId: 'c1');
      for (var i = 0; i < 3; i++) {
        await settle();
        player.complete();
      }
      await settle();
      final first = [...player.prepared];
      await speech.play('a', passage, campaignId: 'c1');
      for (var i = 0; i < 3; i++) {
        await settle();
        player.complete();
      }
      await settle();
      expect(source.requests, hasLength(3));
      expect(player.prepared.sublist(3), first);
    });
  });

  group('placeholder header lengths', () {
    test('the clip plays and reports its true length', () async {
      source = FixtureClipSource(
        clipFor: (_) => kokoroWav(length: const Duration(seconds: 3)),
      );
      speech.dispose();
      speech = build();
      await speech.play('a', 'Hello.', campaignId: 'c1');
      await settle();
      expect(started, [const Duration(seconds: 3)]);
      final kept = files.named('.wav').single;
      expect(files.files[kept]!.length, 44 + 3 * 16000 * 2);
    });

    test('the watchdog runs from the length once audio begins', () {
      fakeAsync((async) {
        source = FixtureClipSource(
          clipFor: (_) => kokoroWav(length: const Duration(seconds: 10)),
        );
        source.gate = Completer();
        // Made inside the fake zone, so its futures run on its clock.
        cache = ClipCache(root: () async => 'root', files: files);
        speech.dispose();
        speech = build();
        unawaited(speech.play('a', 'One. ${'x' * 3600}', campaignId: 'c1'));
        async.flushMicrotasks();
        // Preparing for a minute does not count against playback.
        async.elapse(const Duration(minutes: 1));
        expect(speech.playingKey, 'a');
        expect(source.requests, hasLength(1));
        source.gate!.complete();
        source.gate = null;
        async.flushMicrotasks();
        expect(started, [const Duration(seconds: 10)]);
        // 10 s × 1.5 + 5 s = 20 s: still the first piece at 19 s.
        async.elapse(const Duration(seconds: 19));
        expect(source.requests, hasLength(1));
        async.elapse(const Duration(seconds: 2));
        expect(source.requests, hasLength(2));
      });
    });
  });

  group('failures never complete a clip or skip text', () {
    test('a failed decode ends the passage and drops the clip', () async {
      player.decodes = false;
      await speech.play('a', 'One. ${'x' * 3600}', campaignId: 'c1');
      await settle();
      expect(speech.playingKey, isNull);
      expect(source.requests, hasLength(1), reason: 'the next piece waits');
      expect(player.plays, 0);
      expect(started, isEmpty);
      await settle();
      expect(files.named('.wav'), isEmpty);
      // The next try asks again rather than replaying a bad file.
      player.decodes = true;
      await speech.play('a', 'One.', campaignId: 'c1');
      await settle();
      expect(source.requests, hasLength(2));
    });

    test('data that is not audio is never cached or played', () async {
      source = FixtureClipSource(clipFor: (_) => toneWav(cutAudio: 200));
      speech.dispose();
      speech = build();
      await speech.play('a', 'One. Two.', campaignId: 'c1');
      await settle();
      expect(speech.playingKey, isNull);
      expect(player.prepared, isEmpty);
      expect(files.named('.wav'), isEmpty);
    });

    test('a failed request ends the passage', () async {
      source.failWith = StateError('no clip');
      await speech.play('a', 'One.', campaignId: 'c1');
      await settle();
      expect(speech.playingKey, isNull);
      expect(player.plays, 0);
    });

    test('a playback error ends the passage', () async {
      await speech.play('a', 'One. ${'x' * 3600}', campaignId: 'c1');
      await settle();
      player.fail();
      await settle();
      expect(speech.playingKey, isNull);
      expect(source.requests, hasLength(1));
    });

    test('a clip not ready in time fails the passage, not skips', () {
      fakeAsync((async) {
        source.gate = Completer();
        cache = ClipCache(root: () async => 'root', files: files);
        speech.dispose();
        speech = build(prepareTimeout: const Duration(seconds: 30));
        unawaited(speech.play('a', 'One. ${'x' * 3600}', campaignId: 'c1'));
        async.flushMicrotasks();
        async.elapse(const Duration(seconds: 31));
        expect(speech.playingKey, isNull);
        expect(source.requests, hasLength(1));
        // Its late arrival plays nothing.
        source.gate!.complete();
        async.flushMicrotasks();
        expect(player.plays, 0);
      });
    });
  });

  group('session ownership', () {
    test('rapid Play, Stop, Play: the first clip never plays', () async {
      final first = Completer<void>();
      source.gates.add(first);
      await speech.play('a', 'First.', campaignId: 'c1');
      await settle();
      await speech.stop();
      await speech.play('b', 'Second.', campaignId: 'c1');
      await settle();
      expect(player.plays, 1);
      expect(speech.playingKey, 'b');
      // The first request comes back late; it is kept, but not played.
      first.complete();
      await settle();
      expect(player.plays, 1);
      expect(started, hasLength(1));
      expect(speech.playingKey, 'b');
    });

    test('a late end from a stopped clip does not advance the next', () async {
      await speech.play('a', 'First.', campaignId: 'c1');
      await settle();
      final stale = player.lastClip;
      await speech.play('b', 'One. ${'x' * 3600}', campaignId: 'c1');
      await settle();
      player.complete(stale);
      player.fail(stale);
      await settle();
      expect(speech.playingKey, 'b');
      expect(source.requests, hasLength(2), reason: 'still on piece one');
      player.complete();
      await settle();
      expect(source.requests, hasLength(3));
    });

    test('switching campaigns: own clips, and no late end leaks', () async {
      await speech.play('a', 'The same words.', campaignId: 'c1');
      await settle();
      final stale = player.lastClip;
      await speech.play('a', 'The same words.', campaignId: 'c2');
      await settle();
      expect(source.requests, hasLength(2), reason: 'c2 has its own clip');
      expect(player.prepared[0], isNot(player.prepared[1]));
      player.complete(stale);
      await settle();
      expect(speech.playingKey, 'a');
      expect(player.plays, 2);
      // Deleting c1 leaves c2's clip.
      await cache.purgeCampaign('c1');
      expect(files.named(ClipKey.campaignFolderFor('c1')), isEmpty);
      expect(files.named(ClipKey.campaignFolderFor('c2')), hasLength(1));
    });

    test('an end before the audio began is not this piece\'s', () async {
      source.gate = Completer();
      await speech.play('a', 'One. Two.', campaignId: 'c1');
      await settle();
      player.complete(player.lastClip);
      await settle();
      expect(speech.playingKey, 'a');
      expect(source.requests, hasLength(1));
      source.gate!.complete();
    });
  });

  group('a full or broken cache', () {
    test('a cache that is off still plays, from the bytes', () async {
      speech.dispose();
      speech = build(
        withCache: ClipCache(
          root: () async => throw StateError('no folder'),
          files: files,
        ),
      );
      await speech.play('a', 'Hello.', campaignId: 'c1');
      await settle();
      expect(player.prepared, ['<bytes>']);
      expect(player.plays, 1);
      expect(started, [const Duration(milliseconds: 500)]);
    });

    test('a full cache still plays, from the bytes', () async {
      speech.dispose();
      speech = build(
        withCache: ClipCache(
          root: () async => 'root',
          files: files,
          maxBytes: 100,
        ),
      );
      await speech.play('a', 'Hello.', campaignId: 'c1');
      await settle();
      expect(player.prepared, ['<bytes>']);
      expect(player.plays, 1);
    });
  });

  test('the voice and speed are part of the clip\'s key', () async {
    final settings = ReadAloudSettingsStore(MemoryDatabase());
    engine = ClipSpeechEngine(source: source, cache: cache, player: player);
    speech.dispose();
    speech = SpeechService(engine: engine, settings: settings);
    await speech.play('a', 'Hello.', campaignId: 'c1');
    await settle();
    await settings.setVoice((name: 'bm_george', locale: 'en-GB'));
    await settings.setSpeed(125);
    await speech.play('a', 'Hello.', campaignId: 'c1');
    await settle();
    expect(source.requests, hasLength(2));
    expect(source.requests.last.voice, 'bm_george');
    expect(source.requests.last.speed, 1.25);
    expect(source.requests.first.voice, 'af_heart');
  });

  group('player speed (#770)', () {
    test('a profile with playerSpeed keeps speed out of the key', () async {
      source.profile = const ClipProfile(
        id: 'cloud',
        revision: 1,
        model: 'm',
        voice: 'v',
        playerSpeed: true,
      );
      await speech.play('a', 'One.', campaignId: 'c1');
      await settle();
      player.complete();
      speech.dispose();
      final settings = ReadAloudSettingsStore(MemoryDatabase());
      await settings.setSpeed(150);
      engine = ClipSpeechEngine(source: source, cache: cache, player: player);
      speech = SpeechService(engine: engine, settings: settings);
      await speech.play('a', 'One.', campaignId: 'c1');
      await settle();
      expect(source.requests, hasLength(1), reason: 'a new speed is a hit');
      expect(player.speeds, [1.0, 1.5]);
    });

    test('without it the speed is in the key and the player is left', () async {
      await speech.play('a', 'One.', campaignId: 'c1');
      await settle();
      player.complete();
      speech.dispose();
      final settings = ReadAloudSettingsStore(MemoryDatabase());
      await settings.setSpeed(150);
      engine = ClipSpeechEngine(source: source, cache: cache, player: player);
      speech = SpeechService(engine: engine, settings: settings);
      await speech.play('a', 'One.', campaignId: 'c1');
      await settle();
      expect(source.requests, hasLength(2), reason: 'a new speed is a miss');
      expect(player.speeds, isEmpty);
    });
  });

  test('the playback timeout is one and a half times the clip, plus 5 s', () {
    expect(
      SpeechService.clipTimeout(const Duration(seconds: 10)),
      const Duration(seconds: 20),
    );
  });
}

/// The engine, recording each preparation signal it gives the service.
class _WatchedEngine extends ClipSpeechEngine {
  _WatchedEngine(
    this._started, {
    required super.source,
    required super.cache,
    required super.player,
  });

  final List<Duration?> _started;

  @override
  set onStarted(void Function(Duration? length)? callback) {
    super.onStarted = callback == null
        ? null
        : (length) {
            _started.add(length);
            callback(length);
          };
  }
}
