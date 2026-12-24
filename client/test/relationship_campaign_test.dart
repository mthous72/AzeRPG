// Relationship campaigns (#288): the outline follows the arc of a
// relationship, the prompt plays the NPC as a person, a beat finishes when
// the relationship changes, and a stalled scene is offered a suggestion
// worded for the relationship. An adventure is as before.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/screens/campaign_creation_page.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/engine_campaign.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/outlines/outline_service.dart';
import 'package:azerpg_client/services/portable/campaign_bundle.dart';
import 'package:azerpg_client/services/portable/campaign_porter.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/offline_turn_provider.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/sse.dart';
import 'support/message_text.dart';

const campaignId = 'c';

const parameters = <String, dynamic>{
  'mode': 'guided',
  'brief': 'Two neighbours learn to trust each other.',
  'act_count': 1,
  'scenes_per_act': 1,
  'beats_per_scene': 2,
};

OutlineRequest request({
  int acts = 1,
  int scenes = 1,
  int beats = 2,
  String mode = 'guided',
}) => OutlineRequest.validate({
  'mode': mode,
  'brief': 'Two neighbours.',
  'campaign_id': campaignId,
  'act_count': acts,
  'scenes_per_act': scenes,
  'beats_per_scene': beats,
});

String outlineReply() => jsonEncode({
  'acts': [
    {
      'title': 'Strangers',
      'purpose': 'Meet.',
      'scenes': [
        {
          'title': 'The Fence',
          'objective': 'Meet over the fence.',
          'director_notes': 'Mara is lonely.',
          'beats': [
            for (var b = 1; b <= 2; b++)
              {
                'title': 'Hello $b',
                'objective': 'Mara warms to the player.',
                'player_summary': 'A neighbour says hello.',
                'director_notes': 'Mara lost her brother.',
              },
          ],
        },
      ],
    },
  ],
});

void main() {
  group('the template arc', () {
    test('runs from meeting to resolution across the beats asked for', () {
      final draft = const RelationshipOutlineProvider().build(
        request(acts: 1, scenes: 5, beats: 2),
      );
      // At most 3 acts may be asked for (#410).
      final threeActs = const RelationshipOutlineProvider().build(
        request(acts: maxOutlineActs, scenes: 1, beats: 2),
      );

      expect(
        [for (final act in threeActs.acts) act.title],
        ['Act 1: Meeting', 'Act 2: Growing trust', 'Act 3: Resolution'],
      );
      expect(
        [for (final beat in draft.beats) beat.title],
        [
          'A first impression',
          'Something in common',
          'A first confidence',
          'A small kindness',
          'A disagreement',
          'Distance',
          'The truth',
          'A choice',
          'A reconciliation',
          'What comes next',
        ],
      );
      expect(
        draft.beats.every((beat) => beat.status == BeatStatus.planned),
        isTrue,
      );
      expect(draft.generationNotes.single, contains('relationship'));
    });

    test('fits a small outline, starting with meeting and ending resolved', () {
      final draft = const RelationshipOutlineProvider().build(request());

      expect(draft.acts.single.title, 'Act 1: Meeting');
      expect(draft.beats.first.title, 'A first impression');
      expect(draft.beats.last.title, 'A reconciliation');
      expect(draft.beats, hasLength(2));
      expect(draft.scenes.single.activeBeatId, draft.beats.first.id);
    });

    test('has beats that are milestones, with no quest in them', () {
      final draft = const RelationshipOutlineProvider().build(
        request(acts: 3, scenes: 2, beats: 3),
      );

      expect(draft.beats, hasLength(18));
      for (final beat in draft.beats) {
        expect(beat.objective, isNot(contains('Advance')));
        expect(beat.playerSummary, isNot(contains(beat.directorNotes)));
      }
      expect(
        [for (final o in draft.beats.first.possibleOutcomes) o.label],
        ['Closer', 'Further apart'],
      );
    });

    test('needs a campaign', () {
      expect(
        () => const RelationshipOutlineProvider().build(
          OutlineRequest.validate({
            'mode': 'guided',
            'brief': 'x',
            'act_count': 1,
          }),
        ),
        throwsA(isA<InvalidInputError>()),
      );
    });
  });

  group('the prompt', () {
    LoadedCampaignContext context({required bool relationship, Beat? beat}) =>
        loadCampaignContext(
          campaign: Campaign.validate({
            'id': campaignId,
            'title': 'Quiet Street',
            'user_character_id': 'u',
            'primary_npc_id': 'n',
          }),
          user: Character.validate({'id': 'u', 'name': 'Ari', 'role': 'user'}),
          npc: Character.validate({'id': 'n', 'name': 'Mara', 'role': 'npc'}),
          sx5Instructions: 'SX-5',
          beat: beat,
          beatProgress: true,
          relationship: relationship,
        );

    String system(LoadedCampaignContext loaded) =>
        loaded.turnPrompt('hello').messages.first.content;

    final active = startOutline(
      const RelationshipOutlineProvider().build(request()),
      source: 'review',
      reason: 'Good.',
    ).beats.first;

    test('plays the NPC as a person, and a beat ends when things change', () {
      final text = system(context(relationship: true, beat: active));

      expect(text, contains(relationshipInstructions));
      expect(text, contains(beatProgressContract));
      expect(text, contains(relationshipBeatContract));
    });

    test('has no beat rule when no beat is active', () {
      final text = system(context(relationship: true));

      expect(text, contains(relationshipInstructions));
      expect(text, isNot(contains(relationshipBeatContract)));
    });

    test('an adventure is as before', () {
      final text = system(context(relationship: false, beat: active));

      expect(text, isNot(contains(relationshipInstructions)));
      expect(text, isNot(contains(relationshipBeatContract)));
      expect(text, contains(beatProgressContract));
    });
  });

  group('the outline service', () {
    late MemoryDatabase database;
    late List<Map<String, dynamic>> requests;

    setUp(() async {
      database = MemoryDatabase();
      requests = [];
    });

    Future<void> campaign(String type) => saveCampaignRows(
      database,
      campaignId,
      campaign: {campaignTypeKey: type},
    );

    OutlineService direct() => OutlineService(
      database: database,
      mode: ProviderMode.direct,
      openRouter: OpenRouterClient(
        keyStore: FakeKeyStore(key: 'sk-test'),
        httpClient: MockClient.streaming((request, body) async {
          requests.add(
            jsonDecode(await utf8.decoder.bind(body).join())
                as Map<String, dynamic>,
          );
          return sseResponse([openRouterDelta(outlineReply()), openRouterDone]);
        }),
      ),
    );

    String systemMessage() =>
        messageText((requests.single['messages'] as List).first);

    test('asks the model for a relationship arc', () async {
      await campaign(CampaignType.relationship);

      await direct().generate(campaignId, parameters);

      expect(systemMessage(), contains(relationshipOutlineInstructions));
      expect(systemMessage(), startsWith(outlineInstructions));
    });

    test('asks for an adventure as before', () async {
      await campaign(CampaignType.adventure);

      await direct().generate(campaignId, parameters);

      expect(systemMessage(), startsWith(outlineInstructions));
      expect(systemMessage(), isNot(contains(relationshipOutlineInstructions)));
    });

    test(
      'keeps the safety layer after the relationship instructions',
      () async {
        await saveCampaignRows(
          database,
          campaignId,
          campaign: {
            campaignTypeKey: CampaignType.relationship,
            'prompt_settings': {'content_boundaries': 'Fade to black.'},
          },
        );

        await direct().generate(campaignId, parameters);

        // The campaign's characters (#411) come between them.
        final system = systemMessage();
        expect(system, contains('$relationshipOutlineInstructions\n\n'));
        expect(system, contains('\n\n[safety]\nFade to black.'));
        expect(
          system.indexOf(relationshipOutlineInstructions),
          lessThan(system.indexOf(outlineCastHeading)),
        );
        expect(
          system.indexOf(outlineCastHeading),
          lessThan(system.indexOf('[safety]')),
        );
        expect(system, endsWith(adultsOnlyRule));
      },
    );

    test('uses the relationship template offline', () async {
      await campaign(CampaignType.relationship);

      final draft = await OutlineService(
        database: database,
        mode: ProviderMode.offline,
      ).generate(campaignId, parameters);

      expect(draft.acts.single.title, 'Act 1: Meeting');
      expect(draft.beats.first.title, 'A first impression');
    });

    test('uses the adventure template offline for an adventure', () async {
      await saveCampaignRows(database, campaignId);

      final draft = await OutlineService(
        database: database,
        mode: ProviderMode.offline,
      ).generate(campaignId, parameters);

      expect(draft.acts.single.title, 'Act 1');
    });
  });

  group('a stalled scene', () {
    late MemoryDatabase database;
    late LocalTurnStore store;

    setUp(() async {
      database = MemoryDatabase();
      store = LocalTurnStore(database, recapLabel: 'Recap');
    });

    Future<void> approve() async {
      final outlines = OutlineService(
        database: database,
        mode: ProviderMode.offline,
      );
      final draft = await outlines.generate(campaignId, parameters);
      await outlines.review(
        campaignId,
        draft.version,
        accept: true,
        reason: 'Good.',
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }

    Future<void> play(TurnProvider provider, int count) async {
      for (var turn = 0; turn < count; turn++) {
        await provider
            .stream(
              TurnTrace('r'),
              campaignId: campaignId,
              playerInput: 'wait $turn',
            )
            .drain<void>();
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    }

    test('is offered a suggestion worded for the relationship', () async {
      await saveCampaignRows(
        database,
        campaignId,
        campaign: {campaignTypeKey: CampaignType.relationship},
      );
      await approve();
      final offline = OfflineTurnProvider(store: store);

      await play(offline, stalledTurnCount - 1);
      expect((await offline.loadScene(campaignId))!.pacing, isNull);
      await play(offline, 1);

      final message = (await offline.loadScene(campaignId))!.pacing!.message;
      expect(message, contains('give the relationship a chance to move'));
      expect(message, contains('A first impression'));
      expect(message, isNot(contains('keep the scene moving')));
    });

    test('in an adventure is worded as before', () async {
      await saveCampaignRows(database, campaignId);
      await approve();
      final offline = OfflineTurnProvider(store: store);

      await play(offline, stalledTurnCount);

      final message = (await offline.loadScene(campaignId))!.pacing!.message;
      expect(message, contains('keep the scene moving'));
    });

    test('the engine offers none for a beat that is not active', () {
      final outline = const RelationshipOutlineProvider().build(request());
      final position = outlinePosition(
        startOutline(outline, source: 'review', reason: 'Good.'),
      )!;

      expect(stalledRelationshipSuggestion(null, const []), isNull);
      expect(stalledRelationshipSuggestion(position, const []), isNull);
    });
  });

  group('the campaign type', () {
    test('is Adventure for a campaign made before campaign types', () {
      expect(campaignTypeOf(null), CampaignType.adventure);
      expect(campaignTypeOf({}), CampaignType.adventure);
      expect(
        campaignTypeOf({campaignTypeKey: 'heist'}),
        CampaignType.adventure,
      );
      expect(
        campaignTypeOf({
          campaignTypeKey: CampaignType.relationship,
          'primary_npc_id': 'n',
        }),
        CampaignType.relationship,
      );
    });

    test('is Adventure for a relationship with no primary NPC (#729)', () {
      expect(
        campaignTypeOf({campaignTypeKey: CampaignType.relationship}),
        CampaignType.adventure,
      );
    });

    test('is set when the campaign is created', () async {
      final campaigns = MemoryCampaignRepository();
      final store = LocalCampaignStore(
        campaigns: campaigns,
        settings: MemorySettingsRepository(),
      );

      await store.createCampaign(
        title: 'Quiet Street',
        premise: '',
        userCharacterId: 'u',
        primaryNpcId: 'n',
        campaignType: CampaignType.relationship,
      );
      await store.createCampaign(
        title: 'Ash Coast',
        premise: '',
        userCharacterId: 'u',
        primaryNpcId: 'n',
      );
      await store.createCampaign(
        title: 'Odd',
        premise: '',
        userCharacterId: 'u',
        primaryNpcId: 'n',
        campaignType: 'heist',
      );

      expect(
        [for (final row in campaigns.saved) row[campaignTypeKey]],
        [
          CampaignType.relationship,
          CampaignType.adventure,
          CampaignType.adventure,
        ],
      );
    });

    test('travels in a bundle, and an unknown one is refused', () async {
      final database = MemoryDatabase();
      await saveCampaignRows(
        database,
        campaignId,
        campaign: {campaignTypeKey: CampaignType.relationship},
      );
      final porter = CampaignPorter(database);

      final read = CampaignBundle.decode(await porter.export([campaignId]));
      expect(
        read.campaigns.single.campaign[campaignTypeKey],
        CampaignType.relationship,
      );

      final bundle = await porter.bundle([campaignId]);
      final content = bundle.content;
      ((content['campaigns'] as List).single
              as Map)['campaign'][campaignTypeKey] =
          'heist';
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
            contains('campaign type'),
          ),
        ),
      );
    });
  });

  group('the new campaign page', () {
    testWidgets(
      'two characters default to a relationship, which picks Narrative (#1067)',
      (tester) async {
        // Wide and tall enough that the details show on the book's left page
        // and the characters on its right.
        tester.view.physicalSize = const Size(1400, 2400);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            home: CampaignCreationPage(
              campaignStore: FakeCharacterStore(),
              onCreated: (_) {},
              playStyles: true,
            ),
          ),
        );

        expect(find.byKey(const Key('campaign-type-choice')), findsOneWidget);
        expect(find.textContaining('Quests, places'), findsOneWidget);
        expect(find.textContaining('Dice checks'), findsOneWidget);

        // A relationship is with the main NPC, so it is offered once both
        // characters are set (#729).
        expect(find.text('Relationship'), findsNothing);
        for (final name in ['Ari', 'Edrin']) {
          await tester.tap(find.text('Set up').first);
          await tester.pumpAndSettle();
          await tester.enterText(find.widgetWithText(TextField, 'Name'), name);
          await tester.tap(find.text('Attach character'));
          await tester.pumpAndSettle();
        }
        expect(find.textContaining('friendship, romance'), findsOneWidget);
        expect(find.textContaining('The story alone decides'), findsOneWidget);

        // An adventure is D&D 5e by default, and a relationship a story.
        await tester.tap(find.text('Adventure'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Quests, places'), findsOneWidget);
        expect(find.textContaining('Dice checks'), findsOneWidget);
        await tester.tap(find.text('Relationship'));
        await tester.pumpAndSettle();
        expect(find.textContaining('The story alone decides'), findsOneWidget);

        // The play style can still be changed back.
        await tester.tap(find.text('D&D 5e'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Dice checks'), findsOneWidget);
        expect(find.textContaining('friendship, romance'), findsOneWidget);
      },
    );

    testWidgets('hides the campaign type without local storage', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: CampaignCreationPage(
            campaignStore: FakeCampaignStore(),
            onCreated: (_) {},
          ),
        ),
      );

      expect(find.byKey(const Key('campaign-type-choice')), findsNothing);
    });
  });
}
