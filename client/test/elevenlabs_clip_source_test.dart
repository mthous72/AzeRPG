// ElevenLabs cloud voices (#770): the request, the voice list and what each
// failure says. A fake HTTP client only: no test reaches ElevenLabs, and the
// key is a made-up string.
import 'dart:async';
import 'dart:convert';

import 'package:azerpg_client/services/speech/clip_speech_engine.dart';
import 'package:azerpg_client/services/speech/cloud_voice_errors.dart';
import 'package:azerpg_client/services/speech/elevenlabs_clip_source.dart';
import 'package:azerpg_client/services/speech/wav_clip.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/wav_fixtures.dart';

const _key = 'sk_fakekeyfortests7a1b2c3d4e5f6a7b8c9d';

ClipRequest _request({
  String voice = 'voice-1',
  String text = 'Hello there.',
}) => (text: text, voice: voice, speed: 1.0, format: ClipFormat.wav);

void main() {
  late List<http.Request> requests;
  late bool allowed;
  late String? key;
  late List<String> logs;
  DebugPrintCallback? originalDebugPrint;

  ElevenLabsClipSource source(http.Response Function(http.Request) answer) =>
      ElevenLabsClipSource(
        MockClient((request) async {
          requests.add(request);
          return answer(request);
        }),
        () async => key,
        () async => allowed,
      );

  setUp(() {
    requests = [];
    allowed = true;
    key = _key;
    logs = [];
    originalDebugPrint = debugPrint;
    debugPrint = (message, {wrapWidth}) => logs.add(message ?? '');
  });

  tearDown(() => debugPrint = originalDebugPrint!);

  group('the request', () {
    test('asks for 24 kHz WAV with the key in a header only', () async {
      final wav = kokoroWav();
      final clip = await source((_) => http.Response.bytes(wav, 200))
          .synthesize(_request());

      final request = requests.single;
      expect(request.method, 'POST');
      expect(
        request.url.toString(),
        'https://api.elevenlabs.io/v1/text-to-speech/voice-1'
        '?output_format=wav_24000',
      );
      expect(request.headers['xi-api-key'], _key);
      expect(request.url.toString(), isNot(contains(_key)));
      expect(request.body, isNot(contains(_key)));
      expect(jsonDecode(request.body), {
        'text': 'Hello there.',
        'model_id': 'eleven_flash_v2_5',
      });
      expect(clip, wav);
      expect(
        validateClip(clip, ClipFormat.wav).duration,
        greaterThan(Duration.zero),
      );
    });

    test('an empty voice fails as noVoice, with no request', () async {
      for (final voice in ['', '  ']) {
        await expectLater(
          source((_) => http.Response('', 200))
              .synthesize(_request(voice: voice)),
          throwsA(
            isA<CloudVoiceException>()
                .having((e) => e.problem, 'problem', CloudVoiceProblem.noVoice)
                .having(
                  (e) => e.userMessage,
                  'message',
                  'Choose a voice in Read-aloud settings.',
                ),
          ),
        );
      }
      expect(requests, isEmpty);
    });

    test('a voice that does not exist asks for another', () async {
      await expectLater(
        source((_) => http.Response('{"detail": "x"}', 404))
            .synthesize(_request()),
        throwsA(
          isA<CloudVoiceException>().having(
            (e) => e.problem,
            'problem',
            CloudVoiceProblem.noVoice,
          ),
        ),
      );
    });

    test('speed is the player\'s: the profile leaves it out of the key', () {
      final profile = source((_) => http.Response('', 500)).profile;
      expect(profile.playerSpeed, isTrue);
      expect(profile.settings, {
        'destination': 'https://api.elevenlabs.io',
        'output': 'wav_24000',
      });
      expect(profile.voice, isEmpty);
    });
  });

  group('the voice list', () {
    String page(List<String> ids, {String? next}) => jsonEncode({
      'voices': [
        for (final id in ids) {'voice_id': id, 'name': 'Name $id'},
        {'name': 'no id'},
      ],
      'has_more': next != null,
      'next_page_token': next,
    });

    test('follows next_page_token and maps the voices', () async {
      final elevenlabs = source((request) {
        final token = request.url.queryParameters['next_page_token'];
        return switch (token) {
          null => http.Response(page(['a', 'b'], next: 't1'), 200),
          't1' => http.Response(page(['c'], next: 't2'), 200),
          _ => http.Response(page(['d']), 200),
        };
      });
      final voices = await elevenlabs.voices();
      expect(voices, [
        (name: 'a', locale: 'Name a'),
        (name: 'b', locale: 'Name b'),
        (name: 'c', locale: 'Name c'),
        (name: 'd', locale: 'Name d'),
      ]);
      expect(requests, hasLength(3));
      expect(requests.first.url.path, '/v2/voices');
      expect(requests.first.url.queryParameters['page_size'], '100');
      expect(requests.first.headers['xi-api-key'], _key);
      expect(
        requests.every((r) => r.method == 'GET' && r.body.isEmpty),
        isTrue,
      );
    });

    test('stops after three pages', () async {
      final elevenlabs = source(
        (_) => http.Response(page(['a'], next: 'again'), 200),
      );
      expect(await elevenlabs.voices(), hasLength(3));
      expect(requests, hasLength(3));
    });

    test('still needs a confirmed destination and a key', () async {
      allowed = false;
      await expectLater(
        source((_) => http.Response('{}', 200)).voices(),
        throwsA(
          isA<CloudVoiceException>().having(
            (e) => e.problem,
            'problem',
            CloudVoiceProblem.notConfirmed,
          ),
        ),
      );
      expect(requests, isEmpty);
    });
  });

  group('failures', () {
    Future<CloudVoiceException> failure(
      http.Response Function(http.Request) answer,
    ) async {
      try {
        await source(answer).synthesize(_request());
      } on CloudVoiceException catch (error) {
        return error;
      }
      fail('expected a CloudVoiceException');
    }

    test('each status maps to a problem and a message', () async {
      final cases = <(int, CloudVoiceProblem, String)>[
        (
          401,
          CloudVoiceProblem.badKey,
          'ElevenLabs rejected your key. Check it on the Providers page.',
        ),
        (403, CloudVoiceProblem.badKey, ''),
        (
          402,
          CloudVoiceProblem.noCredit,
          'Your ElevenLabs account is out of credit.',
        ),
        (
          429,
          CloudVoiceProblem.rateLimited,
          'ElevenLabs says the limit is reached. Try again later.',
        ),
        (500, CloudVoiceProblem.unavailable, 'ElevenLabs is unavailable.'),
        (
          422,
          CloudVoiceProblem.rejected,
          'ElevenLabs could not read this passage.',
        ),
      ];
      for (final (status, problem, message) in cases) {
        final error = await failure((_) => http.Response('{}', status));
        expect(error.problem, problem, reason: '$status');
        if (message.isNotEmpty) expect(error.userMessage, message);
      }
    });

    test('no message, string or log line holds the key, URL or body', () async {
      const secretBody = 'SECRET-RESPONSE-BODY';
      for (final status in [401, 403, 402, 429, 500, 422]) {
        final error = await failure(
          (_) => http.Response('{"detail": "$secretBody"}', status),
        );
        for (final text in [error.userMessage, error.toString()]) {
          expect(text, isNot(contains(_key)));
          expect(text, isNot(contains(secretBody)));
          expect(text, isNot(contains('elevenlabs.io')));
          expect(text, isNot(contains('http')));
        }
      }
      for (final line in logs) {
        expect(line, isNot(contains(_key)));
        expect(line, isNot(contains(secretBody)));
        expect(line, isNot(contains('elevenlabs.io')));
      }
    });

    test('a connection failure is offline', () async {
      final elevenlabs = ElevenLabsClipSource(
        MockClient((_) async => throw http.ClientException('no route')),
        () async => key,
        () async => true,
      );
      await expectLater(
        elevenlabs.synthesize(_request()),
        throwsA(
          isA<CloudVoiceException>().having(
            (e) => e.problem,
            'problem',
            CloudVoiceProblem.offline,
          ),
        ),
      );
    });

    test('no answer in 60 seconds is a timeout', () {
      fakeAsync((async) {
        final elevenlabs = ElevenLabsClipSource(
          MockClient((_) => Completer<http.Response>().future),
          () async => key,
          () async => true,
        );
        Object? error;
        unawaited(
          elevenlabs
              .synthesize(_request())
              .then(
                (_) {},
                onError: (Object e) {
                  error = e;
                },
              ),
        );
        async.elapse(const Duration(seconds: 61));
        expect(
          error,
          isA<CloudVoiceException>().having(
            (e) => e.problem,
            'problem',
            CloudVoiceProblem.timedOut,
          ),
        );
      });
    });

    test('an unconfirmed destination sends nothing', () async {
      allowed = false;
      final error = await failure((_) => http.Response('', 200));
      expect(error.problem, CloudVoiceProblem.notConfirmed);
      expect(requests, isEmpty);
    });

    test('a missing key is a rejected key, with no request', () async {
      key = '  ';
      final error = await failure((_) => http.Response('', 200));
      expect(error.problem, CloudVoiceProblem.badKey);
      expect(requests, isEmpty);
    });
  });
}
