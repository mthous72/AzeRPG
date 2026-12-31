// Hit points and conditions in play (#239): a direct turn's proposals hurt,
// heal or change the condition of a character, the engine checks and
// applies them with an audit record, the state is kept per campaign, and
// the play screen shows it when it matters.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/services/campaigns/campaign_cards.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/device_turn_engine.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/offline_turn_provider.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'engine/srd_support.dart' as srd;
import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/sse.dart';
import 'support/message_text.dart';
import 'support/engine_rolls.dart';
import 'support/diagnostics.dart';

const campaignId = 'c';
const userId = 'user-c';
const npcId = 'npc-c';

Map<String, dynamic> change(
  String character,
  String type, {
  int? amount,
  String? severity,
  String? condition,
  String reason = 'The blade bit.',
}) => {
  'type': 'mechanical_change',
  'updates': {
    'character': character,
    'change': type,
    'amount': ?amount,
    'severity': ?severity,
    'condition': ?condition,
  },
  'reason': reason,
};

String reply(String narration, [List<Object?> proposals = const []]) =>
    jsonEncode({'narration': narration, 'proposals': proposals});

MechanicalState hp(
  int current,
  int maximum, {
  List<String> conditions = const [],
}) => MechanicalState.validate({
  'hit_points_current': current,
  'hit_points_maximum': maximum,
  'conditions': conditions,
});

Turn turnWith(List<Map<String, dynamic>> proposals) => Turn.validate({
  'campaign_id': campaignId,
  'player_input': 'fight',
  'narration': 'Steel rings.',
  'proposed_updates': proposals,
});

void main() {
  group('engine', () {
    Map<String, MechanicalCharacter> characters({
      MechanicalState? player,
      MechanicalState? npc,
    }) => {
      MechanicalTarget.player: MechanicalCharacter(
        characterId: userId,
        name: 'Ari',
        state: player ?? hp(10, 10),
      ),
      MechanicalTarget.npc: MechanicalCharacter(
        characterId: npcId,
        name: 'Edrin',
        state: npc ?? MechanicalState.validate(const {}),
      ),
    };

    MechanicalResult apply(
      List<Map<String, dynamic>> proposals, {
      MechanicalState? player,
      MechanicalState? npc,
    }) => applyMechanicalProposals(
      turnWith(proposals),
      characters(player: player, npc: npc),
    );

    test('damage and healing change hit points, with an audit record', () {
      final played = turnWith([
        change('player', 'damage', amount: 4),
        change('player', 'healing', amount: 1, reason: 'A quick bandage.'),
      ]);

      final result = applyMechanicalProposals(played, characters());

      final state = result.characters['player']!.state;
      expect(state.hitPointsCurrent, 7);
      expect(result.changed, {'player'});
      expect(result.appliedIds, [
        for (final proposal in played.proposedUpdates) proposal.id,
      ]);
      expect(result.rejected, isEmpty);
      expect(
        [for (final outcome in result.outcomes) outcome.summary],
        [
          'Ari takes 4 damage (6/10 hit points).',
          'Ari recovers 1 hit points (7/10).',
        ],
      );
      final audit = state.json['audit_history'] as List;
      expect(audit, hasLength(2));
      expect((audit.first as Map)['change_type'], 'damage');
      expect((audit.first as Map)['previous_value'], 10);
      expect((audit.first as Map)['resulting_value'], 6);
      expect((audit.first as Map)['source'], 'llm');
      expect((audit.first as Map)['reason'], 'The blade bit.');
      expect((audit.last as Map)['reason'], 'A quick bandage.');
    });

    test('hit points stay between 0 and the maximum', () {
      final down = apply([change('player', 'damage', amount: 50)]);
      expect(down.characters['player']!.state.hitPointsCurrent, 0);
      // 40 left over after 0 is at least 10, the maximum: massive damage
      // kills (#568).
      expect(down.outcomes.single.summary, 'Ari takes 50 damage and dies.');
      expect(down.characters['player']!.state.conditions, [
        'unconscious',
        'dead',
      ]);

      final healed = apply([
        change('player', 'healing', amount: 50),
      ], player: hp(3, 10));
      expect(healed.characters['player']!.state.hitPointsCurrent, 10);
      expect(
        healed.outcomes.single.summary,
        'Ari recovers 7 hit points (10/10).',
      );
    });

    test('falling to 0 hit points adds unconscious (#567)', () {
      final down = apply([
        change('player', 'damage', amount: 12),
        change('player', 'condition_added', condition: 'Unconscious'),
        change('npc', 'damage', amount: 9),
      ], npc: hp(4, 8));

      final ari = down.characters['player']!.state;
      expect(ari.hitPointsCurrent, 0);
      // The model's own "unconscious" for the fall is the same condition.
      expect(ari.conditions, ['unconscious']);
      expect(down.appliedIds, hasLength(2));
      final added = (ari.json['audit_history'] as List).last as Map;
      expect(added['change_type'], 'condition_added');
      expect(added['condition'], 'unconscious');
      expect(added['source'], engineMechanicalSource);
      expect(down.characters['npc']!.state.conditions, ['unconscious']);
      expect(
        [for (final outcome in down.outcomes) outcome.summary],
        [
          // The player character is dying (#568); an NPC is not.
          'Ari takes 12 damage and falls unconscious (0/10 hit points), dying.',
          'Edrin takes 9 damage and falls unconscious (0/8 hit points).',
        ],
      );
    });

    test('healing from 0 removes unconscious, whoever added it (#567)', () {
      final woke = apply([
        change('player', 'healing', amount: 3),
        change('player', 'condition_removed', condition: 'unconscious'),
      ], player: hp(0, 10, conditions: ['Unconscious', 'poisoned']));

      final ari = woke.characters['player']!.state;
      expect(ari.hitPointsCurrent, 3);
      expect(ari.conditions, ['poisoned']);
      expect(woke.appliedIds, hasLength(1));
      expect(woke.missingConditions, isEmpty);
      final removed = (ari.json['audit_history'] as List).last as Map;
      expect(removed['change_type'], 'condition_removed');
      expect(removed['source'], engineMechanicalSource);
      expect(
        woke.outcomes.single.summary,
        'Ari recovers 3 hit points (3/10) and is no longer unconscious.',
      );
    });

    test('unconscious is left alone above 0 hit points (#567)', () {
      final result = apply([
        change('player', 'damage', amount: 2),
        change('player', 'healing', amount: 1),
      ], player: hp(5, 10, conditions: ['unconscious']));

      expect(result.characters['player']!.state.conditions, ['unconscious']);
    });

    test('a change that changes nothing is neither applied nor refused', () {
      for (final (proposal, player) in [
        (change('player', 'healing', amount: 3), hp(10, 10)),
        (change('player', 'damage', amount: 3), hp(0, 10)),
        (
          change('player', 'condition_added', condition: 'Poisoned'),
          hp(10, 10, conditions: ['poisoned']),
        ),
        (change('player', 'condition_removed', condition: 'prone'), hp(10, 10)),
      ]) {
        final result = apply([proposal], player: player);
        expect(result.appliedIds, isEmpty);
        expect(result.rejected, isEmpty);
        expect(result.changed, isEmpty);
        expect(result.characters['player']!.state.json, player.json);
      }
    });

    test('conditions are added and removed without regard to case', () {
      final added = apply([
        change('npc', 'condition_added', condition: '  Frightened '),
      ]);
      expect(added.characters['npc']!.state.conditions, ['frightened']);
      expect(added.outcomes.single.summary, 'Edrin is now frightened.');
      expect(added.changed, {'npc'});

      final removed = apply([
        change('player', 'condition_removed', condition: 'POISONED'),
      ], player: hp(10, 10, conditions: ['Poisoned']));
      expect(removed.characters['player']!.state.conditions, isEmpty);
      expect(removed.outcomes.single.summary, 'Ari is no longer Poisoned.');
    });

    test('a proposal the engine refuses is left out, and the rest apply', () {
      final proposals = <Map<String, dynamic>>[
        change('wizard', 'damage', amount: 2),
        change('player', 'stabbed', amount: 2),
        change('player', 'damage'),
        change('player', 'damage', amount: 0),
        change('player', 'damage', amount: -3),
        change('player', 'damage', amount: 1001),
        {...change('player', 'damage', amount: 2)}
          ..['updates'] = {
            'character': 'player',
            'change': 'damage',
            'amount': 2,
            'hit_points_current': 99,
          },
        change('player', 'damage', amount: 2, condition: 'x'),
        change('player', 'condition_added'),
        change('player', 'condition_added', condition: '   '),
        change('player', 'condition_added', condition: 'x' * 101),
        change('player', 'condition_added', condition: 'blind', amount: 1),
        // The NPC has no hit points recorded.
        change('npc', 'damage', amount: 2),
        change('npc', 'healing', amount: 2),
        change('player', 'damage', amount: 2),
      ];

      final result = apply(proposals);

      expect(result.rejected, hasLength(proposals.length - 1));
      for (final rejected in result.rejected) {
        expect(rejected.problem, isNotEmpty);
      }
      expect(result.appliedIds, hasLength(1));
      expect(result.characters['player']!.state.hitPointsCurrent, 8);
      expect(
        result.characters['npc']!.state.json,
        MechanicalState.validate(const {}).json,
      );
    });

    test('a turn applies at most a few changes', () {
      final result = apply([
        for (var i = 0; i < maxMechanicalChanges + 2; i++)
          change('player', 'damage', amount: 1),
      ]);

      expect(result.appliedIds, hasLength(maxMechanicalChanges));
      expect(result.rejected, hasLength(2));
      expect(
        result.characters['player']!.state.hitPointsCurrent,
        10 - maxMechanicalChanges,
      );
    });

    test('other proposals are ignored', () {
      final result = apply([
        {
          'type': 'npc_state',
          'updates': {
            'goals': ['Wait'],
          },
        },
      ]);

      expect(result.appliedIds, isEmpty);
      expect(result.rejected, isEmpty);
    });

    test('the instructions give each character\'s state and the format', () {
      final text = mechanicsInstructions(
        player: MechanicalCharacter(
          characterId: userId,
          name: 'Ari',
          state: hp(6, 10, conditions: ['poisoned']),
        ),
        npc: MechanicalCharacter(
          characterId: npcId,
          name: 'Edrin',
          state: MechanicalState.validate(const {}),
        ),
      );

      expect(
        text,
        contains('- Ari (the player character): 6 of 10 hit points; poisoned'),
      );
      expect(
        text,
        contains('- Edrin (the NPC): no hit points recorded; no conditions'),
      );
      expect(text, contains('"type": "mechanical_change"'));
      for (final type in MechanicalChangeType.values) {
        expect(text, contains('"$type"'));
      }
    });

    test('a character sheet adds an identity to the line (#406)', () {
      final player = MechanicalCharacter(
        characterId: userId,
        name: 'Ari',
        state: hp(6, 10),
        identity: 'level 3 elf wizard (Evoker)',
      );
      final npc = MechanicalCharacter(
        characterId: npcId,
        name: 'Edrin',
        state: MechanicalState.validate(const {}),
      );
      final text = mechanicsInstructions(player: player, npc: npc);
      expect(
        text,
        contains(
          '- Ari (the player character): level 3 elf wizard '
          '(Evoker); 6 of 10 hit points; no conditions\n',
        ),
      );
      // Without an identity, the line is as it always was.
      final plain = mechanicsInstructions(
        player: MechanicalCharacter(
          characterId: userId,
          name: 'Ari',
          state: hp(6, 10),
        ),
        npc: npc,
      );
      expect(
        plain,
        contains(
          '- Ari (the player character): '
          '6 of 10 hit points; no conditions\n',
        ),
      );
      expect(player.withState(hp(5, 10)).identity, player.identity);
    });
  });

  group('campaign state (#515)', () {
    MechanicalState sheet({int current = 12, int maximum = 12}) =>
        MechanicalState.validate({
          'hit_points_current': current,
          'hit_points_maximum': maximum,
          'armor_class': 15,
          'level': 4,
          'proficiency_bonus': 3,
          'ability_scores': {
            'strength': 10,
            'dexterity': 16,
            'constitution': 12,
            'intelligence': 10,
            'wisdom': 10,
            'charisma': 10,
          },
          'inventory': ['rope'],
          'resources': {'slots': 3},
        });

    MechanicalState story() => const MechanicalStateEngine().addCondition(
      MechanicalState.validate({
        'hit_points_current': 7,
        'hit_points_maximum': 12,
        'armor_class': 12,
        'level': 3,
        'proficiency_bonus': 2,
        'inventory': ['torch'],
        'resources': {'slots': 1},
        'resources_spent': {'slots': 2},
      }),
      'poisoned',
      source: 'test',
      reason: 'A dart.',
    );

    test('without a story it is the card; without a card, the story', () {
      expect(campaignMechanicalState(card: sheet()).json, sheet().json);
      final stored = story();
      expect(campaignMechanicalState(story: stored).json, stored.json);
      expect(
        campaignMechanicalState().json,
        MechanicalState.validate(const <String, dynamic>{}).json,
      );
    });

    test(
      'the story keeps HP, conditions, audit, inventory and what was spent',
      () {
        final state = campaignMechanicalState(card: sheet(), story: story());
        expect(state.hitPointsCurrent, 7);
        expect(state.conditions, ['poisoned']);
        expect(state.auditHistory, hasLength(1));
        expect(state.inventory, ['torch']);
        // The card's maximums, less what the story spent (#569).
        expect(state.resources, {'slots': 3});
        expect(state.resourcesSpent, {'slots': 2});
        expect(state.remainingResources, {'slots': 1});
      },
    );

    test('the story keeps attunement, charges and the revival penalty', () {
      final state = campaignMechanicalState(
        card: sheet(),
        story: story().copyWith({
          'attuned': ['ring of protection'],
          'charges_spent': {'wand of magic missiles': 2},
          'revival_penalty': 4,
        }),
      );
      expect(state.attuned, ['ring of protection']);
      expect(state.chargesSpent, {'wand of magic missiles': 2});
      expect(state.revivalPenalty, 4);
    });

    test('the card gives the sheet values', () {
      final state = campaignMechanicalState(
        card: sheet(maximum: 18),
        story: story(),
      );
      expect(state.hitPointsMaximum, 18);
      expect(state.armorClass, 15);
      expect(state.level, 4);
      expect(state.proficiencyBonus, 3);
      expect(state.abilityScores!.dexterity, 16);
    });

    test('current HP above a lowered maximum is clamped and validates', () {
      final state = campaignMechanicalState(
        card: sheet(current: 5, maximum: 5),
        story: story(),
      );
      expect(state.hitPointsCurrent, 5);
      expect(state.hitPointsMaximum, 5);
      expect(MechanicalState.validate(state.json).hitPointsCurrent, 5);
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
      // Ari's card records her hit points and ability scores.
      await database.put('characters', userId, {
        ...(await database.get('characters', userId))!,
        'mechanical': {
          'hit_points_current': 12,
          'hit_points_maximum': 12,
          'ability_scores': {
            'strength': 10,
            'dexterity': 16,
            'constitution': 12,
            'intelligence': 10,
            'wisdom': 10,
            'charisma': 10,
          },
        },
      });
    });

    DirectTurnProvider direct(List<String> replies, {bool checks = false}) {
      var next = 0;
      return DirectTurnProvider(
        store: store,
        sx5: Sx5Loader(sourceUrl: ''),
        narrativeChecks: checks,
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

    test('names a sheet character in the mechanics block (#406)', () async {
      await database.put('characters', userId, {
        ...(await database.get('characters', userId))!,
        'extensions': {
          characterSheetKey: srd.sheetJson(
            cls: 'wizard',
            subclass: 'evoker',
            level: 3,
            species: 'elf',
            background: 'sage',
            base: [8, 13, 14, 15, 12, 10],
            bonuses: {'intelligence': 2, 'wisdom': 1},
            skills: [
              'arcana',
              'history',
              'investigation',
              'medicine',
              'perception',
            ],
          ),
        },
      });
      await play(direct([reply('You wait.')]), 'wait');

      expect(
        system(0),
        contains(
          '- Ari (the player character): level 3 elf wizard '
          '(Evoker); 12 of 12 hit points; no conditions',
        ),
      );
    });

    test('tells the model the state, starting from the card', () async {
      await play(direct([reply('You wait.')]), 'wait');

      expect(system(0), contains(engineInstructions));
      expect(
        system(0),
        contains(
          '- Ari (the player character): 12 of 12 hit points; no conditions',
        ),
      );
      expect(
        system(0),
        contains('- Edrin (the NPC): no hit points recorded; no conditions'),
      );
      // The campaign's own copy is made only when something changes.
      expect(await state.mechanicalState(campaignId, userId), isNull);
    });

    test('applies the changes in the turn and says what they were', () async {
      final provider = direct([
        reply('The blade bites and the smoke stings.', [
          change('player', 'damage', severity: 'minor'),
          change('player', 'condition_added', condition: 'poisoned'),
          change('npc', 'condition_added', condition: 'frightened'),
        ]),
      ]);

      final (outcomes, trace) = await play(provider, 'charge');
      final hurt = harmOf('t1');

      expect(outcomes, [
        'Ari takes $hurt damage (${12 - hurt}/12 hit points).',
        'Ari is now poisoned.',
        'Edrin is now frightened.',
      ]);
      expect(trace.mechanicalApplied, 3);
      expect(trace.mechanicalRejected, 0);
      final ari = (await state.mechanicalState(campaignId, userId))!;
      expect(ari.hitPointsCurrent, 12 - hurt);
      expect(ari.conditions, ['poisoned']);
      expect(ari.abilityScores!.dexterity, 16);
      expect(ari.json['audit_history'], hasLength(2));
      expect((await state.mechanicalState(campaignId, npcId))!.conditions, [
        'frightened',
      ]);
      final turn = database.tables['turns']!.values.single;
      expect(turn['applied_update_ids'], hasLength(3));
      // The card itself is not changed.
      expect(
        ((await database.get('characters', userId))!['mechanical']
            as Map)['hit_points_current'],
        12,
      );

      expect(await provider.loadStatus(campaignId), [
        'Ari: ${12 - hurt}/12 hit points · poisoned',
        'Edrin: frightened',
      ]);
    });

    test('the next turn is told the new state', () async {
      final provider = direct([
        reply('Ouch.', [change('player', 'damage', severity: 'minor')]),
        reply('You rest.'),
      ]);

      await play(provider, 'charge');
      await play(provider, 'rest', turnId: 't2');

      expect(
        system(1),
        contains(
          '- Ari (the player character): ${12 - harmOf('t1')} of 12 hit points',
        ),
      );
    });

    test('a refused change is left out and the turn is saved', () async {
      final (outcomes, trace) = await play(
        direct([
          reply('Edrin staggers.', [
            change('npc', 'damage', severity: 'minor'),
            change('player', 'damage', severity: 'minor'),
          ]),
        ]),
        'push him',
      );

      final hurt = harmOf('t1', index: 1);
      expect(outcomes, [
        'Ari takes $hurt damage (${12 - hurt}/12 hit points).',
      ]);
      expect(trace.mechanicalRejected, 1);
      expect(database.tables['turns'], hasLength(1));
      expect(await state.mechanicalState(campaignId, npcId), isNull);
    });

    test('nothing is saved when the turn cannot be saved', () async {
      database.failNextChanges = true;

      await expectLater(
        play(
          direct([
            reply('Ouch.', [change('player', 'damage', severity: 'minor')]),
          ]),
          'charge',
        ),
        throwsA(anything),
      );

      expect(await state.mechanicalState(campaignId, userId), isNull);
    });

    test(
      'a restore puts hit points back where the kept turn left them',
      () async {
        final provider = direct([
          reply('Ouch.', [change('player', 'damage', severity: 'minor')]),
          reply('Ouch again.', [change('player', 'damage', severity: 'minor')]),
        ]);
        await play(provider, 'one');
        await play(provider, 'two', turnId: 't2');
        expect(
          (await state.mechanicalState(campaignId, userId))!.hitPointsCurrent,
          12 - harmOf('t1') - harmOf('t2'),
        );

        await database.restoreCampaignTo(campaignId, 1);

        expect(
          (await state.mechanicalState(campaignId, userId))!.hitPointsCurrent,
          12 - harmOf('t1'),
        );
      },
    );

    test('checks use the ability scores on the card', () async {
      final (outcomes, _) = await play(
        direct([
          '{"check": {"kind": "skill", "ability": "dexterity", '
              '"skill": "stealth", "difficulty": "moderate"}}',
          reply('You slip by.'),
        ], checks: true),
        'slip past',
      );

      expect(outcomes.first, contains('ability +3'));
    });

    test(
      'an offline turn changes nothing, and the status shows the card',
      () async {
        await state.saveMechanicalState(
          campaignId,
          userId,
          hp(4, 12, conditions: ['prone']),
        );
        final provider = OfflineTurnProvider(store: store);

        await play(provider, 'stand up');

        expect(
          (await state.mechanicalState(campaignId, userId))!.hitPointsCurrent,
          4,
        );
        expect(await provider.loadStatus(campaignId), [
          'Ari: 4/12 hit points · prone',
        ]);
      },
    );

    group('an edited campaign copy (#515)', () {
      Future<void> edit(Map<String, dynamic> mechanical) async {
        final cards = CampaignCards(database);
        final card = await cards.editable(campaignId, userId);
        await cards.save(campaignId, userId, {
          ...card,
          'mechanical': {...card['mechanical'] as Map, ...mechanical},
        }, expectedRole: 'user');
      }

      DirectTurnProvider hurting(String second) => direct([
        reply('Ouch.', [
          change('player', 'damage', severity: 'minor'),
          change('player', 'condition_added', condition: 'poisoned'),
        ]),
        second,
      ]);

      test(
        'a new maximum and level reach the next turn, HP and conditions kept',
        () async {
          final library = jsonEncode(await database.get('characters', userId));
          final provider = hurting(reply('You rest.'));
          await play(provider, 'charge');

          await edit({'hit_points_maximum': 18, 'level': 4});
          await play(provider, 'rest', turnId: 't2');

          expect(system(1), contains('${12 - harmOf('t1')} of 18 hit points'));
          expect(system(1), contains('poisoned'));
          final ari = (await state.mechanicalState(campaignId, userId))!;
          expect(ari.hitPointsCurrent, 12 - harmOf('t1'));
          expect(ari.conditions, ['poisoned']);
          expect(jsonEncode(await database.get('characters', userId)), library);
        },
      );

      test('a lower maximum clamps current hit points', () async {
        final library = jsonEncode(await database.get('characters', userId));
        final provider = hurting(reply('You rest.'));
        await play(provider, 'charge');

        await edit({'hit_points_maximum': 5});
        await play(provider, 'rest', turnId: 't2');

        expect(system(1), contains('5 of 5 hit points'));
        expect(jsonEncode(await database.get('characters', userId)), library);
      });

      test('a restore after the edit puts HP back and keeps the maximum', () async {
        final library = jsonEncode(await database.get('characters', userId));
        final provider = hurting(
          reply('Ouch again.', [change('player', 'damage', severity: 'minor')]),
        );
        await play(provider, 'charge');
        await edit({'hit_points_maximum': 18, 'level': 4});
        await play(provider, 'again', turnId: 't2');
        expect(
          await provider.loadStatus(campaignId),
          contains(
            'Ari: ${12 - harmOf('t1') - harmOf('t2', level: 4)}/18 hit points · poisoned',
          ),
        );

        await database.restoreCampaignTo(campaignId, 1);

        expect(
          await provider.loadStatus(campaignId),
          contains('Ari: ${12 - harmOf('t1')}/18 hit points · poisoned'),
        );
        expect(jsonEncode(await database.get('characters', userId)), library);
      });
    });

    test('the status shows only what matters', () async {
      final engine = DeviceTurnEngine(store);
      expect(await engine.status(campaignId), isEmpty);

      await state.saveMechanicalState(campaignId, npcId, hp(5, 5));
      expect(await engine.status(campaignId), isEmpty);

      await database.put('characters', userId, {
        ...(await database.get('characters', userId))!,
        'mechanical': {'hit_points_current': 'lots'},
      });
      expect(
        await engine.status(campaignId),
        isEmpty,
        reason: 'a card that cannot be read counts as none',
      );
      expect(await engine.status('no-such-campaign'), isEmpty);
    });
  });

  group('conversation screen', () {
    testWidgets('shows each status line, and none when there are none', (
      tester,
    ) async {
      final provider = FakeTurnProvider()
        ..status = ['Ari: 7/12 hit points · poisoned', 'Edrin: frightened'];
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

      expect(find.text('Ari: 7/12 hit points · poisoned'), findsOneWidget);
      expect(find.text('Edrin: frightened'), findsOneWidget);

      provider.status = const [];
      await reloadCampaign(tester);
      expect(find.textContaining('hit points'), findsNothing);
    });
  });
}
