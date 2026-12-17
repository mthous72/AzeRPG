// The on-device Kokoro voice as a clip source (#898), and the clip engine's
// progress and stop for a source that takes long (ProgressiveClipSource).
import 'dart:async';
import 'dart:typed_data';

import 'package:azerpg_client/services/speech/clip_cache.dart';
import 'package:azerpg_client/services/speech/clip_speech_engine.dart';
import 'package:azerpg_client/services/speech/kokoro/kokoro_clip_source.dart';
import 'package:azerpg_client/services/speech/kokoro/kokoro_errors.dart';
import 'package:azerpg_client/services/speech/speech_engine.dart';
import 'package:azerpg_client/services/speech/wav_clip.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_clips.dart';
import 'support/fake_kokoro.dart';
import 'support/wav_fixtures.dart';

ClipRequest _request(String text, {String voice = 'af_heart'}) =>
    (text: text, voice: voice, speed: 1.0, format: ClipFormat.wav);

void main() {
  group('KokoroClipSource', () {
    late FakeKokoroSynth synth;
    late KokoroClipSource source;

    setUp(() {
      synth = FakeKokoroSynth();
      source = KokoroClipSource(synth);
    });

    test('makes a WAV the app accepts, at the engine rate', () async {
      final bytes = await source.synthesize(_request('Hello world.'));
      final clip = validateClip(bytes, ClipFormat.wav);
      expect(clip.duration, const Duration(milliseconds: 100));
      // 24 kHz mono 16-bit.
      final view = ByteData.sublistView(clip.bytes);
      expect(view.getUint32(24, Endian.little), 24000);
      expect(view.getUint16(22, Endian.little), 1);
      expect(view.getUint16(34, Endian.little), 16);
    });

    test('says the text as prepared sentences, in the chosen voice', () async {
      await source.synthesize(
        _request('You roll a d20. It is a 17!', voice: 'bm_george'),
      );
      expect(synth.jobs.single.sentences, [
        'You roll a d twenty.',
        'It is a seventeen!',
      ]);
      expect(synth.jobs.single.speaker, 26);
    });

    test('an unknown voice is the default voice', () async {
      await source.synthesize(_request('Hello.', voice: 'zf_xiaobei'));
      expect(synth.jobs.single.speaker, 3);
    });

    test('text with nothing to say is a problem, not an empty clip', () async {
      await expectLater(
        source.synthesize(_request('  ')),
        throwsA(
          isA<KokoroException>().having(
            (e) => e.problem,
            'problem',
            KokoroProblem.noAudio,
          ),
        ),
      );
      expect(synth.jobs, isEmpty);
    });

    test('passes progress and the cancel along', () async {
      final seen = <(int, int)>[];
      await source.synthesizeWithProgress(
        _request('One. Two.'),
        cancel: ClipCancel(),
        onProgress: (done, total) => seen.add((done, total)),
      );
      expect(seen, [(0, 2), (1, 2), (2, 2)]);
    });

    test('offers the 28 English voices, default first among them', () async {
      final voices = await source.voices();
      expect(voices, hasLength(28));
      expect(voices.map((v) => v.name), contains('af_heart'));
      expect(voices.map((v) => v.name).toSet(), hasLength(28));
      expect(voices.where((v) => v.locale == 'en-GB'), hasLength(8));
      expect(voices.where((v) => v.locale == 'en-US'), hasLength(20));
      expect(source.profile.voice, 'af_heart');
    });

    test('its speaker numbers are the model\'s, one each', () {
      final numbers = kokoroEnglishVoices.map((v) => v.speaker).toList();
      expect(numbers, List.generate(28, (i) => i));
      expect(kokoroEnglishVoices[3].name, 'af_heart');
      expect(kokoroEnglishVoices[26].name, 'bm_george');
    });

    test('lets the player apply the speed, so it is not in the clip', () {
      expect(source.profile.playerSpeed, isTrue);
    });
  });

  group('ClipSpeechEngine with a progressive source', () {
    late _SlowSource source;
    late FakeClipPlayer player;
    late MemoryClipFiles files;
    late ClipCache cache;
    late ClipSpeechEngine engine;
    late List<(int, int)> progress;
    late List<String> errors;

    setUp(() {
      source = _SlowSource();
      player = FakeClipPlayer();
      files = MemoryClipFiles();
      cache = ClipCache(root: () async => 'root', files: files);
      progress = [];
      errors = [];
      engine = ClipSpeechEngine(source: source, cache: cache, player: player);
      engine.onProgress = (done, total) {
        progress.add((done, total));
      };
      engine.onError = errors.add;
    });

    tearDown(() => engine.dispose());

    Future<void> speak(String text) async {
      await engine.beginPassage(campaignId: 'c1', pieces: [text]);
      await engine.speak(text);
    }

    test('reports progress, then plays', () async {
      await speak('The door opens.');
      await pumpEventQueue();
      expect(progress, [(0, 2), (1, 2), (2, 2)]);
      expect(player.plays, 1);
    });

    test('stop cancels the work, plays nothing, and caches nothing', () async {
      source.gate = Completer<void>();
      await speak('The door opens.');
      await pumpEventQueue();
      final cancel = source.cancels.single;
      expect(cancel.isCancelled, isFalse);
      await engine.stop();
      expect(cancel.isCancelled, isTrue);
      source.gate!.complete();
      await pumpEventQueue();
      expect(player.plays, 0);
      expect(files.named('.wav'), isEmpty);
      expect(errors, isEmpty, reason: 'a stop is not an error');
    });

    test('speaking another piece cancels the first', () async {
      source.gate = Completer<void>();
      await speak('The door opens.');
      await pumpEventQueue();
      final first = source.cancels.single;
      await engine.beginPassage(campaignId: 'c1', pieces: ['Gold.']);
      source.gate = null;
      await engine.speak('Gold.');
      await pumpEventQueue();
      expect(first.isCancelled, isTrue);
      expect(source.cancels, hasLength(2));
      expect(source.cancels.last.isCancelled, isFalse);
      expect(player.plays, 1);
    });

    test('a replay is a cache hit with no new work', () async {
      await speak('The door opens.');
      await pumpEventQueue();
      player.complete();
      await pumpEventQueue();
      await speak('The door opens.');
      await pumpEventQueue();
      expect(source.cancels, hasLength(1));
      expect(player.plays, 2);
    });

    test('progress from a stopped piece does not reach the next', () async {
      source.gate = Completer<void>();
      await speak('The door opens.');
      await pumpEventQueue();
      progress.clear();
      await engine.stop();
      source.gate!.complete();
      await pumpEventQueue();
      expect(progress, isEmpty);
    });

    test('a failure is shown with the source\'s own message', () async {
      source.failWith = const KokoroException(KokoroProblem.noAudio);
      await speak('The door opens.');
      await pumpEventQueue();
      expect(errors, [KokoroProblem.noAudio.message]);
    });

    test('a source that is not progressive is unchanged', () async {
      final plain = FixtureClipSource();
      final plainEngine = ClipSpeechEngine(
        source: plain,
        cache: cache,
        player: player,
      )..onProgress = (done, total) => progress.add((done, total));
      await plainEngine.beginPassage(campaignId: 'c1', pieces: ['Hi.']);
      await plainEngine.speak('Hi.');
      await pumpEventQueue();
      expect(plain.requests, hasLength(1));
      expect(progress, isEmpty);
      await plainEngine.dispose();
    });
  });
}

/// A progressive source that reports two sentences, waits at [gate], and
/// throws if cancelled.
class _SlowSource implements ProgressiveClipSource {
  final cancels = <ClipCancel>[];
  Completer<void>? gate;
  Object? failWith;

  @override
  ClipProfile get profile => const ClipProfile(
    id: 'slow',
    revision: 1,
    model: 'm',
    voice: 'v',
    playerSpeed: true,
  );

  @override
  ClipFormat get format => ClipFormat.wav;

  @override
  Future<List<SpeechVoice>> voices() async => const [];

  @override
  Future<Uint8List> synthesize(ClipRequest request) =>
      synthesizeWithProgress(request, cancel: ClipCancel());

  @override
  Future<Uint8List> synthesizeWithProgress(
    ClipRequest request, {
    required ClipCancel cancel,
    void Function(int done, int total)? onProgress,
  }) async {
    cancels.add(cancel);
    onProgress?.call(0, 2);
    await gate?.future;
    if (cancel.isCancelled) {
      throw const KokoroException(KokoroProblem.cancelled);
    }
    if (failWith case final error?) throw error;
    onProgress?.call(1, 2);
    onProgress?.call(2, 2);
    return kokoroWav();
  }
}
