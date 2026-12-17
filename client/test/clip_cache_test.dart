// The disk cache of spoken clips (#813): keys, hits, misses, eviction,
// purge, and atomic write and promotion, on a fake file system and clock.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/services/portable/campaign_bundle.dart';
import 'package:azerpg_client/services/speech/clip_cache.dart';
import 'package:azerpg_client/services/speech/wav_clip.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_clips.dart';
import 'support/wav_fixtures.dart';

void main() {
  ClipKey key({
    String? campaign = 'c1',
    String text = 'The door creaks open.',
    String profile = 'kokoro',
    int revision = 1,
    String model = 'kokoro-82m',
    String voice = 'af_heart',
    Map<String, Object?> settings = const {'speed': 1.0},
    ClipFormat format = ClipFormat.wav,
  }) => ClipKey(
    campaignId: campaign,
    text: text,
    profileId: profile,
    profileRevision: revision,
    model: model,
    voice: voice,
    settings: settings,
    format: format,
  );

  ValidClip clip({Duration length = const Duration(milliseconds: 500)}) =>
      validateClip(kokoroWav(length: length), ClipFormat.wav);

  group('keys', () {
    test('each part of the input set changes the digest', () {
      final base = key().digest;
      for (final other in [
        key(campaign: 'c2'),
        key(campaign: null),
        key(text: 'The door slams.'),
        key(profile: 'other'),
        key(revision: 2),
        key(model: 'kokoro-v2'),
        key(voice: 'bm_george'),
        key(settings: const {'speed': 1.25}),
      ]) {
        expect(other.digest, isNot(base));
      }
    });

    test('white space is normalized; case and punctuation are not', () {
      expect(key(text: '  The door\n creaks   open. ').digest, key().digest);
      expect(key(text: 'the door creaks open.').digest, isNot(key().digest));
      expect(key(text: 'The door creaks open').digest, isNot(key().digest));
    });

    test('settings are canonical: their order does not matter', () {
      expect(
        key(settings: const {'speed': 1.0, 'lang': 'en'}).digest,
        key(settings: const {'lang': 'en', 'speed': 1.0}).digest,
      );
    });

    test('the digest is opaque: no text, campaign or voice in it', () {
      final digest = key(text: 'Secret plans.', voice: 'af_heart').digest;
      expect(digest, matches(RegExp(r'^[0-9a-f]{64}$')));
      expect(ClipKey.version, 1);
    });
  });

  group('cache', () {
    late MemoryClipFiles files;
    late DateTime now;
    late ClipCache cache;

    ClipCache open({int maxBytes = ClipCache.defaultMaxBytes}) => ClipCache(
      root: () async => 'root',
      files: files,
      maxBytes: maxBytes,
      now: () => now,
    );

    setUp(() {
      files = MemoryClipFiles();
      now = DateTime.utc(2026, 12, 17);
      cache = open();
    });

    Map<String, Object?> index() =>
        jsonDecode(utf8.decode(files.files['root/index.json']!))
            as Map<String, Object?>;

    test('a miss, then a hit with the same file and duration', () async {
      expect(await cache.lookup(key()), isNull);
      final kept = await cache.put(key(), clip());
      expect(kept, isNotNull);
      final hit = await cache.lookup(key());
      expect(hit?.path, kept!.path);
      expect(hit?.duration, const Duration(milliseconds: 500));
      expect(await cache.lookup(key(voice: 'bm_george')), isNull);
    });

    test('the file kept is the checked clip, with true lengths', () async {
      final kept = await cache.put(key(), clip());
      final bytes = files.files[kept!.path.replaceAll('\\', '/')]!;
      expect(bytes, clip().bytes);
    });

    test('the index survives a restart', () async {
      await cache.put(key(), clip());
      final again = open();
      final hit = await again.lookup(key());
      expect(hit?.duration, const Duration(milliseconds: 500));
    });

    test('clips are kept per campaign', () async {
      final a = await cache.put(key(campaign: 'c1'), clip());
      final b = await cache.put(key(campaign: 'c2'), clip());
      expect(a!.path, isNot(b!.path));
      expect(a.path, contains(ClipKey.campaignFolderFor('c1')));
    });

    test('evicts the least recently used clips to stay in bounds', () async {
      final size = clip().bytes.length;
      cache = open(maxBytes: size * 2);
      await cache.put(key(text: 'one'), clip());
      now = now.add(const Duration(minutes: 1));
      await cache.put(key(text: 'two'), clip());
      now = now.add(const Duration(minutes: 1));
      // Using "one" makes "two" the least recently used.
      await cache.lookup(key(text: 'one'));
      now = now.add(const Duration(minutes: 1));
      await cache.put(key(text: 'three'), clip());
      expect(await cache.lookup(key(text: 'two')), isNull);
      expect(await cache.lookup(key(text: 'one')), isNotNull);
      expect(await cache.lookup(key(text: 'three')), isNotNull);
      expect(cache.totalBytes, size * 2);
      expect(files.named('.wav'), hasLength(2));
    });

    test('a pinned clip, one playing, is not evicted', () async {
      final size = clip().bytes.length;
      cache = open(maxBytes: size * 2);
      await cache.put(key(text: 'one'), clip());
      now = now.add(const Duration(minutes: 1));
      await cache.put(key(text: 'two'), clip());
      cache.pin(key(text: 'one').digest);
      await cache.put(key(text: 'three'), clip());
      expect(await cache.lookup(key(text: 'one')), isNotNull);
      expect(await cache.lookup(key(text: 'two')), isNull);
      cache.unpin(key(text: 'one').digest);
    });

    test('a clip that cannot fit is not cached, nothing is left', () async {
      final size = clip().bytes.length;
      cache = open(maxBytes: size);
      await cache.put(key(text: 'one'), clip());
      cache.pin(key(text: 'one').digest);
      expect(await cache.put(key(text: 'two'), clip()), isNull);
      expect(
        await cache.put(
          key(text: 'big'),
          clip(length: const Duration(seconds: 5)),
        ),
        isNull,
      );
      expect(files.named('.part'), isEmpty);
      expect(cache.digests, {key(text: 'one').digest});
    });

    test('replacing a clip keeps one file and one entry', () async {
      await cache.put(key(), clip());
      await cache.put(key(), clip(length: const Duration(seconds: 1)));
      expect(files.named('.wav'), hasLength(1));
      expect((await cache.lookup(key()))?.duration, const Duration(seconds: 1));
    });

    test('purging a campaign drops its clips and manifests only', () async {
      await cache.put(key(campaign: 'c1'), clip());
      await cache.put(key(campaign: 'c2'), clip());
      await cache.putManifest('c1', 'passage-1', [key(campaign: 'c1').digest]);
      await cache.purgeCampaign('c1');
      expect(await cache.lookup(key(campaign: 'c1')), isNull);
      expect(await cache.lookup(key(campaign: 'c2')), isNotNull);
      expect(await cache.manifest('passage-1'), isNull);
      expect(files.named(ClipKey.campaignFolderFor('c1')), isEmpty);
      final again = open();
      expect(await again.lookup(key(campaign: 'c1')), isNull);
    });

    test('cloud voice clips are purged with their campaign (#770)', () async {
      ClipKey cloud(String profile, String campaign) => key(
        profile: profile,
        campaign: campaign,
        model: profile == 'gemini'
            ? 'gemini-3.8-flash-tts'
            : 'eleven_flash_v2_5',
        voice: profile == 'gemini' ? 'Kore' : 'voice-id',
        settings: {'destination': 'https://$profile.test'},
      );
      for (final profile in ['gemini', 'elevenlabs']) {
        await cache.put(cloud(profile, 'c1'), clip());
        await cache.put(cloud(profile, 'c2'), clip());
      }
      await cache.purgeCampaign('c1');
      for (final profile in ['gemini', 'elevenlabs']) {
        expect(await cache.lookup(cloud(profile, 'c1')), isNull);
        expect(await cache.lookup(cloud(profile, 'c2')), isNotNull);
      }
    });

    test('a manifest keeps the passage\'s clips in order', () async {
      final digests = [key(text: 'one').digest, key(text: 'two').digest];
      await cache.put(key(text: 'one'), clip());
      await cache.putManifest('c1', 'passage', digests);
      expect(await cache.manifest('passage'), digests);
      expect(await open().manifest('passage'), digests);
    });

    group('atomic write and promotion', () {
      test('a purge during the write leaves no file and no entry', () async {
        files.writeGate = Completer();
        final putting = cache.put(key(), clip());
        await pumpEventQueue();
        expect(files.named('.part'), isEmpty); // not even written yet
        final purging = cache.purgeCampaign('c1');
        files.writeGate!.complete();
        expect(await putting, isNull);
        await purging;
        expect(files.named('.wav'), isEmpty);
        expect(files.named('clip-'), isEmpty);
        expect(await cache.lookup(key()), isNull);
        expect(index()['clips'], isEmpty);
      });

      test('removing a key during its write does not restore it', () async {
        await cache.lookup(key()); // opens the cache
        files.writeGate = Completer();
        final putting = cache.put(key(), clip());
        await pumpEventQueue();
        final removing = cache.remove(key());
        files.writeGate!.complete();
        expect(await putting, isNull);
        await removing;
        expect(files.named('.wav'), isEmpty);
        expect(files.named('.part'), isEmpty);
        expect(await open().lookup(key()), isNull);
      });

      test('a failed rename leaves no file and no entry', () async {
        await cache.lookup(key());
        files.failRenames = true;
        expect(await cache.put(key(), clip()), isNull);
        files.failRenames = false;
        expect(files.named('.wav'), isEmpty);
        expect(files.named('clip-'), isEmpty);
        expect(await cache.lookup(key()), isNull);
      });

      test('a full disk is a miss, not an error', () async {
        await cache.lookup(key());
        files.capacity = files.used + 100;
        expect(await cache.put(key(), clip()), isNull);
        expect(files.named('.part'), isEmpty);
      });

      test('writes left over from a crash are swept on open', () async {
        files.files['root/tmp/clip-7.part'] = clip().bytes;
        files.files['root/clips/abc/stray.wav'] = clip().bytes;
        await cache.lookup(key());
        expect(files.named('.part'), isEmpty);
        expect(files.named('stray'), isEmpty);
      });

      test('a clip file of the wrong size is dropped on open', () async {
        final kept = await cache.put(key(), clip());
        final path = kept!.path.replaceAll('\\', '/');
        files.files[path] = files.files[path]!.sublist(0, 100);
        expect(await open().lookup(key()), isNull);
        expect(files.files.containsKey(path), isFalse);
      });
    });

    group('a broken cache never blocks speech', () {
      test('an unreadable index empties the cache', () async {
        await cache.put(key(), clip());
        files.files['root/index.json'] = utf8.encode('{not json');
        final again = open();
        expect(await again.lookup(key()), isNull);
        expect(files.named('.wav'), isEmpty);
        expect(await again.put(key(), clip()), isNotNull);
      });

      test('a cache whose folder cannot be made is off', () async {
        files.failWrites = true;
        final off = ClipCache(
          root: () async => throw const FileSystemException('denied'),
          files: files,
        );
        expect(await off.lookup(key()), isNull);
        expect(await off.put(key(), clip()), isNull);
        await off.purgeCampaign('c1');
        await off.putManifest('c1', 'p', const []);
        expect(await off.manifest('p'), isNull);
      });

      test('no root, as under flutter test for the device cache', () async {
        final off = ClipCache.forDevice();
        expect(await off.lookup(key()), isNull);
        expect(await off.put(key(), clip()), isNull);
      });

      test('a disk that refuses every write is a miss', () async {
        await cache.lookup(key());
        files.failWrites = true;
        expect(await cache.put(key(), clip()), isNull);
      });
    });
  });

  test('on the real file system: put, hit and purge', () async {
    final dir = await Directory.systemTemp.createTemp('azerpg-clips-');
    addTearDown(() => dir.delete(recursive: true));
    final root = '${dir.path}${Platform.pathSeparator}speech_clips';
    final cache = ClipCache(root: () async => root);
    final kept = await cache.put(key(), clip());
    expect(File(kept!.path).readAsBytesSync(), clip().bytes);
    expect(Directory('$root${Platform.pathSeparator}tmp').listSync(), isEmpty);
    final again = ClipCache(root: () async => root);
    expect((await again.lookup(key()))?.path, kept.path);
    await again.purgeCampaign('c1');
    expect(File(kept.path).existsSync(), isFalse);
  });

  test('clips stay out of exports and backups', () {
    // Exports and backups carry only these database settings; the cache
    // keeps nothing in the database.
    for (final setting in {
      ...CampaignBundle.portableSettings,
      ...CampaignBundle.backupSettings,
    }) {
      expect(setting, isNot(contains('clip')));
      expect(setting, isNot(contains('speech')));
    }
  });
}
