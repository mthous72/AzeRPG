// The read-aloud benchmark of #816: a numbered fixture of 8,000 to 10,000
// tokens, a model of what the player hears with one clip ahead, a check that
// the whole fixture plays every sentence once and in order through the real
// service and engine, and a manual run against a real speech server.
//
// The manual run is skipped unless AZERPG_BENCH_URL is set. Example:
//   AZERPG_BENCH_URL=http://127.0.0.1:8880/v1 AZERPG_BENCH_MODEL=kokoro \
//   AZERPG_BENCH_VOICE=af_heart flutter test test/read_aloud_benchmark_test.dart
// Optional: AZERPG_BENCH_KEY (sent only to that server, never printed),
// AZERPG_BENCH_TOKENS (default 9000) and AZERPG_BENCH_MAX (stop after that
// many sentences, for a short trial).
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/services/settings/read_aloud_settings_store.dart';
import 'package:azerpg_client/services/speech/clip_cache.dart';
import 'package:azerpg_client/services/speech/clip_speech_engine.dart';
import 'package:azerpg_client/services/speech/speech_server_access.dart';
import 'package:azerpg_client/services/speech/speech_server_clip_source.dart';
import 'package:azerpg_client/services/speech/speech_server_profile.dart';
import 'package:azerpg_client/services/speech/speech_service.dart';
import 'package:azerpg_client/services/speech/speech_text.dart';
import 'package:azerpg_client/services/speech/wav_clip.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/fake_clips.dart';
import 'support/fake_speech.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/read_aloud_benchmark.dart';
import 'support/wav_fixtures.dart';

const _profile = SpeechServerProfile(
  name: 'Fixture',
  baseUrl: 'http://127.0.0.1:8880/v1',
  model: 'kokoro',
  voice: 'af_heart',
);

MeasuredClip _clip(int synthesisMs, int audioMs, {int bytes = 1000}) => (
  synthesis: Duration(milliseconds: synthesisMs),
  audio: Duration(milliseconds: audioMs),
  bytes: bytes,
);

void main() {
  group('the numbered fixture', () {
    test('is 8,000 to 10,000 tokens and ends in a bare fragment', () {
      final fixture = NumberedFixture();
      expect(fixture.estimatedTokens, inInclusiveRange(8000, 10000));
      expect(fixture.sentences.last, isNot(matches(RegExp(r'[.!?]$'))));
      expect(fixture.sentences.first, contains('Sentence 0001'));
    });

    test('splits into exactly its numbered sentences, in order', () {
      final fixture = NumberedFixture();
      final pieces = speechSentences(speechText(fixture.text));
      expect(pieces, fixture.sentences);
    });
  });

  group('the buffering model', () {
    test('a fast server never leaves a gap', () {
      final report = simulateBuffering([
        _clip(300, 2000),
        _clip(300, 2000),
        _clip(300, 2000),
      ]);
      expect(report.startupDelay, const Duration(milliseconds: 300));
      expect(report.longestGap, Duration.zero);
      expect(report.gaps, 0);
      expect(report.realTimeFactor, closeTo(0.15, 0.001));
    });

    test('a slow server gaps by the shortfall each time', () {
      // 1.7 times slower than real time, as Orpheus warm was (#812).
      final report = simulateBuffering([
        _clip(3400, 2000),
        _clip(3400, 2000),
        _clip(3400, 2000),
      ]);
      expect(report.startupDelay, const Duration(milliseconds: 3400));
      expect(report.longestGap, const Duration(milliseconds: 1400));
      expect(report.totalGap, const Duration(milliseconds: 2800));
      expect(report.gaps, 2);
      expect(report.realTimeFactor, closeTo(1.7, 0.001));
    });

    test('one slow clip gaps once, and the buffer recovers', () {
      final report = simulateBuffering([
        _clip(300, 2000),
        _clip(4000, 2000),
        _clip(300, 2000),
        _clip(300, 2000),
      ]);
      expect(report.longestGap, const Duration(milliseconds: 2000));
      expect(report.gaps, 1);
    });

    test('memory holds two clips and the cache grows by all of them', () {
      final report = simulateBuffering([
        _clip(100, 1000, bytes: 10),
        _clip(100, 1000, bytes: 40),
        _clip(100, 1000, bytes: 20),
      ]);
      expect(report.peakBytesHeld, 60);
      expect(report.cacheBytes, 70);
    });

    test('no clips, no report', () {
      expect(simulateBuffering(const []).longestGap, Duration.zero);
    });
  });

  test('the whole fixture plays every sentence once, in order', () async {
    final fixture = NumberedFixture();
    final inputs = <String>[];
    final settings = ReadAloudSettingsStore(MemoryDatabase());
    final player = FakeClipPlayer();
    final access = SpeechServerAccess(InMemorySecureKeyStore(), settings);
    final source = SpeechServerClipSource(
      MockClient((request) async {
        inputs.add(jsonDecode(request.body)['input'] as String);
        return http.Response.bytes(
          kokoroWav(),
          200,
          headers: {'content-type': 'audio/wav'},
        );
      }),
      () => settings.speechServer,
      access.readKey,
      () => access.canUse,
    );
    final engine = ClipSpeechEngine(
      source: source,
      cache: ClipCache(root: () async => 'root', files: MemoryClipFiles()),
      player: player,
      prefetchAhead: true,
    );
    final speech = SpeechService(
      engine: FakeSpeechEngine(),
      settings: settings,
      server: access,
      serverEngine: () => engine,
      serverSource: source,
      staleDone: Duration.zero,
    );
    addTearDown(speech.dispose);
    await settings.saveSpeechServer(_profile);
    await settings.confirmServer(_profile);
    await settings.selectServer();

    await speech.play('fixture', fixture.text);
    await pumpEventQueue();
    for (var i = 0; i < fixture.sentences.length; i++) {
      expect(speech.playingKey, 'fixture', reason: 'sentence $i');
      player.complete();
      await pumpEventQueue();
    }
    expect(speech.playingKey, isNull);
    expect(inputs, fixture.sentences, reason: 'each once, in order');
    expect(player.plays, fixture.sentences.length);
  });

  group('against a real speech server', () {
    final env = Platform.environment;
    final url = env['AZERPG_BENCH_URL'];

    test(
      'measures startup, longest gap, memory, cache growth and real-time factor',
      () async {
        final profile = SpeechServerProfile(
          name: 'Benchmark',
          baseUrl: url!,
          model: env['AZERPG_BENCH_MODEL'] ?? 'kokoro',
          voice: env['AZERPG_BENCH_VOICE'] ?? 'af_heart',
        );
        final key = env['AZERPG_BENCH_KEY'];
        final client = http.Client();
        addTearDown(client.close);
        final source = SpeechServerClipSource(
          client,
          () => profile,
          () async => key,
          () => true,
        );
        final fixture = NumberedFixture(
          targetTokens: int.tryParse(env['AZERPG_BENCH_TOKENS'] ?? '') ?? 9000,
        );
        final max = int.tryParse(env['AZERPG_BENCH_MAX'] ?? '');
        final sentences = max == null
            ? fixture.sentences
            : fixture.sentences.take(max).toList();

        final rssBefore = ProcessInfo.currentRss;
        var rssPeak = rssBefore;
        final clips = <MeasuredClip>[];
        for (final sentence in sentences) {
          final watch = Stopwatch()..start();
          final bytes = await source.synthesize((
            text: sentence,
            voice: profile.voice,
            speed: 1.0,
            format: ClipFormat.wav,
          ));
          watch.stop();
          final clip = validateClip(bytes, ClipFormat.wav);
          clips.add((
            synthesis: watch.elapsed,
            audio: clip.duration,
            bytes: bytes.length,
          ));
          rssPeak = rssPeak > ProcessInfo.currentRss
              ? rssPeak
              : ProcessInfo.currentRss;
        }
        final report = simulateBuffering(clips);
        String s(Duration d) => (d.inMilliseconds / 1000).toStringAsFixed(2);
        // ignore: avoid_print
        print(
          [
            '| Measure | Value |',
            '|---|---|',
            '| Server | ${profile.model} / ${profile.voice} |',
            '| Fixture | ${sentences.length} sentences, '
                '${fixture.words} words, ${fixture.text.length} characters, '
                '~${fixture.estimatedTokens} tokens '
                '(characters / ${NumberedFixture.charactersPerToken}; no '
                'tokenizer) |',
            '| Startup delay | ${s(report.startupDelay)} s |',
            '| Longest audible gap | ${s(report.longestGap)} s |',
            '| Total gap / gaps over 0.25 s | ${s(report.totalGap)} s / '
                '${report.gaps} |',
            '| Real-time factor | ${report.realTimeFactor.toStringAsFixed(3)} |',
            '| Peak clip bytes held | ${report.peakBytesHeld} |',
            '| Cache growth | ${report.cacheBytes} bytes |',
            '| Process memory growth | ${rssPeak - rssBefore} bytes |',
          ].join('\n'),
        );
        expect(clips, isNotEmpty);
      },
      skip: url == null
          ? 'Set AZERPG_BENCH_URL to run against a speech server.'
          : false,
      timeout: const Timeout(Duration(hours: 2)),
    );
  });
}
