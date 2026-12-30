// The words for how an NPC feels fit the kind of relationship (#1147), on the
// play screen's status line and the NPC state page. The bands stay the same.
import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/screens/npc_state_page.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/campaigns/play_style_service.dart';
import 'package:azerpg_client/services/campaigns/relationship_kind_service.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/npc_state/npc_state_service.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';
import 'support/memory_database.dart';

void main() {
  const rivalry = RelationshipKind.rivalry;

  group('the words', () {
    test('of an open campaign are as they were', () {
      expect(
        [
          for (final band in RelationshipBand.values)
            RelationshipBand.phrase(band),
        ],
        [
          'is hostile toward you',
          'is wary of you',
          'is unsure about you',
          'is warming to you',
          'is close to you',
        ],
      );
      expect(
        relationshipStatusLine('Mara', RelationshipMove(0.2, 0.3)),
        'Mara is warming to you (closer this turn)',
      );
    });

    test('of a rivalry never speak of closeness', () {
      for (final band in RelationshipBand.values) {
        expect(
          RelationshipBand.phrase(band, kind: rivalry),
          isNot(contains('close')),
        );
      }
      expect(
        relationshipStatusLine(
          'Mara',
          RelationshipMove(0.6, 0.7),
          kind: rivalry,
        ),
        'Mara respects you (on better terms this turn)',
      );
      expect(
        relationshipStatusLine(
          'Mara',
          RelationshipMove(0.7, 0.6),
          kind: rivalry,
        ),
        'Mara respects you (on worse terms this turn)',
      );
    });

    test('tell the bands of each kind apart, and name another NPC', () {
      for (final kind in RelationshipKind.values) {
        final phrases = {
          for (final band in RelationshipBand.values)
            RelationshipBand.phraseAbout(band, 'Teo', kind: kind),
        };
        expect(phrases, hasLength(RelationshipBand.values.length));
        expect(phrases, everyElement(endsWith(' Teo')));
      }
    });
  });

  group('a campaign', () {
    late MemoryDatabase database;
    late DirectTurnProvider provider;
    late String id;

    Future<void> card(String id, String name, String role) =>
        database.put('characters', id, {
          'id': id,
          'name': name,
          'role': role,
          'extensions': {
            'story': {'age': 30},
          },
        });

    Future<void> feel(String campaign, String npc, String who) =>
        EngineStateStore(database).saveNpcState(
          campaign,
          NpcState.validate({
            'character_id': npc,
            'relationships': {who: 0.7},
          }),
        );

    setUp(() async {
      database = MemoryDatabase();
      await card('u', 'Ari', 'user');
      await card('n', 'Edrin', 'npc');
      await card('m', 'Mara', 'npc');
      id = (await LocalCampaignStore.fromDatabase(database).createCampaign(
        title: 'Ash Coast',
        premise: '',
        userCharacterId: 'u',
        primaryNpcId: 'n',
        campaignType: CampaignType.relationship,
        playStyle: PlayStyle.narrative,
      )).id;
      await feel(id, 'n', 'Ari');
      provider = DirectTurnProvider(
        store: LocalTurnStore(database, recapLabel: 'Recap'),
        sx5: Sx5Loader(sourceUrl: ''),
        openRouter: OpenRouterClient(
          keyStore: FakeKeyStore(key: 'sk-test'),
          httpClient: MockClient((_) async => throw StateError('Not used.')),
        ),
      );
    });

    test('has the words of its kind on the status line', () async {
      final kinds = RelationshipKindService(database);
      for (final (kind, line) in [
        (RelationshipKind.open, 'Edrin is close to you'),
        (RelationshipKind.friendship, 'Edrin cares deeply about you'),
        (RelationshipKind.romance, 'Edrin is in love with you'),
        (rivalry, 'Edrin respects you'),
        (RelationshipKind.family, 'Edrin is devoted to you'),
      ]) {
        await kinds.setKind(id, kind);
        expect(await provider.loadStatus(id), [line]);
      }

      // A romance that may not be one is an open campaign.
      await kinds.setKind(id, RelationshipKind.romance);
      await database.put('characters', 'n', {
        ...(await database.get('characters', 'n'))!,
        'extensions': null,
      });
      expect(await provider.loadStatus(id), ['Edrin is close to you']);
      expect(
        (await NpcStateService(database).load(id)).relationshipKind,
        RelationshipKind.open,
      );
    });

    test('of a game master has them in both directions', () async {
      final pair =
          (await LocalCampaignStore.fromDatabase(database)
                  .createGameMasterStory(
                    title: 'The Pair',
                    premise: '',
                    primaryNpcId: 'n',
                    additionalNpcIds: const ['m'],
                    relationshipPartnerId: 'm',
                  ))
              .id;
      await feel(pair, 'n', 'Mara');
      await RelationshipKindService(database).setKind(pair, rivalry);
      expect(await provider.loadStatus(pair), [
        'Edrin respects Mara',
        'Mara is unsure about Edrin',
      ]);
    });

    testWidgets('has them on the NPC state page', (tester) async {
      await tester.binding.setSurfaceSize(const Size(900, 2400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await RelationshipKindService(database).setKind(id, rivalry);
      await tester.pumpWidget(
        MaterialApp(
          home: NpcStatePage(
            campaignId: id,
            npcState: NpcStateService(database),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Edrin respects you'), findsOneWidget);
      expect(find.text('Edrin distrusts you.'), findsOneWidget);
      expect(find.textContaining('close to you'), findsNothing);
    });

    testWidgets('shows a new kind on the play screen at once', (tester) async {
      await tester.binding.setSurfaceSize(const Size(900, 2400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          home: ConversationPage(
            campaignId: id,
            cache: SecureStorageCacheStore(MemoryStorage()),
            streamClient: TurnStreamClient.withProvider(
              provider,
              mode: ProviderMode.direct,
            ),
            playStyle: PlayStyleService(database),
            relationshipKind: RelationshipKindService(database),
            advancedFeatures: true,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Edrin is close to you'), findsOneWidget);

      await tester.tap(find.byKey(const Key('play-settings')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Relationship kind and status'));
      await tester.pumpAndSettle();
      final choice = find.byKey(const Key('relationship-kind-rivalry'));
      await tester.ensureVisible(choice);
      await tester.tap(choice);
      await tester.pumpAndSettle();

      expect(find.textContaining('Edrin respects you'), findsOneWidget);
      expect(find.textContaining('close to you'), findsNothing);
    });
  });
}
