// Where a relationship starts (#648, part 1): a relationship campaign may
// start other than as strangers. The choice seeds the primary NPC's
// relationship score for the player, which the status line and the first
// turn's prompt show, counts as already reached so it writes no milestone,
// and plans the arc from where it starts. Strangers, and an adventure, are
// exactly as before.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/screens/campaign_creation_page.dart';
import 'package:azerpg_client/screens/widgets/relationship_start_choice.dart';
import 'package:azerpg_client/services/campaigns/campaign_store.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/engine_campaign.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/outlines/outline_service.dart';
import 'package:azerpg_client/services/portable/campaign_bundle.dart';
import 'package:azerpg_client/services/portable/campaign_porter.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/message_text.dart';
import 'support/sse.dart';

String reply(String narration, [List<Object?> proposals = const []]) =>
    jsonEncode({'narration': narration, 'proposals': proposals});

Map<String, dynamic> score(double value) => {
  'type': 'npc_state',
  'updates': {
    'relationships': {'Ari': value},
  },
  'reason': 'The scene.',
};

/// A state whose update history set the player's score to each of
/// [scores] in turn, after [seed]: the start a campaign was created with.
NpcState played(String seed, List<double> scores) {
  var state =
      seedRelationshipStart(null, 'npc', seed) ??
      NpcState.validate({'character_id': 'npc'});
  for (final value in scores) {
    state = const NpcStateEngine().apply(
      state,
      NpcStateUpdateProposal.validate({
        'updates': {
          'relationships': {'Ari': value},
        },
        'source': 'model',
        'reason': 'A turn.',
        'status': NpcProposalStatus.approved,
      }),
    );
  }
  return state;
}

OutlineRequest request({int acts = 1, int scenes = 1, int beats = 2}) =>
    OutlineRequest.validate({
      'mode': 'guided',
      'brief': 'Two old friends.',
      'campaign_id': 'c',
      'act_count': acts,
      'scenes_per_act': scenes,
      'beats_per_scene': beats,
    });

/// Saves characters with fixed IDs, and records what each campaign was
/// created with.
class _CreationStore extends FakeCharacterStore {
  final calls = <Map<String, Object?>>[];

  @override
  Future<SavedCharacter> saveCharacter({
    required Map<String, dynamic> character,
    required String expectedRole,
  }) async => SavedCharacter({
    ...character,
    'id': expectedRole == 'user' ? 'player-id' : 'npc-id',
  });

  @override
  Future<CampaignSummary> createCampaign({
    required String title,
    required String premise,
    required String userCharacterId,
    String? primaryNpcId,
    List<String> additionalNpcIds = const [],
    String playStyle = 'rules',
    String campaignType = 'adventure',
    Map<String, dynamic>? contentLimits,
    int? openingGreeting,
    int? openingUserGreeting,
    String houseRules = '',
    Map<String, dynamic>? engineRules,
    String relationshipStart = 'uncertain',
    String storyTone = '',
    String worldRules = '',
    Map<String, Map<String, dynamic>> characterCopies = const {},
  }) async {
    calls.add({
      'campaignType': campaignType,
      'playStyle': playStyle,
      'relationshipStart': relationshipStart,
    });
    return CampaignSummary(id: 'campaign-id', title: title);
  }
}

void main() {
  group('the new campaign page', () {
    late _CreationStore store;

    setUp(() => store = _CreationStore());

    Future<void> open(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1400, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: CampaignCreationPage(
            campaignStore: store,
            onCreated: (_) {},
            playStyles: true,
          ),
        ),
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Campaign title'),
        'Old Friends',
      );
    }

    Future<void> tap(WidgetTester tester, Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Future<void> attach(WidgetTester tester, String name) async {
      await tap(tester, find.text('Set up').first);
      await tester.enterText(find.widgetWithText(TextField, 'Name'), name);
      await tap(tester, find.text('Attach character'));
    }

    bool selected(WidgetTester tester, String band) => tester
        .widget<ListTile>(find.byKey(Key('relationship-start-$band')))
        .selected;

    testWidgets('offers where a relationship starts, Strangers first chosen', (
      tester,
    ) async {
      await open(tester);
      expect(find.byType(RelationshipStartChoice), findsNothing);

      await attach(tester, 'Ari');
      await attach(tester, 'Edrin');
      await tap(tester, find.text('Relationship'));

      expect(find.text('Where the relationship starts'), findsOneWidget);
      for (final band in RelationshipBand.values) {
        expect(find.byKey(Key('relationship-start-$band')), findsOneWidget);
      }
      expect(find.byKey(const Key('relationship-start-off')), findsNothing);
      expect(selected(tester, RelationshipBand.uncertain), isTrue);
      expect(
        find.text('Already close: old friends, partners or family.'),
        findsOneWidget,
      );

      await tap(tester, find.text('Adventure'));
      expect(find.byType(RelationshipStartChoice), findsNothing);
    });

    testWidgets('creates a relationship that starts Close', (tester) async {
      await open(tester);
      await attach(tester, 'Ari');
      await attach(tester, 'Edrin');
      await tap(tester, find.text('Relationship'));
      await tap(tester, find.byKey(const Key('relationship-start-close')));
      expect(selected(tester, RelationshipBand.close), isTrue);

      await tap(tester, find.text('Create and play'));

      expect(store.calls.single, {
        'campaignType': CampaignType.relationship,
        'playStyle': PlayStyle.narrative,
        'relationshipStart': RelationshipBand.close,
      });
    });

    testWidgets('an adventure sends no start, even after one was chosen', (
      tester,
    ) async {
      await open(tester);
      await attach(tester, 'Ari');
      await attach(tester, 'Edrin');
      await tap(tester, find.text('Relationship'));
      await tap(tester, find.byKey(const Key('relationship-start-hostile')));
      await tap(tester, find.text('Adventure'));

      await tap(tester, find.text('Create and play'));

      expect(store.calls.single['campaignType'], CampaignType.adventure);
      expect(
        store.calls.single['relationshipStart'],
        RelationshipBand.uncertain,
      );
    });
  });

  group('the seed', () {
    test('is the middle of the band, and Strangers seeds nothing', () {
      expect(RelationshipBand.seed(RelationshipBand.hostile), -0.75);
      expect(RelationshipBand.seed(RelationshipBand.wary), -0.325);
      expect(RelationshipBand.seed(RelationshipBand.uncertain), isNull);
      expect(RelationshipBand.seed(RelationshipBand.warming), 0.325);
      expect(RelationshipBand.seed(RelationshipBand.close), 0.75);
      expect(RelationshipBand.seed('besties'), isNull);
      for (final band in RelationshipBand.values) {
        if (RelationshipBand.seed(band) case final seed?) {
          expect(RelationshipBand.of(seed), band);
        }
      }
    });

    test('is kept under "player", so a renamed character keeps it', () {
      final state = seedRelationshipStart(null, 'npc', RelationshipBand.close)!;

      expect(state.characterId, 'npc');
      expect(state.relationships, {'player': 0.75});
      expect(
        playerScore(
          state.json['relationships'] as Map<String, Object?>,
          'Someone Renamed',
        ),
        0.75,
      );
      expect(
        seedRelationshipStart(null, 'npc', RelationshipBand.uncertain),
        isNull,
      );
    });

    test('keeps the relationships the state already has', () {
      final before = NpcState.validate({
        'character_id': 'npc',
        'relationships': {'Bram': 0.2},
      });

      expect(
        seedRelationshipStart(
          before,
          'npc',
          RelationshipBand.wary,
        )!.relationships,
        {'Bram': 0.2, 'player': -0.325},
      );
    });

    test('is read from a campaign row, Strangers when there is none', () {
      Map<String, dynamic> row(
        Object? start, [
        String type = CampaignType.relationship,
      ]) => {
        campaignTypeKey: type,
        relationshipStartKey: start,
        'primary_npc_id': 'n',
      };

      expect(
        campaignRelationshipStart(row(RelationshipBand.close)),
        RelationshipBand.close,
      );
      expect(campaignRelationshipStart(row(null)), RelationshipBand.uncertain);
      expect(
        campaignRelationshipStart(row('besties')),
        RelationshipBand.uncertain,
      );
      expect(
        campaignRelationshipStart(
          row(RelationshipBand.close, CampaignType.adventure),
        ),
        RelationshipBand.uncertain,
      );
      expect(campaignRelationshipStart(null), RelationshipBand.uncertain);
      // A relationship is with the primary NPC (#729): with none, the band
      // is not read.
      expect(
        campaignRelationshipStart({
          campaignTypeKey: CampaignType.relationship,
          relationshipStartKey: RelationshipBand.close,
        }),
        RelationshipBand.uncertain,
      );
    });
  });

  group('no false milestone', () {
    test('a seeded band counts as already reached', () {
      expect(
        warmestBand(played(RelationshipBand.close, []), 'Ari'),
        RelationshipBand.close,
      );
      expect(
        warmestBand(played(RelationshipBand.uncertain, []), 'Ari'),
        RelationshipBand.uncertain,
      );
    });

    test('turn 1 of a Close start is no milestone', () {
      final before = played(RelationshipBand.close, []);

      expect(
        isRelationshipMilestone(
          before,
          played(RelationshipBand.close, [0.8]),
          'Ari',
        ),
        isFalse,
      );
      expect(
        isRelationshipMilestone(
          before,
          played(RelationshipBand.close, [0.75]),
          'Ari',
        ),
        isFalse,
      );
    });

    test('returning to the seeded band after cooling is no milestone', () {
      expect(
        isRelationshipMilestone(
          played(RelationshipBand.close, [0.3]),
          played(RelationshipBand.close, [0.3, 0.8]),
          'Ari',
        ),
        isFalse,
      );
    });

    test('a band warmer than the seed still is', () {
      expect(
        isRelationshipMilestone(
          played(RelationshipBand.warming, []),
          played(RelationshipBand.warming, [0.6]),
          'Ari',
        ),
        isTrue,
      );
      expect(
        isRelationshipMilestone(
          played(RelationshipBand.wary, []),
          played(RelationshipBand.wary, [0.3]),
          'Ari',
        ),
        isTrue,
      );
    });
  });

  group('the turn prompt', () {
    String system({bool relationship = true, String? start}) =>
        loadCampaignContext(
          campaign: Campaign.validate({
            'id': 'c',
            'title': 'Quiet Street',
            'user_character_id': 'u',
            'primary_npc_id': 'n',
          }),
          user: Character.validate({'id': 'u', 'name': 'Ari', 'role': 'user'}),
          npc: Character.validate({'id': 'n', 'name': 'Mara', 'role': 'npc'}),
          sx5Instructions: 'SX-5',
          relationship: relationship,
          relationshipStart: start ?? RelationshipBand.uncertain,
        ).turnPrompt('hello').messages.first.content;

    test('says the relationship already exists, with the seeded score', () {
      final text = system(start: RelationshipBand.close);

      expect(
        text,
        contains(
          relationshipStartInstructions('Mara', 'Ari', RelationshipBand.close),
        ),
      );
      expect(
        text,
        contains('Mara is close to Ari (a relationship score of 0.75)'),
      );
      expect(text, contains('never a first meeting'));
      expect(
        system(start: RelationshipBand.hostile),
        contains('Mara is hostile toward Ari (a relationship score of -0.75)'),
      );
    });

    test('of a Strangers start is exactly as before', () {
      expect(system(start: RelationshipBand.uncertain), system());
      expect(system(), isNot(contains('are not strangers')));
      expect(
        relationshipStartInstructions(
          'Mara',
          'Ari',
          RelationshipBand.uncertain,
        ),
        isEmpty,
      );
    });

    test('of an adventure is exactly as before', () {
      expect(
        system(relationship: false, start: RelationshipBand.close),
        system(relationship: false),
      );
    });
  });

  group('the outline', () {
    List<String> titles(String start, {int acts = 1}) => [
      for (final act in RelationshipOutlineProvider(
        start: start,
      ).build(request(acts: acts)).acts)
        act.title,
    ];

    test('of a Strangers start still begins with Meeting', () {
      expect(titles(RelationshipBand.uncertain), ['Act 1: Meeting']);
      final draft = RelationshipOutlineProvider(
        start: RelationshipBand.uncertain,
      ).build(request(acts: 3, scenes: 2));
      final before = const RelationshipOutlineProvider().build(
        request(acts: 3, scenes: 2),
      );
      expect(
        [for (final beat in draft.beats) beat.title],
        [for (final beat in before.beats) beat.title],
      );
      expect(
        [for (final act in draft.acts) act.title],
        [for (final act in before.acts) act.title],
      );
    });

    test('of a Close start skips Meeting', () {
      expect(titles(RelationshipBand.close, acts: 3), [
        'Act 1: A test',
        'Act 2: A turning point',
        'Act 3: Resolution',
      ]);
      final beats = [
        for (final beat in RelationshipOutlineProvider(
          start: RelationshipBand.close,
        ).build(request(acts: 3)).beats)
          beat.title,
      ];
      expect(beats, isNot(contains('A first impression')));
    });

    test('of a Warming start begins with growing trust', () {
      expect(titles(RelationshipBand.warming), ['Act 1: Growing trust']);
    });

    test('of a Hostile or Wary start opens with shared history', () {
      for (final start in [RelationshipBand.hostile, RelationshipBand.wary]) {
        expect(titles(start), ['Act 1: Shared history']);
        final beat = RelationshipOutlineProvider(start: start)
            .build(request())
            .beats
            .first;
        expect(beat.title, 'An old wound');
      }
    });

    test('the model is told where the relationship starts', () {
      final campaign = Campaign.validate({
        'id': 'c',
        'title': 'Quiet Street',
        'user_character_id': 'u',
      });
      final close = outlineSystemPrompt(
        campaign,
        relationship: true,
        relationshipStart: RelationshipBand.close,
      );

      expect(
        close,
        contains(
          '$relationshipOutlineInstructions\n\n${relationshipOutlineStart(RelationshipBand.close)}',
        ),
      );
      expect(
        close,
        contains('the primary NPC is close to the player character'),
      );
      expect(
        outlineSystemPrompt(
          campaign,
          relationship: true,
          relationshipStart: RelationshipBand.uncertain,
        ),
        outlineSystemPrompt(campaign, relationship: true),
      );
      expect(
        outlineSystemPrompt(
          campaign,
          relationshipStart: RelationshipBand.close,
        ),
        outlineSystemPrompt(campaign),
      );
    });
  });

  group('a campaign created', () {
    late MemoryDatabase database;
    late LocalCampaignStore campaigns;
    late List<Map<String, dynamic>> requests;

    setUp(() async {
      database = MemoryDatabase();
      campaigns = LocalCampaignStore.fromDatabase(database);
      requests = [];
      await database.put('characters', 'u', {
        'id': 'u',
        'name': 'Ari',
        'role': 'user',
        'description': 'A courier.',
      });
      await database.put('characters', 'n', {
        'id': 'n',
        'name': 'Edrin',
        'role': 'npc',
        'description': 'The harbor master.',
      });
    });

    Future<String> create({
      String type = CampaignType.relationship,
      String start = RelationshipBand.uncertain,
    }) async => (await campaigns.createCampaign(
      title: 'Ash Coast',
      premise: 'A storm is coming.',
      userCharacterId: 'u',
      primaryNpcId: 'n',
      playStyle: PlayStyle.narrative,
      campaignType: type,
      relationshipStart: start,
    )).id;

    DirectTurnProvider direct(List<String> replies) {
      var next = 0;
      return DirectTurnProvider(
        store: LocalTurnStore(database, recapLabel: 'Recap'),
        sx5: Sx5Loader(sourceUrl: ''),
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

    Future<void> play(TurnProvider provider, String id, String turnId) =>
        provider
            .stream(
              TurnTrace('r'),
              campaignId: id,
              playerInput: 'talk',
              turnId: turnId,
            )
            .drain<void>();

    String systemOf(Map<String, dynamic> request) =>
        messageText((request['messages'] as List).first);

    test('Close shows "close to you" before the first turn', () async {
      final id = await create(start: RelationshipBand.close);

      expect(
        (await database.get('campaigns', id))![relationshipStartKey],
        RelationshipBand.close,
      );
      final state = await EngineStateStore(database).npcState(id, 'n');
      expect(state!.relationships, {'player': 0.75});
      expect(await direct(const []).loadStatus(id), ['Edrin is close to you']);
    });

    test('Close puts the seeded score in the first prompt, and turn 1 writes '
        'no milestone', () async {
      final id = await create(start: RelationshipBand.close);
      final provider = direct([
        reply('Edrin grins.', [score(0.8)]),
      ]);

      await play(provider, id, 't1');

      expect(
        systemOf(requests.single),
        contains('Edrin is close to Ari (a relationship score of 0.75)'),
      );
      final entry = (await EngineStateStore(database).journal(id)).single;
      expect(entry.eventType, isNot(JournalEventType.relationshipMilestone));
      expect(await provider.loadStatus(id), [
        'Edrin is close to you (closer this turn)',
      ]);
    });

    test('Strangers is stored and played exactly as before', () async {
      final id = await create();
      final row = await database.get('campaigns', id);

      expect(row!.containsKey(relationshipStartKey), isFalse);
      expect(await EngineStateStore(database).npcState(id, 'n'), isNull);
      expect(await direct(const []).loadStatus(id), [
        'Edrin is unsure about you',
      ]);
      await play(direct([reply('Edrin nods.')]), id, 't1');
      expect(systemOf(requests.single), isNot(contains('are not strangers')));
    });

    test('an adventure ignores the start', () async {
      final id = await create(
        type: CampaignType.adventure,
        start: RelationshipBand.close,
      );

      expect(
        (await database.get(
          'campaigns',
          id,
        ))!.containsKey(relationshipStartKey),
        isFalse,
      );
      expect(await EngineStateStore(database).npcState(id, 'n'), isNull);
    });

    test('plans the template arc from where it starts', () async {
      final close = await create(start: RelationshipBand.close);
      // A local ID is the time it was made (see newLocalId).
      await Future<void>.delayed(const Duration(milliseconds: 20));
      final strangers = await create();
      expect(strangers, isNot(close));
      final outlines = OutlineService(
        database: database,
        mode: ProviderMode.offline,
      );
      const parameters = <String, dynamic>{
        'mode': 'guided',
        'brief': 'Two old friends.',
        'act_count': 1,
        'scenes_per_act': 1,
        'beats_per_scene': 2,
      };

      expect(
        (await outlines.generate(close, parameters)).acts.single.title,
        'Act 1: A test',
      );
      expect(
        (await outlines.generate(strangers, parameters)).acts.single.title,
        'Act 1: Meeting',
      );
    });

    test('export and import carry the seeded score', () async {
      final id = await create(start: RelationshipBand.close);
      final other = MemoryDatabase();
      final porter = CampaignPorter(other);

      await porter.apply(
        await porter.plan(
          CampaignBundle.decode(await CampaignPorter(database).export([id])),
        ),
      );

      final imported = await other.get('campaigns', id);
      expect(imported![relationshipStartKey], RelationshipBand.close);
      final state = await EngineStateStore(other).npcState(id, 'n');
      expect(state!.relationships, {'player': 0.75});
      expect(warmestBand(state, 'Ari'), RelationshipBand.close);
    });
  });
}
