// The speech server profile on screen (#815): the form, the resolved
// destination, the consent, discovery that never blocks typing, Try it, and
// the messages for each failure. Fake HTTP client, fake player, in-memory key
// store: nothing is sent anywhere.
import 'dart:convert';

import 'package:azerpg_client/screens/widgets/play/read_aloud.dart';
import 'package:azerpg_client/services/secure_key_store.dart';
import 'package:azerpg_client/services/settings/read_aloud_settings_store.dart';
import 'package:azerpg_client/services/speech/clip_cache.dart';
import 'package:azerpg_client/services/speech/clip_speech_engine.dart';
import 'package:azerpg_client/services/speech/speech_engine.dart';
import 'package:azerpg_client/services/speech/speech_server_access.dart';
import 'package:azerpg_client/services/speech/speech_server_clip_source.dart';
import 'package:azerpg_client/services/speech/speech_server_errors.dart';
import 'package:azerpg_client/services/speech/speech_server_profile.dart';
import 'package:azerpg_client/services/speech/speech_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_clips.dart';
import 'support/fake_speech.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/wav_fixtures.dart';

const _key = 'sk-speechserver-fake-key-0123456789';
const _storyKey = 'sk-or-story-provider-key-abcdefghij';
const _speechUrl = 'http://127.0.0.1:8880/v1/audio/speech';

void main() {
  late MemoryDatabase database;
  late ReadAloudSettingsStore settings;
  late InMemorySecureKeyStore keys;
  late FakeSpeechEngine device;
  late FakeClipPlayer player;
  late ClipCache cache;
  late List<http.Request> requests;
  late http.Response Function(http.Request) answer;
  late SpeechService speech;
  late List<String> logs;
  DebugPrintCallback? originalDebugPrint;

  SpeechService build({List<SpeechVoice>? deviceVoices}) {
    device = FakeSpeechEngine(voices: deviceVoices);
    final access = SpeechServerAccess(keys, settings);
    final source = SpeechServerClipSource(
      MockClient((request) async {
        requests.add(request);
        return answer(request);
      }),
      () => settings.speechServer,
      access.readKey,
      () => access.canUse,
    );
    final engine = ClipSpeechEngine(
      source: source,
      cache: cache,
      player: player,
    );
    return SpeechService(
      engine: device,
      settings: settings,
      server: access,
      serverEngine: () => engine,
      serverSource: source,
      staleDone: Duration.zero,
    );
  }

  http.Response wav(http.Request _) => http.Response.bytes(
    kokoroWav(),
    200,
    headers: {'content-type': 'audio/wav'},
  );

  setUp(() {
    database = MemoryDatabase();
    settings = ReadAloudSettingsStore(database);
    keys = InMemorySecureKeyStore();
    player = FakeClipPlayer();
    cache = ClipCache(root: () async => 'root', files: MemoryClipFiles());
    requests = [];
    answer = wav;
    logs = [];
    originalDebugPrint = debugPrint;
    debugPrint = (message, {wrapWidth}) => logs.add(message ?? '');
    speech = build();
    addTearDown(() => speech.dispose());
  });

  Future<void> pumpDialog(WidgetTester tester) async {
    tester.view.physicalSize = const Size(700, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(speech.stop);
    // Restored here, in the test body's teardown, so it runs before the
    // framework checks that no debug variable was left changed.
    addTearDown(() => debugPrint = originalDebugPrint!);
    await speech.ensureReady();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ReadAloudDialog(speech: speech, settings: settings),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> chooseServer(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('read-aloud-provider')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Speech server').last);
    await tester.pumpAndSettle();
  }

  Future<void> fill(
    WidgetTester tester, {
    String url = 'http://127.0.0.1:8880/v1',
    String model = 'kokoro',
    String voice = 'af_heart',
    String key = '',
  }) async {
    await tester.enterText(find.byKey(const Key('speech-server-url')), url);
    await tester.enterText(find.byKey(const Key('speech-server-model')), model);
    await tester.enterText(find.byKey(const Key('speech-server-voice')), voice);
    if (key.isNotEmpty) {
      await tester.enterText(find.byKey(const Key('speech-server-key')), key);
    }
    await tester.pump();
  }

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('speech-server-save')));
    await tester.pumpAndSettle();
  }

  Future<void> useServer(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('speech-server-confirm-use')));
    await tester.pumpAndSettle();
  }

  Future<void> setUpConfirmed([SpeechServerProfile? profile]) async {
    final chosen =
        profile ??
        const SpeechServerProfile(
          name: 'Kokoro',
          baseUrl: 'http://127.0.0.1:8880/v1',
          model: 'kokoro',
          voice: 'af_heart',
        );
    await settings.saveSpeechServer(chosen);
    await settings.confirmServer(chosen);
    await settings.selectServer();
  }

  group('the settings with no device voice', () {
    testWidgets('show, with Speech server offered and Try it disabled', (
      tester,
    ) async {
      speech.dispose();
      speech = build(deviceVoices: const []);
      await pumpDialog(tester);
      expect(speech.available, isFalse);
      expect(find.byKey(const Key('read-aloud-provider')), findsOneWidget);
      await tester.tap(find.byKey(const Key('read-aloud-provider')));
      await tester.pumpAndSettle();
      expect(find.text('Speech server'), findsOneWidget);
      await tester.tapAt(Offset.zero);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('read-aloud-no-device-voice')),
        findsOneWidget,
      );
      final tryIt = tester.widget<TextButton>(
        find.byKey(const Key('read-aloud-try')),
      );
      expect(tryIt.onPressed, isNull);
    });

    testWidgets('a device with a voice keeps its voice list', (tester) async {
      await pumpDialog(tester);
      expect(find.byKey(const Key('read-aloud-voice')), findsOneWidget);
      expect(find.byKey(const Key('read-aloud-no-device-voice')), findsNothing);
      expect(find.byKey(const Key('speech-server-form')), findsNothing);
    });
  });

  group('the profile form', () {
    testWidgets('shows the resolved destination as the address is typed', (
      tester,
    ) async {
      await pumpDialog(tester);
      await chooseServer(tester);
      expect(find.byKey(const Key('speech-server-form')), findsOneWidget);
      // Nothing is chosen or sent until it is saved and confirmed.
      expect(settings.serverSelected, isFalse);

      await tester.enterText(
        find.byKey(const Key('speech-server-url')),
        'http://127.0.0.1:8880/v1',
      );
      await tester.pump();
      expect(find.text('Text will be sent to $_speechUrl'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('speech-server-url')),
        'ftp://nope',
      );
      await tester.pump();
      expect(
        find.text('The address must start with http:// or https://.'),
        findsOneWidget,
      );
    });

    testWidgets('warns about plain http to another machine', (tester) async {
      await pumpDialog(tester);
      await chooseServer(tester);
      await tester.enterText(
        find.byKey(const Key('speech-server-url')),
        'http://192.168.1.20:8880/v1',
      );
      await tester.pump();
      expect(
        find.byKey(const Key('speech-server-http-warning')),
        findsOneWidget,
      );
      await tester.enterText(
        find.byKey(const Key('speech-server-url')),
        'http://localhost:8880/v1',
      );
      await tester.pump();
      expect(find.byKey(const Key('speech-server-http-warning')), findsNothing);
    });

    testWidgets('refuses a bad address, a missing model and a missing voice', (
      tester,
    ) async {
      await pumpDialog(tester);
      await chooseServer(tester);
      await fill(tester, url: 'nope');
      await save(tester);
      expect(find.byKey(const Key('speech-server-save-error')), findsOneWidget);
      expect(settings.speechServer, isNull);

      await fill(tester, model: '');
      await save(tester);
      expect(find.textContaining('Enter a model'), findsOneWidget);

      await fill(tester, voice: '');
      await save(tester);
      expect(find.text('Enter a voice.'), findsOneWidget);
      expect(settings.speechServer, isNull);
      expect(find.byKey(const Key('speech-server-confirm-use')), findsNothing);
      expect(requests, isEmpty);
    });

    testWidgets('saving asks which address gets the text, once', (
      tester,
    ) async {
      await keys.writeProviderKey(SecureKeyStore.openRouterId, _storyKey);
      await pumpDialog(tester);
      await chooseServer(tester);
      await fill(tester, key: _key);
      await save(tester);

      expect(
        find.byKey(const Key('speech-server-confirm-address')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('speech-server-confirm-address')),
          matching: find.text(_speechUrl),
        ),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(find.byKey(const Key('speech-server-confirm-text')))
            .data,
        allOf(contains(_speechUrl), contains('cannot tell')),
      );
      // Not chosen until the player agrees.
      expect(settings.serverReady, isFalse);

      await useServer(tester);
      expect(settings.serverReady, isTrue);
      expect(settings.speechServer?.model, 'kokoro');
      expect(requests, isEmpty, reason: 'consent sends nothing');
      // The key went to its own entry; the story key is as it was.
      expect(await keys.readProviderKey(speechServerKeyId), _key);
      expect(
        await keys.readProviderKey(SecureKeyStore.openRouterId),
        _storyKey,
      );
      expect(find.byKey(const Key('speech-server-remove-key')), findsOneWidget);
      // The key is not shown or saved in the settings.
      expect(jsonEncode(database.settings), isNot(contains(_key)));

      // Saving again at the same address does not ask again.
      await tester.tap(find.byKey(const Key('speech-server-save')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('speech-server-confirm-use')), findsNothing);
    });

    testWidgets('Cancel keeps the profile but does not choose it', (
      tester,
    ) async {
      await pumpDialog(tester);
      await chooseServer(tester);
      await fill(tester);
      await save(tester);
      await tester.tap(find.byKey(const Key('speech-server-confirm-cancel')));
      await tester.pumpAndSettle();
      expect(settings.speechServer?.baseUrl, 'http://127.0.0.1:8880/v1');
      expect(settings.serverSelected, isFalse);
      expect(settings.serverReady, isFalse);
      expect(
        database.settings[ReadAloudSettingsStore.cloudConfirmedKey],
        isNull,
      );
    });

    testWidgets('another address asks again, with Not ready until it does', (
      tester,
    ) async {
      await setUpConfirmed();
      await pumpDialog(tester);
      expect(find.byKey(const Key('speech-server-form')), findsOneWidget);
      expect(find.byKey(const Key('speech-server-not-ready')), findsNothing);

      await fill(tester, url: 'http://127.0.0.1:5005/v1', voice: 'tara');
      await save(tester);
      expect(
        find.byKey(const Key('speech-server-confirm-use')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('speech-server-confirm-address')),
          matching: find.text('http://127.0.0.1:5005/v1/audio/speech'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('speech-server-confirm-cancel')));
      await tester.pumpAndSettle();
      expect(settings.serverReady, isFalse);
      expect(find.byKey(const Key('speech-server-not-ready')), findsOneWidget);
      expect(find.textContaining('read by your device'), findsWidgets);

      await save(tester);
      await useServer(tester);
      expect(settings.serverReady, isTrue);
      expect(find.byKey(const Key('speech-server-not-ready')), findsNothing);
    });

    testWidgets('choosing Device again stops using the server', (tester) async {
      await setUpConfirmed();
      await pumpDialog(tester);
      await tester.tap(find.byKey(const Key('read-aloud-provider')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Device').last);
      await tester.pumpAndSettle();
      expect(settings.serverSelected, isFalse);
      expect(find.byKey(const Key('speech-server-form')), findsNothing);
      // Choosing the server again needs no second confirmation.
      await chooseServer(tester);
      expect(settings.serverReady, isTrue);
    });

    testWidgets('the speech server leaves the story provider alone', (
      tester,
    ) async {
      await keys.writeProviderKey(SecureKeyStore.openRouterId, _storyKey);
      database.settings['story_provider'] = 'openrouter';
      database.settings['story_model'] = 'some/model';
      await pumpDialog(tester);
      await chooseServer(tester);
      await fill(tester, key: _key);
      await save(tester);
      await useServer(tester);
      await tester.tap(find.byKey(const Key('read-aloud-try')));
      await tester.pump();
      await tester.runAsync(pumpEventQueue);
      await tester.pumpAndSettle();
      expect(database.settings['story_provider'], 'openrouter');
      expect(database.settings['story_model'], 'some/model');
      expect(keys.readIds, isNot(contains(SecureKeyStore.openRouterId)));
      expect(requests.single.headers['Authorization'], 'Bearer $_key');
    });
  });

  group('discovery', () {
    testWidgets('is off until the address is confirmed', (tester) async {
      await pumpDialog(tester);
      await chooseServer(tester);
      await fill(tester);
      for (final key in [
        'speech-server-find-voices',
        'speech-server-find-models',
      ]) {
        expect(
          tester.widget<OutlinedButton>(find.byKey(Key(key))).onPressed,
          isNull,
        );
      }
      expect(find.byKey(const Key('speech-server-find-hint')), findsOneWidget);
      expect(requests, isEmpty);
    });

    testWidgets('fills a list, and typing still works', (tester) async {
      await setUpConfirmed();
      answer = (request) => request.url.path.endsWith('/models')
          ? http.Response(
              jsonEncode({
                'data': [
                  {'id': 'kokoro'},
                  {'id': 'tts-1'},
                ],
              }),
              200,
            )
          : http.Response(
              jsonEncode({
                'voices': [
                  {'id': 'af_heart'},
                  {'id': 'bm_george'},
                ],
              }),
              200,
            );
      await pumpDialog(tester);
      await tester.tap(find.byKey(const Key('speech-server-find-voices')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('speech-server-find-models')));
      await tester.pumpAndSettle();
      expect(requests.map((r) => r.url.path), [
        '/v1/audio/voices',
        '/v1/models',
      ]);
      expect(
        find.byKey(const Key('speech-server-voices-found')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('speech-server-voices-found')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('bm_george').last);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('speech-server-voice')))
            .controller!
            .text,
        'bm_george',
      );
      // Finding is not a test: the saved profile is unchanged.
      expect(settings.speechServer?.voice, 'af_heart');
    });

    testWidgets('a failed request leaves manual entry usable', (tester) async {
      await setUpConfirmed();
      answer = (_) => http.Response('nope', 404);
      await pumpDialog(tester);
      await tester.tap(find.byKey(const Key('speech-server-find-voices')));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('has no speech endpoint at this address'),
        findsOneWidget,
      );
      expect(
        find.textContaining('You can still type the voice'),
        findsOneWidget,
      );

      await tester.enterText(
        find.byKey(const Key('speech-server-voice')),
        'bf_emma',
      );
      await tester.tap(find.byKey(const Key('speech-server-save')));
      await tester.pumpAndSettle();
      expect(settings.speechServer?.voice, 'bf_emma');
      expect(settings.serverReady, isTrue);
    });

    testWidgets('an answer with no voices says so', (tester) async {
      await setUpConfirmed();
      answer = (_) => http.Response('{"voices": []}', 200);
      await pumpDialog(tester);
      await tester.tap(find.byKey(const Key('speech-server-find-voices')));
      await tester.pumpAndSettle();
      expect(find.textContaining('listed no voices'), findsOneWidget);
    });
  });

  group('Try it', () {
    testWidgets('sends the fixed phrase, and the clip plays', (tester) async {
      await setUpConfirmed();
      await pumpDialog(tester);
      await tester.tap(find.byKey(const Key('read-aloud-try')));
      await tester.pump();
      await tester.pump();
      expect(find.text('Loading voice', skipOffstage: false), findsNothing);
      await tester.runAsync(pumpEventQueue);
      await tester.pump();

      expect(requests, hasLength(1));
      expect(jsonDecode(requests.single.body)['input'], ReadAloudDialog.sample);
      expect(requests.single.url.toString(), _speechUrl);
      // Decoded and playing: not just reachable.
      expect(player.prepared, hasLength(1));
      expect(player.plays, 1);
      expect(device.spoken, isEmpty);
    });

    testWidgets('the intro names the address that gets the text', (
      tester,
    ) async {
      await setUpConfirmed();
      await pumpDialog(tester);
      expect(
        find.textContaining('Narration is sent to $_speechUrl'),
        findsOneWidget,
      );
    });

    for (final (status, message) in [
      (401, const SpeechServerException(SpeechServerProblem.unauthorized)),
      (403, const SpeechServerException(SpeechServerProblem.unauthorized)),
      (404, const SpeechServerException(SpeechServerProblem.notFound)),
      (405, const SpeechServerException(SpeechServerProblem.notFound)),
      (400, const SpeechServerException(SpeechServerProblem.rejected)),
      (500, const SpeechServerException(SpeechServerProblem.unavailable)),
    ]) {
      testWidgets('HTTP $status shows its message, with no cache entry', (
        tester,
      ) async {
        await setUpConfirmed();
        answer = (_) => http.Response('SECRET-BODY', status);
        await pumpDialog(tester);
        await tester.tap(find.byKey(const Key('read-aloud-try')));
        await tester.pump();
        await tester.runAsync(pumpEventQueue);
        await tester.pumpAndSettle();
        expect(find.text(message.userMessage), findsOneWidget);
        expect(find.textContaining('SECRET-BODY'), findsNothing);
        expect(cache.digests, isEmpty);
        expect(player.plays, 0);
        // The device voice is offered as the fallback.
        expect(find.byKey(const Key('read-aloud-use-device')), findsOneWidget);
        expect(logs.join(), isNot(contains('SECRET-BODY')));
      });
    }

    testWidgets('a JSON error, empty audio and invalid audio each say so', (
      tester,
    ) async {
      await setUpConfirmed();
      final cases = <http.Response, SpeechServerProblem>{
        http.Response('{"error": "x"}', 200): SpeechServerProblem.errorBody,
        http.Response.bytes(const [], 200): SpeechServerProblem.emptyAudio,
        http.Response.bytes(List.filled(300, 7), 200):
            SpeechServerProblem.invalidAudio,
      };
      await pumpDialog(tester);
      for (final MapEntry(key: response, value: problem) in cases.entries) {
        answer = (_) => response;
        await tester.tap(find.byKey(const Key('read-aloud-try')));
        await tester.pump();
        await tester.runAsync(pumpEventQueue);
        await tester.pumpAndSettle();
        expect(
          find.text(SpeechServerException(problem).userMessage),
          findsOneWidget,
          reason: problem.name,
        );
      }
      expect(cache.digests, isEmpty);
    });

    testWidgets('an unreachable server says so', (tester) async {
      await setUpConfirmed();
      answer = (_) => throw http.ClientException('refused');
      await pumpDialog(tester);
      await tester.tap(find.byKey(const Key('read-aloud-try')));
      await tester.pump();
      await tester.runAsync(pumpEventQueue);
      await tester.pumpAndSettle();
      expect(
        find.text(
          const SpeechServerException(SpeechServerProblem.unreachable)
              .userMessage,
        ),
        findsOneWidget,
      );
    });

    testWidgets('with no device voice a failure offers no device fallback', (
      tester,
    ) async {
      speech.dispose();
      speech = build(deviceVoices: const []);
      await setUpConfirmed();
      answer = (_) => http.Response('x', 401);
      await pumpDialog(tester);
      await tester.tap(find.byKey(const Key('read-aloud-try')));
      await tester.pump();
      await tester.runAsync(pumpEventQueue);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('read-aloud-problem')), findsOneWidget);
      expect(find.byKey(const Key('read-aloud-use-device')), findsNothing);
    });

    testWidgets(
      'a failure shows beside Try it, not inside the scrolling form',
      (tester) async {
        await setUpConfirmed();
        answer = (_) => http.Response('{"error":"x"}', 200);
        await pumpDialog(tester);
        await tester.tap(find.byKey(const Key('read-aloud-try')));
        await tester.pump();
        await tester.runAsync(pumpEventQueue);
        await tester.pumpAndSettle();
        final problem = find.byKey(const Key('read-aloud-problem'));
        expect(problem, findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(SingleChildScrollView),
            matching: problem,
          ),
          findsNothing,
        );
        final tryRect = tester.getRect(find.byKey(const Key('read-aloud-try')));
        expect(tester.getRect(problem).bottom, lessThanOrEqualTo(tryRect.top));
      },
    );

    group('unsaved changes', () {
      Future<void> openFromButton(WidgetTester tester) async {
        tester.view.physicalSize = const Size(700, 3000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        addTearDown(speech.stop);
        addTearDown(() => debugPrint = originalDebugPrint!);
        await speech.ensureReady();
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => TextButton(
                key: const Key('open'),
                onPressed: () => showReadAloudDialog(
                  context,
                  speech: speech,
                  settings: settings,
                ),
                child: const Text('open'),
              ),
            ),
          ),
        );
        await tester.tap(find.byKey(const Key('open')));
        await tester.pumpAndSettle();
      }

      Future<void> editVoice(WidgetTester tester) async {
        await tester.enterText(
          find.byKey(const Key('speech-server-voice')),
          'nope',
        );
        await tester.pumpAndSettle();
      }

      testWidgets('a changed field says so, and Save clears it', (
        tester,
      ) async {
        await setUpConfirmed();
        await pumpDialog(tester);
        expect(find.byKey(const Key('speech-server-unsaved')), findsNothing);
        await editVoice(tester);
        expect(find.byKey(const Key('speech-server-unsaved')), findsOneWidget);
        await tester.tap(find.byKey(const Key('speech-server-save')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('speech-server-unsaved')), findsNothing);
        expect(settings.speechServer!.voice, 'nope');
      });

      testWidgets('Try it with unsaved changes asks for a save and sends '
          'nothing', (tester) async {
        await setUpConfirmed();
        await pumpDialog(tester);
        await editVoice(tester);
        await tester.tap(find.byKey(const Key('read-aloud-try')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('read-aloud-save-first')), findsOneWidget);
        expect(requests, isEmpty);
        // Saving removes the request to save.
        await tester.tap(find.byKey(const Key('speech-server-save')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('read-aloud-save-first')), findsNothing);
      });

      testWidgets('Close with unsaved changes asks first', (tester) async {
        await setUpConfirmed();
        await openFromButton(tester);
        await editVoice(tester);
        await tester.tap(find.byKey(const Key('read-aloud-close')));
        await tester.pumpAndSettle();
        expect(find.text('Unsaved changes'), findsOneWidget);
        await tester.tap(find.byKey(const Key('read-aloud-keep-editing')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('speech-server-form')), findsOneWidget);
        await tester.tap(find.byKey(const Key('read-aloud-close')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('read-aloud-discard')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('speech-server-form')), findsNothing);
        expect(settings.speechServer!.voice, 'af_heart');
      });

      testWidgets('Close with nothing unsaved closes at once', (tester) async {
        await setUpConfirmed();
        await openFromButton(tester);
        await tester.tap(find.byKey(const Key('read-aloud-close')));
        await tester.pumpAndSettle();
        expect(find.text('Unsaved changes'), findsNothing);
        expect(find.byKey(const Key('speech-server-form')), findsNothing);
      });
    });

    testWidgets('an unconfirmed server is not asked by Try it', (tester) async {
      await settings.saveSpeechServer(
        const SpeechServerProfile(
          name: 'x',
          baseUrl: 'http://127.0.0.1:8880/v1',
          model: 'kokoro',
          voice: 'af_heart',
        ),
      );
      await settings.selectServer();
      await pumpDialog(tester);
      await tester.tap(find.byKey(const Key('read-aloud-try')));
      await tester.pump();
      await tester.runAsync(pumpEventQueue);
      expect(requests, isEmpty);
      expect(device.spoken, [ReadAloudDialog.sample]);
    });
  });
}
