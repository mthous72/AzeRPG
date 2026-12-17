// The speech server profile and its clip source (#815): URL building and
// checks, the request, response validation, every failure, discovery, and
// that no failure leaves a cache entry or a secret in a log. A fake HTTP
// client only: no test reaches a speech server, and the key is made up.
import 'dart:async';
import 'dart:convert';

import 'package:azerpg_client/services/speech/clip_cache.dart';
import 'package:azerpg_client/services/speech/clip_speech_engine.dart';
import 'package:azerpg_client/services/speech/speech_server_clip_source.dart';
import 'package:azerpg_client/services/speech/speech_server_errors.dart';
import 'package:azerpg_client/services/speech/speech_server_profile.dart';
import 'package:azerpg_client/services/speech/wav_clip.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/fake_clips.dart';
import 'support/wav_fixtures.dart';

const _key = 'sk-speechserver-fake-key-0123456789';
const _story = 'The hidden lantern guttered in the cellar.';
const _secretBody = 'SECRET-SERVER-DETAIL-do-not-log';

const _profile = SpeechServerProfile(
  name: 'Kokoro',
  baseUrl: 'http://127.0.0.1:8880/v1',
  model: 'kokoro',
  voice: 'af_heart',
);

ClipRequest _request({String text = _story, String voice = 'af_heart'}) =>
    (text: text, voice: voice, speed: 1.0, format: ClipFormat.wav);

Matcher _fails(SpeechServerProblem problem) => throwsA(
  isA<SpeechServerException>().having((e) => e.problem, 'problem', problem),
);

void main() {
  late List<http.Request> requests;
  late SpeechServerProfile? profile;
  late bool allowed;
  late String? key;
  late List<String> logs;
  DebugPrintCallback? originalDebugPrint;

  SpeechServerClipSource source(
    FutureOr<http.Response> Function(http.Request) answer, {
    Duration synthesisTimeout = const Duration(seconds: 5),
  }) => SpeechServerClipSource(
    MockClient((request) async {
      requests.add(request);
      return answer(request);
    }),
    () => profile,
    () async => key,
    () => allowed,
    synthesisTimeout: synthesisTimeout,
  );

  http.Response wav() => http.Response.bytes(
    kokoroWav(),
    200,
    headers: {'content-type': 'audio/wav'},
  );

  setUp(() {
    requests = [];
    profile = _profile;
    allowed = true;
    key = null;
    logs = [];
    originalDebugPrint = debugPrint;
    debugPrint = (message, {wrapWidth}) => logs.add(message ?? '');
  });

  tearDown(() => debugPrint = originalDebugPrint!);

  group('the address', () {
    test('/audio/speech is appended once, with or without /v1', () {
      String speech(String raw) =>
          SpeechServerAddress.parse(raw).speechUri.toString();
      expect(
        speech('http://127.0.0.1:8880/v1'),
        'http://127.0.0.1:8880/v1/audio/speech',
      );
      expect(
        speech('http://127.0.0.1:8880/v1/'),
        'http://127.0.0.1:8880/v1/audio/speech',
      );
      expect(
        speech('  http://127.0.0.1:5005  '),
        'http://127.0.0.1:5005/audio/speech',
      );
      expect(
        speech('https://tts.example.com/api/v1///'),
        'https://tts.example.com/api/v1/audio/speech',
      );
      // Pasting the whole endpoint does not double it.
      expect(
        speech('http://127.0.0.1:8880/v1/audio/speech'),
        'http://127.0.0.1:8880/v1/audio/speech',
      );
    });

    test('discovery addresses sit under the same base', () {
      final address = SpeechServerAddress.parse('http://127.0.0.1:8880/v1');
      expect(
        address.voicesUri.toString(),
        'http://127.0.0.1:8880/v1/audio/voices',
      );
      expect(address.modelsUri.toString(), 'http://127.0.0.1:8880/v1/models');
    });

    test('bad addresses are refused with a message', () {
      for (final bad in [
        '',
        '   ',
        'localhost:8880',
        'ftp://host/v1',
        'file:///etc/passwd',
        'http://',
        'http://user:pass@host/v1',
        'http://host/v1?token=abc',
        'http://host/v1#frag',
        'not a url',
      ]) {
        final address = SpeechServerAddress.parse(bad);
        expect(address.base, isNull, reason: bad);
        expect(address.error, isNotEmpty, reason: bad);
      }
    });

    test('loopback and plain http to another machine are told apart', () {
      expect(
        SpeechServerAddress.parse('http://localhost:8880/v1').isLoopback,
        isTrue,
      );
      expect(
        SpeechServerAddress.parse('http://192.168.1.20:8880').isPlainHttpRemote,
        isTrue,
      );
      expect(
        SpeechServerAddress.parse('https://192.168.1.20:8880')
            .isPlainHttpRemote,
        isFalse,
      );
      expect(
        SpeechServerAddress.parse('http://127.0.0.1:8880').isPlainHttpRemote,
        isFalse,
      );
    });

    test('the destination follows the resolved endpoint', () {
      expect(
        _profile.destination,
        'server@http://127.0.0.1:8880/v1/audio/speech',
      );
      expect(
        _profile.copyWith(baseUrl: 'http://127.0.0.1:8880/v1/').destination,
        _profile.destination,
        reason: 'a trailing slash is the same destination',
      );
      for (final other in [
        'http://127.0.0.1:5005/v1',
        'http://192.168.1.2:8880/v1',
        'https://127.0.0.1:8880/v1',
        'http://127.0.0.1:8880',
      ]) {
        expect(
          _profile.copyWith(baseUrl: other).destination,
          isNot(_profile.destination),
          reason: other,
        );
      }
      expect(_profile.copyWith(baseUrl: 'nope').destination, isNull);
    });

    test('the profile round trips and never holds a key', () {
      final json = _profile.toJson();
      expect(json.keys, ['name', 'baseUrl', 'model', 'voice']);
      expect(SpeechServerProfile.fromJson(json), _profile);
      expect(SpeechServerProfile.fromJson({'name': 'x'}), isNull);
      expect(SpeechServerProfile.fromJson('x'), isNull);
    });
  });

  group('the request', () {
    test('posts to /v1/audio/speech with wav asked for and no key', () async {
      final clip = await source((_) => wav()).synthesize(_request());

      final request = requests.single;
      expect(request.method, 'POST');
      expect(request.url.toString(), 'http://127.0.0.1:8880/v1/audio/speech');
      expect(request.headers.containsKey('Authorization'), isFalse);
      expect(jsonDecode(request.body), {
        'model': 'kokoro',
        'input': _story,
        'voice': 'af_heart',
        'response_format': 'wav',
      });
      expect(
        validateClip(clip, ClipFormat.wav).duration,
        greaterThan(Duration.zero),
      );
    });

    test('a saved key goes in a bearer header and nowhere else', () async {
      key = _key;
      await source((_) => wav()).synthesize(_request());
      final request = requests.single;
      expect(request.headers['Authorization'], 'Bearer $_key');
      expect(request.url.toString(), isNot(contains(_key)));
      expect(request.body, isNot(contains(_key)));
      expect(logs.join(), isNot(contains(_key)));
    });

    test('a blank or unreadable key sends no header', () async {
      key = '   ';
      await source((_) => wav()).synthesize(_request());
      final unreadable = SpeechServerClipSource(
        MockClient((request) async {
          requests.add(request);
          return wav();
        }),
        () => profile,
        () async => throw StateError('no keyring'),
        () => allowed,
      );
      await unreadable.synthesize(_request());
      expect(requests, hasLength(2));
      for (final request in requests) {
        expect(request.headers.containsKey('Authorization'), isFalse);
      }
    });

    test(
      'Orpheus-style: an ignored model and a bare address still work',
      () async {
        profile = const SpeechServerProfile(
          name: 'Orpheus',
          baseUrl: 'http://127.0.0.1:5005/v1',
          model: 'orpheus',
          voice: 'tara',
        );
        await source((_) => wav()).synthesize(_request(voice: 'tara'));
        expect(
          requests.single.url.toString(),
          'http://127.0.0.1:5005/v1/audio/speech',
        );
        expect(jsonDecode(requests.single.body)['voice'], 'tara');
      },
    );

    test('the profile carries model, voice and destination, no secret', () {
      final clipProfile = source((_) => wav()).profile;
      expect(clipProfile.id, 'speech-server');
      expect(clipProfile.model, 'kokoro');
      expect(clipProfile.voice, 'af_heart');
      expect(clipProfile.settings['destination'], _profile.destination);
      expect(clipProfile.playerSpeed, isTrue);
      expect(clipProfile.settings.toString(), isNot(contains('sk-')));
    });

    test('the cache key changes with server, model and voice', () {
      String digest(SpeechServerProfile value) {
        profile = value;
        final p = source((_) => wav()).profile;
        return ClipKey(
          campaignId: 'c',
          text: _story,
          profileId: p.id,
          profileRevision: p.revision,
          model: p.model,
          voice: p.voice,
          settings: p.settings,
          format: ClipFormat.wav,
        ).digest;
      }

      final base = digest(_profile);
      expect(digest(_profile.copyWith(model: 'tts-1')), isNot(base));
      expect(digest(_profile.copyWith(voice: 'af_bella')), isNot(base));
      expect(
        digest(_profile.copyWith(baseUrl: 'http://127.0.0.1:5005/v1')),
        isNot(base),
      );
      expect(digest(_profile.copyWith(name: 'Renamed')), base);
    });
  });

  group('failures', () {
    final cases =
        <
          String,
          ({SpeechServerProblem problem, http.Response Function() response})
        >{
          '401': (
            problem: SpeechServerProblem.unauthorized,
            response: () => http.Response(_secretBody, 401),
          ),
          '403': (
            problem: SpeechServerProblem.unauthorized,
            response: () => http.Response(_secretBody, 403),
          ),
          '404': (
            problem: SpeechServerProblem.notFound,
            response: () => http.Response(_secretBody, 404),
          ),
          '405': (
            problem: SpeechServerProblem.notFound,
            response: () => http.Response(_secretBody, 405),
          ),
          '400 (Kokoro: unknown voice)': (
            problem: SpeechServerProblem.rejected,
            response: () => http.Response(_secretBody, 400),
          ),
          '429': (
            problem: SpeechServerProblem.rateLimited,
            response: () => http.Response(_secretBody, 429),
          ),
          '500': (
            problem: SpeechServerProblem.unavailable,
            response: () => http.Response(_secretBody, 500),
          ),
          'a redirect': (
            problem: SpeechServerProblem.rejected,
            response: () => http.Response(
              '',
              307,
              headers: {'location': 'http://evil.example/v1/audio/speech'},
            ),
          ),
          '200 with a JSON error body': (
            problem: SpeechServerProblem.errorBody,
            response: () => http.Response(
              '{"error": {"message": "$_secretBody"}}',
              200,
              headers: {'content-type': 'application/json'},
            ),
          ),
          '200 with a JSON body and no content type': (
            problem: SpeechServerProblem.errorBody,
            response: () => http.Response('  {"detail": "$_secretBody"}', 200),
          ),
          '200 with nothing': (
            problem: SpeechServerProblem.emptyAudio,
            response: () => http.Response.bytes(Uint8List(0), 200),
          ),
          '200 with a header and no audio (Orpheus, backend down)': (
            problem: SpeechServerProblem.emptyAudio,
            response: () => http.Response.bytes(
              toneWav(length: Duration.zero),
              200,
              headers: {'content-type': 'audio/wav'},
            ),
          ),
          '200 with audio that is not WAV': (
            problem: SpeechServerProblem.invalidAudio,
            response: () => http.Response.bytes(
              Uint8List.fromList(List.filled(400, 0xFF)),
              200,
              headers: {'content-type': 'audio/mpeg'},
            ),
          ),
          '200 with cut-short WAV': (
            problem: SpeechServerProblem.invalidAudio,
            response: () => http.Response.bytes(
              toneWav(dataSize: 1000000),
              200,
              headers: {'content-type': 'audio/wav'},
            ),
          ),
        };

    for (final MapEntry(key: name, value: kase) in cases.entries) {
      test('$name fails clearly and leaves no cache entry', () async {
        key = _key;
        final files = MemoryClipFiles();
        final cache = ClipCache(root: () async => 'root', files: files);
        final player = FakeClipPlayer();
        final engine = ClipSpeechEngine(
          source: source((_) => kase.response()),
          cache: cache,
          player: player,
        );
        final errors = <String>[];
        engine.onError = errors.add;
        await engine.beginPassage(campaignId: 'c1', pieces: [_story]);
        await engine.speak(_story);
        await pumpEventQueue();

        expect(errors.single, SpeechServerException(kase.problem).userMessage);
        expect(cache.digests, isEmpty, reason: 'no cache entry');
        expect(cache.totalBytes, 0);
        expect(player.prepared, isEmpty);
        expect(player.plays, 0);
        final logged = logs.join('\n');
        for (final secret in [_key, _story, _secretBody, '127.0.0.1']) {
          expect(logged, isNot(contains(secret)), reason: secret);
        }
        expect(errors.single, isNot(contains(_secretBody)));
        expect(errors.single, isNot(contains(_key)));
      });
    }

    test('an unreachable server is a clear message, not a hang', () async {
      for (final error in [
        http.ClientException('connection refused $_secretBody'),
        StateError('socket $_secretBody'),
      ]) {
        await expectLater(
          source((_) => throw error).synthesize(_request()),
          _fails(SpeechServerProblem.unreachable),
        );
      }
      expect(logs.join(), isNot(contains(_secretBody)));
    });

    test('a silent server times out', () async {
      await expectLater(
        source(
          (_) => Completer<http.Response>().future,
          synthesisTimeout: const Duration(milliseconds: 30),
        ).synthesize(_request()),
        _fails(SpeechServerProblem.timedOut),
      );
    });

    test('a bad address sends nothing', () async {
      profile = _profile.copyWith(baseUrl: 'ftp://nope');
      await expectLater(
        source((_) => wav()).synthesize(_request()),
        _fails(SpeechServerProblem.badUrl),
      );
      profile = _profile.copyWith(model: ' ');
      await expectLater(
        source((_) => wav()).synthesize(_request()),
        _fails(SpeechServerProblem.incomplete),
      );
      profile = null;
      await expectLater(
        source((_) => wav()).synthesize(_request()),
        _fails(SpeechServerProblem.notConfirmed),
      );
      expect(requests, isEmpty);
    });

    test('an unconfirmed destination sends nothing', () async {
      allowed = false;
      await expectLater(
        source((_) => wav()).synthesize(_request()),
        _fails(SpeechServerProblem.notConfirmed),
      );
      await expectLater(
        source((_) => wav()).voices(),
        _fails(SpeechServerProblem.notConfirmed),
      );
      expect(requests, isEmpty);
    });

    test('every problem has a message free of address and key', () {
      for (final problem in SpeechServerProblem.values) {
        final message = SpeechServerException(problem).userMessage;
        expect(message, isNotEmpty);
        expect(message, isNot(contains('http')));
        expect(message, isNot(contains('sk-')));
      }
    });

    test(
      'a good clip is cached and a following failure keeps it apart',
      () async {
        final files = MemoryClipFiles();
        final cache = ClipCache(root: () async => 'root', files: files);
        var fail = false;
        final engine = ClipSpeechEngine(
          source: source((_) => fail ? http.Response('x', 500) : wav()),
          cache: cache,
          player: FakeClipPlayer(),
        );
        engine.onError = (_) {};
        await engine.beginPassage(campaignId: 'c1', pieces: ['One.', 'Two.']);
        await engine.speak('One.');
        await pumpEventQueue();
        expect(cache.digests, hasLength(1));
        fail = true;
        await engine.speak('Two.');
        await pumpEventQueue();
        expect(cache.digests, hasLength(1));
      },
    );
  });

  group('a Try it preview', () {
    test('asks the server again instead of replaying a cached clip', () async {
      final cache = ClipCache(
        root: () async => 'root',
        files: MemoryClipFiles(),
      );
      var down = false;
      final engine = ClipSpeechEngine(
        source: source((_) => down ? http.Response('x', 500) : wav()),
        cache: cache,
        player: FakeClipPlayer(),
        freshPreviews: true,
      );
      final errors = <String>[];
      engine.onError = errors.add;
      await engine.beginPassage(campaignId: null, pieces: ['Hello.']);
      await engine.speak('Hello.');
      await pumpEventQueue();
      expect(errors, isEmpty);
      expect(cache.digests, hasLength(1));

      down = true;
      final before = requests.length;
      await engine.beginPassage(campaignId: null, pieces: ['Hello.']);
      await engine.speak('Hello.');
      await pumpEventQueue();
      expect(requests.length, before + 1, reason: 'the server was asked');
      expect(errors, hasLength(1));
      expect(cache.digests, isEmpty, reason: 'a failed preview leaves nothing');
    });

    test('a campaign passage still plays from the cache', () async {
      final cache = ClipCache(
        root: () async => 'root',
        files: MemoryClipFiles(),
      );
      final engine = ClipSpeechEngine(
        source: source((_) => wav()),
        cache: cache,
        player: FakeClipPlayer(),
        freshPreviews: true,
      );
      engine.onError = (_) {};
      await engine.beginPassage(campaignId: 'c1', pieces: ['Hello.']);
      await engine.speak('Hello.');
      await pumpEventQueue();
      final before = requests.length;
      await engine.beginPassage(campaignId: 'c1', pieces: ['Hello.']);
      await engine.speak('Hello.');
      await pumpEventQueue();
      expect(requests.length, before, reason: 'no new request');
    });
  });

  group('discovery', () {
    test('Kokoro lists voices as objects and Orpheus as strings', () async {
      key = _key;
      final kokoro = await source(
        (_) => http.Response(
          jsonEncode({
            'voices': [
              {'id': 'af_heart', 'name': 'Heart'},
              {'id': 'bm_george'},
            ],
            'default_voice': 'af_heart',
          }),
          200,
        ),
      ).voices();
      expect(kokoro.map((v) => v.name), ['af_heart', 'bm_george']);
      expect(requests.single.method, 'GET');
      expect(
        requests.single.url.toString(),
        'http://127.0.0.1:8880/v1/audio/voices',
      );
      expect(requests.single.headers['Authorization'], 'Bearer $_key');

      final orpheus = await source(
        (_) => http.Response(
          jsonEncode({
            'status': 'ok',
            'voices': ['tara', 'leah', '', 5],
          }),
          200,
        ),
      ).voices();
      expect(orpheus.map((v) => v.name), ['tara', 'leah']);
    });

    test('models come from data[].id', () async {
      final models = await source(
        (_) => http.Response(
          jsonEncode({
            'data': [
              {'id': 'tts-1'},
              {'id': 'kokoro'},
            ],
          }),
          200,
        ),
      ).models();
      expect(models, ['tts-1', 'kokoro']);
      expect(requests.single.url.path, '/v1/models');
    });

    test('a failed or odd answer throws, and sends no story text', () async {
      await expectLater(
        source((_) => http.Response(_secretBody, 404)).voices(),
        _fails(SpeechServerProblem.notFound),
      );
      await expectLater(
        source((_) => http.Response('not json', 200)).models(),
        _fails(SpeechServerProblem.rejected),
      );
      for (final request in requests) {
        expect(request.method, 'GET');
        expect(request.body, isEmpty);
      }
      expect(logs.join(), isNot(contains(_secretBody)));
    });

    test('discovery never asks to speak', () async {
      await source((_) => http.Response('{"voices": ["tara"]}', 200)).voices();
      expect(requests.single.url.path, isNot(endsWith('/audio/speech')));
    });
  });
}
