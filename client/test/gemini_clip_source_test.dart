// Gemini cloud voices (#770): the request, the audio in the answer, and what
// each failure says. A fake HTTP client only: no test reaches Google, and
// the key is a made-up string.
import 'dart:async';
import 'dart:convert';

import 'package:azerpg_client/services/speech/clip_speech_engine.dart';
import 'package:azerpg_client/services/speech/cloud_voice_errors.dart';
import 'package:azerpg_client/services/speech/gemini_clip_source.dart';
import 'package:azerpg_client/services/speech/wav_clip.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/wav_fixtures.dart';

const _key = 'AIzaFakeKeyForTests7xQ2mN8pL4vR9tW3yZ6a';

ClipRequest _request({String voice = 'Kore', String text = 'Hello there.'}) =>
    (text: text, voice: voice, speed: 1.0, format: ClipFormat.wav);

String _answer(Uint8List audio, {String type = 'audio'}) => jsonEncode({
  'steps': [
    {
      'type': 'model_output',
      'content': [
        {'type': 'text', 'text': 'ignored'},
        {'type': type, 'data': base64Encode(audio)},
      ],
    },
  ],
});

void main() {
  late List<http.Request> requests;
  late bool allowed;
  late String? key;
  late List<String> logs;
  DebugPrintCallback? originalDebugPrint;

  GeminiClipSource source(http.Response Function(http.Request) answer) =>
      GeminiClipSource(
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
    test('goes to v1beta/interactions with the key in a header only', () async {
      final wav = kokoroWav();
      final clip = await source((_) => http.Response(_answer(wav), 200))
          .synthesize(_request());

      final request = requests.single;
      expect(request.method, 'POST');
      expect(
        request.url.toString(),
        'https://generativelanguage.googleapis.com/v1beta/interactions',
      );
      expect(request.headers['x-goog-api-key'], _key);
      expect(request.headers['Content-Type'], contains('application/json'));
      expect(request.url.toString(), isNot(contains(_key)));
      expect(request.body, isNot(contains(_key)));

      final body = jsonDecode(request.body) as Map<String, Object?>;
      expect(body['model'], 'gemini-3.8-flash-tts');
      expect(body['input'], [
        {
          'type': 'user_input',
          'content': [
            {'type': 'text', 'text': 'Hello there.'},
          ],
        },
      ]);
      expect(body['response_format'], {'type': 'audio'});
      expect(body['generation_config'], {
        'speech_config': [
          {'voice': 'Kore'},
        ],
      });
      expect(
        validateClip(clip, ClipFormat.wav).duration,
        greaterThan(Duration.zero),
      );
    });

    test('uses the voice it is given, and Kore for none', () async {
      final gemini = source((_) => http.Response(_answer(kokoroWav()), 200));
      await gemini.synthesize(_request(voice: 'Puck'));
      await gemini.synthesize(_request(voice: ''));
      final voices = [
        for (final request in requests)
          (jsonDecode(request.body)['generation_config']['speech_config']
              as List)[0]['voice'],
      ];
      expect(voices, ['Puck', 'Kore']);
    });

    test('speed is the player\'s: the profile leaves it out of the key', () {
      final gemini = source((_) => http.Response('', 500));
      expect(gemini.profile.playerSpeed, isTrue);
      expect(gemini.profile.settings.keys, ['destination']);
    });

    test('offers its thirty voices', () async {
      final voices = await source((_) => http.Response('', 500)).voices();
      expect(voices, hasLength(30));
      expect(voices.first.name, 'Kore');
      expect(requests, isEmpty);
    });
  });

  group('the audio', () {
    test('a RIFF answer is returned as it is', () async {
      final wav = kokoroWav();
      final clip = await source((_) => http.Response(_answer(wav), 200))
          .synthesize(_request());
      expect(clip, wav);
    });

    test('headerless PCM is wrapped as 24 kHz mono 16-bit', () async {
      final pcm = Uint8List(4800); // 100 ms of silence at 24 kHz
      final clip = await source((_) => http.Response(_answer(pcm), 200))
          .synthesize(_request());
      expect(String.fromCharCodes(clip.sublist(0, 4)), 'RIFF');
      final valid = validateClip(clip, ClipFormat.wav);
      expect(valid.duration, const Duration(milliseconds: 100));
    });

    test('wavFromPcm16 writes a header the validator accepts', () {
      final wav = wavFromPcm16(Uint8List(48000), sampleRate: 24000);
      expect(wav, hasLength(44 + 48000));
      expect(
        validateClip(wav, ClipFormat.wav).duration,
        const Duration(seconds: 1),
      );
    });

    test('takes the last audio item', () async {
      final first = kokoroWav(length: const Duration(milliseconds: 200));
      final last = kokoroWav(length: const Duration(milliseconds: 600));
      final body = jsonEncode({
        'steps': [
          {
            'content': [
              {'type': 'audio', 'data': base64Encode(first)},
            ],
          },
          {
            'content': [
              {'type': 'audio', 'data': base64Encode(last)},
            ],
          },
        ],
      });
      final clip = await source((_) => http.Response(body, 200))
          .synthesize(_request());
      expect(clip, last);
    });

    test('no audio item is rejected', () async {
      for (final body in [
        _answer(kokoroWav(), type: 'text'),
        '{"steps": []}',
        'not json',
        '{}',
      ]) {
        await expectLater(
          source((_) => http.Response(body, 200)).synthesize(_request()),
          throwsA(
            isA<CloudVoiceException>().having(
              (e) => e.problem,
              'problem',
              CloudVoiceProblem.rejected,
            ),
          ),
          reason: body,
        );
      }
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
      const keyInvalid =
          '{"error": {"code": 400, "message": "API key not valid. Please '
          'pass a valid API key."}}';
      final cases = <(int, String, CloudVoiceProblem, String)>[
        (
          401,
          '',
          CloudVoiceProblem.badKey,
          'Gemini rejected your key. Check it on the Providers page.',
        ),
        (403, '', CloudVoiceProblem.badKey, ''),
        (400, keyInvalid, CloudVoiceProblem.badKey, ''),
        (
          400,
          '{"error": {"message": "bad text"}}',
          CloudVoiceProblem.rejected,
          'Gemini could not read this passage.',
        ),
        (
          402,
          '',
          CloudVoiceProblem.noCredit,
          'Your Gemini account is out of credit.',
        ),
        (
          429,
          '{"error": {"status": "RESOURCE_EXHAUSTED"}}',
          CloudVoiceProblem.rateLimited,
          'Gemini says the limit is reached. Try again later.',
        ),
        (500, '', CloudVoiceProblem.unavailable, 'Gemini is unavailable.'),
        (404, '', CloudVoiceProblem.rejected, ''),
      ];
      for (final (status, body, problem, message) in cases) {
        final error = await failure((_) => http.Response(body, status));
        expect(error.problem, problem, reason: '$status $body');
        if (message.isNotEmpty) expect(error.userMessage, message);
      }
    });

    test('no message, string or log line holds the key, URL or body', () async {
      const secretBody = 'SECRET-RESPONSE-BODY';
      for (final status in [400, 401, 403, 402, 429, 500, 404]) {
        final error = await failure(
          (_) => http.Response('{"error": "$secretBody"}', status),
        );
        for (final text in [error.userMessage, error.toString()]) {
          expect(text, isNot(contains(_key)));
          expect(text, isNot(contains(secretBody)));
          expect(text, isNot(contains('googleapis')));
          expect(text, isNot(contains('http')));
        }
      }
      for (final line in logs) {
        expect(line, isNot(contains(_key)));
        expect(line, isNot(contains(secretBody)));
        expect(line, isNot(contains('googleapis')));
      }
      expect(logs, isNotEmpty);
    });

    test('a connection failure is offline', () async {
      final gemini = GeminiClipSource(
        MockClient((_) async => throw http.ClientException('no route')),
        () async => key,
        () async => true,
      );
      await expectLater(
        gemini.synthesize(_request()),
        throwsA(
          isA<CloudVoiceException>()
              .having((e) => e.problem, 'problem', CloudVoiceProblem.offline)
              .having(
                (e) => e.userMessage,
                'message',
                'Could not reach Gemini. Check your connection.',
              ),
        ),
      );
    });

    test('no answer in 60 seconds is a timeout', () {
      fakeAsync((async) {
        final gemini = GeminiClipSource(
          MockClient((_) => Completer<http.Response>().future),
          () async => key,
          () async => true,
        );
        Object? error;
        unawaited(
          gemini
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
          isA<CloudVoiceException>()
              .having((e) => e.problem, 'problem', CloudVoiceProblem.timedOut)
              .having(
                (e) => e.userMessage,
                'message',
                'Gemini took too long to answer.',
              ),
        );
      });
    });

    test('a missing key is a rejected key, with no request', () async {
      key = null;
      final error = await failure((_) => http.Response('', 200));
      expect(error.problem, CloudVoiceProblem.badKey);
      expect(requests, isEmpty);
    });

    test('an unconfirmed destination sends nothing', () async {
      allowed = false;
      final error = await failure((_) => http.Response('', 200));
      expect(error.problem, CloudVoiceProblem.notConfirmed);
      expect(requests, isEmpty);
    });
  });
}
