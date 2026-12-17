// The speech server on the play screen (#815): the read-aloud settings and
// the play buttons with no device voice, and Read new replies aloud with a
// server that is not yet confirmed. Fake HTTP client and player only.
import 'dart:async';
import 'dart:convert';

import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/settings/read_aloud_settings_store.dart';
import 'package:azerpg_client/services/speech/clip_cache.dart';
import 'package:azerpg_client/services/speech/clip_speech_engine.dart';
import 'package:azerpg_client/services/speech/speech_engine.dart';
import 'package:azerpg_client/services/speech/speech_server_access.dart';
import 'package:azerpg_client/services/speech/speech_server_clip_source.dart';
import 'package:azerpg_client/services/speech/speech_server_profile.dart';
import 'package:azerpg_client/services/speech/speech_service.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_clips.dart';
import 'support/fake_speech.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/settle.dart';
import 'support/wav_fixtures.dart';

/// Each turn replies "The bell rings." and is saved.
class _ReplyProvider extends FakeTurnProvider {
  _ReplyProvider({super.turns});

  @override
  Stream<TurnEvent> play(String playerInput, String? turnId) async* {
    turns = [
      ...turns,
      TurnRecord(
        id: turnId!,
        playerInput: playerInput,
        narration: 'The bell rings. A crow answers.',
      ),
    ];
    yield const TurnEvent.narration('The bell rings. A crow answers.');
  }
}

final _first = TurnRecord(
  id: 't1',
  playerInput: 'look',
  narration: 'A lantern swings.',
);

const _profile = SpeechServerProfile(
  name: 'Kokoro',
  baseUrl: 'http://127.0.0.1:8880/v1',
  model: 'kokoro',
  voice: 'af_heart',
);

void main() {
  late ReadAloudSettingsStore settings;
  late FakeSpeechEngine device;
  late FakeClipPlayer player;
  late List<http.Request> requests;
  late SpeechService speech;

  SpeechService build({List<SpeechVoice>? deviceVoices}) {
    device = FakeSpeechEngine(voices: deviceVoices);
    final access = SpeechServerAccess(InMemorySecureKeyStore(), settings);
    final source = SpeechServerClipSource(
      MockClient((request) async {
        requests.add(request);
        return http.Response.bytes(
          kokoroWav(),
          200,
          headers: {'content-type': 'audio/wav'},
        );
      }),
      () => settings.speechServer,
      access.readKey,
      () => access.canUse,
    );
    final engine = ClipSpeechEngine(
      source: source,
      cache: ClipCache(root: () async => 'root', files: MemoryClipFiles()),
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

  setUp(() {
    settings = ReadAloudSettingsStore(MemoryDatabase());
    player = FakeClipPlayer();
    requests = [];
    speech = build();
  });

  tearDown(() => speech.dispose());

  Future<void> open(WidgetTester tester, FakeTurnProvider provider) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ConversationPage(
          campaignId: 'campaign',
          cache: SecureStorageCacheStore(MemoryStorage()),
          streamClient: provider.client,
          readAloud: settings,
          speech: speech,
          advancedFeatures: true,
        ),
      ),
    );
    await settle(tester);
  }

  Future<void> confirmServer() async {
    await settings.saveSpeechServer(_profile);
    await settings.confirmServer(_profile);
    await settings.selectServer();
  }

  Future<void> sendAction(WidgetTester tester) async {
    await tester.enterText(find.byType(TextField), 'ring');
    await tester.tap(find.byTooltip('Send'));
    await tester.pump();
    await settle(tester);
    await tester.runAsync(pumpEventQueue);
    await tester.pump();
  }

  testWidgets('with no device voice the settings are there and buttons not', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    speech.dispose();
    speech = build(deviceVoices: const []);
    await open(tester, FakeTurnProvider(turns: [_first]));
    expect(find.byTooltip('Read aloud'), findsNothing);
    await tester.tap(find.byKey(const Key('play-more')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('read-aloud-settings')), findsOneWidget);
  });

  testWidgets('with no device voice a confirmed server gives play buttons', (
    tester,
  ) async {
    speech.dispose();
    speech = build(deviceVoices: const []);
    await confirmServer();
    await open(tester, FakeTurnProvider(turns: [_first]));
    expect(find.byTooltip('Read aloud'), findsOneWidget);
    await tester.tap(find.byTooltip('Read aloud'));
    await tester.pump();
    await tester.runAsync(pumpEventQueue);
    await tester.pump();
    expect(requests, hasLength(1));
    expect(jsonDecode(requests.single.body)['input'], 'A lantern swings.');
    expect(player.plays, 1);
    expect(device.spoken, isEmpty);
  });

  testWidgets('Read new replies aloud sends nothing to an unconfirmed server', (
    tester,
  ) async {
    await settings.saveSpeechServer(_profile);
    await settings.selectServer();
    await settings.setAutoRead(true);
    await open(tester, _ReplyProvider(turns: [_first]));
    await sendAction(tester);
    expect(requests, isEmpty);
    expect(player.plays, 0);
    // Reads with the device voice instead.
    expect(device.spoken, ['The bell rings. A crow answers.']);
  });

  testWidgets('with no device voice, unconfirmed auto-read is silent', (
    tester,
  ) async {
    speech.dispose();
    speech = build(deviceVoices: const []);
    await settings.saveSpeechServer(_profile);
    await settings.selectServer();
    await settings.setAutoRead(true);
    await open(tester, _ReplyProvider(turns: [_first]));
    await sendAction(tester);
    expect(requests, isEmpty);
    expect(device.spoken, isEmpty);
    expect(player.plays, 0);
  });

  testWidgets('a confirmed server reads the new reply a sentence at a time', (
    tester,
  ) async {
    await confirmServer();
    await settings.setAutoRead(true);
    await open(tester, _ReplyProvider(turns: [_first]));
    await sendAction(tester);
    expect(
      [for (final r in requests) jsonDecode(r.body)['input']],
      ['The bell rings.'],
    );
    player.complete();
    await tester.runAsync(pumpEventQueue);
    await tester.pump();
    expect(
      [for (final r in requests) jsonDecode(r.body)['input']],
      ['The bell rings.', 'A crow answers.'],
    );
  });
}
