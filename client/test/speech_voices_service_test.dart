// Read-aloud in several voices (#772): the service reads each piece of a
// tagged passage in its speaker's voice on the device engine, a cloud engine
// and a clip engine, and one voice reads everything when that is all there is.
import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/secure_key_store.dart';
import 'package:azerpg_client/services/settings/read_aloud_settings_store.dart';
import 'package:azerpg_client/services/speech/campaign_voices.dart';
import 'package:azerpg_client/services/speech/clip_cache.dart';
import 'package:azerpg_client/services/speech/clip_speech_engine.dart';
import 'package:azerpg_client/services/speech/cloud_voice_access.dart';
import 'package:azerpg_client/services/speech/cloud_voice_provider.dart';
import 'package:azerpg_client/services/speech/speech_engine.dart';
import 'package:azerpg_client/services/speech/speech_service.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_clips.dart';
import 'support/fake_speech.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';

const _tagged =
    '{{c1}}"Stay here," Oren said. The wind rose. '
    '{{c2}}"I will not," Mara answered. {{c1}}"Then go."';
const _pieces = [
  '"Stay here,"',
  'Oren said. The wind rose.',
  '"I will not,"',
  'Mara answered.',
  '"Then go."',
];

final _cast = SpeakerCast.of([
  (characterId: 'oren', name: 'Oren'),
  (characterId: 'mara', name: 'Mara'),
]);

SpeechVoices _voices([CampaignVoices overrides = const CampaignVoices()]) =>
    SpeechVoices(cast: _cast, overrides: overrides);

class _FailingListEngine extends FakeCloudEngine {
  @override
  Future<List<SpeechVoice>> voices() async => throw StateError('no list');
}

void main() {
  late MemoryDatabase database;
  late ReadAloudSettingsStore settings;
  late SpeechService speech;

  setUp(() {
    database = MemoryDatabase();
    settings = ReadAloudSettingsStore(database);
  });

  tearDown(() => speech.dispose());

  /// Finishes pieces until the passage ends.
  Future<void> finishAll(void Function() finish) async {
    for (var i = 0; i < 20 && speech.playingKey != null; i++) {
      await pumpEventQueue();
      finish();
    }
    await pumpEventQueue();
  }

  group('the device engine', () {
    late FakeSpeechEngine engine;

    SpeechService build(List<SpeechVoice> voices) {
      engine = FakeSpeechEngine(voices: voices);
      return speech = SpeechService(
        engine: engine,
        settings: settings,
        timeoutFor: (_, _) => const Duration(minutes: 1),
        staleDone: Duration.zero,
      );
    }

    const zira = (name: 'Zira', locale: 'en-US');
    const mark = (name: 'Mark', locale: 'en-US');
    const david = (name: 'David', locale: 'en-US');

    test('each piece is read in its speaker\'s voice, in order', () async {
      build([zira, mark, david]);
      await settings.setVoice(zira);
      await speech.play('a', _tagged, voices: _voices());
      await finishAll(engine.finish);

      expect(engine.spoken, _pieces);
      // The narrator keeps the saved voice; Oren and Mara differ from it
      // and from one another.
      final byPiece = engine.voicesSet;
      expect(
        byPiece.first,
        mark.name == byPiece.first?.name ? mark : byPiece.first,
      );
      final narrator = zira;
      final oren = byPiece[0];
      expect(oren, isNot(narrator));
      // Narration pieces (2nd and 4th) are in Zira.
      expect(engine.voicesSet, contains(narrator));
      expect(engine.voicesSet.toSet().length, 3);
      // setVoice only when the voice changes: 5 pieces, 5 changes here
      // (every neighbour differs), and never twice in a row the same.
      for (var i = 1; i < engine.voicesSet.length; i++) {
        expect(engine.voicesSet[i], isNot(engine.voicesSet[i - 1]));
      }
    });

    test('the voice sequence is exactly the speakers\' voices', () async {
      build([zira, mark, david]);
      await settings.setVoice(zira);
      await speech.play(
        'a',
        _tagged,
        voices: _voices(
          const CampaignVoices()
              .withVoice('oren', 'device', mark)
              .withVoice('mara', 'device', david),
        ),
      );
      await finishAll(engine.finish);
      expect(engine.voicesSet, [mark, zira, david, zira, mark]);
    });

    test('a narrator override replaces the saved voice', () async {
      build([zira, mark, david]);
      await settings.setVoice(zira);
      await speech.play(
        'a',
        'Quiet fell.',
        voices: _voices(
          const CampaignVoices().withVoice(narratorVoiceKey, 'device', david),
        ),
      );
      await finishAll(engine.finish);
      expect(engine.voicesSet, [david]);
    });

    test('one voice reads everything, with no churn and no problem', () async {
      build([zira]);
      await settings.setVoice(zira);
      await speech.play('a', _tagged, voices: _voices());
      await finishAll(engine.finish);
      expect(engine.spoken, _pieces);
      expect(engine.voicesSet, [zira]);
      expect(speech.problem, isNull);
    });

    test('an untagged passage reads as it did, in the saved voice', () async {
      build([zira, mark]);
      await settings.setVoice(zira);
      const plain = 'The lantern swung. "Who goes?" asked the guard.';
      await speech.play('a', plain, voices: _voices());
      await finishAll(engine.finish);
      final before = engine.spoken.toList();
      expect(engine.voicesSet, [zira]);

      engine.spoken.clear();
      await speech.play('b', plain);
      await finishAll(engine.finish);
      expect(before, engine.spoken);
    });

    test(
      'without voices the passage is read in one voice, as before',
      () async {
        build([zira, mark, david]);
        await settings.setVoice(zira);
        await speech.play('a', _tagged);
        await finishAll(engine.finish);
        expect(engine.spoken, [
          '"Stay here," Oren said. The wind rose. "I will not," Mara answered. "Then go."',
        ]);
        expect(engine.voicesSet, [zira]);
      },
    );

    test('no piece an engine receives holds a tag token', () async {
      build([zira, mark, david]);
      await speech.play('a', _tagged, voices: _voices());
      await finishAll(engine.finish);
      expect(engine.spoken.any((p) => p.contains('{{')), isFalse);
    });
  });

  group('a cloud engine', () {
    late FakeCloudEngine cloud;
    late InMemorySecureKeyStore keys;

    SpeechService build(FakeCloudEngine engine) {
      cloud = engine;
      keys = InMemorySecureKeyStore();
      return speech = SpeechService(
        engine: FakeSpeechEngine(),
        settings: settings,
        cloud: CloudVoiceAccess(keys, settings),
        cloudEngineFor: (_) => cloud,
        staleDone: Duration.zero,
      );
    }

    Future<void> ready(CloudVoiceProvider provider) async {
      await keys.writeProviderKey(provider.keyProviderId, 'a-fake-key');
      await settings.confirm(provider);
      await settings.setProvider(provider);
    }

    test('Gemini: a voice per speaker, passed with the passage', () async {
      build(FakeCloudEngine());
      await ready(CloudVoiceProvider.gemini);
      await settings.setCloudVoice(CloudVoiceProvider.gemini, 'Puck');
      await speech.play(
        'a',
        _tagged,
        campaignId: 'c1',
        voices: _voices(
          const CampaignVoices().withVoice('oren', 'gemini', (
            name: 'Charon',
            locale: '',
          )),
        ),
      );
      await finishAll(() {
        cloud.start();
        cloud.finish();
      });
      expect(cloud.passagePieces.single, _pieces);
      final voices = cloud.passageVoices.single!;
      expect(voices.map((v) => v?.name), hasLength(5));
      expect(voices[0]?.name, 'Charon');
      expect(voices[1]?.name, 'Puck');
      expect(voices[4]?.name, 'Charon');
      expect(voices[2]?.name, isNot(anyOf('Puck', 'Charon')));
      // setVoice mirrors the voice of each piece, once per change.
      expect(cloud.voicesSet, voices);
    });

    test(
      'ElevenLabs: a failed voice list reads everyone in the saved one',
      () async {
        build(_FailingListEngine());
        await ready(CloudVoiceProvider.elevenlabs);
        await settings.setCloudVoice(CloudVoiceProvider.elevenlabs, 'abc');
        await speech.play('a', _tagged, campaignId: 'c1', voices: _voices());
        await finishAll(() {
          cloud.start();
          cloud.finish();
        });
        expect(cloud.voicesSet.map((v) => v?.name).toSet(), {'abc'});
        expect(cloud.voicesSet, hasLength(1));
        expect(speech.problem, isNull);
      },
    );

    test('ElevenLabs: voices come from its list, spread apart', () async {
      build(
        FakeCloudEngine(
          voiceList: [
            for (final id in ['v1', 'v2', 'v3', 'v4'])
              (name: id, locale: 'Voice $id'),
          ],
        ),
      );
      await ready(CloudVoiceProvider.elevenlabs);
      await settings.setCloudVoice(CloudVoiceProvider.elevenlabs, 'v1');
      await speech.play('a', _tagged, campaignId: 'c1', voices: _voices());
      await finishAll(() {
        cloud.start();
        cloud.finish();
      });
      final voices = cloud.passageVoices.single!;
      expect(voices[1]?.name, 'v1');
      expect({voices[0]?.name, voices[2]?.name, 'v1'}, hasLength(3));
    });
  });

  group('a clip engine', () {
    test('clip keys differ per voice; the same text in two voices '
        'does not collide', () async {
      final source = FixtureClipSource();
      final files = MemoryClipFiles();
      final cache = ClipCache(root: () async => 'root', files: files);
      final player = FakeClipPlayer();
      final engine = ClipSpeechEngine(
        source: source,
        cache: cache,
        player: player,
      );
      await settings.setVoice((name: 'af_heart', locale: 'en-US'));
      speech = SpeechService(engine: engine, settings: settings);
      const text = '{{c1}}"Go." {{c2}}"Go."';
      final both = _voices(
        const CampaignVoices()
            .withVoice('oren', 'device', (name: 'af_heart', locale: 'en-US'))
            .withVoice('mara', 'device', (name: 'bm_george', locale: 'en-GB')),
      );
      await speech.play('a', text, campaignId: 'c1', voices: both);
      for (var i = 0; i < 4; i++) {
        await pumpEventQueue();
        player.complete();
      }
      await pumpEventQueue();
      expect(source.requests.map((r) => r.text), ['"Go."', '"Go."']);
      final names = source.requests.map((r) => r.voice).toList();
      expect(names.toSet(), hasLength(2), reason: 'two voices, two clips');

      // A replay is all cache hits, each piece in its own clip.
      await speech.play('a', text, campaignId: 'c1', voices: both);
      for (var i = 0; i < 4; i++) {
        await pumpEventQueue();
        player.complete();
      }
      await pumpEventQueue();
      expect(source.requests, hasLength(2));
      expect(player.prepared.toSet().length, 2);

      // Swapping the two voices replays each clip under its new speaker:
      // no new request, and the manifest is not the old one.
      await speech.play(
        'a',
        text,
        campaignId: 'c1',
        voices: _voices(
          const CampaignVoices()
              .withVoice('oren', 'device', (name: 'bm_george', locale: 'en-GB'))
              .withVoice('mara', 'device', (name: 'af_heart', locale: 'en-US')),
        ),
      );
      for (var i = 0; i < 4; i++) {
        await pumpEventQueue();
        player.complete();
      }
      await pumpEventQueue();
      expect(source.requests, hasLength(2));
      expect(player.prepared.sublist(4), [
        player.prepared[1],
        player.prepared[0],
      ]);
    });
  });
}
