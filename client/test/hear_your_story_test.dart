// Hear your story on Get started (#1166): the two suggestions, their sample,
// the download that the player may leave, and what is left out.
import 'dart:io';
import 'dart:typed_data';

import 'package:azerpg_client/screens/widgets/hear_your_story.dart';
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

void main() {
  late Directory root;
  late ReadAloudSettingsStore settings;
  late FakeSpeechEngine engine;
  KokoroSetup? setup;
  late SpeechService speech;

  final body = Uint8List.fromList([1, 2, 3]);

  void build({bool supported = true, List<String>? voices}) {
    final store = KokoroVoiceStore(
      root: () async => root.path,
      files: [
        KokoroVoiceFile('only.bin', body.length, '${sha256.convert(body)}'),
      ],
      client: MockClient((_) async => http.Response.bytes(body, 200)),
    );
    final kokoro = setup = KokoroSetup(
      store: store,
      capacity: FakeDeviceCapacity(),
      synth: GatedKokoroSynth(),
      supported: supported,
      makeEngine: (source) => ClipSpeechEngine(
        source: source,
        cache: ClipCache(root: () async => 'root', files: MemoryClipFiles()),
        player: FakeClipPlayer(),
      ),
    );
    engine = FakeSpeechEngine(
      voices: voices == null
          ? null
          : [for (final name in voices) (name: name, locale: 'en-US')],
    );
    speech = SpeechService(
      engine: engine,
      settings: settings,
      kokoro: kokoro,
      staleDone: Duration.zero,
    );
  }

  setUp(() {
    root = Directory.systemTemp.createTempSync('hear_');
    settings = ReadAloudSettingsStore(MemoryDatabase());
  });

  tearDown(() async {
    speech.dispose();
    await setup?.dispose();
    if (root.existsSync()) {
      try {
        root.deleteSync(recursive: true);
      } on FileSystemException {
        // A late file operation still holds it; the system clears temp.
      }
    }
  });

  /// Lets the real file work finish, a frame after each turn.
  Future<void> io(WidgetTester tester, [bool Function()? until]) async {
    for (var i = 0; i < (until == null ? 10 : 200); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 20));
      if (until != null && until()) break;
    }
  }

  bool shown(String key) => find.byKey(Key(key)).evaluate().isNotEmpty;

  Future<void> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(700, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: HearYourStory(speech: speech, settings: settings),
          ),
        ),
      ),
    );
    await io(tester);
  }

  testWidgets('the device voice can be heard, and replies set to read aloud', (
    tester,
  ) async {
    build();
    await pump(tester);

    expect(find.text('In use'), findsOneWidget);
    expect(find.byKey(const Key('kokoro-size')), findsOneWidget);
    expect(engine.spoken, isEmpty, reason: 'nothing plays unasked');
    await tester.tap(find.byKey(const Key('hear-try-device')));
    await io(tester, () => engine.spoken.isNotEmpty);
    expect(engine.spoken.join(' '), ReadAloudDialog.sample);
    engine.finish();
    await tester.pump();

    expect(settings.autoRead, isFalse);
    await tester.tap(find.byKey(const Key('hear-auto')));
    await tester.pump();
    expect(settings.autoRead, isTrue);
  });

  testWidgets('the natural voice is chosen once installed, also when the '
      'page was left meanwhile', (tester) async {
    build();
    await pump(tester);

    await tester.tap(find.byKey(const Key('kokoro-download')));
    await tester.pump();
    final confirm = find.byKey(const Key('kokoro-confirm-download'));
    if (confirm.evaluate().isNotEmpty) await tester.tap(confirm);
    await tester.pump();
    await tester.pumpWidget(const SizedBox.shrink());
    await io(tester, () => settings.kokoroSelected);

    expect(settings.kokoroSelected, isTrue);
  });

  testWidgets('a device that cannot run the natural voice is not offered it', (
    tester,
  ) async {
    build(supported: false);
    await pump(tester);

    expect(shown('hear-your-story'), isTrue);
    expect(find.text('A more natural voice'), findsNothing);
  });

  testWidgets('with no voice at all the item is not shown', (tester) async {
    build(supported: false, voices: const []);
    await pump(tester);

    expect(shown('hear-your-story'), isFalse);
  });
}
