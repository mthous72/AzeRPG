// The real clip player (#813, ADR-020) on a device: a fixture WAV with
// Kokoro-FastAPI's placeholder header lengths is checked, decoded, played to
// its end, stopped and played again, and a file that is not audio fails.
// Run it on Windows or Android, with the sound on, to hear the tone:
//
//   flutter test integration_test/audio_clip_player_test.dart -d windows
//
// It checks the player's signals, not what was heard. On a Windows computer
// with no audio output device, as a hosted CI runner, nothing ever finishes
// playing (#1019), so the tests that play are skipped there and say so.
import 'dart:async';
import 'dart:ffi';
import 'dart:io';

import 'package:azerpg_client/services/speech/clip_cache.dart';
import 'package:azerpg_client/services/speech/clip_player.dart';
import 'package:azerpg_client/services/speech/wav_clip.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/support/wav_fixtures.dart';

/// The audio output devices Windows has, or null on another system.
int? _windowsOutputDevices() => Platform.isWindows
    ? DynamicLibrary.open(
        'winmm.dll',
      ).lookupFunction<Uint32 Function(), int Function()>('waveOutGetNumDevs')()
    : null;

/// Marks the running test skipped, and returns true, when there is nothing
/// to play through.
bool _skippedWithNoOutput() {
  if (_windowsOutputDevices() != 0) return false;
  markTestSkipped('No audio output device, so nothing can be played.');
  return true;
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  // In the log of a run, to tell a missing device from a player fault.
  debugPrint('Audio output devices: ${_windowsOutputDevices() ?? 'unknown'}');

  final supported = Platform.isAndroid || Platform.isWindows;
  late Directory dir;
  late JustAudioClipPlayer player;
  late Completer<int> completed;
  late List<String> errors;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('azerpg-clip-player-');
    player = JustAudioClipPlayer(
      scratch: dir,
      prepareTimeout: const Duration(seconds: 5),
    );
    completed = Completer();
    errors = [];
    player
      ..onCompleted = (clip) {
        if (!completed.isCompleted) completed.complete(clip);
      }
      ..onError = (clip, message) => errors.add(message);
  });

  tearDown(() async {
    await player.dispose();
    await dir.delete(recursive: true);
  });

  testWidgets('plays a cached fixture clip, stops, and plays it again', (
    _,
  ) async {
    if (_skippedWithNoOutput()) return;
    final clip = validateClip(
      kokoroWav(length: const Duration(milliseconds: 1500)),
      ClipFormat.wav,
    );
    expect(clip.duration, const Duration(milliseconds: 1500));
    final cache = ClipCache(root: () async => '${dir.path}/speech_clips');
    final key = ClipKey(
      campaignId: 'smoke',
      text: 'A tone.',
      profileId: 'fixture',
      profileRevision: 1,
      model: 'tone',
      voice: 'none',
      settings: const {},
      format: ClipFormat.wav,
    );
    final kept = (await cache.put(key, clip))!;

    final prepared = await player.prepareFile(kept.path);
    final decoded = prepared.duration;
    if (decoded != null) {
      expect(
        (decoded - clip.duration).inMilliseconds.abs(),
        lessThan(100),
        reason: 'decoder: $decoded',
      );
    }
    await player.play();
    final ended = await completed.future.timeout(const Duration(seconds: 10));
    expect(ended, prepared.clip);
    expect(errors, isEmpty);

    // Played again from the cached file, then stopped at once.
    completed = Completer();
    final again = await player.prepareFile((await cache.lookup(key))!.path);
    await player.play();
    await Future<void>.delayed(const Duration(milliseconds: 300));
    await player.stop();
    // No end is reported for a stopped clip.
    await Future<void>.delayed(const Duration(seconds: 2));
    expect(completed.isCompleted, isFalse, reason: 'clip ${again.clip}');
    expect(errors, isEmpty);
  }, skip: !supported);

  // Cloud voices have no speed of their own; the player applies it (#770).
  testWidgets('plays a clip faster when the speed is raised', (_) async {
    if (_skippedWithNoOutput()) return;
    final clip = validateClip(
      kokoroWav(length: const Duration(milliseconds: 2000)),
      ClipFormat.wav,
    );
    await player.setSpeed(2.0);
    final prepared = await player.prepareBytes(clip.bytes, clip.format);
    final watch = Stopwatch()..start();
    await player.play();
    expect(
      await completed.future.timeout(const Duration(seconds: 10)),
      prepared.clip,
    );
    expect(errors, isEmpty);
    expect(
      watch.elapsed,
      lessThan(const Duration(milliseconds: 1700)),
      reason: 'a 2 s clip at 2x should end in about 1 s',
    );
  }, skip: !supported);

  testWidgets('plays a clip from its bytes', (_) async {
    if (_skippedWithNoOutput()) return;
    final clip = validateClip(kokoroWav(), ClipFormat.wav);
    final prepared = await player.prepareBytes(clip.bytes, clip.format);
    await player.play();
    expect(
      await completed.future.timeout(const Duration(seconds: 10)),
      prepared.clip,
    );
  }, skip: !supported);

  // On Windows the player neither loads nor fails such a file; the
  // prepare timeout turns that into a failure.
  testWidgets('a file that is not audio fails to prepare', (_) async {
    final file = File('${dir.path}/not-audio.wav')
      ..writeAsStringSync('{"error":"model not loaded"}');
    await expectLater(
      player.prepareFile(file.path),
      throwsA(isA<ClipPlaybackException>()),
    );
  }, skip: !supported);
}
