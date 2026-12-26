// The on-device model that finds memories by meaning (#1088): what it adds to
// the search, how its vectors are kept, and that a turn goes on without it.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/screens/widgets/meaning_memory_settings.dart';
import 'package:azerpg_client/screens/widgets/memory_model_banner.dart';
import 'package:azerpg_client/services/device_capacity.dart';
import 'package:azerpg_client/services/memory/meaning_search.dart';
import 'package:azerpg_client/services/memory/memory_model_manifest.dart';
import 'package:azerpg_client/services/memory/onnx_embedder.dart';
import 'package:azerpg_client/services/speech/kokoro/kokoro_voice_manifest.dart';
import 'package:azerpg_client/services/speech/kokoro/kokoro_voice_store.dart';
import 'package:azerpg_client/services/turns/device_turn_engine.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import 'support/app_storage.dart';
import 'support/long_campaign.dart';
import 'support/memory_database.dart';

CampaignFact _fact(String text, {String visibility = 'player'}) =>
    CampaignFact.worldFact(
      'camp',
      WorldFact.validate({'statement': text, 'visibility': visibility}),
    );

/// A model that knows two topics: money and boats.
class _Fake implements TextEmbedder {
  static int opened = 0;
  static int closed = 0;
  static final seen = <String>[];

  @override
  List<double> embed(String text) {
    seen.add(text);
    final money = RegExp('owe|debt|coin|loan').hasMatch(text) ? 1.0 : 0.0;
    final boat = RegExp('boat|ship|ferry').hasMatch(text) ? 1.0 : 0.0;
    if (money + boat == 0) return [0, 0, 1];
    return [money, boat, 0];
  }

  @override
  void close() => closed++;
}

TextEmbedder _openFake(String folder) {
  _Fake.opened++;
  return _Fake();
}

TextEmbedder _openBroken(String folder) => throw StateError('no model');

class _Capacity implements DeviceCapacity {
  _Capacity({this.ram});
  final int? ram;
  @override
  Future<int?> totalRamBytes() async => ram;
  @override
  Future<int?> freeStorageBytes(String path) async => null;
  @override
  Future<bool> isMetered() async => false;
}

final _bytes = Uint8List.fromList([1, 2, 3]);

void main() {
  useIsolatedAppStorage();
  late Directory root;

  setUp(() {
    root = Directory.systemTemp.createTempSync('meaning');
    _Fake.opened = 0;
    _Fake.closed = 0;
    _Fake.seen.clear();
  });
  tearDown(() => root.deleteSync(recursive: true));

  KokoroVoiceStore store([http.Client? client]) => KokoroVoiceStore(
    root: () async => root.path,
    client: client ?? MockClient((_) async => http.Response.bytes(_bytes, 200)),
    files: [
      KokoroVoiceFile(
        MemoryModelManifest.modelName,
        _bytes.length,
        sha256.convert(_bytes).toString(),
      ),
    ],
    group: 'models',
    folderName: 'test-model',
    tag: 'test',
    urlOf: (f) => Uri.parse('https://example.invalid/${f.name}'),
  );

  MeaningSearch search({
    MemoryDatabase? database,
    EmbedderFactory open = _openFake,
    int? ram,
    http.Client? client,
  }) => MeaningSearch(
    store: store(client),
    database: database ?? MemoryDatabase(),
    root: () async => root.path,
    capacity: _Capacity(ram: ram),
    supported: true,
    run: (job) async => runMeaningJob(job),
    open: open,
  );

  group('the search', () {
    final facts = [
      _fact('Ari owes Maren forty crowns.'),
      _fact('The blue boat leaks.'),
      _fact('Cora likes plums.'),
      _fact('The debt is secret.', visibility: 'director'),
    ];
    String find(String action, [Map<String, double> similarity = const {}]) =>
        searchedMemoryText(
          action: action,
          facts: facts,
          names: const {},
          olderTurns: const [],
          similarity: similarity,
        );
    final lines = searchCandidateTexts(
      facts: facts,
      names: const {},
      olderTurns: const [],
    );
    String line(String word) => lines.firstWhere((l) => l.contains(word));

    test('adds lines close in meaning, closest first', () {
      final text = find('I count my money', {
        line('plums'): 0.6,
        line('crowns'): 0.9,
        line('boat'): meaningFloor - 0.01,
      });
      expect(text.indexOf('crowns'), lessThan(text.indexOf('plums')));
      expect(text, isNot(contains('boat')));
    });

    test('keeps the word matches first and as they were', () {
      final words = find('I patch the blue boat');
      final both = find('I patch the blue boat', {
        line('boat'): 0.9,
        line('crowns'): 0.8,
      });
      expect(both, startsWith(words));
      expect(both, contains('crowns'));
      expect(
        'boat'.allMatches(both),
        hasLength('boat'.allMatches(words).length),
      );
    });

    test('adds no more than its limit', () {
      final text = find('zzz', {for (final l in lines) l: 0.9});
      expect('\n- '.allMatches(text), hasLength(maxMeaningResults));
    });

    test('never offers a director-only fact', () {
      expect(lines.join(), isNot(contains('secret')));
      expect(
        find('debt', {'The debt is secret.': 1}),
        isNot(contains('secret')),
      );
    });
  });

  group('a run of the model', () {
    MeaningJob job(
      List<String> texts, {
      String? action = 'what do I owe',
      int? limit,
      EmbedderFactory open = _openFake,
    }) => MeaningJob(
      folder: root.path,
      cacheFile: p.join(root.path, 'v', 'c.bin'),
      action: action,
      texts: texts,
      open: open,
      limit: limit,
    );

    test('scores each text and unloads the model', () {
      final result = runMeaningJob(job(['a debt', 'a boat']));
      expect(result.scores['a debt'], closeTo(1, 1e-6));
      expect(result.scores['a boat'], closeTo(0, 1e-6));
      expect(result.remaining, 0);
      expect(_Fake.closed, 1);
    });

    test('asks the question with the prefix, and no stored line with it', () {
      runMeaningJob(job(['a debt']));
      expect(_Fake.seen, ['${meaningQueryPrefix}what do I owe', 'a debt']);
    });

    test('measures a stored line once', () {
      runMeaningJob(job(['a debt', 'a boat']));
      _Fake.seen.clear();
      final again = runMeaningJob(job(['a debt', 'a boat']));
      expect(_Fake.seen, hasLength(1));
      expect(again.scores, hasLength(2));
    });

    test('stops at its limit and says what is left', () {
      final result = runMeaningJob(job(['a', 'b', 'c'], limit: 1));
      expect(result.remaining, 2);
      expect(result.scores.keys, ['a']);
    });

    test('does not load the model with nothing to do', () {
      runMeaningJob(job(['a'], action: null));
      runMeaningJob(job(['a'], action: null));
      expect(_Fake.opened, 1);
    });

    test('measures again after an unreadable file', () {
      File(p.join(root.path, 'v', 'c.bin'))
        ..createSync(recursive: true)
        ..writeAsBytesSync(List.filled(90, 7));
      expect(runMeaningJob(job(['a debt'])).scores, hasLength(1));
    });

    test('leaves no loading marker, also when the load fails', () {
      expect(
        () => runMeaningJob(job(['a'], open: _openBroken)),
        throwsStateError,
      );
      expect(root.listSync().whereType<File>(), isEmpty);
    });
  });

  group('MeaningSearch', () {
    test('keeps nothing of a download that is not the pinned file', () async {
      final wrong = KokoroVoiceStore(
        root: () async => root.path,
        client: MockClient((_) async => http.Response.bytes([9, 9, 9], 200)),
        files: [
          KokoroVoiceFile(
            MemoryModelManifest.modelName,
            _bytes.length,
            sha256.convert(_bytes).toString(),
          ),
        ],
        group: 'models',
        folderName: 'test-model',
        tag: 'test',
        urlOf: (f) => Uri.parse('https://example.invalid/${f.name}'),
      );
      await wrong.refresh();
      await wrong.install();
      expect(wrong.state, isNot(isA<KokoroInstalled>()));
      expect(
        File(p.join(root.path, 'models', 'test-model', 'model.onnx'))
            .existsSync(),
        isFalse,
      );
    });

    test('says nothing until the model is installed', () async {
      final meaning = search();
      expect(await meaning.similarity('c', 'owe', ['a debt']), isEmpty);
      expect(_Fake.opened, 0);
    });

    test('scores after an install, and not once turned off', () async {
      final meaning = search();
      await meaning.load();
      await meaning.install();
      expect(await meaning.similarity('c', 'owe', ['a debt']), hasLength(1));
      await meaning.setEnabled(on: false);
      expect(await meaning.similarity('c', 'owe', ['a debt']), isEmpty);
    });

    test('runs the model in its own isolate', () async {
      final meaning = MeaningSearch(
        store: store(),
        database: MemoryDatabase(),
        root: () async => root.path,
        capacity: _Capacity(),
        supported: true,
        open: _openFake,
      );
      await meaning.load();
      await meaning.install();
      final scores = await meaning.similarity('c', 'owe', ['a debt']);
      expect(scores['a debt'], closeTo(1, 1e-6));
      // Opened there, not here.
      expect(_Fake.opened, 0);
    });

    test('a failing model gives nothing, not an error', () async {
      final meaning = search(open: _openBroken);
      await meaning.load();
      await meaning.install();
      expect(await meaning.similarity('c', 'owe', ['a debt']), isEmpty);
    });

    test('is turned off after a load that closed the app', () async {
      final database = MemoryDatabase();
      final first = search(database: database);
      await first.load();
      await first.install();
      File(p.join(root.path, 'models', 'test-model', 'loading.marker'))
          .createSync();
      final next = search(database: database);
      await next.load();
      expect(next.closedTheApp, isTrue);
      expect(next.enabled, isFalse);
    });

    test('forgets a campaign, and everything when removed', () async {
      final meaning = search();
      await meaning.load();
      await meaning.install();
      await meaning.similarity('c', 'owe', ['a debt']);
      final vectors = Directory(p.join(root.path, 'models', 'vectors'));
      expect(vectors.listSync(), hasLength(1));
      await meaning.forget('c');
      expect(vectors.listSync(), isEmpty);
      await meaning.similarity('c', 'owe', ['a debt']);
      await meaning.remove();
      expect(vectors.existsSync(), isFalse);
      expect(meaning.store.state, isA<KokoroNotInstalled>());
    });

    test('is not offered to a device with little memory', () async {
      final meaning = search(ram: 2 * 1024 * 1024 * 1024);
      await meaning.load();
      expect(meaning.store.state, isA<KokoroUnavailable>());
    });

    test('is offered to a 4 GB device, which reports less', () async {
      final meaning = search(ram: 3700 * 1024 * 1024);
      await meaning.load();
      expect(meaning.store.state, isA<KokoroNotInstalled>());
    });
  });

  group('the offer on the home screen', () {
    test('is made only while the model can be downloaded', () async {
      final meaning = search();
      expect(meaning.offered, isFalse);
      await meaning.load();
      expect(meaning.offered, isTrue);
      await meaning.install();
      expect(meaning.offered, isFalse);
      await meaning.remove();
      expect(meaning.offered, isFalse);
    });

    test('is not made to a device that cannot use it', () async {
      final meaning = search(ram: 1024 * 1024 * 1024);
      await meaning.load();
      expect(meaning.offered, isFalse);
    });

    testWidgets('opens the model, and stays away once refused', (tester) async {
      final database = MemoryDatabase();
      final meaning = search(database: database);
      await tester.runAsync(meaning.load);
      var opened = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MemoryModelBanner(search: meaning, onOpen: () => opened++),
          ),
        ),
      );
      await tester.tap(find.byKey(const Key('memory-banner-open')));
      expect(opened, 1);
      await tester.tap(find.byKey(const Key('memory-banner-dismiss')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('memory-model-banner')), findsNothing);

      final next = search(database: database);
      await tester.runAsync(next.load);
      expect(next.offered, isFalse);
    });
  });

  testWidgets('a held offer stays away until the app closes', (tester) async {
    final database = MemoryDatabase();
    final meaning = search(database: database);
    meaning.holdOffer();
    await tester.runAsync(meaning.load);
    expect(meaning.offered, isFalse);

    final next = search(database: database);
    await tester.runAsync(next.load);
    expect(next.offered, isTrue);
  });

  testWidgets('a device that cannot run it is told why', (tester) async {
    final meaning = search(ram: 1024 * 1024 * 1024);
    await tester.runAsync(meaning.load);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: MeaningMemorySettings(search: meaning)),
      ),
    );
    expect(find.textContaining('at least 4 GB'), findsOneWidget);
    expect(find.byKey(const Key('memory-model-download')), findsNothing);
  });

  testWidgets('a download goes on after the screen is left, and a failed one '
      'can be tried again', (tester) async {
    // Made by the request, so it completes in the real zone the download
    // runs in.
    Completer<http.Response>? answer;
    final meaning = search(
      client: MockClient((_) => (answer = Completer()).future),
    );
    await tester.runAsync(meaning.load);

    Future<void> show() => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: MeaningMemorySettings(search: meaning)),
      ),
    );
    Future<({Future<void> done})> startDownload() async {
      late Future<void> done;
      await tester.runAsync(() async {
        answer = null;
        done = meaning.install();
        for (var i = 0; i < 2000 && answer == null; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 5));
        }
        expect(answer, isNotNull, reason: 'the download asked for its file');
      });
      return (done: done);
    }

    var download = await startDownload();
    await show();
    expect(find.text('Downloading'), findsOneWidget);
    expect(find.byKey(const Key('memory-model-cancel')), findsOneWidget);
    await tester.runAsync(() async {
      answer!.complete(http.Response('', 500));
      await download.done;
    });
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('memory-model-retry')), findsOneWidget);

    download = await startDownload();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() async {
      answer!.complete(http.Response.bytes(_bytes, 200));
      await download.done;
    });
    await show();
    expect(find.text('On'), findsOneWidget);
  });

  testWidgets('Settings offers the download, then the switch', (tester) async {
    final meaning = search();
    await tester.runAsync(meaning.load);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: MeaningMemorySettings(search: meaning)),
      ),
    );
    expect(find.byKey(const Key('memory-model-download')), findsOneWidget);
    expect(find.text('Not downloaded'), findsOneWidget);
    expect(find.textContaining('A free 105 MB download'), findsOneWidget);
    await tester.runAsync(meaning.install);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('memory-model-on')), findsOneWidget);
    expect(find.byKey(const Key('memory-model-remove')), findsOneWidget);
  });

  group('a turn', () {
    Future<String> prompt(MeaningScores? meaning) async {
      final campaign = LongCampaign.load();
      final database = MemoryDatabase();
      await campaign.playInto(
        database,
        engineFor: (store) =>
            DeviceTurnEngine(store, env: FixtureEnv(), meaning: meaning),
      );
      final built = await campaign.nextPrompt(database);
      return built.text;
    }

    test('is the same with no model, or one that fails', () async {
      final without = await prompt(null);
      expect(await prompt((_, _, _) async => {}), without);
      expect(await prompt((_, _, _) => throw StateError('broken')), without);
    });
  });
}
