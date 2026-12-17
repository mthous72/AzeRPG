// Cloud voices in the speech service (#770): which engine reads a passage,
// the loading state, a failure and Use device voice, and the settings that
// back them. Fake engines and a fake HTTP client only.
import 'dart:convert';

import 'package:azerpg_client/services/secure_key_store.dart';
import 'package:azerpg_client/services/settings/read_aloud_settings_store.dart';
import 'package:azerpg_client/services/speech/clip_cache.dart';
import 'package:azerpg_client/services/speech/clip_speech_engine.dart';
import 'package:azerpg_client/services/speech/cloud_voice_access.dart';
import 'package:azerpg_client/services/speech/cloud_voice_errors.dart';
import 'package:azerpg_client/services/speech/cloud_voice_provider.dart';
import 'package:azerpg_client/services/speech/gemini_clip_source.dart';
import 'package:azerpg_client/services/speech/speech_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/fake_clips.dart';
import 'support/fake_speech.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/wav_fixtures.dart';

void main() {
  late MemoryDatabase database;
  late ReadAloudSettingsStore settings;
  late InMemorySecureKeyStore keys;
  late FakeSpeechEngine device;
  late FakeCloudEngine cloud;
  late SpeechService speech;

  Future<void> ready(CloudVoiceProvider provider) async {
    await keys.writeProviderKey(provider.keyProviderId, 'a-fake-key-for-tests');
    await settings.confirm(provider);
    await settings.setProvider(provider);
  }

  setUp(() {
    database = MemoryDatabase();
    settings = ReadAloudSettingsStore(database);
    keys = InMemorySecureKeyStore();
    device = FakeSpeechEngine();
    cloud = FakeCloudEngine();
    speech = SpeechService(
      engine: device,
      settings: settings,
      cloud: CloudVoiceAccess(keys, settings),
      cloudEngineFor: (_) => cloud,
      staleDone: Duration.zero,
    );
  });

  tearDown(() => speech.dispose());

  group('the settings', () {
    test('device is the default; invalid values read as device', () async {
      await settings.load();
      expect(settings.provider, isNull);
      for (final bad in <Object>['openai', 5, '', 'device']) {
        database.settings[ReadAloudSettingsStore.providerKey] = bad;
        await settings.reload();
        expect(settings.provider, isNull, reason: '$bad');
      }
    });

    test('the choices round trip through the database', () async {
      await settings.setProvider(CloudVoiceProvider.elevenlabs);
      await settings.setCloudVoice(CloudVoiceProvider.elevenlabs, 'abc');
      await settings.confirm(CloudVoiceProvider.elevenlabs);
      expect(
        database.settings[ReadAloudSettingsStore.providerKey],
        'elevenlabs',
      );

      final again = ReadAloudSettingsStore(database);
      await again.load();
      expect(again.provider, CloudVoiceProvider.elevenlabs);
      expect(again.cloudVoice(CloudVoiceProvider.elevenlabs), 'abc');
      expect(again.cloudVoice(CloudVoiceProvider.gemini), isNull);
      expect(again.isConfirmed(CloudVoiceProvider.elevenlabs), isTrue);
      expect(again.isConfirmed(CloudVoiceProvider.gemini), isFalse);

      await again.setProvider(null);
      expect(database.settings[ReadAloudSettingsStore.providerKey], 'device');
    });

    test('a confirmation is for one destination', () async {
      await settings.confirm(CloudVoiceProvider.gemini);
      // As if the provider's origin had changed since.
      database.settings[ReadAloudSettingsStore.cloudConfirmedKey] = [
        'gemini@https://old.example',
      ];
      await settings.reload();
      expect(settings.isConfirmed(CloudVoiceProvider.gemini), isFalse);
      expect(
        CloudVoiceProvider.gemini.destination,
        'gemini@https://generativelanguage.googleapis.com',
      );
    });

    test('a change made before the read finishes wins', () async {
      database.settings[ReadAloudSettingsStore.providerKey] = 'gemini';
      final load = settings.load();
      await settings.setProvider(CloudVoiceProvider.elevenlabs);
      await load;
      expect(settings.provider, CloudVoiceProvider.elevenlabs);
    });

    test('both providers use key IDs the key store accepts', () {
      for (final provider in CloudVoiceProvider.values) {
        SecureKeyStore.checkProviderId(provider.keyProviderId);
      }
      expect(CloudVoiceProvider.gemini.keyProviderId, 'google-ai-studio');
      expect(CloudVoiceProvider.elevenlabs.keyProviderId, 'elevenlabs');
    });
  });

  group('which engine reads', () {
    test('the device by default', () async {
      await speech.play('a', 'Hello there.');
      expect(device.spoken, ['Hello there.']);
      expect(cloud.spoken, isEmpty);
    });

    test('the device when the key or the confirmation is missing', () async {
      // Chosen and confirmed, but no key (a removed key).
      await settings.confirm(CloudVoiceProvider.gemini);
      await settings.setProvider(CloudVoiceProvider.gemini);
      await speech.play('a', 'One.');
      await speech.playAuto('b', 'Two.');
      expect(device.spoken, ['One.', 'Two.']);

      // A key, but chosen without a confirmation (a restored database).
      await keys.writeProviderKey('google-ai-studio', 'a-fake-key-for-tests');
      database.settings[ReadAloudSettingsStore.cloudConfirmedKey] = <String>[];
      await settings.reload();
      await speech.play('c', 'Three.');
      await speech.playAuto('d', 'Four.');
      expect(device.spoken, ['One.', 'Two.', 'Three.', 'Four.']);
      expect(cloud.spoken, isEmpty);
    });

    test('the cloud engine with a key and a confirmation', () async {
      await ready(CloudVoiceProvider.gemini);
      await speech.play('a', 'Hello there.', campaignId: 'c1');
      expect(cloud.spoken, ['Hello there.']);
      expect(device.spoken, isEmpty);
      expect(cloud.passages, ['c1']);
      expect(cloud.voicesSet.single?.name, 'Kore');
      expect(cloud.speedsSet.single, 1.0);

      await speech.playAuto('b', 'Again.');
      expect(cloud.spoken, ['Hello there.', 'Again.']);
    });

    test(
      'the voice chosen for the provider, and none for ElevenLabs',
      () async {
        await ready(CloudVoiceProvider.gemini);
        await settings.setCloudVoice(CloudVoiceProvider.gemini, 'Puck');
        await speech.play('a', 'Hello.');
        expect(cloud.voicesSet.last?.name, 'Puck');

        await ready(CloudVoiceProvider.elevenlabs);
        await speech.play('b', 'Hello.');
        expect(cloud.voicesSet.last, isNull);
        await settings.setCloudVoice(CloudVoiceProvider.elevenlabs, 'vid');
        await speech.play('c', 'Hello.');
        expect(cloud.voicesSet.last?.name, 'vid');
      },
    );

    test(
      'a late end from the device does not advance a cloud passage',
      () async {
        await speech.play('a', 'Device.');
        await settings.confirm(CloudVoiceProvider.gemini);
        await keys.writeProviderKey('google-ai-studio', 'a-fake-key-for-tests');
        await settings.setProvider(CloudVoiceProvider.gemini);
        final pieces = List.filled(2, 'Sentence. ' * 400).join(' ');
        await speech.play('b', pieces);
        expect(cloud.spoken, hasLength(1));
        device.finish();
        await pumpEventQueue();
        expect(cloud.spoken, hasLength(1));
        cloud.start();
        cloud.finish();
        await pumpEventQueue();
        expect(cloud.spoken, hasLength(2));
      },
    );

    test('the voices of a provider come from its engine', () async {
      expect(await speech.cloudVoicesFor(CloudVoiceProvider.elevenlabs), [
        (name: 'v1', locale: 'Voice one'),
      ]);
    });
  });

  group('the loading state', () {
    test('loadingKey is the passage until its audio begins', () async {
      await ready(CloudVoiceProvider.gemini);
      var notified = 0;
      speech.addListener(() => notified++);
      await speech.play('a', 'Hello there.');
      expect(speech.playingKey, 'a');
      expect(speech.loadingKey, 'a');
      cloud.start();
      expect(speech.loadingKey, isNull);
      expect(speech.playingKey, 'a');
      expect(notified, greaterThan(1));
    });

    test('a stop while loading resets it', () async {
      await ready(CloudVoiceProvider.gemini);
      await speech.play('a', 'Hello there.');
      expect(speech.loadingKey, 'a');
      await speech.stop();
      expect(speech.loadingKey, isNull);
      expect(speech.playingKey, isNull);
      expect(cloud.stops, 1);
    });

    test('the device voice never loads', () async {
      await speech.play('a', 'Hello there.');
      expect(speech.loadingKey, isNull);
    });
  });

  group('a failure', () {
    test('ends the passage, keeps the message and offers the device', () async {
      await ready(CloudVoiceProvider.gemini);
      await speech.play('a', 'Hello there.', campaignId: 'c1');
      cloud.fail('Gemini rejected your key. Check it on the Providers page.');
      await pumpEventQueue();
      expect(speech.playingKey, isNull);
      final problem = speech.problem!;
      expect(
        problem.message,
        'Gemini rejected your key. Check it on the Providers page.',
      );
      expect(problem.passageKey, 'a');
      expect(problem.narration, 'Hello there.');
      expect(problem.campaignId, 'c1');
      expect(cloud.spoken, ['Hello there.']);
      expect(device.spoken, isEmpty);

      await speech.useDeviceVoice();
      expect(device.spoken, ['Hello there.']);
      expect(speech.problem, isNull);
      expect(speech.playingKey, 'a');
      expect(settings.provider, CloudVoiceProvider.gemini);
      expect(cloud.spoken, ['Hello there.']);
    });

    test(
      'a failure skips no piece and the next problem has a new id',
      () async {
        await ready(CloudVoiceProvider.gemini);
        final long = List.filled(2, 'Sentence. ' * 400).join(' ');
        await speech.play('a', long);
        cloud.fail('x');
        final first = speech.problem!;
        expect(cloud.spoken, hasLength(1));
        await speech.play('b', 'Other.');
        expect(speech.problem, isNull);
        cloud.fail('y');
        expect(speech.problem!.id, greaterThan(first.id));
        speech.clearProblem();
        expect(speech.problem, isNull);
      },
    );

    test('a device failure keeps today\'s silent behaviour', () async {
      await speech.play('a', 'Hello there.');
      device.fail();
      expect(speech.playingKey, isNull);
      expect(speech.problem, isNull);
    });

    test('a prepare timeout is a cloud failure too', () async {
      speech.dispose();
      speech = SpeechService(
        engine: device,
        settings: settings,
        cloud: CloudVoiceAccess(keys, settings),
        cloudEngineFor: (_) => cloud,
        prepareTimeout: const Duration(milliseconds: 20),
      );
      await ready(CloudVoiceProvider.gemini);
      await speech.play('a', 'Hello there.');
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(speech.problem?.message, 'The voice took too long to start.');
    });
  });

  group('a real engine over fake HTTP', () {
    late List<http.Request> requests;
    late FakeClipPlayer player;
    late ClipSpeechEngine engine;
    late int status;
    late List<String> logs;
    DebugPrintCallback? originalDebugPrint;

    String answer() => jsonEncode({
      'steps': [
        {
          'content': [
            {'type': 'audio', 'data': base64Encode(kokoroWav())},
          ],
        },
      ],
    });

    setUp(() async {
      requests = [];
      status = 200;
      logs = [];
      originalDebugPrint = debugPrint;
      debugPrint = (message, {wrapWidth}) => logs.add(message ?? '');
      player = FakeClipPlayer();
      final access = CloudVoiceAccess(keys, settings);
      final cache = ClipCache(
        root: () async => 'root',
        files: MemoryClipFiles(),
      );
      engine = ClipSpeechEngine(
        source: GeminiClipSource(
          MockClient((request) async {
            requests.add(request);
            return http.Response(
              status == 200 ? answer() : 'secret body',
              status,
            );
          }),
          keys.keyReaderFor('google-ai-studio'),
          () => access.canUse(CloudVoiceProvider.gemini),
        ),
        cache: cache,
        player: player,
      );
      speech.dispose();
      speech = SpeechService(
        engine: device,
        settings: settings,
        cloud: access,
        cloudEngineFor: (_) => engine,
        staleDone: Duration.zero,
      );
      await ready(CloudVoiceProvider.gemini);
    });

    tearDown(() => debugPrint = originalDebugPrint!);

    test('a replay is served from the cache with no new request', () async {
      await speech.play('a', 'The door creaks open.', campaignId: 'c1');
      await pumpEventQueue();
      expect(requests, hasLength(1));
      expect(player.prepared, hasLength(1));
      expect(speech.loadingKey, isNull);
      player.complete();
      await pumpEventQueue();
      expect(speech.playingKey, isNull);

      await speech.play('a', 'The door creaks open.', campaignId: 'c1');
      await pumpEventQueue();
      expect(requests, hasLength(1));
      expect(player.prepared, hasLength(2));
      expect(player.prepared.first, player.prepared.last);
    });

    test('a speed change is still a hit and reaches the player', () async {
      await speech.play('a', 'The door creaks open.', campaignId: 'c1');
      await pumpEventQueue();
      player.complete();
      await settings.setSpeed(150);
      await speech.play('a', 'The door creaks open.', campaignId: 'c1');
      await pumpEventQueue();
      expect(requests, hasLength(1));
      expect(player.speeds, [1.0, 1.5]);
    });

    test('a voice change and another campaign are misses', () async {
      await speech.play('a', 'The door creaks open.', campaignId: 'c1');
      await pumpEventQueue();
      player.complete();
      await settings.setCloudVoice(CloudVoiceProvider.gemini, 'Puck');
      await speech.play('a', 'The door creaks open.', campaignId: 'c1');
      await pumpEventQueue();
      expect(requests, hasLength(2));
      player.complete();
      await speech.play('a', 'The door creaks open.', campaignId: 'c2');
      await pumpEventQueue();
      expect(requests, hasLength(3));
    });

    test('a bad key ends the passage with its message and no secret', () async {
      status = 401;
      await speech.play('a', 'The door creaks open.');
      await pumpEventQueue();
      expect(speech.playingKey, isNull);
      expect(
        speech.problem?.message,
        'Gemini rejected your key. Check it on the Providers page.',
      );
      expect(logs.join('\n'), isNot(contains('secret body')));
      expect(logs.join('\n'), isNot(contains('a-fake-key-for-tests')));
      expect(logs.join('\n'), isNot(contains('googleapis')));
      // Nothing was cached for the failure: the next play asks again.
      status = 200;
      await speech.play('a', 'The door creaks open.');
      await pumpEventQueue();
      expect(requests, hasLength(2));
      expect(speech.problem, isNull);
    });

    test(
      'an unconfirmed destination sends nothing and reads with the device',
      () async {
        database.settings[ReadAloudSettingsStore.cloudConfirmedKey] =
            <String>[];
        await settings.reload();
        await speech.play('a', 'The door creaks open.');
        await pumpEventQueue();
        expect(requests, isEmpty);
        expect(device.spoken, ['The door creaks open.']);
      },
    );

    test('a failed decode says the audio could not be played', () async {
      player.decodes = false;
      await speech.play('a', 'The door creaks open.');
      await pumpEventQueue();
      expect(
        speech.problem?.message,
        'The voice returned audio that could not be played.',
      );
    });

    test('a source that throws each problem ends the passage', () async {
      for (final problem in CloudVoiceProblem.values) {
        final failing = _FailingSource(
          CloudVoiceException(problem, CloudVoiceProvider.gemini),
        );
        final failEngine = ClipSpeechEngine(
          source: failing,
          cache: ClipCache(root: () async => 'r', files: MemoryClipFiles()),
          player: FakeClipPlayer(),
        );
        final service = SpeechService(
          engine: device,
          settings: settings,
          cloud: CloudVoiceAccess(keys, settings),
          cloudEngineFor: (_) => failEngine,
        );
        await service.play('a', 'One. Two.');
        await pumpEventQueue();
        expect(service.playingKey, isNull, reason: problem.name);
        expect(
          service.problem?.message,
          CloudVoiceException(problem, CloudVoiceProvider.gemini).userMessage,
          reason: problem.name,
        );
        service.dispose();
      }
    });
  });
}

class _FailingSource extends FixtureClipSource {
  _FailingSource(Object error) {
    failWith = error;
  }
}
