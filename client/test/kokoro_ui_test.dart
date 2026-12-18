// The on-device Kokoro voice on screen (#898): its choice in the Voice
// provider dropdown, each state of its panel (unavailable, not installed,
// downloading, installed, failed), Remove voice, the voice list, Try it, and
// the play button's progress ring. Fake HTTP, fake synth, temp folder.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:azerpg_client/screens/widgets/play/read_aloud.dart';
import 'package:azerpg_client/services/settings/read_aloud_settings_store.dart';
import 'package:azerpg_client/services/speech/clip_cache.dart';
import 'package:azerpg_client/services/speech/clip_speech_engine.dart';
import 'package:azerpg_client/services/speech/kokoro/kokoro_setup.dart';
import 'package:azerpg_client/services/speech/kokoro/kokoro_voice_manifest.dart';
import 'package:azerpg_client/services/speech/kokoro/kokoro_voice_store.dart';
import 'package:azerpg_client/services/speech/speech_service.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_clips.dart';
import 'support/fake_device_capacity.dart';
import 'support/fake_kokoro.dart';
import 'support/fake_speech.dart';
import 'support/memory_database.dart';

const _gb = 1024 * 1024 * 1024;

void main() {
  late Directory root;
  late MemoryDatabase database;
  late ReadAloudSettingsStore settings;
  late FakeDeviceCapacity capacity;
  late GatedKokoroSynth synth;
  late FakeClipPlayer player;
  late KokoroSetup setup;
  late SpeechService speech;
  late Completer<void> serverGate;
  late int serverStatus;

  final body = Uint8List.fromList(List.generate(4000, (i) => i & 0xff));
  final file = KokoroVoiceFile(
    'only.bin',
    body.length,
    sha256.convert(body).toString(),
  );

  /// Builds everything. [files] is what "installing" downloads: empty makes
  /// an install that finishes at once.
  void build({
    List<KokoroVoiceFile>? files,
    Future<void> Function(FileSystemEntity entity)? delete,
  }) {
    final store = KokoroVoiceStore(
      root: () async => root.path,
      files: files ?? const [],
      client: MockClient.streaming((request, _) async {
        await serverGate.future;
        if (serverStatus != 200) {
          return http.StreamedResponse(const Stream.empty(), serverStatus);
        }
        return http.StreamedResponse(
          Stream.fromIterable([body.sublist(0, 1000), body.sublist(1000)]),
          200,
        );
      }),
      beforeRemove: () => setup.free(),
      afterRemove: () async {
        if (settings.kokoroSelected) await settings.setProvider(null);
      },
      delete: delete ?? (e) => e.delete(recursive: true),
      removeRetries: delete == null
          ? KokoroVoiceStore.defaultRemoveRetries
          : const [Duration.zero],
    );
    setup = KokoroSetup(
      store: store,
      capacity: capacity,
      synth: synth,
      supported: true,
      makeEngine: (source) => ClipSpeechEngine(
        source: source,
        cache: ClipCache(root: () async => 'root', files: MemoryClipFiles()),
        player: player,
      ),
    );
    speech = SpeechService(
      engine: FakeSpeechEngine(),
      settings: settings,
      kokoro: setup,
      staleDone: Duration.zero,
    );
  }

  setUp(() async {
    root = Directory.systemTemp.createTempSync('kokoro_ui_');
    database = MemoryDatabase();
    settings = ReadAloudSettingsStore(database);
    capacity = FakeDeviceCapacity();
    synth = GatedKokoroSynth();
    player = FakeClipPlayer();
    serverGate = Completer<void>()..complete();
    serverStatus = 200;
    build();
  });

  tearDown(() async {
    speech.dispose();
    await setup.dispose();
    // Windows refuses while a late file operation still holds the folder.
    for (var i = 0; i < 10 && root.existsSync(); i++) {
      try {
        root.deleteSync(recursive: true);
      } on FileSystemException {
        sleep(const Duration(milliseconds: 50));
      }
    }
  });

  /// Lets real file and timer work finish. The store's steps each wait on
  /// a real file operation, so this gives it turns, with a frame after
  /// each, until [until] holds (or about two seconds pass).
  Future<void> io(WidgetTester tester, {bool Function()? until}) async {
    for (var i = 0; i < (until == null ? 8 : 200); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 20));
      if (until != null && until()) break;
    }
    await tester.pumpAndSettle();
  }

  bool shown(String key) => find.byKey(Key(key)).evaluate().isNotEmpty;

  Future<void> pumpDialog(WidgetTester tester) async {
    tester.view.physicalSize = const Size(700, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ReadAloudDialog(speech: speech, settings: settings),
        ),
      ),
    );
    await io(tester);
  }

  Future<void> chooseKokoro(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('read-aloud-provider')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kokoro (on this device)').last);
    await io(tester);
  }

  group('the provider dropdown', () {
    testWidgets('lists Kokoro second, after Device', (tester) async {
      await pumpDialog(tester);
      await tester.tap(find.byKey(const Key('read-aloud-provider')));
      await tester.pumpAndSettle();
      final device = tester.getTopLeft(find.text('Device').last).dy;
      final kokoro = tester.getTopLeft(find.text('Kokoro (on this device)')).dy;
      expect(kokoro, greaterThan(device));
      expect(find.text('Kokoro (on this device)'), findsOneWidget);
    });

    testWidgets('is not offered a Kokoro choice where there is no Kokoro', (
      tester,
    ) async {
      speech.dispose();
      speech = SpeechService(
        engine: FakeSpeechEngine(),
        settings: settings,
        staleDone: Duration.zero,
      );
      await pumpDialog(tester);
      expect(find.byKey(const Key('read-aloud-provider')), findsNothing);
    });
  });

  group('the panel', () {
    testWidgets('says why when the device has too little memory', (
      tester,
    ) async {
      capacity.ram = 3 * _gb;
      await pumpDialog(tester);
      await chooseKokoro(tester);
      expect(find.byKey(const Key('kokoro-unavailable')), findsOneWidget);
      expect(find.textContaining('4 GB'), findsOneWidget);
      expect(find.byKey(const Key('kokoro-download')), findsNothing);
      expect(settings.kokoroSelected, isFalse);
    });

    testWidgets('says why when there is too little free storage', (
      tester,
    ) async {
      capacity.free = 100 * 1024 * 1024;
      await pumpDialog(tester);
      await chooseKokoro(tester);
      expect(find.byKey(const Key('kokoro-unavailable')), findsOneWidget);
      expect(find.textContaining('MB of free space'), findsOneWidget);
      expect(settings.kokoroSelected, isFalse);
    });

    testWidgets(
      'not installed: the size, the speed note and Download, and the choice is not saved',
      (tester) async {
        await pumpDialog(tester);
        await chooseKokoro(tester);

        expect(find.textContaining('MB download'), findsOneWidget);
        expect(find.textContaining('Nothing else to install'), findsOneWidget);
        expect(find.byKey(const Key('kokoro-speed-note')), findsOneWidget);
        expect(find.byKey(const Key('kokoro-download')), findsOneWidget);
        expect(find.byKey(const Key('kokoro-metered')), findsNothing);
        expect(settings.kokoroSelected, isFalse);
        expect(database.settings[ReadAloudSettingsStore.providerKey], isNull);
        expect(
          find.byKey(const Key('read-aloud-kokoro-voice-later')),
          findsOneWidget,
        );
      },
    );

    testWidgets('warns about mobile data only on a metered connection', (
      tester,
    ) async {
      capacity.metered = true;
      await pumpDialog(tester);
      await chooseKokoro(tester);
      expect(find.byKey(const Key('kokoro-metered')), findsOneWidget);
    });

    testWidgets(
      'downloading shows progress and Cancel returns to not installed',
      (tester) async {
        speech.dispose();
        await setup.dispose();
        serverGate = Completer<void>();
        build(files: [file]);
        await pumpDialog(tester);
        await chooseKokoro(tester);

        await tester.tap(find.byKey(const Key('kokoro-download')));
        await io(tester);
        expect(find.byKey(const Key('kokoro-progress')), findsOneWidget);
        expect(find.byKey(const Key('kokoro-progress-bar')), findsOneWidget);
        expect(settings.kokoroSelected, isFalse);

        await tester.tap(find.byKey(const Key('kokoro-cancel')));
        serverGate.complete();
        await io(tester);
        expect(find.byKey(const Key('kokoro-download')), findsOneWidget);
        expect(settings.kokoroSelected, isFalse);
      },
    );

    testWidgets('a failed download says so, and Try again installs', (
      tester,
    ) async {
      speech.dispose();
      await setup.dispose();
      serverStatus = 500;
      build(files: [file]);
      await pumpDialog(tester);
      await chooseKokoro(tester);
      await tester.tap(find.byKey(const Key('kokoro-download')));
      await io(tester, until: () => shown('kokoro-failed'));

      expect(find.byKey(const Key('kokoro-failed')), findsOneWidget);
      expect(find.textContaining('The download failed'), findsOneWidget);
      expect(settings.kokoroSelected, isFalse);

      serverStatus = 200;
      await tester.tap(find.byKey(const Key('kokoro-retry')));
      await io(tester, until: () => shown('kokoro-installed'));
      expect(find.byKey(const Key('kokoro-installed')), findsOneWidget);
      expect(settings.kokoroSelected, isTrue);
    });

    testWidgets('after the install the choice is saved and the voices show', (
      tester,
    ) async {
      await pumpDialog(tester);
      await chooseKokoro(tester);
      await tester.tap(find.byKey(const Key('kokoro-download')));
      await io(tester, until: () => shown('kokoro-installed'));

      expect(find.byKey(const Key('kokoro-installed')), findsOneWidget);
      await io(tester, until: () => settings.kokoroSelected);
      expect(settings.kokoroSelected, isTrue);
      expect(database.settings[ReadAloudSettingsStore.providerKey], 'kokoro');
      expect(find.byKey(const Key('read-aloud-voice')), findsOneWidget);
      expect(find.textContaining('read on this device'), findsOneWidget);
    });
  });

  group('the voice list', () {
    Future<void> installedAndChosen(WidgetTester tester) async {
      await tester.runAsync(() async {
        await setup.store.install();
        await settings.selectKokoro();
      });
    }

    testWidgets('has 28 voices, American then British, and saves the choice', (
      tester,
    ) async {
      await installedAndChosen(tester);
      await pumpDialog(tester);

      expect(find.text('af_heart (en-US)'), findsOneWidget);
      await tester.tap(find.byKey(const Key('read-aloud-voice')));
      await tester.pumpAndSettle();
      final items = tester
          .widgetList<Text>(
            find.descendant(
              of: find.byType(DropdownMenuItem<String>),
              matching: find.byType(Text),
            ),
          )
          .map((t) => t.data!)
          .where((text) => RegExp(r'^[ab][fm]_\w+ \(en-').hasMatch(text))
          .toList();
      // The first is the closed button repeating the chosen voice.
      final voices = items.skip(1).toList();
      expect(voices, hasLength(28));
      expect(voices.first, 'af_alloy (en-US)');
      expect(voices[19], 'am_santa (en-US)');
      expect(voices[20], 'bf_alice (en-GB)');
      expect(voices.last, 'bm_lewis (en-GB)');

      await tester.tap(find.text('bm_george (en-GB)').last);
      await tester.pumpAndSettle();
      expect(settings.kokoroVoice, 'bm_george');
    });

    testWidgets('Try it reads the sample with Kokoro', (tester) async {
      await installedAndChosen(tester);
      await pumpDialog(tester);

      final tryIt = tester.widget<TextButton>(
        find.byKey(const Key('read-aloud-try')),
      );
      expect(tryIt.onPressed, isNotNull);
      await tester.tap(find.byKey(const Key('read-aloud-try')));
      await io(tester, until: () => player.plays > 0);
      expect(synth.jobs, hasLength(1));
      expect(synth.jobs.single.sentences.join(' '), contains('lantern'));
      expect(player.plays, 1);
      await speech.stop();
      await tester.pump();
    });
  });

  group('Remove voice', () {
    testWidgets('asks first, then deletes and returns to the device voices', (
      tester,
    ) async {
      await tester.runAsync(() async {
        await setup.store.install();
        await settings.selectKokoro();
      });
      await pumpDialog(tester);
      final folder = (await tester.runAsync(setup.store.location))!;
      expect(Directory(folder).existsSync(), isTrue);

      await tester.tap(find.byKey(const Key('kokoro-remove')));
      await tester.pumpAndSettle();
      expect(find.text('Remove the Kokoro voice?'), findsOneWidget);

      // Keep: nothing changes.
      await tester.tap(find.byKey(const Key('kokoro-remove-cancel')));
      await tester.pumpAndSettle();
      expect(Directory(folder).existsSync(), isTrue);
      expect(settings.kokoroSelected, isTrue);

      await tester.tap(find.byKey(const Key('kokoro-remove')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('kokoro-remove-confirm')));
      await io(tester, until: () => !Directory(folder).existsSync());
      await io(tester, until: () => !settings.kokoroSelected);

      expect(Directory(folder).existsSync(), isFalse);
      expect(synth.freed, 1);
      expect(settings.kokoroSelected, isFalse);
      expect(database.settings[ReadAloudSettingsStore.providerKey], 'device');
    });

    Future<void> Function(FileSystemEntity) lockWhile(
      bool Function(FileSystemEntity entity) locked,
    ) => (entity) async {
      if (locked(entity)) {
        throw FileSystemException('in use', entity.path, const OSError('', 32));
      }
      await entity.delete(recursive: true);
    };

    testWidgets('a folder another program holds says so and offers Try '
        'again (#975)', (tester) async {
      var locked = true;
      speech.dispose();
      await setup.dispose();
      build(delete: lockWhile((e) => locked && e is Directory));
      await tester.runAsync(() async {
        await setup.store.install();
        await settings.selectKokoro();
      });
      await pumpDialog(tester);
      final folder = (await tester.runAsync(setup.store.location))!;

      await tester.tap(find.byKey(const Key('kokoro-remove')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('kokoro-remove-confirm')));
      await io(tester, until: () => shown('kokoro-remove-retry'));

      expect(find.text(kokoroRemoveProblem), findsOneWidget);
      expect(speech.kokoroUsable, isFalse, reason: 'never half in use');
      expect(Directory(folder).existsSync(), isTrue);

      locked = false;
      await tester.tap(find.byKey(const Key('kokoro-remove-retry')));
      await io(tester, until: () => !settings.kokoroSelected);
      expect(Directory(folder).existsSync(), isFalse);
      expect(settings.kokoroSelected, isFalse);
      expect(shown('kokoro-remove-failed'), isFalse);
    });

    testWidgets('a marker another program holds keeps the voice and says '
        'so', (tester) async {
      speech.dispose();
      await setup.dispose();
      build(delete: lockWhile((e) => e is File));
      await tester.runAsync(() async {
        await setup.store.install();
        await settings.selectKokoro();
      });
      await pumpDialog(tester);

      await tester.tap(find.byKey(const Key('kokoro-remove')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('kokoro-remove-confirm')));
      await io(tester, until: () => shown('kokoro-remove-failed'));

      expect(find.text(kokoroRemoveProblem), findsOneWidget);
      expect(shown('kokoro-installed'), isTrue);
      expect(shown('kokoro-remove'), isTrue);
      expect(settings.kokoroSelected, isTrue);
      expect(speech.kokoroUsable, isTrue);
    });
  });

  group('the play button', () {
    testWidgets('shows a progress ring and says how far it is', (tester) async {
      await tester.runAsync(() async {
        await setup.store.install();
        await settings.selectKokoro();
      });
      synth
        ..gate = Completer<void>()
        ..reportProgress.add((2, 5));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ReadAloudButton(
              speech: speech,
              passageKey: 'p',
              text: 'One. Two. Three. Four. Five.',
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const Key('read-aloud-p')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 10));

      final ring = tester.widget<CircularProgressIndicator>(
        find.descendant(
          of: find.byKey(const Key('read-aloud-loading')),
          matching: find.byType(CircularProgressIndicator),
        ),
      );
      expect(ring.value, closeTo(0.4, 1e-9));
      expect(
        find.byTooltip('Preparing voice (2 of 5 sentences), tap to stop'),
        findsOneWidget,
      );

      // A tap cancels at once.
      await tester.tap(find.byKey(const Key('read-aloud-p')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 10));
      expect(synth.cancels.single.isCancelled, isTrue);
      expect(find.byKey(const Key('read-aloud-loading')), findsNothing);
      expect(find.byTooltip('Read aloud'), findsOneWidget);
    });
  });
}
