// The approved outline and the campaign's place in it (#233): reviewing an
// outline, loading the current scene, and showing it while playing.
import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/outlines/outline_service.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/offline_turn_provider.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/recap.dart';
import 'support/settle.dart';
import 'support/diagnostics.dart';

const campaignId = 'c';

const parameters = <String, dynamic>{
  'mode': 'guided',
  'brief': 'Reach the harbour.',
  'act_count': 1,
};

class _SceneFailingProvider extends FakeTurnProvider {
  _SceneFailingProvider() : super(recap: 'Recap: So far.');

  @override
  Future<CurrentScene?> loadScene(String campaignId) async =>
      throw StateError('no scene');
}

void main() {
  late MemoryDatabase database;
  late EngineStateStore state;
  late OutlineService service;

  setUp(() async {
    database = MemoryDatabase();
    state = EngineStateStore(database);
    service = OutlineService(database: database, mode: ProviderMode.offline);
    await saveCampaignRows(database, campaignId);
  });

  Matcher failsWith(String code) => throwsA(
    isA<OutlineException>().having((error) => error.code, 'code', code),
  );

  group('reviewing an outline', () {
    test('accepting it makes it the approved outline and starts it', () async {
      final draft = await service.generate(campaignId, parameters);
      expect(await state.approvedOutline(campaignId), isNull);

      final accepted = await service.review(
        campaignId,
        draft.version,
        accept: true,
        reason: 'Looks good.',
      );

      expect(accepted.reviewStatus, OutlineReviewStatus.accepted);
      expect(accepted.version, 1);
      final change = accepted.changeHistory.last;
      expect(change.source, 'review');
      expect(change.reason, 'Looks good.');
      final position = outlinePosition(accepted)!;
      expect(position.beat.title, 'Beat 1.1.1');
      expect(position.beat.status, BeatStatus.active);
      expect(position.beat.transitionHistory.single.source, 'review');
      expect((await state.approvedOutline(campaignId))!.json, accepted.json);
      expect(await state.outlines(campaignId), hasLength(1));
    });

    test('rejecting it leaves the campaign with no approved outline', () async {
      final draft = await service.generate(campaignId, parameters);

      final rejected = await service.review(
        campaignId,
        draft.version,
        accept: false,
        reason: 'Too slow.',
      );

      expect(rejected.reviewStatus, OutlineReviewStatus.rejected);
      expect(
        {for (final beat in rejected.beats) beat.status},
        {BeatStatus.planned},
      );
      expect(await state.approvedOutline(campaignId), isNull);
    });

    test('the latest accepted version is the approved one', () async {
      await service.generate(campaignId, parameters);
      await service.generate(campaignId, parameters);
      await service.generate(campaignId, parameters);
      await service.review(campaignId, 1, accept: true, reason: 'Good.');
      expect((await state.approvedOutline(campaignId))!.version, 1);

      await service.review(campaignId, 2, accept: true, reason: 'Better.');

      // Version 3 is still a draft, so it does not count.
      expect((await state.approvedOutline(campaignId))!.version, 2);
    });

    test(
      'rejecting the outline in play falls back to an earlier accepted one',
      () async {
        await service.generate(campaignId, parameters);
        await service.generate(campaignId, parameters);
        await service.review(campaignId, 1, accept: true, reason: 'Good.');
        await service.review(campaignId, 2, accept: true, reason: 'Better.');

        await service.review(campaignId, 2, accept: false, reason: 'No.');

        expect((await state.approvedOutline(campaignId))!.version, 1);
      },
    );

    test('accepting again does not start a second beat', () async {
      await service.generate(campaignId, parameters);
      await service.review(campaignId, 1, accept: true, reason: 'Good.');

      final again = await service.review(
        campaignId,
        1,
        accept: true,
        reason: 'Still.',
      );

      expect(
        [
          for (final beat in again.beats)
            if (beat.status == BeatStatus.active) beat.title,
        ],
        ['Beat 1.1.1'],
      );
      expect(again.beats.first.transitionHistory, hasLength(1));
    });

    test('a version that does not exist is reported', () async {
      await service.generate(campaignId, parameters);

      await expectLater(
        service.review(campaignId, 2, accept: true, reason: 'Good.'),
        failsWith(OutlineException.outlineNotFound),
      );
      await expectLater(
        service.review('other', 1, accept: true, reason: 'Good.'),
        failsWith(OutlineException.outlineNotFound),
      );
    });

    test('a review needs a reason, and saves nothing without one', () async {
      await service.generate(campaignId, parameters);

      for (final accept in [true, false]) {
        await expectLater(
          service.review(campaignId, 1, accept: accept, reason: '  '),
          failsWith(OutlineException.requestInvalid),
        );
      }
      expect(
        (await state.outlines(campaignId)).single.reviewStatus,
        OutlineReviewStatus.draft,
      );
    });
  });

  group('the current scene', () {
    late LocalTurnStore store;

    setUp(() => store = LocalTurnStore(database, recapLabel: 'Recap'));

    test('a campaign with no approved outline has none', () async {
      final offline = OfflineTurnProvider(store: store);
      expect(await offline.loadScene(campaignId), isNull);

      await service.generate(campaignId, parameters);

      expect(await offline.loadScene(campaignId), isNull);
    });

    test(
      'offline and direct modes read it from the approved outline',
      () async {
        await service.generate(campaignId, parameters);
        await service.review(campaignId, 1, accept: true, reason: 'Good.');
        const expected = CurrentScene(
          title: 'Act 1, Scene 1',
          objective: 'Create a meaningful decision.',
        );

        expect(
          await OfflineTurnProvider(store: store).loadScene(campaignId),
          expected,
        );
        expect(
          await DirectTurnProvider(store: store).loadScene(campaignId),
          expected,
        );
      },
    );

    test('it follows the active beat', () async {
      await service.generate(campaignId, parameters);
      final accepted = await service.review(
        campaignId,
        1,
        accept: true,
        reason: 'Good.',
      );
      final order = outlineStoryOrder(accepted);
      await state.saveOutline(
        accepted.copyWith({
          'beats': [
            for (final (index, position) in order.indexed)
              {
                ...position.beat.json,
                'status': index < 3
                    ? BeatStatus.completed
                    : index == 3
                    ? BeatStatus.active
                    : BeatStatus.planned,
                if (index == 3) 'objective': 'Cross the quay.',
              },
          ],
        }),
      );

      expect(
        await OfflineTurnProvider(store: store).loadScene(campaignId),
        const CurrentScene(
          title: 'Act 1, Scene 2',
          objective: 'Cross the quay.',
        ),
      );
    });

    test('an outline with every beat finished has none', () async {
      await service.generate(campaignId, parameters);
      final accepted = await service.review(
        campaignId,
        1,
        accept: true,
        reason: 'Good.',
      );
      await state.saveOutline(
        accepted.copyWith({
          'beats': [
            for (final beat in accepted.beats)
              {...beat.json, 'status': BeatStatus.completed},
          ],
        }),
      );

      expect(
        await OfflineTurnProvider(store: store).loadScene(campaignId),
        isNull,
      );
    });

    test('a stored outline that cannot be read gives none', () async {
      await database.put(EngineTables.outlines, '$campaignId:1', {
        'id': '$campaignId:1',
        'campaign_id': campaignId,
        'version': 1,
        'outline': {'campaign_id': campaignId, 'acts': 'none'},
      });

      expect(
        await OfflineTurnProvider(store: store).loadScene(campaignId),
        isNull,
      );
    });
  });

  group('conversation screen', () {
    Future<void> open(WidgetTester tester, FakeTurnProvider provider) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ConversationPage(
            campaignId: 'campaign',
            cache: SecureStorageCacheStore(MemoryStorage()),
            streamClient: provider.client,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    String shown(WidgetTester tester) =>
        tester.widget<Text>(find.byKey(const Key('current-scene'))).data!;

    testWidgets('shows the current scene and objective', (tester) async {
      final provider = FakeTurnProvider(recap: 'Recap: So far.')
        ..scene = const CurrentScene(
          title: 'The Harbour Gate',
          objective: 'Get past the guard.',
        );

      await open(tester, provider);

      expect(
        shown(tester),
        'Scene: The Harbour Gate\nObjective: Get past the guard.',
      );
    });

    testWidgets('a scene with no objective shows its title alone', (
      tester,
    ) async {
      final provider = FakeTurnProvider()
        ..scene = const CurrentScene(title: 'The Harbour Gate', objective: '');

      await open(tester, provider);

      expect(shown(tester), 'Scene: The Harbour Gate');
    });

    testWidgets('a campaign with no outline shows no scene', (tester) async {
      await open(tester, FakeTurnProvider(recap: 'Recap: So far.'));

      expect(find.byKey(const Key('current-scene')), findsNothing);
      // The recap is not inline: it is in the fly-out (#419).
      expect(find.byKey(const Key('recap')), findsNothing);
      await openRecap(tester);
      expect(find.text('Recap: So far.'), findsOneWidget);
    });

    testWidgets('reloading picks up a new position', (tester) async {
      final provider = FakeTurnProvider()
        ..scene = const CurrentScene(title: 'The Gate', objective: 'Get in.');
      await open(tester, provider);

      provider.scene = const CurrentScene(
        title: 'The Quay',
        objective: 'Find the ship.',
      );
      await reloadCampaign(tester);

      expect(shown(tester), 'Scene: The Quay\nObjective: Find the ship.');
    });

    testWidgets('a scene that cannot be loaded does not stop play', (
      tester,
    ) async {
      await open(tester, _SceneFailingProvider());

      expect(find.byKey(const Key('current-scene')), findsNothing);
      await openDiagnostics(tester);
      expect(find.text('Status: ready'), findsOneWidget);
      await closeDiagnostics(tester);
      await openRecap(tester);
      expect(find.text('Recap: So far.'), findsOneWidget);
    });
  });

  group('the current place on the conversation screen (#347)', () {
    Future<void> open(WidgetTester tester, FakeTurnProvider provider) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ConversationPage(
            campaignId: 'campaign',
            cache: SecureStorageCacheStore(MemoryStorage()),
            streamClient: provider.client,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    String place(WidgetTester tester) =>
        tester.widget<Text>(find.byKey(const Key('current-place'))).data!;

    testWidgets('shows the place with no outline', (tester) async {
      await open(tester, FakeTurnProvider()..place = 'The Rusty Anchor');

      expect(place(tester), 'Place: The Rusty Anchor');
      expect(find.byKey(const Key('current-scene')), findsNothing);
    });

    testWidgets('shows the place above the scene', (tester) async {
      await open(
        tester,
        FakeTurnProvider()
          ..place = 'The Rusty Anchor'
          ..scene = const CurrentScene(
            title: 'The Harbour Gate',
            objective: 'Get past the guard.',
          ),
      );

      expect(place(tester), 'Place: The Rusty Anchor');
      expect(
        tester.getTopLeft(find.byKey(const Key('current-place'))).dy,
        lessThan(tester.getTopLeft(find.byKey(const Key('current-scene'))).dy),
      );
    });

    testWidgets('a campaign with no place shows none', (tester) async {
      await open(tester, FakeTurnProvider());

      expect(find.byKey(const Key('current-place')), findsNothing);
    });

    testWidgets('a place that cannot be loaded does not stop play', (
      tester,
    ) async {
      await open(tester, _PlaceFailingProvider());

      expect(find.byKey(const Key('current-place')), findsNothing);
      await openDiagnostics(tester);
      expect(find.text('Status: ready'), findsOneWidget);
      await closeDiagnostics(tester);
      await openRecap(tester);
      expect(find.text('Recap: So far.'), findsOneWidget);
    });

    testWidgets('a played turn updates the place', (tester) async {
      final provider = _MovingProvider()..place = 'The Rusty Anchor';
      await open(tester, provider);
      expect(place(tester), 'Place: The Rusty Anchor');

      await tester.enterText(find.byType(TextField), 'walk to the mill');
      await tester.tap(find.byTooltip('Send'));
      await waitForFinder(tester, find.text('Place: The Mill'));
      await tester.pumpAndSettle();

      expect(place(tester), 'Place: The Mill');
    });
  });
}

class _PlaceFailingProvider extends FakeTurnProvider {
  _PlaceFailingProvider() : super(recap: 'Recap: So far.');

  @override
  Future<String?> loadPlace(String campaignId) async =>
      throw StateError('no place');
}

/// A campaign that has begun, whose next turn moves to the mill.
class _MovingProvider extends FakeTurnProvider {
  _MovingProvider()
    : super(
        turns: [
          const TurnRecord(
            id: 't0',
            playerInput: 'look',
            narration: 'The tavern.',
          ),
        ],
      );

  @override
  Stream<TurnEvent> play(String playerInput, String? turnId) async* {
    place = 'The Mill';
    yield const TurnEvent.narration('Ari walks to the mill.');
  }
}
