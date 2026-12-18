// The Story voices section of the Read-aloud dialog (#772): a row for the
// narrator and each NPC, an override saved with the campaign, Try it per
// row, and the warning when the device has fewer voices than speakers.
import 'package:azerpg_client/screens/widgets/play/read_aloud.dart';
import 'package:azerpg_client/services/settings/read_aloud_settings_store.dart';
import 'package:azerpg_client/services/speech/campaign_voices.dart';
import 'package:azerpg_client/services/speech/cloud_voice_access.dart';
import 'package:azerpg_client/services/speech/speech_engine.dart';
import 'package:azerpg_client/services/speech/speech_service.dart';
import 'package:azerpg_client/services/speech/story_voices_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_speech.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';

List<SpeechVoice> _voices(int count) => [
  for (var i = 0; i < count; i++) (name: 'Voice$i', locale: 'en-US'),
];

void main() {
  late MemoryDatabase database;
  late ReadAloudSettingsStore settings;
  late FakeSpeechEngine engine;
  late SpeechService speech;
  late int changed;

  Future<void> seed({List<String> others = const ['mara', 'dax']}) async {
    for (final (id, name, role) in [
      ('pc', 'Ari', 'user'),
      ('oren', 'Oren', 'npc'),
      ('mara', 'Mara', 'npc'),
      ('dax', 'Dax', 'npc'),
    ]) {
      await database.put('characters', id, {
        'id': id,
        'name': name,
        'role': role,
      });
    }
    await database.put('campaigns', 'c1', {
      'id': 'c1',
      'title': 'Marsh Lights',
      'user_character_id': 'pc',
      'primary_npc_id': 'oren',
      'additional_npc_ids': others,
    });
  }

  Future<void> pumpDialog(
    WidgetTester tester, {
    required int voiceCount,
    bool withCampaign = true,
  }) async {
    engine = FakeSpeechEngine(voices: _voices(voiceCount));
    speech = SpeechService(
      engine: engine,
      settings: settings,
      cloud: CloudVoiceAccess(InMemorySecureKeyStore(), settings),
      cloudEngineFor: (_) => FakeCloudEngine(),
      staleDone: Duration.zero,
    );
    tester.view.physicalSize = const Size(600, 2200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(speech.dispose);
    await speech.ensureReady();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ReadAloudDialog(
            speech: speech,
            settings: settings,
            storyVoices: withCampaign ? StoryVoicesService(database) : null,
            campaignId: withCampaign ? 'c1' : null,
            onVoicesChanged: () => changed++,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  setUp(() {
    database = MemoryDatabase();
    settings = ReadAloudSettingsStore(database);
    changed = 0;
  });

  testWidgets('a row for the narrator and each NPC, primary first', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await seed();
    await pumpDialog(tester, voiceCount: 6);
    expect(find.byKey(const Key('story-voices')), findsOneWidget);
    for (final id in ['narrator', 'oren', 'mara', 'dax']) {
      expect(find.byKey(Key('story-voice-$id')), findsOneWidget, reason: id);
    }
    expect(find.bySemanticsLabel(RegExp('Oren voice')), findsOneWidget);
    expect(find.text('Narrator'), findsOneWidget);
    // Enough voices: no warning.
    expect(find.byKey(const Key('story-voices-warning')), findsNothing);
    // The automatic pick shows as the selected row's text.
    expect(find.textContaining('Automatic: Voice'), findsWidgets);
    semantics.dispose();
  });

  testWidgets('choosing a voice saves it with the campaign', (tester) async {
    await seed();
    await pumpDialog(tester, voiceCount: 6);
    await tester.tap(find.byKey(const Key('story-voice-mara')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Voice4 (en-US)').last);
    await tester.pumpAndSettle();

    final stored =
        (await database.get('campaigns', 'c1'))![readAloudVoicesKey] as Map;
    expect(stored['mara'], {
      'device': {'name': 'Voice4', 'locale': 'en-US'},
    });
    expect(changed, 1);
    expect(find.text('Voice4 (en-US)'), findsWidgets);

    // Back to Automatic, and All automatic clears the rest.
    await tester.tap(find.byKey(const Key('story-voice-mara')));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Automatic').last);
    await tester.pumpAndSettle();
    expect(
      (await database.get('campaigns', 'c1'))!.containsKey(readAloudVoicesKey),
      isFalse,
    );
    expect(changed, 2);
  });

  testWidgets('All automatic clears every choice', (tester) async {
    await seed();
    await pumpDialog(tester, voiceCount: 6);
    await tester.tap(find.byKey(const Key('story-voice-dax')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Voice1 (en-US)').last);
    await tester.pumpAndSettle();
    expect(
      (await database.get('campaigns', 'c1'))!.containsKey(readAloudVoicesKey),
      isTrue,
    );
    await tester.tap(find.byKey(const Key('story-voices-reset')));
    await tester.pumpAndSettle();
    expect(
      (await database.get('campaigns', 'c1'))!.containsKey(readAloudVoicesKey),
      isFalse,
    );
  });

  testWidgets('Try it reads the sample in that row\'s voice', (tester) async {
    await seed();
    await pumpDialog(tester, voiceCount: 6);
    await tester.tap(find.byKey(const Key('story-voice-try-oren')));
    await tester.pumpAndSettle();
    expect(engine.spoken, [ReadAloudDialog.sample]);
    expect(engine.voicesSet.last, isNotNull);
    expect(engine.voicesSet.last!.name, startsWith('Voice'));
    expect(speech.playingKey, 'preview:oren');
  });

  testWidgets('fewer voices than speakers shows the warning and the cloud '
      'link', (tester) async {
    await seed();
    await pumpDialog(tester, voiceCount: 2);
    expect(find.byKey(const Key('story-voices-warning')), findsOneWidget);
    expect(find.textContaining('2 voices for 4 speakers'), findsOneWidget);
    expect(find.byKey(const Key('story-voices-cloud')), findsOneWidget);
    await tester.tap(find.byKey(const Key('story-voices-cloud')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('as many voices as speakers is no warning', (tester) async {
    await seed();
    await pumpDialog(tester, voiceCount: 4);
    expect(find.byKey(const Key('story-voices-warning')), findsNothing);
  });

  testWidgets('with one voice there is a warning and no error', (tester) async {
    await seed();
    await pumpDialog(tester, voiceCount: 1);
    expect(find.textContaining('1 voice for 4 speakers'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('without a campaign the dialog has no Story voices', (
    tester,
  ) async {
    await seed();
    await pumpDialog(tester, voiceCount: 6, withCampaign: false);
    expect(find.byKey(const Key('story-voices')), findsNothing);
  });

  testWidgets('a story with no NPC has no Story voices', (tester) async {
    await database.put('characters', 'pc', {
      'id': 'pc',
      'name': 'Ari',
      'role': 'user',
    });
    await database.put('campaigns', 'c1', {
      'id': 'c1',
      'title': 'Solo',
      'user_character_id': 'pc',
    });
    await pumpDialog(tester, voiceCount: 6);
    expect(find.byKey(const Key('story-voices')), findsNothing);
  });
}
