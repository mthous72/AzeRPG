import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:azerpg_client/services/speech/kokoro/kokoro_voice_manifest.dart';
import 'package:azerpg_client/services/speech/kokoro/kokoro_voice_store.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:path/path.dart' as p;

Uint8List _bytes(int n, int seed) =>
    Uint8List.fromList(List.generate(n, (i) => (i * 7 + seed) & 0xff));

KokoroVoiceFile _entry(String name, Uint8List data) =>
    KokoroVoiceFile(name, data.length, sha256.convert(data).toString());

void main() {
  late Directory root;
  late String folder;
  final dataA = _bytes(10, 1);
  final dataB = _bytes(5000, 2);
  final fileA = _entry('a.bin', dataA);
  final fileB = _entry('b.bin', dataB);
  final bodies = {'a.bin': dataA, 'b.bin': dataB};

  setUp(() async {
    root = await Directory.systemTemp.createTemp('kokoro_store_');
    folder = p.join(root.path, 'voices', KokoroVoiceManifest.folderName);
  });

  tearDown(() async {
    if (await root.exists()) await root.delete(recursive: true);
  });

  /// A server that answers every manifest file from [bodies], in chunks of
  /// 1,000 bytes, recording each address asked for.
  MockClient server({
    List<Uri>? asked,
    Map<String, Uint8List>? override,
    Stream<List<int>> Function(String name, Uint8List data)? stream,
  }) {
    final data = override ?? bodies;
    return MockClient.streaming((request, _) async {
      asked?.add(request.url);
      final name = request.url.pathSegments.last;
      final body = data[name];
      if (body == null) {
        return http.StreamedResponse(const Stream.empty(), 404);
      }
      final chunks =
          stream?.call(name, body) ??
          Stream<List<int>>.fromIterable([
            for (var i = 0; i < body.length; i += 1000)
              body.sublist(i, i + 1000 > body.length ? body.length : i + 1000),
          ]);
      return http.StreamedResponse(chunks, 200);
    });
  }

  KokoroVoiceStore storeWith(
    http.Client client, {
    Future<void> Function()? beforeRemove,
    Future<void> Function()? afterRemove,
    Future<void> Function(FileSystemEntity entity)? delete,
  }) => KokoroVoiceStore(
    root: () async => root.path,
    client: client,
    files: [fileA, fileB],
    beforeRemove: beforeRemove,
    afterRemove: afterRemove,
    delete: delete ?? (e) => e.delete(recursive: true),
    removeRetries: const [Duration.zero, Duration.zero, Duration.zero],
  );

  /// A delete that refuses, as Windows does while another process holds a
  /// file, whenever [locked] says so for the entity.
  Future<void> Function(FileSystemEntity) lockable(
    bool Function(FileSystemEntity entity) locked, {
    List<String>? attempts,
  }) => (entity) async {
    attempts?.add(entity is Directory ? 'folder' : p.basename(entity.path));
    if (locked(entity)) {
      throw FileSystemException(
        'The process cannot access the file because it is being used by '
        'another process',
        entity.path,
        const OSError('in use', 32),
      );
    }
    await entity.delete(recursive: true);
  };

  Future<List<String>> parts() async => Directory(folder).existsSync()
      ? [
          for (final e in Directory(folder).listSync())
            if (e.path.endsWith('.part')) e.path,
        ]
      : <String>[];

  bool hasMarker() =>
      File(p.join(folder, KokoroVoiceStore.markerName)).existsSync();

  test('install reports progress to the total and ends installed', () async {
    final store = storeWith(server());
    final seen = <KokoroVoiceState>[];
    store.addListener(() => seen.add(store.state));
    await store.install();

    final downloading = seen.whereType<KokoroDownloading>().toList();
    expect(downloading.first.doneBytes, 0);
    expect(downloading.first.totalBytes, 5010);
    expect(downloading.last.doneBytes, 5010);
    final done = [for (final d in downloading) d.doneBytes];
    expect(done, orderedEquals([...done]..sort()));
    expect(store.state, isA<KokoroInstalled>());
    expect(hasMarker(), isTrue);
    expect(File(p.join(folder, 'a.bin')).readAsBytesSync(), dataA);
    expect(File(p.join(folder, 'b.bin')).readAsBytesSync(), dataB);
    expect(await parts(), isEmpty);
    expect(await store.installedFolder(), folder);
  });

  test('the marker holds the manifest tag and every hash', () async {
    final store = storeWith(server());
    await store.install();
    final marker = jsonDecode(
      File(p.join(folder, KokoroVoiceStore.markerName)).readAsStringSync(),
    ) as Map;
    expect(marker['tag'], KokoroVoiceManifest.tag);
    expect((marker['files'] as Map)['a.bin'], fileA.sha256);
  });

  test('a wrong hash fails and nothing is marked installed', () async {
    final wrong = Uint8List.fromList(dataB)..[17] ^= 0xff;
    final store = storeWith(server(override: {...bodies, 'b.bin': wrong}));
    await store.install();

    final state = store.state as KokoroInstallFailed;
    expect(state.problem, KokoroInstallProblem.badFile);
    expect(hasMarker(), isFalse);
    expect(await parts(), isEmpty);
    expect(File(p.join(folder, 'b.bin')).existsSync(), isFalse);
    expect(await store.installedFolder(), isNull);
  });

  test('a short file fails and nothing is marked installed', () async {
    final store = storeWith(
      server(override: {...bodies, 'b.bin': dataB.sublist(0, 4000)}),
    );
    await store.install();

    expect(
      (store.state as KokoroInstallFailed).problem,
      KokoroInstallProblem.badFile,
    );
    expect(hasMarker(), isFalse);
    expect(await parts(), isEmpty);
  });

  test('a file longer than expected fails', () async {
    final store = storeWith(
      server(override: {...bodies, 'b.bin': _bytes(5100, 2)}),
    );
    await store.install();
    expect(
      (store.state as KokoroInstallFailed).problem,
      KokoroInstallProblem.badFile,
    );
    expect(await parts(), isEmpty);
  });

  test('a dropped connection fails and leaves no .part', () async {
    final store = storeWith(
      server(
        stream: (name, data) async* {
          yield data.sublist(0, data.length ~/ 2);
          throw const SocketException('connection lost');
        },
      ),
    );
    await store.install();

    expect(
      (store.state as KokoroInstallFailed).problem,
      KokoroInstallProblem.network,
    );
    expect(hasMarker(), isFalse);
    expect(await parts(), isEmpty);
  });

  test('a server error fails as a network problem', () async {
    final store = storeWith(server(override: {'a.bin': dataA}));
    await store.install();
    expect(
      (store.state as KokoroInstallFailed).problem,
      KokoroInstallProblem.network,
    );
    expect(hasMarker(), isFalse);
  });

  test('a cancel leaves no .part and no marker, and Try again works', () async {
    late KokoroVoiceStore store;
    final gate = Completer<void>();
    store = storeWith(
      server(
        stream: (name, data) async* {
          yield data.sublist(0, data.length ~/ 2);
          if (name == 'b.bin') {
            store.cancelInstall();
            await gate.future.timeout(
              const Duration(milliseconds: 50),
              onTimeout: () {},
            );
          }
          yield data.sublist(data.length ~/ 2);
        },
      ),
    );
    await store.install();

    expect(store.state, isA<KokoroNotInstalled>());
    expect(await parts(), isEmpty);
    expect(hasMarker(), isFalse);

    final again = storeWith(server());
    await again.install();
    expect(again.state, isA<KokoroInstalled>());
  });

  test('a file that already passed is not fetched again', () async {
    Directory(folder).createSync(recursive: true);
    File(p.join(folder, 'a.bin')).writeAsBytesSync(dataA);
    final asked = <Uri>[];
    final store = storeWith(server(asked: asked));
    await store.install();

    expect(store.state, isA<KokoroInstalled>());
    expect([for (final u in asked) u.pathSegments.last], ['b.bin']);
  });

  test(
    'a file of the right size but the wrong bytes is fetched again',
    () async {
      Directory(folder).createSync(recursive: true);
      File(p.join(folder, 'a.bin')).writeAsBytesSync(_bytes(10, 99));
      final asked = <Uri>[];
      final store = storeWith(server(asked: asked));
      await store.install();

      expect([for (final u in asked) u.pathSegments.last], ['a.bin', 'b.bin']);
      expect(File(p.join(folder, 'a.bin')).readAsBytesSync(), dataA);
    },
  );

  test('only addresses from the manifest are asked for', () async {
    final asked = <Uri>[];
    final store = KokoroVoiceStore(
      root: () async => root.path,
      client: MockClient.streaming((request, _) async {
        asked.add(request.url);
        return http.StreamedResponse(const Stream.empty(), 404);
      }),
    );
    await store.install();

    expect(asked, isNotEmpty);
    final allowed = {
      for (final f in KokoroVoiceManifest.files)
        KokoroVoiceManifest.urlOf(f).toString(),
    };
    expect(asked.map((u) => u.toString()).toSet().difference(allowed), isEmpty);
    expect(
      asked.every(
        (u) => u.toString().startsWith(
          'https://huggingface.co/csukuangfj/kokoro-int8-multi-lang-v1_0/'
          'resolve/57adb37fc0e8d4bd430cfc1b8f8c2294945b9af2/',
        ),
      ),
      isTrue,
    );
  });

  group('start-up check', () {
    test('an empty or missing folder is not installed', () async {
      final store = storeWith(server());
      await store.refresh();
      expect(store.state, isA<KokoroNotInstalled>());
      Directory(folder).createSync(recursive: true);
      await store.refresh();
      expect(store.state, isA<KokoroNotInstalled>());
    });

    test('a finished install reads as installed', () async {
      await storeWith(server()).install();
      final fresh = storeWith(server());
      await fresh.refresh();
      expect(fresh.state, isA<KokoroInstalled>());
    });

    test('files without the marker are broken', () async {
      await storeWith(server()).install();
      File(p.join(folder, KokoroVoiceStore.markerName)).deleteSync();
      final fresh = storeWith(server());
      await fresh.refresh();
      expect(
        (fresh.state as KokoroInstallFailed).problem,
        KokoroInstallProblem.broken,
      );
      expect(await fresh.installedFolder(), isNull);
    });

    test('a wrong size is broken', () async {
      await storeWith(server()).install();
      File(p.join(folder, 'b.bin')).writeAsBytesSync(dataB.sublist(0, 100));
      final fresh = storeWith(server());
      await fresh.refresh();
      expect(
        (fresh.state as KokoroInstallFailed).problem,
        KokoroInstallProblem.broken,
      );
    });

    test('a marker from another manifest is broken', () async {
      await storeWith(server()).install();
      File(p.join(folder, KokoroVoiceStore.markerName))
          .writeAsStringSync(jsonEncode({'tag': 'old'}));
      final fresh = storeWith(server());
      await fresh.refresh();
      expect(fresh.state, isA<KokoroInstallFailed>());
    });

    test('Install again repairs a broken install', () async {
      await storeWith(server()).install();
      File(p.join(folder, 'b.bin')).writeAsBytesSync(dataB.sublist(0, 100));
      final fresh = storeWith(server());
      await fresh.refresh();
      await fresh.install();
      expect(fresh.state, isA<KokoroInstalled>());
      expect(File(p.join(folder, 'b.bin')).readAsBytesSync(), dataB);
    });

    test('leftover .part files alone are not an install', () async {
      Directory(folder).createSync(recursive: true);
      File(p.join(folder, 'b.bin.part')).writeAsBytesSync(dataB);
      final store = storeWith(server());
      await store.refresh();
      expect(store.state, isA<KokoroNotInstalled>());
    });
  });

  group('remove', () {
    test(
      'frees the engine, deletes the folder, then resets the provider',
      () async {
        final order = <String>[];
        final store = storeWith(
          server(),
          beforeRemove: () async {
            order.add('free:${Directory(folder).existsSync()}');
          },
          afterRemove: () async {
            order.add('reset:${Directory(folder).existsSync()}');
          },
        );
        await store.install();
        await store.remove();

        expect(order, ['free:true', 'reset:false']);
        expect(Directory(folder).existsSync(), isFalse);
        expect(store.state, isA<KokoroNotInstalled>());
        expect(store.removeFailed, isFalse);
        expect(await store.installedFolder(), isNull);
      },
    );

    test('a file locked for a moment is retried and removed (#975)', () async {
      final attempts = <String>[];
      var refusals = 1;
      final store = storeWith(
        server(),
        delete: lockable(
          (e) => e is Directory && refusals-- > 0,
          attempts: attempts,
        ),
      );
      await store.install();
      await store.remove();

      expect(attempts, [KokoroVoiceStore.markerName, 'folder', 'folder']);
      expect(Directory(folder).existsSync(), isFalse);
      expect(store.state, isA<KokoroNotInstalled>());
      expect(store.removeFailed, isFalse);
    });

    test('a folder that stays locked ends in a remove failure, and Remove '
        'again finishes', () async {
      var locked = true;
      var resets = 0;
      final attempts = <String>[];
      final store = storeWith(
        server(),
        afterRemove: () async => resets++,
        delete: lockable((e) => locked && e is Directory, attempts: attempts),
      );
      await store.install();
      await store.remove();

      // One try and three retries, then it stops.
      expect(attempts.where((a) => a == 'folder'), hasLength(4));
      expect(store.state, isA<KokoroRemoveFailed>());
      expect(await store.installedFolder(), isNull);
      expect(hasMarker(), isFalse, reason: 'never installed-looking again');
      expect(resets, 0, reason: 'the panel stays, to offer Remove again');

      // A restart in this state sees files without a marker: broken, which
      // offers Install again, never installed.
      await store.refresh();
      expect(store.state, isA<KokoroInstallFailed>());

      locked = false;
      await store.remove();
      expect(Directory(folder).existsSync(), isFalse);
      expect(store.state, isA<KokoroNotInstalled>());
      expect(resets, 1);
    });

    test('a marker that stays locked leaves the voice installed and in '
        'use', () async {
      var locked = true;
      var resets = 0;
      final store = storeWith(
        server(),
        afterRemove: () async => resets++,
        delete: lockable((e) => locked && e is File),
      );
      await store.install();
      await store.remove();

      expect(store.state, isA<KokoroInstalled>());
      expect(store.removeFailed, isTrue);
      expect(await store.installedFolder(), folder);
      expect(hasMarker(), isTrue);
      expect(File(p.join(folder, 'b.bin')).lengthSync(), dataB.length);
      expect(resets, 0, reason: 'the provider is left alone');

      locked = false;
      await store.remove();
      expect(store.removeFailed, isFalse);
      expect(store.state, isA<KokoroNotInstalled>());
      expect(resets, 1);
    });

    test('a failure other than a file error is not retried', () async {
      final attempts = <String>[];
      final store = storeWith(
        server(),
        delete: (e) async {
          attempts.add(p.basename(e.path));
          throw StateError('boom');
        },
      );
      await store.install();
      await expectLater(store.remove(), throwsStateError);
      expect(attempts, hasLength(1));
    });
  });

  test('a store with no storage root does nothing', () async {
    final asked = <Uri>[];
    final store = KokoroVoiceStore(
      root: () async => null,
      client: server(asked: asked),
      files: [fileA],
    );
    await store.install();
    await store.refresh();
    expect(asked, isEmpty);
    expect(store.state, isA<KokoroNotInstalled>());
  });

  test('an unavailable device cannot install', () async {
    final asked = <Uri>[];
    final store = storeWith(server(asked: asked))
      ..markUnavailable('Not enough memory.');
    await store.install();
    expect(asked, isEmpty);
    expect((store.state as KokoroUnavailable).reason, 'Not enough memory.');
  });

  group('the manifest', () {
    test('lists the six files, about 155 MB, each with a sha256', () {
      expect(KokoroVoiceManifest.files, hasLength(6));
      expect(KokoroVoiceManifest.totalBytes, inInclusiveRange(150e6, 160e6));
      for (final f in KokoroVoiceManifest.files) {
        expect(f.sha256, matches(RegExp(r'^[0-9a-f]{64}$')));
        expect(f.bytes, greaterThan(0));
      }
    });
  });
}
