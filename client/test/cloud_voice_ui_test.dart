// Cloud voices on screen (#770): the Voice provider control and its privacy
// confirmation in the read-aloud settings, the loading state of the play
// button, and the failure snackbar with Use device voice. Fake engines and
// an in-memory key store only: no test sends a request.
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/screens/widgets/play/read_aloud.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/settings/read_aloud_settings_store.dart';
import 'package:azerpg_client/services/speech/cloud_voice_access.dart';
import 'package:azerpg_client/services/speech/cloud_voice_provider.dart';
import 'package:azerpg_client/services/speech/speech_service.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_speech.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/settle.dart';

final _turn = TurnRecord(
  id: 't1',
  playerInput: 'look',
  narration: 'A lantern swings.',
);

void main() {
  late MemoryDatabase database;
  late ReadAloudSettingsStore settings;
  late InMemorySecureKeyStore keys;
  late FakeSpeechEngine device;
  late FakeCloudEngine cloud;
  late SpeechService speech;
  late int providersOpened;
  late List<Uri> links;

  setUp(() async {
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
    providersOpened = 0;
    links = [];
  });

  tearDown(() => speech.dispose());

  Future<void> addKey(CloudVoiceProvider provider) =>
      keys.writeProviderKey(provider.keyProviderId, 'a-fake-key-for-tests');

  Future<void> pumpDialog(
    WidgetTester tester, {
    Future<void> Function()? onOpenProviders,
  }) async {
    tester.view.physicalSize = const Size(600, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(speech.stop);
    await speech.ensureReady();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ReadAloudDialog(
            speech: speech,
            settings: settings,
            onOpenProviders:
                onOpenProviders ??
                () async {
                  providersOpened++;
                },
            openLink: (uri) async {
              links.add(uri);
              return true;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester, String label) async {
    // The provider control is a dropdown (#898): open it, then pick.
    await tester.tap(find.byKey(const Key('read-aloud-provider')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(label).last);
    await tester.pumpAndSettle();
  }

  group('the Voice provider control', () {
    testWidgets('Device is the default and the three choices show', (
      tester,
    ) async {
      await pumpDialog(tester);
      final control = find.byKey(const Key('read-aloud-provider'));
      expect(
        find.descendant(of: control, matching: find.text('Device')),
        findsOneWidget,
      );
      await tester.tap(control);
      await tester.pumpAndSettle();
      for (final label in ['Gemini', 'ElevenLabs']) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.text('Device'), findsNWidgets(2));
      await tester.tapAt(Offset.zero);
      await tester.pumpAndSettle();
      expect(settings.provider, isNull);
      expect(
        find.textContaining('The story text stays on this device'),
        findsOneWidget,
      );
    });

    testWidgets('no key: the setting stays and Providers is offered', (
      tester,
    ) async {
      await pumpDialog(tester);
      await choose(tester, 'Gemini');
      expect(settings.provider, isNull);
      expect(
        find.text('Add your Gemini key on the Providers page'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('cloud-privacy-use')), findsNothing);

      await tester.tap(find.byKey(const Key('read-aloud-open-providers')));
      await tester.pumpAndSettle();
      expect(providersOpened, 1);
    });

    testWidgets('a key saved on the Providers page lets the choice go on', (
      tester,
    ) async {
      await pumpDialog(
        tester,
        onOpenProviders: () => addKey(CloudVoiceProvider.elevenlabs),
      );
      await choose(tester, 'ElevenLabs');
      await tester.tap(find.byKey(const Key('read-aloud-open-providers')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('read-aloud-needs-key')), findsNothing);
      await choose(tester, 'ElevenLabs');
      expect(find.byKey(const Key('cloud-privacy-use')), findsOneWidget);
    });

    testWidgets('the first choice asks; Cancel changes nothing', (
      tester,
    ) async {
      await addKey(CloudVoiceProvider.gemini);
      await pumpDialog(tester);
      await choose(tester, 'Gemini');
      expect(find.byKey(const Key('cloud-privacy-use')), findsOneWidget);
      expect(find.byKey(const Key('cloud-privacy-text')), findsOneWidget);
      // The free-tier sentence is Gemini's; the history sentence is not.
      expect(find.textContaining('free tier'), findsOneWidget);
      expect(find.textContaining('account history'), findsNothing);

      await tester.tap(find.byKey(const Key('cloud-privacy-terms')));
      await tester.pump();
      expect(links.single.toString(), 'https://aistudio.google.com/docs/terms');

      await tester.tap(find.byKey(const Key('cloud-privacy-cancel')));
      await tester.pumpAndSettle();
      expect(settings.provider, isNull);
      expect(settings.isConfirmed(CloudVoiceProvider.gemini), isFalse);
      expect(
        database.settings[ReadAloudSettingsStore.cloudConfirmedKey],
        isNull,
      );
      expect(cloud.spoken, isEmpty);
    });

    testWidgets('Use saves the provider and the confirmation, and asks once', (
      tester,
    ) async {
      await addKey(CloudVoiceProvider.gemini);
      await pumpDialog(tester);
      await choose(tester, 'Gemini');
      await tester.tap(find.byKey(const Key('cloud-privacy-use')));
      await tester.pumpAndSettle();
      expect(settings.provider, CloudVoiceProvider.gemini);
      expect(settings.isConfirmed(CloudVoiceProvider.gemini), isTrue);
      expect(cloud.spoken, isEmpty, reason: 'nothing is sent by choosing');
      expect(find.textContaining('sent to Gemini'), findsOneWidget);

      await choose(tester, 'Device');
      expect(settings.provider, isNull);
      await choose(tester, 'Gemini');
      expect(find.byKey(const Key('cloud-privacy-use')), findsNothing);
      expect(settings.provider, CloudVoiceProvider.gemini);
    });

    testWidgets('ElevenLabs says its history, not a free tier', (tester) async {
      await addKey(CloudVoiceProvider.elevenlabs);
      await pumpDialog(tester);
      await choose(tester, 'ElevenLabs');
      expect(find.textContaining('account history'), findsOneWidget);
      expect(find.textContaining('free tier'), findsNothing);
      await tester.tap(find.byKey(const Key('cloud-privacy-terms')));
      await tester.pump();
      expect(links.single.toString(), 'https://elevenlabs.io/privacy');
    });

    testWidgets('a confirmation for another destination asks again', (
      tester,
    ) async {
      await addKey(CloudVoiceProvider.gemini);
      database.settings[ReadAloudSettingsStore.cloudConfirmedKey] = [
        'gemini@https://old.example',
      ];
      await settings.reload();
      await pumpDialog(tester);
      await choose(tester, 'Gemini');
      expect(find.byKey(const Key('cloud-privacy-use')), findsOneWidget);
    });

    testWidgets('a saved choice without its key says it is not ready', (
      tester,
    ) async {
      await settings.confirm(CloudVoiceProvider.gemini);
      await settings.setProvider(CloudVoiceProvider.gemini);
      await pumpDialog(tester);
      expect(
        find.textContaining('Not ready: add the Gemini key'),
        findsOneWidget,
      );
      // Still read by the device voices.
      expect(
        find.textContaining('The story text stays on this device'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('read-aloud-try')));
      await tester.pump();
      expect(device.spoken, [ReadAloudDialog.sample]);
      expect(cloud.spoken, isEmpty);
    });

    testWidgets('a saved choice without a confirmation can confirm again', (
      tester,
    ) async {
      await addKey(CloudVoiceProvider.gemini);
      await settings.setProvider(CloudVoiceProvider.gemini);
      await pumpDialog(tester);
      expect(
        find.textContaining('Not ready: choose Gemini again to confirm'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('read-aloud-confirm')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('cloud-privacy-use')));
      await tester.pumpAndSettle();
      expect(settings.isConfirmed(CloudVoiceProvider.gemini), isTrue);
      expect(find.byKey(const Key('read-aloud-not-ready')), findsNothing);
    });
  });

  group('the cloud voice list', () {
    testWidgets('Gemini offers its voices, Kore first, and saves a choice', (
      tester,
    ) async {
      cloud = FakeCloudEngine(
        voiceList: [
          for (final name in CloudVoiceProvider.geminiVoices)
            (name: name, locale: ''),
        ],
      );
      await addKey(CloudVoiceProvider.gemini);
      await settings.confirm(CloudVoiceProvider.gemini);
      await settings.setProvider(CloudVoiceProvider.gemini);
      await pumpDialog(tester);
      expect(find.text('Kore'), findsOneWidget);
      await tester.tap(find.byKey(const Key('read-aloud-voice')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Puck').last);
      await tester.pumpAndSettle();
      expect(settings.cloudVoice(CloudVoiceProvider.gemini), 'Puck');
    });

    testWidgets('ElevenLabs lists the account voices and asks for a choice', (
      tester,
    ) async {
      await addKey(CloudVoiceProvider.elevenlabs);
      await settings.confirm(CloudVoiceProvider.elevenlabs);
      await settings.setProvider(CloudVoiceProvider.elevenlabs);
      await pumpDialog(tester);
      expect(find.text('Choose a voice'), findsOneWidget);
      await tester.tap(find.byKey(const Key('read-aloud-voice')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Voice one (v1)').last);
      await tester.pumpAndSettle();
      expect(settings.cloudVoice(CloudVoiceProvider.elevenlabs), 'v1');
    });
  });

  group('Try it with a cloud voice', () {
    testWidgets('a failure shows its message and Use device voice', (
      tester,
    ) async {
      await addKey(CloudVoiceProvider.gemini);
      await settings.confirm(CloudVoiceProvider.gemini);
      await settings.setProvider(CloudVoiceProvider.gemini);
      await pumpDialog(tester);
      await tester.tap(find.byKey(const Key('read-aloud-try')));
      await tester.pump();
      expect(cloud.spoken, [ReadAloudDialog.sample]);
      cloud.fail('Your Gemini account is out of credit.');
      await tester.pumpAndSettle();
      expect(
        find.text('Your Gemini account is out of credit.'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('read-aloud-use-device')));
      await tester.pumpAndSettle();
      expect(device.spoken, [ReadAloudDialog.sample]);
      expect(find.byKey(const Key('read-aloud-problem')), findsNothing);
      expect(settings.provider, CloudVoiceProvider.gemini);
    });
  });

  group('the play button', () {
    Future<void> pumpButton(WidgetTester tester) async {
      addTearDown(speech.stop);
      await speech.ensureReady();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ReadAloudButton(
              speech: speech,
              passageKey: 'p1',
              text: 'A lantern swings.',
              campaignId: 'c1',
            ),
          ),
        ),
      );
    }

    testWidgets('shows loading until the audio begins, then the usual stop', (
      tester,
    ) async {
      await addKey(CloudVoiceProvider.gemini);
      await settings.confirm(CloudVoiceProvider.gemini);
      await settings.setProvider(CloudVoiceProvider.gemini);
      await pumpButton(tester);
      expect(find.byTooltip('Read aloud'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      await tester.tap(find.byKey(const Key('read-aloud-p1')));
      await tester.pump();
      await tester.pump();
      expect(find.byTooltip('Loading voice, tap to stop'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(cloud.passages, ['c1']);

      cloud.start();
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byTooltip('Stop reading'), findsOneWidget);
    });

    testWidgets('a late next piece shows Buffering, not Loading (#816)', (
      tester,
    ) async {
      await addKey(CloudVoiceProvider.gemini);
      await settings.confirm(CloudVoiceProvider.gemini);
      await settings.setProvider(CloudVoiceProvider.gemini);
      addTearDown(speech.stop);
      await speech.ensureReady();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ReadAloudButton(
              speech: speech,
              passageKey: 'p1',
              // Two pieces.
              text: 'One. ${'x' * 3600}',
              campaignId: 'c1',
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const Key('read-aloud-p1')));
      await tester.pump();
      await tester.pump();
      expect(find.byTooltip('Loading voice, tap to stop'), findsOneWidget);
      cloud.start();
      await tester.pump();
      expect(find.byTooltip('Stop reading'), findsOneWidget);

      cloud.finish();
      await tester.pump();
      await tester.pump();
      expect(find.byTooltip('Buffering, tap to stop'), findsOneWidget);
      expect(find.byTooltip('Loading voice, tap to stop'), findsNothing);
      cloud.start();
      await tester.pump();
      expect(find.byTooltip('Stop reading'), findsOneWidget);
    });

    testWidgets('a tap while loading stops', (tester) async {
      await addKey(CloudVoiceProvider.gemini);
      await settings.confirm(CloudVoiceProvider.gemini);
      await settings.setProvider(CloudVoiceProvider.gemini);
      await pumpButton(tester);
      await tester.tap(find.byKey(const Key('read-aloud-p1')));
      await tester.pump();
      await tester.pump();
      await tester.tap(find.byTooltip('Loading voice, tap to stop'));
      await tester.pump();
      expect(speech.playingKey, isNull);
      expect(find.byTooltip('Read aloud'), findsOneWidget);
      expect(cloud.stops, 1);
    });

    testWidgets('the device voice keeps the usual icons', (tester) async {
      await pumpButton(tester);
      await tester.tap(find.byKey(const Key('read-aloud-p1')));
      await tester.pump();
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byTooltip('Stop reading'), findsOneWidget);
    });
  });

  group('the play screen', () {
    Future<void> openPlay(WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      addTearDown(speech.stop);
      await speech.ensureReady();
      await tester.pumpWidget(
        MaterialApp(
          home: ConversationPage(
            campaignId: 'campaign',
            cache: SecureStorageCacheStore(MemoryStorage()),
            streamClient: FakeTurnProvider(turns: [_turn]).client,
            readAloud: settings,
            speech: speech,
          ),
        ),
      );
      await settle(tester);
    }

    testWidgets('a failure shows a snackbar once, and Use device voice reads', (
      tester,
    ) async {
      await addKey(CloudVoiceProvider.gemini);
      await settings.confirm(CloudVoiceProvider.gemini);
      await settings.setProvider(CloudVoiceProvider.gemini);
      await openPlay(tester);

      await tester.tap(find.byTooltip('Read aloud'));
      await tester.pump();
      await tester.pump();
      // The passage is scoped to its campaign.
      expect(cloud.passages, ['campaign']);
      cloud.fail('Gemini says the limit is reached. Try again later.');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(
        find.text('Gemini says the limit is reached. Try again later.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('read-aloud-use-device')), findsOneWidget);
      expect(speech.problem, isNull, reason: 'dismissed once shown');

      await tester.tap(find.byKey(const Key('read-aloud-use-device')));
      await tester.pump();
      expect(device.spoken, ['A lantern swings.']);
      expect(settings.provider, CloudVoiceProvider.gemini);
    });

    testWidgets('a failure also offers Retry, which reads on (#816)', (
      tester,
    ) async {
      await addKey(CloudVoiceProvider.gemini);
      await settings.confirm(CloudVoiceProvider.gemini);
      await settings.setProvider(CloudVoiceProvider.gemini);
      await openPlay(tester);

      await tester.tap(find.byTooltip('Read aloud'));
      await tester.pump();
      await tester.pump();
      cloud.fail('Gemini took too long.');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byKey(const Key('read-aloud-retry')), findsOneWidget);
      expect(find.byKey(const Key('read-aloud-use-device')), findsOneWidget);

      await tester.tap(find.byKey(const Key('read-aloud-retry')));
      await tester.pump();
      await tester.pump();
      expect(cloud.passages, ['campaign', 'campaign']);
      expect(cloud.passageStarts, [0, 0]);
      expect(device.spoken, isEmpty);
      expect(speech.playingKey, isNotNull);
    });
  });
}
