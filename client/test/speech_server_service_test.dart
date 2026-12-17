// Read-aloud through the player's own speech server (#815): its settings and
// consent, the guard that keeps Read new replies aloud from sending text
// before the address is confirmed, sentence-by-sentence playback in order,
// and reading with no device voice. Fake HTTP client, fake player, in-memory
// cache and key store: nothing is sent anywhere.
import 'dart:convert';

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
import 'package:azerpg_client/services/speech/speech_text.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/fake_clips.dart';
import 'support/fake_speech.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/wav_fixtures.dart';

const _key = 'sk-speechserver-fake-key-0123456789';
const _storyKey = 'sk-or-story-provider-key-abcdefghij';

const _kokoro = SpeechServerProfile(
  name: 'Kokoro',
  baseUrl: 'http://127.0.0.1:8880/v1',
  model: 'kokoro',
  voice: 'af_heart',
);

const _orpheus = SpeechServerProfile(
  name: 'Orpheus',
  baseUrl: 'http://127.0.0.1:5005/v1',
  model: 'orpheus',
  voice: 'tara',
);

void main() {
  late MemoryDatabase database;
  late ReadAloudSettingsStore settings;
  late InMemorySecureKeyStore keys;
  late FakeSpeechEngine device;
  late FakeClipPlayer player;
  late ClipCache cache;
  late List<http.Request> requests;
  late int status;
  late SpeechService speech;
  late List<String> logs;
  DebugPrintCallback? originalDebugPrint;

  SpeechService build({List<SpeechVoice>? deviceVoices}) {
    device = FakeSpeechEngine(voices: deviceVoices);
    final access = SpeechServerAccess(keys, settings);
    final source = SpeechServerClipSource(
      MockClient((request) async {
        requests.add(request);
        return status == 200
            ? http.Response.bytes(
                kokoroWav(),
                200,
                headers: {'content-type': 'audio/wav'},
              )
            : http.Response('boom', status);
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

  Future<void> ready([SpeechServerProfile profile = _kokoro]) async {
    await settings.saveSpeechServer(profile);
    await settings.confirmServer(profile);
    await settings.selectServer();
  }

  setUp(() {
    database = MemoryDatabase();
    settings = ReadAloudSettingsStore(database);
    keys = InMemorySecureKeyStore();
    player = FakeClipPlayer();
    cache = ClipCache(root: () async => 'root', files: MemoryClipFiles());
    requests = [];
    status = 200;
    logs = [];
    originalDebugPrint = debugPrint;
    debugPrint = (message, {wrapWidth}) => logs.add(message ?? '');
    speech = build();
  });

  tearDown(() {
    debugPrint = originalDebugPrint!;
    speech.dispose();
  });

  List<String> inputs() => [
    for (final request in requests) jsonDecode(request.body)['input'] as String,
  ];

  group('the settings', () {
    test('device is the default and the choices round trip', () async {
      await settings.load();
      expect(settings.serverSelected, isFalse);
      expect(settings.speechServer, isNull);
      expect(settings.serverReady, isFalse);

      await ready();
      expect(database.settings[ReadAloudSettingsStore.providerKey], 'server');
      final again = ReadAloudSettingsStore(database);
      await again.load();
      expect(again.serverSelected, isTrue);
      expect(again.provider, isNull);
      expect(again.speechServer, _kokoro);
      expect(again.isServerConfirmed(_kokoro), isTrue);
      expect(again.serverReady, isTrue);
    });

    test('choosing another provider or the device clears the server', () async {
      await ready();
      await settings.setProvider(null);
      expect(settings.serverSelected, isFalse);
      expect(settings.serverReady, isFalse);
      expect(database.settings[ReadAloudSettingsStore.providerKey], 'device');
      // The profile and its confirmation stay for next time.
      expect(settings.speechServer, _kokoro);
      expect(settings.isServerConfirmed(_kokoro), isTrue);
    });

    test('invalid stored values read as no server', () async {
      for (final bad in <Object>['servers', 5, '']) {
        database.settings[ReadAloudSettingsStore.providerKey] = bad;
        await settings.reload();
        expect(settings.serverSelected, isFalse, reason: '$bad');
      }
      database.settings[ReadAloudSettingsStore.speechServerKey] = {'name': 1};
      await settings.reload();
      expect(settings.speechServer, isNull);
    });

    test('a confirmation holds for its own address only', () async {
      await ready();
      expect(settings.serverReady, isTrue);
      // Another address is another destination: ask again.
      await settings.saveSpeechServer(_orpheus);
      expect(settings.isServerConfirmed(_orpheus), isFalse);
      expect(settings.serverReady, isFalse);
      // Changing the model or voice or name is not.
      await settings.saveSpeechServer(
        _kokoro.copyWith(model: 'tts-1', voice: 'af_bella', name: 'Mine'),
      );
      expect(settings.serverReady, isTrue);
      // Back to the first address: still confirmed, and the other is not.
      expect(settings.isServerConfirmed(_orpheus), isFalse);
      await settings.confirmServer(_orpheus);
      expect(settings.isServerConfirmed(_kokoro), isTrue);
      expect(settings.isServerConfirmed(_orpheus), isTrue);
    });

    test('an incomplete or invalid profile is never ready', () async {
      for (final profile in [
        _kokoro.copyWith(model: ''),
        _kokoro.copyWith(voice: ' '),
        _kokoro.copyWith(baseUrl: 'ftp://x'),
        _kokoro.copyWith(baseUrl: ''),
      ]) {
        await settings.saveSpeechServer(profile);
        await settings.confirmServer(profile);
        await settings.selectServer();
        expect(settings.serverReady, isFalse, reason: '${profile.toJson()}');
      }
    });

    test('a cloud confirmation does not confirm the server', () async {
      await settings.saveSpeechServer(_kokoro);
      await settings.selectServer();
      database.settings[ReadAloudSettingsStore.cloudConfirmedKey] = [
        'gemini@https://generativelanguage.googleapis.com',
      ];
      await settings.reload();
      expect(settings.serverReady, isFalse);
    });
  });

  group('the key', () {
    test('is kept apart from the story provider and read as its own', () async {
      await keys.writeProviderKey(SecureKeyStore.openRouterId, _storyKey);
      await ready();
      final access = SpeechServerAccess(keys, settings);
      expect(await access.hasKey(), isFalse);
      expect(await access.readKey(), isNull);

      await access.saveKey(_key);
      expect(await access.hasKey(), isTrue);
      expect(await access.readKey(), _key);
      expect(
        await keys.readProviderKey(SecureKeyStore.openRouterId),
        _storyKey,
      );

      await access.removeKey();
      expect(await access.hasKey(), isFalse);
      expect(
        await keys.readProviderKey(SecureKeyStore.openRouterId),
        _storyKey,
      );
    });

    test('only the speech server key is sent, and no story key', () async {
      await keys.writeProviderKey(SecureKeyStore.openRouterId, _storyKey);
      await keys.writeProviderKey(speechServerKeyId, _key);
      await ready();
      await speech.play('a', 'The door creaks open.');
      await pumpEventQueue();
      final request = requests.single;
      expect(request.headers['Authorization'], 'Bearer $_key');
      expect(
        jsonEncode([request.url.toString(), request.headers, request.body]),
        isNot(contains(_storyKey)),
      );
      expect(keys.readIds, isNot(contains(SecureKeyStore.openRouterId)));
    });

    test('a server that needs no key works with none saved', () async {
      await ready();
      await speech.play('a', 'The door creaks open.');
      await pumpEventQueue();
      expect(requests.single.headers.containsKey('Authorization'), isFalse);
      expect(player.plays, 1);
    });
  });

  group('sentence-sized pieces', () {
    test('one piece per sentence, none merged, none lost', () {
      expect(speechSentences('One. Two! "Three?" Mr. Hale left... Four.'), [
        'One.',
        'Two!',
        '"Three?"',
        'Mr. Hale left...',
        'Four.',
      ]);
      expect(speechSentences('   '), isEmpty);
      final long = '${'word ' * 300}end.';
      final pieces = speechSentences(long);
      expect(pieces.length, greaterThan(1));
      expect(pieces.every((p) => p.length <= 500), isTrue);
      expect(pieces.join(' '), long.trim());
    });

    test('speechChunks still joins sentences', () {
      expect(speechChunks('One. Two. Three.'), ['One. Two. Three.']);
    });
  });

  group('playing a reply', () {
    test('plays each sentence once, in order, one request each', () async {
      await ready();
      const reply = 'The door creaks open. A cold wind enters! Who is there?';
      await speech.play('a', reply, campaignId: 'c1');
      await pumpEventQueue();
      expect(inputs(), ['The door creaks open.']);
      expect(player.plays, 1);
      expect(speech.playingKey, 'a');

      player.complete();
      await pumpEventQueue();
      player.complete();
      await pumpEventQueue();
      expect(inputs(), [
        'The door creaks open.',
        'A cold wind enters!',
        'Who is there?',
      ]);
      player.complete();
      await pumpEventQueue();
      expect(speech.playingKey, isNull);
      expect(requests, hasLength(3));
      expect(player.plays, 3);
      // Nothing was read by the device voice.
      expect(device.spoken, isEmpty);
    });

    test('a reply is never sent as one big request', () async {
      await ready();
      final reply = List.generate(
        40,
        (i) => 'Sentence number $i is here.',
      ).join(' ');
      await speech.play('a', reply);
      await pumpEventQueue();
      expect(inputs().single, 'Sentence number 0 is here.');
      expect(inputs().single.length, lessThan(100));
    });

    test('a second play of the reply uses the cache, not the server', () async {
      await ready();
      await speech.play('a', 'One. Two.');
      await pumpEventQueue();
      player.complete();
      await pumpEventQueue();
      player.complete();
      await pumpEventQueue();
      expect(requests, hasLength(2));

      await speech.play('a', 'One. Two.');
      await pumpEventQueue();
      player.complete();
      await pumpEventQueue();
      player.complete();
      await pumpEventQueue();
      expect(requests, hasLength(2));
      expect(player.plays, 4);
    });

    test('the same reply from another server asks again', () async {
      await ready();
      await speech.play('a', 'One.');
      await pumpEventQueue();
      player.complete();
      await pumpEventQueue();
      await ready(_orpheus);
      await speech.play('a', 'One.');
      await pumpEventQueue();
      expect(requests, hasLength(2));
      expect(requests.last.url.port, 5005);
      expect(jsonDecode(requests.last.body)['voice'], 'tara');
    });

    test('a failed sentence ends the passage with a clear message', () async {
      await ready();
      status = 404;
      await speech.play('a', 'One. Two.', campaignId: 'c1');
      await pumpEventQueue();
      expect(
        speech.problem?.message,
        const SpeechServerException(SpeechServerProblem.notFound).userMessage,
      );
      expect(speech.playingKey, isNull);
      expect(requests, hasLength(1), reason: 'the second sentence is not sent');
      expect(cache.digests, isEmpty);
      expect(player.plays, 0);
      final logged = logs.join('\n');
      expect(logged, isNot(contains('One.')));
      expect(logged, isNot(contains('127.0.0.1')));
    });

    test('Use device voice reads the failed passage with the device', () async {
      await ready();
      status = 500;
      await speech.play('a', 'One.');
      await pumpEventQueue();
      await speech.useDeviceVoice();
      await pumpEventQueue();
      expect(device.spoken, ['One.']);
      expect(settings.serverSelected, isTrue);
    });
  });

  group('the auto-read guard', () {
    test('selected but not confirmed: auto-read sends nothing', () async {
      await settings.saveSpeechServer(_kokoro);
      await settings.selectServer();
      await settings.setAutoRead(true);
      await speech.playAuto('a', 'The door creaks open.');
      await pumpEventQueue();
      expect(requests, isEmpty);
      expect(player.plays, 0);
      // The device voice reads, as for a cloud provider.
      expect(device.spoken, ['The door creaks open.']);
    });

    test('a changed address is unconfirmed again and sends nothing', () async {
      await ready();
      await settings.saveSpeechServer(
        _kokoro.copyWith(baseUrl: 'http://192.168.1.50:8880/v1'),
      );
      await speech.playAuto('a', 'The door creaks open.');
      await pumpEventQueue();
      await speech.play('b', 'The door creaks open.');
      await pumpEventQueue();
      expect(requests, isEmpty);
    });

    test('an incomplete profile sends nothing', () async {
      await ready();
      await settings.saveSpeechServer(_kokoro.copyWith(voice: ''));
      await speech.playAuto('a', 'The door creaks open.');
      await pumpEventQueue();
      expect(requests, isEmpty);
    });

    test('no device voice and no confirmation: nothing at all', () async {
      speech.dispose();
      speech = build(deviceVoices: const []);
      await settings.saveSpeechServer(_kokoro);
      await settings.selectServer();
      await speech.playAuto('a', 'The door creaks open.');
      await pumpEventQueue();
      expect(requests, isEmpty);
      expect(device.spoken, isEmpty);
      expect(speech.playingKey, isNull);
      expect(speech.canRead, isFalse);
    });

    test('confirmed: auto-read uses the server', () async {
      await ready();
      await speech.playAuto('a', 'The door creaks open.');
      await pumpEventQueue();
      expect(requests, hasLength(1));
      expect(speech.playingAuto, isTrue);
    });

    test('device is chosen: the server is never asked', () async {
      await ready();
      await settings.setProvider(null);
      await speech.playAuto('a', 'The door creaks open.');
      await pumpEventQueue();
      expect(requests, isEmpty);
      expect(device.spoken, ['The door creaks open.']);
    });
  });

  group('no device voice', () {
    test(
      'the server still reads, and the device voice is not needed',
      () async {
        speech.dispose();
        speech = build(deviceVoices: const []);
        await ready();
        expect(await speech.ensureReady(), isFalse);
        expect(speech.available, isFalse);
        expect(speech.canRead, isTrue);
        await speech.play('a', 'The door creaks open.');
        await pumpEventQueue();
        expect(requests, hasLength(1));
        expect(player.plays, 1);
      },
    );

    test('canRead follows the settings', () async {
      speech.dispose();
      speech = build(deviceVoices: const []);
      await speech.ensureReady();
      var changes = 0;
      speech.addListener(() => changes++);
      expect(speech.canRead, isFalse);
      await ready();
      expect(speech.canRead, isTrue);
      expect(changes, greaterThan(0));
      await settings.setProvider(null);
      expect(speech.canRead, isFalse);
    });

    test('a failure has no device voice to fall back on', () async {
      speech.dispose();
      speech = build(deviceVoices: const []);
      await ready();
      status = 401;
      await speech.play('a', 'One.');
      await pumpEventQueue();
      expect(speech.problem, isNotNull);
      expect(speech.available, isFalse);
    });

    test(
      'an unreachable server never hides an available device voice',
      () async {
        await ready();
        status = 500;
        await speech.play('a', 'One.');
        await pumpEventQueue();
        expect(speech.available, isTrue);
        await settings.setProvider(null);
        await speech.play('b', 'Two.');
        await pumpEventQueue();
        expect(device.spoken, ['Two.']);
      },
    );
  });
}
