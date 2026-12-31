import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/screens/widgets/play/campaign_settings_sheet.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/campaigns/relationship_pace_service.dart';
import 'package:azerpg_client/services/engine_campaign.dart';
import 'package:azerpg_client/services/portable/campaign_bundle.dart';
import 'package:azerpg_client/services/portable/campaign_porter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/memory_database.dart';

void main() {
  test('each pace has its own step, and steady is the step limit', () {
    expect(RelationshipPace.step(RelationshipPace.steady), relationshipStep);
    expect(
      RelationshipPace.step(RelationshipPace.slow),
      lessThan(relationshipStep),
    );
    expect(
      RelationshipPace.step(RelationshipPace.quick),
      greaterThan(relationshipStep),
    );
    expect(RelationshipPace.of('unknown'), RelationshipPace.steady);
  });

  test('the pace limits how far a turn moves the score', () {
    final turn = Turn.validate({
      'campaign_id': 'c',
      'player_input': 'hello',
      'narration': 'Edrin nods.',
      'proposed_updates': [
        {
          'type': 'npc_state',
          'payload': {
            'relationships': {'Ari': 1.0},
          },
          'reason': 'A turn.',
        },
      ],
    });
    for (final pace in RelationshipPace.values) {
      final (state, _) = applyNpcProposals(
        turn,
        NpcState.validate({'character_id': 'n'}),
        relationshipWith: 'Ari',
        step: RelationshipPace.step(pace),
      );
      expect(state.relationships, {'Ari': RelationshipPace.step(pace)});
    }
  });

  test('strangers are close no sooner than the pace\'s turns', () {
    const turns = {
      RelationshipPace.quick: 33,
      RelationshipPace.steady: 66,
      RelationshipPace.slow: 85,
    };
    for (final MapEntry(key: pace, value: wanted) in turns.entries) {
      var score = 0.0;
      var taken = 0;
      while (RelationshipBand.of(score) != RelationshipBand.close) {
        score = limitRelationshipScore(
          1,
          score,
          step: RelationshipPace.step(pace),
          rise: RelationshipPace.rise(pace),
        ).toDouble();
        taken++;
      }
      expect(taken, wanted, reason: pace);
    }
  });

  test('above neutral one fall undoes at most four turns of climbing', () {
    num moved(num to, double from) =>
        limitRelationshipScore(to, from, step: 0.15, rise: 0.01);

    expect(moved(-1, 0.4), 0.36);
    expect(moved(-1, 0), -0.15);
    expect(moved(-1, -0.4), -0.55);
    expect(moved(1, -0.4), -0.25);
    expect(moved(1, -0.05), 0.0);
    expect(moved(1, 0), 0.01);
  });

  test('a climb and a fall below neutral keep the pace\'s step', () {
    for (final pace in RelationshipPace.values) {
      final step = RelationshipPace.step(pace);
      num moved(num to) => limitRelationshipScore(
        to,
        -0.5,
        step: step,
        rise: RelationshipPace.rise(pace),
      );

      expect(moved(1), closeTo(-0.5 + step, 1e-9), reason: pace);
      expect(moved(-1), closeTo(-0.5 - step, 1e-9), reason: pace);
    }
  });

  group('a fight or crisis faced together (#1142)', () {
    final rise = RelationshipPace.rise(RelationshipPace.steady);

    NpcState turned(NpcState state, List<Map<String, dynamic>> proposals) =>
        applyNpcProposals(
          Turn.validate({
            'campaign_id': 'c',
            'player_input': 'hello',
            'narration': 'Edrin nods.',
            'proposed_updates': [
              for (final proposal in proposals)
                {
                  'type': proposal['type'],
                  'payload': proposal['updates'],
                  'reason': proposal['reason'],
                },
            ],
          }),
          state,
          relationshipWith: 'Ari',
          rise: rise,
        ).$1;

    List<Map<String, dynamic>> judged(
      NpcState state,
      JudgeReply judge, {
      bool bondable = true,
    }) => applyJudge(
      const [],
      judge,
      offeredBeatId: null,
      playerName: 'Ari',
      npcName: 'Edrin',
      relationships: state.relationships,
      rise: rise,
      bondable: bondable,
    ).proposals;

    List<Map<String, dynamic>> scoreOf(double value) => [
      {
        'type': 'npc_state',
        'updates': {
          'relationships': {'Ari': value},
        },
        'reason': 'A turn.',
      },
    ];

    const saved = JudgeReply(move: 'warmer', shared: true);
    final start = NpcState.validate({'character_id': 'n'});

    double score(NpcState state) => playerScore(state.relationships, 'Ari')!;

    test('climbs eight turns at once, and is not counted twice over', () {
      final after = turned(start, judged(start, saved));
      expect(score(after), closeTo(rise * bondSteps, 1e-4));
      expect(bondedRecently(after, 'Ari'), isTrue);
      final next = turned(after, judged(after, saved, bondable: false));
      // A warm turn above neutral counts whole, however small (#1142).
      expect(score(next) - score(after), closeTo(rise, 1e-4));
    });

    test('is hard to lose afterwards', () {
      final bonded = turned(start, judged(start, saved));
      expect(bondFloor(bonded, 'Ari'), score(bonded));
      final hurt = turned(bonded, scoreOf(-1));
      expect(score(bonded) - score(hurt), closeTo(rise, 1e-4));
    });

    test('does not count a turn that moved them apart', () {
      const quarrel = JudgeReply(move: 'colder', shared: true);
      expect(
        judged(start, quarrel).map((p) => p['reason']),
        isNot(contains(bondReason)),
      );
    });

    test('is read from the judge, and asked only about the two', () {
      expect(JudgeReply.read('{"shared": "yes"}')!.shared, isTrue);
      expect(JudgeReply.read('{"shared": "no"}')!.shared, isFalse);
      String asked(String? npc) => judgeMessages(
        playerInput: 'Hello.',
        narration: 'The roof falls.',
        playerName: 'Ari',
        beat: 'They escape.',
        npcName: npc,
      ).first.content;
      expect(asked('Edrin'), contains('"shared"'));
      expect(asked(null), isNot(contains('"shared"')));
    });

    test('its mark is kept by the history cap', () {
      var state = turned(start, judged(start, saved));
      for (var i = 0; i < maxUpdateHistory + 5; i++) {
        state = turned(state, scoreOf(score(state)));
      }
      expect(bondFloor(state, 'Ari'), isNotNull);
    });
  });

  test('only slow and quick add a line to the prompt', () {
    String system(String pace) => loadCampaignContext(
      campaign: Campaign.validate({
        'id': 'c',
        'title': 'Ash Coast',
        'user_character_id': 'u',
        'primary_npc_id': 'n',
      }),
      user: Character.validate({'id': 'u', 'name': 'Ari', 'role': 'user'}),
      npc: Character.validate({'id': 'n', 'name': 'Edrin', 'role': 'npc'}),
      sx5Instructions: 'SX-5',
      relationship: true,
      relationshipPace: pace,
    ).turnPrompt('hello').messages.first.content;

    final steady = system(RelationshipPace.steady);
    for (final pace in [RelationshipPace.slow, RelationshipPace.quick]) {
      final line = RelationshipPace.instructions(pace);
      expect(system(pace), contains(line));
      expect(steady, isNot(contains(line)));
    }
    expect(RelationshipPace.instructions(RelationshipPace.steady), isEmpty);
  });

  test('only a beat that needs a strain is told it is an offer (#1306)', () {
    String prompt(
      String? direction, {
      bool relationship = true,
    }) => loadCampaignContext(
      campaign: Campaign.validate({
        'id': 'c',
        'title': 'Ash Coast',
        'user_character_id': 'u',
        'primary_npc_id': 'n',
      }),
      user: Character.validate({'id': 'u', 'name': 'Ari', 'role': 'user'}),
      npc: Character.validate({'id': 'n', 'name': 'Edrin', 'role': 'npc'}),
      sx5Instructions: 'SX-5',
      relationship: relationship,
      beatProgress: true,
      beat: Beat.validate({
        'title': 'A beat',
        'objective': 'Something changes.',
        'status': BeatStatus.active,
        'relationship_direction': direction,
      }),
    ).turnPrompt('hello').messages.map((message) => message.content).join('\n');

    final line = strainBeatInstructions('Edrin');
    expect(prompt(BeatDirection.colder), contains(line));
    for (final other in [BeatDirection.warmer, BeatDirection.either, null]) {
      expect(prompt(other), isNot(contains(line)), reason: '$other');
    }
    expect(
      prompt(BeatDirection.colder, relationship: false),
      isNot(contains(line)),
    );
  });

  test('a strain is held between two who are not at odds (#1453)', () {
    bool held(String? direction, double? score, {bool opened = false}) =>
        holdsStrain(direction: direction, score: score, opened: opened);

    for (final score in [null, 0.0, 0.05, 0.3, 0.9, -0.1]) {
      expect(held(BeatDirection.colder, score), isTrue, reason: '$score');
      expect(held(BeatDirection.colder, score, opened: true), isFalse);
      for (final other in [BeatDirection.warmer, BeatDirection.either, null]) {
        expect(held(other, score), isFalse, reason: '$other');
      }
    }
    // Wary and hostile: it is already there.
    expect(held(BeatDirection.colder, -0.2), isFalse);
    expect(held(BeatDirection.colder, -0.7), isFalse);
  });

  test('the judge says who opened a strain, else the score does (#1453)', () {
    for (final cooled in [true, false]) {
      bool opens(String? strain) =>
          opensStrain(JudgeReply(strain: strain), movedColder: cooled);
      expect(opens(strainByPlayer), isTrue);
      expect(opens(strainByCharacter), isTrue);
      expect(opens(strainByNobody), isFalse);
      expect(opens(null), cooled);
      expect(opensStrain(null, movedColder: cooled), cooled);
    }
  });

  testWidgets('the play settings offer it in a relationship campaign only', (
    tester,
  ) async {
    final database = MemoryDatabase();
    final campaigns = LocalCampaignStore.fromDatabase(database);
    final ids = <String, String>{};
    for (final type in [CampaignType.relationship, CampaignType.adventure]) {
      final id = ids[type] = (await campaigns.createCampaign(
        title: type,
        premise: '',
        userCharacterId: 'u',
        primaryNpcId: 'n',
        campaignType: type,
      )).id;
      await tester.pumpWidget(
        MaterialApp(
          home: CampaignSettingsSheet(
            key: ValueKey(id),
            services: CampaignSettingsServices(
              campaignId: id,
              advanced: true,
              relationshipPace: RelationshipPaceService(database),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Relationship pace'),
        type == CampaignType.relationship ? findsOneWidget : findsNothing,
        reason: type,
      );
    }

    await tester.pumpWidget(
      MaterialApp(
        home: CampaignSettingsSheet(
          key: const ValueKey('again'),
          services: CampaignSettingsServices(
            campaignId: ids[CampaignType.relationship]!,
            advanced: true,
            relationshipPace: RelationshipPaceService(database),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Relationship pace'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('relationship-pace-slow')));
    await tester.pumpAndSettle();
    // Closed and opened again, it shows what was saved.
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.text('Relationship pace').first);
      await tester.pumpAndSettle();
    }
    expect(
      tester
          .widget<ListTile>(find.byKey(const Key('relationship-pace-slow')))
          .selected,
      isTrue,
    );

    expect(
      await RelationshipPaceService(database)
          .load(ids[CampaignType.relationship]!),
      RelationshipPace.slow,
    );
  });

  test(
    'is saved for a relationship campaign and travels in a bundle',
    () async {
      final database = MemoryDatabase();
      final campaigns = LocalCampaignStore.fromDatabase(database);
      await database.put('characters', 'u', {
        'id': 'u',
        'name': 'Ari',
        'role': 'user',
      });
      await database.put('characters', 'n', {
        'id': 'n',
        'name': 'Edrin',
        'role': 'npc',
      });
      Future<String> create(String type) async =>
          (await campaigns.createCampaign(
            title: 'Ash Coast',
            premise: '',
            userCharacterId: 'u',
            primaryNpcId: 'n',
            campaignType: type,
          )).id;
      final id = await create(CampaignType.relationship);
      final service = RelationshipPaceService(database);

      expect(await service.load(id), RelationshipPace.steady);
      expect(await service.load(await create(CampaignType.adventure)), isNull);
      await service.set(id, RelationshipPace.slow);
      expect(await service.load(id), RelationshipPace.slow);

      final porter = CampaignPorter(database);
      final read = CampaignBundle.decode(await porter.export([id]));
      expect(
        campaignRelationshipPace(read.campaigns.single.campaign),
        RelationshipPace.slow,
      );

      await service.set(id, RelationshipPace.steady);
      expect(
        (await database.get('campaigns', id))!.containsKey(relationshipPaceKey),
        isFalse,
      );
    },
  );
}
