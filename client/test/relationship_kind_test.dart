// What the two characters of a relationship campaign are to each other
// (#1146): the kind of relationship and its status, who may be a romance,
// and that play, Undo and a bundle keep them.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/screens/widgets/play/campaign_settings_sheet.dart';
import 'package:azerpg_client/screens/widgets/relationship_kind_choice.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/campaigns/relationship_kind_service.dart';
import 'package:azerpg_client/services/engine_campaign.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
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

import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/sse.dart';

const _all = RelationshipKind.values;

Map<String, dynamic> _card(String id, String role, Object? age) => {
  'id': id,
  'name': id == 'u' ? 'Ari' : 'Edrin',
  'role': role,
  'extensions': {
    'story': {'age': ?age},
  },
};

void main() {
  late MemoryDatabase database;
  late RelationshipKindService service;

  setUp(() {
    database = MemoryDatabase();
    service = RelationshipKindService(database);
  });

  Future<String> create({
    String type = CampaignType.relationship,
    Object? userAge = 25,
    Object? npcAge = 40,
    Map<String, dynamic>? contentLimits,
  }) async {
    await database.put('characters', 'u', _card('u', 'user', userAge));
    await database.put('characters', 'n', _card('n', 'npc', npcAge));
    return (await LocalCampaignStore.fromDatabase(database).createCampaign(
      title: 'Ash Coast',
      premise: '',
      userCharacterId: 'u',
      primaryNpcId: 'n',
      campaignType: type,
      playStyle: PlayStyle.narrative,
      contentLimits: contentLimits,
    )).id;
  }

  group('the lists', () {
    test('each kind has its statuses, and open has none', () {
      expect(RelationshipStatus.of(RelationshipKind.open), isEmpty);
      expect(RelationshipStatus.of(RelationshipKind.romance), [
        'strangers',
        'friends',
        'courting',
        'partners',
        'separated',
      ]);
      for (final kind in _all.skip(1)) {
        final statuses = RelationshipStatus.of(kind);
        expect(statuses.toSet(), hasLength(statuses.length));
        for (final status in statuses) {
          expect(RelationshipStatusChoice.label(status), isNot(status));
        }
      }
    });

    test('an unknown kind is open, and a status of another kind is none', () {
      expect(RelationshipKind.of(null), RelationshipKind.open);
      expect(RelationshipKind.of('mentor'), RelationshipKind.open);
      expect(
        RelationshipStatus.read('partners', RelationshipKind.friendship),
        isNull,
      );
      expect(
        RelationshipStatus.read('partners', RelationshipKind.open),
        isNull,
      );
    });
  });

  group('a status the story proposes', () {
    /// The bands in which [to] may follow [from].
    List<String> bands(String kind, String? from, String to) => [
      for (final band in RelationshipBand.values)
        if (relationshipStatusProblem(kind, from: from, to: to, band: band) ==
            null)
          band,
    ];

    test('has to fit the feeling', () {
      const romance = RelationshipKind.romance;
      expect(bands(romance, 'courting', 'partners'), ['warming', 'close']);
      expect(bands(RelationshipKind.friendship, 'friends', 'best_friends'), [
        'close',
      ]);
      expect(bands(RelationshipKind.rivalry, 'rivals', 'enemies'), [
        'hostile',
        'wary',
      ]);
      expect(
        relationshipStatusProblem(
          romance,
          from: 'courting',
          to: 'partners',
          band: RelationshipBand.hostile,
        ),
        'the feeling is too cold for it',
      );
    });

    test('that breaks it off fits any feeling', () {
      for (final (kind, from, to) in [
        (RelationshipKind.friendship, 'friends', 'estranged'),
        (RelationshipKind.family, 'close', 'estranged'),
        (RelationshipKind.family, 'close', 'distant'),
        (RelationshipKind.romance, 'partners', 'separated'),
      ]) {
        expect(bands(kind, from, to), RelationshipBand.values);
      }
    });

    test('has to follow from what they were', () {
      const romance = RelationshipKind.romance;
      expect(bands(romance, 'partners', 'strangers'), isEmpty);
      expect(bands(romance, null, 'strangers'), RelationshipBand.values);
      expect(bands(romance, 'friends', 'separated'), isEmpty);
      expect(bands(romance, 'partners', 'separated'), RelationshipBand.values);
      expect(bands(RelationshipKind.family, 'close', 'reconciled'), isEmpty);
      expect(bands(RelationshipKind.family, 'estranged', 'reconciled'), [
        'uncertain',
        'warming',
        'close',
      ]);
    });

    test('has to be one of the kind, and an open campaign has none', () {
      expect(bands(RelationshipKind.friendship, null, 'partners'), isEmpty);
      expect(bands(RelationshipKind.open, null, 'friends'), isEmpty);
    });

    test('can be reached for every status of every kind', () {
      for (final kind in _all) {
        for (final to in RelationshipStatus.of(kind)) {
          expect(
            [null, ...RelationshipStatus.of(kind)]
                .where((from) => from != to)
                .expand((from) => bands(kind, from, to)),
            isNotEmpty,
            reason: '$kind $to',
          );
        }
      }
    });
  });

  group('a romance', () {
    test('needs both characters to be known adults', () async {
      for (final (user, npc, allowed) in [
        (25, 40, true),
        (18, 18, true),
        (17, 40, false),
        (25, 17, false),
        (25, null, false),
        (null, 40, false),
      ]) {
        final id = await create(userAge: user, npcAge: npc);
        final setting = service.setKind(id, RelationshipKind.romance);
        if (allowed) {
          await setting;
        } else {
          await expectLater(
            setting,
            throwsA(isA<RelationshipKindException>()),
            reason: '$user and $npc',
          );
        }
        final view = (await service.load(id))!;
        expect(
          view.kind,
          allowed ? RelationshipKind.romance : RelationshipKind.open,
        );
        expect(view.romanceProblem == null, allowed);
      }
      expect(romanceProblem([null, _card('n', 'npc', 40)]), isNotNull);
      expect(romanceProblem([]), isNotNull);
    });

    test('is played as open once an age is not an adult one', () async {
      final id = await create();
      await service.setKind(id, RelationshipKind.romance);
      await service.setStatus(id, RelationshipStatus.partners);

      await database.put('characters', 'n', _card('n', 'npc', 16));
      final view = (await service.load(id))!;
      expect(view.kind, RelationshipKind.open);
      expect(view.status, isNull);
      await expectLater(
        service.setStatus(id, RelationshipStatus.partners),
        throwsA(isA<RelationshipKindException>()),
      );
    });

    test('is refused while the content limits have romance off', () async {
      final id = await create(
        contentLimits: const ContentLimits(romance: false).toJson(),
      );
      await expectLater(
        service.setKind(id, RelationshipKind.romance),
        throwsA(isA<RelationshipKindException>()),
      );
      await service.setKind(id, RelationshipKind.friendship);
      expect((await service.load(id))!.kind, RelationshipKind.friendship);
    });
  });

  group('a campaign', () {
    test(
      'from before is open with no status, and its rows unchanged',
      () async {
        final id = await create();
        final row = (await database.get('campaigns', id))!;
        expect(row.containsKey(relationshipKindKey), isFalse);
        final view = (await service.load(id))!;
        expect((view.kind, view.status), (RelationshipKind.open, null));

        await service.setKind(id, RelationshipKind.rivalry);
        await service.setKind(id, RelationshipKind.open);
        expect(await database.get('campaigns', id), row);
      },
    );

    test('that is an adventure has neither', () async {
      final id = await create(type: CampaignType.adventure);
      expect(await service.load(id), isNull);
      await expectLater(
        service.setKind(id, RelationshipKind.family),
        throwsA(isA<RelationshipKindException>()),
      );
      await expectLater(
        service.setStatus(id, null),
        throwsA(isA<RelationshipKindException>()),
      );
    });

    test('lets the player set any status of its kind, or none', () async {
      final id = await create();
      await service.setKind(id, RelationshipKind.rivalry);
      await expectLater(
        service.setStatus(id, RelationshipStatus.partners),
        throwsA(isA<RelationshipKindException>()),
      );
      await service.setStatus(id, RelationshipStatus.allies);
      expect((await service.load(id))!.status, RelationshipStatus.allies);

      // Another kind has no allies.
      await service.setKind(id, RelationshipKind.family);
      expect((await service.load(id))!.status, isNull);
      await service.setKind(id, RelationshipKind.rivalry);

      await service.setStatus(id, null);
      expect((await service.load(id))!.status, isNull);
    });

    test('keeps the status over a turn, and Undo puts it back', () async {
      final id = await create();
      await service.setKind(id, RelationshipKind.romance);
      await service.setStatus(id, RelationshipStatus.courting);
      var next = 0;
      final provider = DirectTurnProvider(
        store: LocalTurnStore(database, recapLabel: 'Recap'),
        sx5: Sx5Loader(sourceUrl: ''),
        openRouter: OpenRouterClient(
          keyStore: FakeKeyStore(key: 'sk-test'),
          httpClient: MockClient.streaming((request, body) async {
            await body.drain<void>();
            return sseResponse([
              openRouterDelta(
                jsonEncode({
                  'narration': 'Edrin smiles.',
                  'proposals': [
                    {
                      'type': 'npc_state',
                      'updates': {
                        'relationships': {'Ari': 0.01 * ++next},
                      },
                      'reason': 'The scene.',
                    },
                  ],
                }),
              ),
              openRouterDone,
            ]);
          }),
        ),
      );
      Future<void> play(String turnId) => provider
          .stream(
            TurnTrace('r'),
            campaignId: id,
            playerInput: 'wait',
            turnId: turnId,
          )
          .drain<void>();
      Future<String?> status() async => (await service.load(id))!.status;

      await play('t1');
      expect(
        (await EngineStateStore(database).npcState(id, 'n'))!.relationships,
        isNotEmpty,
      );
      expect(await status(), RelationshipStatus.courting);

      await service.setStatus(id, RelationshipStatus.partners);
      await play('t2');
      expect(await status(), RelationshipStatus.partners);
      expect(await provider.undoLastTurn(id), isNotNull);
      expect(await status(), RelationshipStatus.courting);
    });

    test(
      'takes both along in a bundle, and an unknown kind is refused',
      () async {
        final id = await create();
        await service.setKind(id, RelationshipKind.friendship);
        await service.setStatus(id, RelationshipStatus.bestFriends);

        final bytes = await CampaignPorter(database).export([id]);
        final other = MemoryDatabase();
        final porter = CampaignPorter(other);
        await porter.apply(await porter.plan(CampaignBundle.decode(bytes)));
        final view = (await RelationshipKindService(other).load(id))!;
        expect(view.kind, RelationshipKind.friendship);
        expect(view.status, RelationshipStatus.bestFriends);

        await database.put('campaigns', id, {
          ...(await database.get('campaigns', id))!,
          relationshipKindKey: 'mentor',
        });
        await expectLater(
          () async => CampaignBundle.decode(
            await CampaignPorter(database).export([id]),
          ),
          throwsA(isA<BundleException>()),
        );
      },
    );
  });

  group('the play settings', () {
    Future<void> open(WidgetTester tester, String id) async {
      await tester.pumpWidget(
        MaterialApp(
          home: CampaignSettingsSheet(
            services: CampaignSettingsServices(
              campaignId: id,
              advanced: true,
              relationshipKind: service,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> tap(WidgetTester tester, Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    testWidgets('set the kind, then a status of it', (tester) async {
      final id = await create();
      await open(tester, id);
      await tap(tester, find.text('Relationship kind and status'));
      expect(find.byKey(const Key('relationship-status')), findsNothing);

      await tap(tester, find.byKey(const Key('relationship-kind-romance')));
      expect(find.text('Partners'), findsOneWidget);
      await tap(tester, find.byKey(const Key('relationship-status-partners')));

      final view = (await service.load(id))!;
      expect(view.kind, RelationshipKind.romance);
      expect(view.status, RelationshipStatus.partners);
    });

    testWidgets('show what was saved when opened again, and the limits as they '
        'are now', (tester) async {
      final id = await create();
      await open(tester, id);
      final section = find.text('Relationship kind and status');
      await tap(tester, section);
      await tap(tester, find.byKey(const Key('relationship-kind-romance')));
      await tap(tester, find.byKey(const Key('relationship-status-partners')));
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 2000));
      await tap(tester, section);
      expect(find.byKey(const Key('relationship-kind')), findsNothing);
      await tap(tester, section);

      bool selected(String key) =>
          tester.widget<ListTile>(find.byKey(Key(key))).selected;
      expect(selected('relationship-kind-romance'), isTrue);
      expect(selected('relationship-status-partners'), isTrue);

      // Romance is turned off elsewhere while the section is open.
      await database.put('campaigns', id, {
        ...(await database.get('campaigns', id))!,
        contentLimitsKey: const ContentLimits(romance: false).toJson(),
      });
      await tap(tester, find.byKey(const Key('relationship-status-courting')));
      expect(selected('relationship-kind-open'), isTrue);
      expect(find.text('The content limits have romance off.'), findsOneWidget);
      expect(find.byKey(const Key('relationship-status')), findsNothing);
    });

    testWidgets('say why a romance cannot be chosen', (tester) async {
      final id = await create(npcAge: null);
      await open(tester, id);
      await tap(tester, find.text('Relationship kind and status'));
      expect(find.textContaining('need an adult age'), findsOneWidget);
      await tap(tester, find.byKey(const Key('relationship-kind-romance')));
      expect((await service.load(id))!.kind, RelationshipKind.open);
    });

    testWidgets('leave it out of an adventure', (tester) async {
      await open(tester, await create(type: CampaignType.adventure));
      expect(find.text('Relationship kind and status'), findsNothing);
    });
  });
}
