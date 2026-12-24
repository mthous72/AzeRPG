// Narrative play style (#286): a campaign played with no dice, hit points
// or conditions makes one model request a turn, has no rules text in its
// prompt and shows no mechanics, while a Rules campaign plays as before.
// Switching keeps what was stored, hidden.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/screens/campaign_creation_page.dart';
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/campaigns/play_style_service.dart';
import 'package:azerpg_client/services/engine_campaign.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/journal/journal_service.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/portable/campaign_bundle.dart';
import 'package:azerpg_client/services/portable/campaign_porter.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'support/campaign_rows.dart';
import 'support/engine_rolls.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/sse.dart';
import 'support/message_text.dart';
import 'support/play_settings.dart';

const campaignId = 'c';
const userId = 'user-c';
const npcId = 'npc-c';

const checkReply =
    '{"check": {"kind": "ability", "ability": "strength", '
    '"difficulty": "easy"}}';

String reply(String narration, [List<Object?> proposals = const []]) =>
    jsonEncode({'narration': narration, 'proposals': proposals});

Map<String, dynamic> damage() => {
  'type': 'mechanical_change',
  'updates': {'character': 'player', 'change': 'damage', 'severity': 'minor'},
  'reason': 'A fall.',
};

MechanicalState hp(
  int current,
  int maximum, {
  List<String> conditions = const [],
}) => MechanicalState.validate({
  'hit_points_current': current,
  'hit_points_maximum': maximum,
  'conditions': conditions,
});

void main() {
  group('the prompt', () {
    LoadedCampaignContext context({
      required bool narrative,
    }) => loadCampaignContext(
      campaign: Campaign.validate({
        'id': campaignId,
        'title': 'Ash Coast',
        'user_character_id': userId,
        'primary_npc_id': npcId,
      }),
      user: Character.validate({'id': userId, 'name': 'Ari', 'role': 'user'}),
      npc: Character.validate({'id': npcId, 'name': 'Edrin', 'role': 'npc'}),
      sx5Instructions: 'SX-5',
      continuity: true,
      narrative: narrative,
    );

    String system(LoadedCampaignContext loaded) =>
        loaded.turnPrompt('look').messages.first.content;

    test(
      'a Narrative campaign has the story instructions in place of rules',
      () {
        final text = system(context(narrative: true));

        expect(text, contains(narrativeInstructions));
        expect(text, isNot(contains(rulesInstructions)));
        expect(text, contains(narrativeContinuityContract));
        expect(text, isNot(contains(continuityContract)));
      },
    );

    test('a Rules campaign is as before', () {
      final text = system(context(narrative: false));

      expect(text, contains(rulesInstructions));
      expect(text, isNot(contains(narrativeInstructions)));
      expect(text, contains(continuityContract));
    });
  });

  group('a direct turn', () {
    late MemoryDatabase database;
    late LocalTurnStore store;
    late EngineStateStore state;
    late List<Map<String, dynamic>> requests;

    setUp(() async {
      database = MemoryDatabase();
      store = LocalTurnStore(database, recapLabel: 'Recap');
      state = EngineStateStore(database);
      requests = [];
      await saveCampaignRows(database, campaignId);
      await state.saveMechanicalState(campaignId, userId, hp(6, 12));
    });

    Future<void> style(String style) =>
        PlayStyleService(database).set(campaignId, style);

    DirectTurnProvider direct(List<String> replies) {
      var next = 0;
      return DirectTurnProvider(
        store: store,
        sx5: Sx5Loader(sourceUrl: ''),
        narrativeChecks: true,
        openRouter: OpenRouterClient(
          keyStore: FakeKeyStore(key: 'sk-test'),
          httpClient: MockClient.streaming((request, body) async {
            requests.add(
              jsonDecode(await utf8.decoder.bind(body).join())
                  as Map<String, dynamic>,
            );
            return sseResponse([
              openRouterDelta(replies[next++]),
              openRouterDone,
            ]);
          }),
        ),
      );
    }

    Future<(List<String>, TurnTrace)> play(
      TurnProvider provider,
      String input, {
      String turnId = 't1',
    }) async {
      final trace = TurnTrace('r');
      final outcomes = <String>[];
      await for (final event in provider.stream(
        trace,
        campaignId: campaignId,
        playerInput: input,
        turnId: turnId,
      )) {
        if (event case TurnStateOutcome(:final summary)) outcomes.add(summary);
      }
      return (outcomes, trace);
    }

    String system(int request) =>
        messageText((requests[request]['messages'] as List).first);

    test('a Narrative campaign makes one request, with no mechanics', () async {
      await style(PlayStyle.narrative);
      final provider = direct([
        reply('You climb the cliff and slip.', [damage()]),
      ]);

      final (outcomes, trace) = await play(provider, 'climb the cliff');

      expect(requests, hasLength(1), reason: 'no check is asked for');
      expect(trace.checkRolled, isFalse);
      expect(system(0), contains(narrativeInstructions));
      expect(system(0), isNot(contains(rulesInstructions)));
      expect(system(0), isNot(contains('6 of 12 hit points')));
      expect(system(0), isNot(contains('mechanical_change')));
      // The proposal is ignored, and the stored state kept as it was.
      expect(outcomes, isEmpty);
      expect(trace.mechanicalApplied, 0);
      expect(
        (await state.mechanicalState(campaignId, userId))!.hitPointsCurrent,
        6,
      );
      final turn = database.tables['turns']!.values.single;
      expect(turn.containsKey('rules_results'), isFalse);
      expect(await provider.loadStatus(campaignId), isEmpty);
    });

    test('a Narrative player at 0 hit points is not warned of it', () async {
      await state.saveMechanicalState(campaignId, userId, hp(0, 12));
      await style(PlayStyle.narrative);

      await play(direct([reply('You walk on.')]), 'walk');

      final turns = await direct(const []).loadTurns(campaignId);
      expect(turns.single.warnings, isEmpty);
    });

    test('a Rules campaign asks for a check and keeps its mechanics', () async {
      final provider = direct([
        checkReply,
        reply('You heave.', [damage()]),
      ]);

      final (outcomes, trace) = await play(provider, 'lift the gate');

      expect(requests, hasLength(2));
      expect(trace.checkRolled, isTrue);
      expect(system(1), contains(rulesInstructions));
      expect(system(1), contains('6 of 12 hit points'));
      expect(
        outcomes,
        contains(
          'Ari takes ${harmOf('t1')} damage (${6 - harmOf('t1')}/12 hit points).',
        ),
      );
      expect(await provider.loadStatus(campaignId), [
        'Ari: ${6 - harmOf('t1')}/12 hit points',
      ]);
    });

    test('switching keeps what was stored, hidden while Narrative', () async {
      final provider = direct([checkReply, reply('You heave.')]);
      await play(provider, 'lift the gate');
      expect(
        (await provider.loadTurns(campaignId)).single.checks,
        hasLength(1),
      );

      await style(PlayStyle.narrative);
      expect((await provider.loadTurns(campaignId)).single.checks, isEmpty);
      expect(await provider.loadStatus(campaignId), isEmpty);
      final journal = await JournalService(database).load(campaignId);
      expect(journal.single.eventType, JournalEventType.narrative);

      await style(PlayStyle.rules);
      expect(
        (await provider.loadTurns(campaignId)).single.checks,
        hasLength(1),
      );
      expect(await provider.loadStatus(campaignId), ['Ari: 6/12 hit points']);
      expect(
        (await JournalService(database).load(campaignId)).single.eventType,
        JournalEventType.ruleResolution,
      );
    });
  });

  group('the play style', () {
    late MemoryDatabase database;
    late PlayStyleService service;

    setUp(() async {
      database = MemoryDatabase();
      service = PlayStyleService(database);
      await saveCampaignRows(database, campaignId);
    });

    test('is Rules for a campaign made before play styles', () async {
      expect(await service.load(campaignId), PlayStyle.rules);
      expect(campaignPlayStyle({playStyleKey: 'chess'}), PlayStyle.rules);
      expect(campaignPlayStyle(null), PlayStyle.rules);
    });

    test('changes, and keeps the rest of the campaign', () async {
      await service.set(campaignId, PlayStyle.narrative);

      expect(await service.load(campaignId), PlayStyle.narrative);
      expect(
        (await database.get('campaigns', campaignId))!['title'],
        'Ash Coast',
      );
    });

    test('refuses a style it does not know, or a missing campaign', () {
      expect(
        () => service.set(campaignId, 'chess'),
        throwsA(isA<PlayStyleException>()),
      );
      expect(
        () => service.set('gone', PlayStyle.narrative),
        throwsA(isA<PlayStyleException>()),
      );
    });

    test('is set when the campaign is created', () async {
      final campaigns = MemoryCampaignRepository();
      final store = LocalCampaignStore(
        campaigns: campaigns,
        settings: MemorySettingsRepository(),
      );

      await store.createCampaign(
        title: 'Quiet Harbor',
        premise: '',
        userCharacterId: 'u',
        primaryNpcId: 'n',
        playStyle: PlayStyle.narrative,
      );
      await store.createCampaign(
        title: 'Ash Coast',
        premise: '',
        userCharacterId: 'u',
        primaryNpcId: 'n',
      );

      expect(
        [for (final row in campaigns.saved) row[playStyleKey]],
        [PlayStyle.narrative, PlayStyle.rules],
      );
    });

    test('travels in a bundle, and an unknown one is refused', () async {
      await service.set(campaignId, PlayStyle.narrative);
      final porter = CampaignPorter(database);

      final read = CampaignBundle.decode(await porter.export([campaignId]));
      expect(read.campaigns.single.campaign[playStyleKey], PlayStyle.narrative);

      final bundle = await porter.bundle([campaignId]);
      final content = bundle.content;
      ((content['campaigns'] as List).single as Map)['campaign'][playStyleKey] =
          'chess';
      final file = utf8.encode(
        canonicalJson({
          'format': CampaignBundle.format,
          'format_version': CampaignBundle.formatVersion,
          'checksum': CampaignBundle.checksumOf(content),
          'content': content,
        }),
      );
      expect(
        () => CampaignBundle.decode(file),
        throwsA(
          isA<BundleException>().having(
            (e) => e.message,
            'message',
            contains('play style'),
          ),
        ),
      );
    });
  });

  group('screens', () {
    testWidgets('the new campaign page offers the play style when it can', (
      tester,
    ) async {
      // Tall, so the page's lazily built list shows the play style (#718).
      tester.view.physicalSize = const Size(1400, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: CampaignCreationPage(
            campaignStore: FakeCampaignStore(),
            onCreated: (_) {},
            playStyles: true,
          ),
        ),
      );

      expect(find.byKey(const Key('play-style-choice')), findsOneWidget);
      expect(find.textContaining('Dice checks'), findsOneWidget);
      expect(find.textContaining('using the 5e SRD'), findsOneWidget);
      // Story (no dice) first, then D&D 5e, the default (#668).
      expect(
        tester.getTopLeft(find.text('Story (no dice)')).dx,
        lessThan(tester.getTopLeft(find.text('D&D 5e')).dx),
      );
      await tester.tap(find.text('Story (no dice)'));
      await tester.pumpAndSettle();
      expect(find.textContaining('The story alone decides'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          home: CampaignCreationPage(
            campaignStore: FakeCampaignStore(),
            onCreated: (_) {},
          ),
        ),
      );
      expect(find.byKey(const Key('play-style-choice')), findsNothing);
    });

    testWidgets('the play screen changes the play style', (tester) async {
      final database = MemoryDatabase();
      await tester.runAsync(() => saveCampaignRows(database, campaignId));
      final service = PlayStyleService(database);
      await tester.pumpWidget(
        MaterialApp(
          home: ConversationPage(
            campaignId: campaignId,
            cache: SecureStorageCacheStore(MemoryStorage()),
            streamClient: FakeTurnProvider().client,
            playStyle: service,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await openPlaySetting(tester, 'play-style');
      await tester.pumpAndSettle();
      expect(
        find.textContaining('hidden while the campaign is Story (no dice)'),
        findsOneWidget,
      );
      await tester.tap(find.text('Story (no dice)'));
      await tester.pumpAndSettle();
      await tapPlaySettingSave(tester, 'play-style-save');

      expect(
        await tester.runAsync(() => service.load(campaignId)),
        PlayStyle.narrative,
      );
    });

    testWidgets('the play screen changes a game master story\'s style (#784)', (
      tester,
    ) async {
      final database = MemoryDatabase();
      await tester.runAsync(() async {
        await saveCampaignRows(
          database,
          campaignId,
          campaign: {'story_kind': 'game_master', 'play_style': 'narrative'},
        );
        final row = (await database.get('campaigns', campaignId))!
          ..remove('user_character_id');
        await database.put('campaigns', campaignId, row);
      });
      final service = PlayStyleService(database);
      await tester.pumpWidget(
        MaterialApp(
          home: ConversationPage(
            campaignId: campaignId,
            cache: SecureStorageCacheStore(MemoryStorage()),
            streamClient: FakeTurnProvider().client,
            playStyle: service,
          ),
        ),
      );
      await tester.pumpAndSettle();

      Future<void> choose(String label) async {
        await openPlaySetting(tester, 'play-style');
        await tester.pumpAndSettle();
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
        await tapPlaySettingSave(tester, 'play-style-save');
        await closePlaySettings(tester);
      }

      await choose('D&D 5e');
      expect(
        await tester.runAsync(() => service.load(campaignId)),
        PlayStyle.rules,
      );
      // The row is still a valid game master story.
      final row = (await tester.runAsync(
        () => database.get('campaigns', campaignId),
      ))!;
      expect(storyKindProblem(row), isNull);
      expect(
        await tester.runAsync(() => service.isGameMaster(campaignId)),
        isTrue,
      );

      await choose('Story (no dice)');
      expect(
        await tester.runAsync(() => service.load(campaignId)),
        PlayStyle.narrative,
      );
    });

    testWidgets('the play screen has no play style without the service', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ConversationPage(
            campaignId: campaignId,
            cache: SecureStorageCacheStore(MemoryStorage()),
            streamClient: FakeTurnProvider().client,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('play-style')), findsNothing);
    });
  });
}
