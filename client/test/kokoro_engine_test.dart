// The Kokoro engine core (#898): loading, teaching it words it lacks,
// making speech sentence by sentence, progress, and stopping. A fake runtime
// stands in for the native engine.
import 'dart:io';
import 'dart:typed_data';

import 'package:azerpg_client/services/speech/kokoro/kokoro_engine.dart';
import 'package:azerpg_client/services/speech/kokoro/kokoro_errors.dart';
import 'package:azerpg_client/services/speech/kokoro/kokoro_runtime.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_kokoro.dart';

void main() {
  late Directory folder;
  late FakeKokoroRuntime runtime;
  late KokoroEngine engine;

  String read(String name) =>
      File('${folder.path}${Platform.pathSeparator}$name').readAsStringSync();
  bool exists(String name) =>
      File('${folder.path}${Platform.pathSeparator}$name').existsSync();

  KokoroJob job(List<String> sentences, {int speaker = 3}) =>
      KokoroJob(sentences: sentences, speaker: speaker);

  Future<KokoroAudio> run(
    List<String> sentences, {
    bool Function()? cancelled,
    void Function(int, int)? onProgress,
    int speaker = 3,
  }) => engine.synthesize(
    job(sentences, speaker: speaker),
    isCancelled: cancelled ?? () => false,
    onProgress: onProgress,
  );

  setUp(() {
    folder = kokoroTestFolder();
    runtime = FakeKokoroRuntime();
    engine = KokoroEngine(runtime: runtime, folder: folder.path);
  });

  tearDown(() => folder.deleteSync(recursive: true));

  Matcher throwsCancelled() => throwsA(
    isA<KokoroException>().having(
      (e) => e.problem,
      'problem',
      KokoroProblem.cancelled,
    ),
  );

  group('loading', () {
    test('loads once, and the loading marker is gone after', () async {
      await run(['Hello world.']);
      await run(['The door opens.']);
      expect(engine.loads, 1);
      expect(runtime.loadedLexicons.single, KokoroFiles.lexicons);
      expect(runtime.markerAtLoad, [true], reason: 'marker during the load');
      expect(exists(KokoroFiles.loadingMarker), isFalse);
    });

    test('a load that throws is a problem, and leaves no marker', () async {
      runtime.failLoad = true;
      await expectLater(
        run(['Hello world.']),
        throwsA(
          isA<KokoroException>().having(
            (e) => e.problem,
            'problem',
            KokoroProblem.loadFailed,
          ),
        ),
      );
      expect(exists(KokoroFiles.loadingMarker), isFalse);
      expect(runtime.isLoaded, isFalse);
    });

    test('missing word lists are a problem too', () async {
      File('${folder.path}${Platform.pathSeparator}${KokoroFiles.lexiconUs}')
          .deleteSync();
      await expectLater(
        run(['Hello world.']),
        throwsA(
          isA<KokoroException>().having(
            (e) => e.problem,
            'problem',
            KokoroProblem.loadFailed,
          ),
        ),
      );
    });
  });

  group('words the engine does not know', () {
    test('get an entry, and the engine is loaded with the app list', () async {
      await run(['Thrandor rolls gold.']);
      expect(read(KokoroFiles.lexiconApp), startsWith('thrandor θ ɹ ˈ æ n d'));
      expect(engine.addedWords, 1);
      expect(runtime.loadedLexicons.single, [
        ...KokoroFiles.lexicons,
        KokoroFiles.lexiconApp,
      ]);
    });

    test('are taught once; a new name reloads the model once', () async {
      await run(['Thrandor rolls gold.']);
      await run(['Thrandor rolls gold.']);
      expect(engine.loads, 1, reason: 'nothing new, no reload');
      await run(['Eldrinwyn rolls gold.']);
      expect(engine.loads, 2);
      expect(engine.addedWords, 2);
      // Both are in the app list, once each.
      final lines = read(KokoroFiles.lexiconApp).trim().split('\n');
      expect(lines.map((l) => l.split(' ').first), ['thrandor', 'eldrinwyn']);
    });

    test('are remembered by a new engine from the file', () async {
      await run(['Thrandor rolls gold.']);
      final again = KokoroEngine(
        runtime: FakeKokoroRuntime(),
        folder: folder.path,
      );
      await again.synthesize(
        job(['Thrandor rolls gold.']),
        isCancelled: () => false,
      );
      expect(again.addedWords, 0);
      expect(read(KokoroFiles.lexiconApp).trim().split('\n'), hasLength(1));
    });

    test(
      'a possessive is made from the real sounds of its base word',
      () async {
        await run(["The dragon's gold.", "A cat's tavern."]);
        final app = read(KokoroFiles.lexiconApp);
        expect(app, contains("dragon's d ˈ ɹ æ ɡ ə n z"));
        expect(app, contains("cat's k ˈ æ t s"));
        expect(app, isNot(contains('tavern ')), reason: 'a known word');
      },
    );

    test(
      'a known sentence adds nothing and never writes the app list',
      () async {
        await run(['Hello world.', 'You see the door.']);
        expect(exists(KokoroFiles.lexiconApp), isFalse);
      },
    );
  });

  group('speech', () {
    test('is made one sentence at a time, in the chosen voice', () async {
      await run(['Hello world.', 'You see the door.'], speaker: 26);
      expect(runtime.generated, ['Hello world.', 'You see the door.']);
      expect(runtime.speakers, [26, 26]);
    });

    test(
      'is 16-bit mono at the engine rate, with a gap between sentences',
      () async {
        // 12 characters: 2 tenths of a second; 17 characters: 2 as well.
        final audio = await run(['Hello world.', 'You see the door.']);
        expect(audio.sampleRate, 24000);
        final sentence = 2400 * 2; // two started tens of characters
        final gap = 24000 * 180 ~/ 1000;
        expect(audio.pcm.length, (sentence * 2 + gap) * 2);
        final view = ByteData.sublistView(audio.pcm);
        expect(
          view.getInt16(0, Endian.little),
          16384,
          reason: '0.5 of full scale',
        );
        // The gap is quiet.
        expect(view.getInt16(sentence * 2, Endian.little), 0);
      },
    );

    test('clips samples outside -1 to 1', () async {
      final loud = _LoudRuntime();
      final loudEngine = KokoroEngine(runtime: loud, folder: folder.path);
      final audio = await loudEngine.synthesize(
        job(['Hello world.']),
        isCancelled: () => false,
      );
      final view = ByteData.sublistView(audio.pcm);
      expect(view.getInt16(0, Endian.little), 32767);
      expect(view.getInt16(2, Endian.little), -32767);
    });

    test('reports progress before the first sentence and after each', () async {
      final seen = <(int, int)>[];
      await run([
        'Hello world.',
        'You see the door.',
        'Gold.',
      ], onProgress: (done, total) => seen.add((done, total)));
      expect(seen, [(0, 3), (1, 3), (2, 3), (3, 3)]);
    });

    test('a sentence with no sound is a short silence, not a gap', () async {
      runtime.silent.add('...');
      final audio = await run(['Hello world.', '...', 'Gold.']);
      expect(runtime.generated, hasLength(3));
      final silence = 24000 * 200 ~/ 1000;
      final gap = 24000 * 180 ~/ 1000;
      final first = 2400 * 2;
      final last = 2400;
      expect(audio.pcm.length, (first + gap + silence + gap + last) * 2);
    });

    test('a passage of only silence has no audio', () async {
      runtime.silent.addAll(['...', '!']);
      await expectLater(
        run(['...', '!']),
        throwsA(
          isA<KokoroException>().having(
            (e) => e.problem,
            'problem',
            KokoroProblem.noAudio,
          ),
        ),
      );
    });

    test('an engine that throws is a problem with no story text', () async {
      runtime.broken.add('Gold.');
      Object? caught;
      try {
        await run(['Hello world.', 'Gold.']);
      } catch (error) {
        caught = error;
      }
      expect(caught, isA<KokoroException>());
      expect((caught as KokoroException).problem, KokoroProblem.noAudio);
      expect(caught.toString(), isNot(contains('Gold')));
      expect(caught.userMessage, isNot(contains('Gold')));
    });
  });

  group('stopping', () {
    test('before the work starts does nothing at all', () async {
      await expectLater(
        run(['Hello world.'], cancelled: () => true),
        throwsCancelled(),
      );
      expect(runtime.generated, isEmpty);
      expect(exists(KokoroFiles.lexiconApp), isFalse);
    });

    test(
      'between sentences stops before the next, and returns nothing',
      () async {
        var stop = false;
        runtime.onGenerate = (sentence) {
          if (sentence == 'Hello world.') stop = true;
        };
        await expectLater(
          run(['Hello world.', 'You see the door.'], cancelled: () => stop),
          throwsCancelled(),
        );
        expect(runtime.generated, ['Hello world.']);
      },
    );

    test('inside a sentence: what the engine made is thrown away', () async {
      var stop = false;
      runtime.onGenerate = (_) => stop = true;
      await expectLater(
        run(['Hello world.'], cancelled: () => stop),
        throwsCancelled(),
      );
    });

    test('is not reported as a failure of the voice', () async {
      var stop = false;
      runtime.onGenerate = (_) => stop = true;
      runtime.broken.add('Hello world.');
      await expectLater(
        run(['Hello world.'], cancelled: () => stop),
        throwsCancelled(),
      );
    });
  });

  test('free releases the model, which loads again when needed', () async {
    await run(['Hello world.']);
    engine.free();
    expect(runtime.freed, 1);
    await run(['Hello world.']);
    expect(engine.loads, 2);
  });
}

/// A runtime that returns samples outside the range.
class _LoudRuntime extends FakeKokoroRuntime {
  @override
  Float32List generate(
    String sentence, {
    required int speaker,
    required bool Function() shouldStop,
  }) => Float32List.fromList([2.0, -2.0, 0.0]);
}
