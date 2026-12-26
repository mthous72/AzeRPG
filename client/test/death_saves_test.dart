// Death saves (#568): a dying player character rolls a death save at the
// start of each turn in a D&D 5e campaign; three successes stabilize them,
// three failures kill them and the model is told. Healing, or someone
// stabilizing them, ends the saves. Story campaigns are unchanged.
//
// The dice are seeded by the turn ID (`deathSaveSeed`): turn-33 rolls 1,
// turn-2 rolls 5, t3 rolls 13, turn-13 rolls 12 and turn-4 rolls 20.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/campaigns/campaign_characters_service.dart';
import 'package:azerpg_client/services/campaigns/play_sheet.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/message_text.dart';
import 'support/sse.dart';

const campaignId = 'c';
const userId = 'user-c';
const npcId = 'npc-c';

Map<String, dynamic> change(
  String character,
  String type, {
  int? amount,
  String? condition,
}) => {
  'type': 'mechanical_change',
  'updates': {
    'character': character,
    'change': type,
    'amount': ?amount,
    'condition': ?condition,
  },
  'reason': 'The story says so.',
};

String reply(String narration, [List<Object?> proposals = const []]) =>
    jsonEncode({'narration': narration, 'proposals': proposals});

/// A character dying at 0 of [maximum] hit points with [successes] and
/// [failures], or with [conditions] in place of dying.
MechanicalState dying({
  int successes = 0,
  int failures = 0,
  int maximum = 12,
  List<String>? conditions,
}) => MechanicalState.validate({
  'hit_points_current': 0,
  'hit_points_maximum': maximum,
  'conditions': conditions ?? ['unconscious'],
  if (conditions == null) ...{
    'death_save_successes': successes,
    'death_save_failures': failures,
  },
});

MechanicalState hp(int current, int maximum) => MechanicalState.validate({
  'hit_points_current': current,
  'hit_points_maximum': maximum,
});

Turn turnWith(List<Map<String, dynamic>> proposals) => Turn.validate({
  'campaign_id': campaignId,
  'player_input': 'wait',
  'narration': 'Time passes.',
  'proposed_updates': proposals,
});

MechanicalResult apply(
  List<Map<String, dynamic>> proposals, {
  required MechanicalState player,
  MechanicalState? npc,
}) => applyMechanicalProposals(turnWith(proposals), {
  MechanicalTarget.player: MechanicalCharacter(
    characterId: userId,
    name: 'Ari',
    state: player,
  ),
  MechanicalTarget.npc: MechanicalCharacter(
    characterId: npcId,
    name: 'Edrin',
    state: npc ?? hp(8, 8),
  ),
});

void main() {
  group('a death save', () {
    DeathSaveRoll roll(String turnId, MechanicalState state) =>
        rollDeathSave('Ari', state, seed: deathSaveSeed(turnId))!;

    test('of 10 or more is a success', () {
      final save = roll('turn-13', dying(successes: 1, failures: 2));
      expect(save.die, 12);
      expect(save.outcome, DeathSaveOutcome.success);
      expect(
        (save.state.deathSaveSuccesses, save.state.deathSaveFailures),
        (2, 2),
      );
      expect(
        save.summary,
        'Death save: 12, a success (2 successes, 2 failures).',
      );
    });

    test('under 10 is a failure', () {
      final save = roll('turn-2', dying());
      expect(save.die, 5);
      expect(save.outcome, DeathSaveOutcome.failure);
      expect(save.state.deathSaveFailures, 1);
      expect(save.instruction, contains('cannot act this turn'));
    });

    test('of 1 is two failures', () {
      final save = roll('turn-33', dying());
      expect(save.die, 1);
      expect(save.outcome, DeathSaveOutcome.twoFailures);
      expect(save.state.deathSaveFailures, 2);
    });

    test('of 20 restores 1 hit point and wakes the character', () {
      final save = roll('turn-4', dying(failures: 2));
      expect(save.die, 20);
      expect(save.outcome, DeathSaveOutcome.revived);
      expect(save.state.hitPointsCurrent, 1);
      expect(save.state.conditions, isEmpty);
      expect(save.state.deathSaveFailures, isNull);
      expect(
        save.summary,
        'Death save: 20! Ari regains 1 hit point and wakes.',
      );
    });

    test('three successes make the character stable', () {
      final save = roll('turn-13', dying(successes: 2));
      expect(save.outcome, DeathSaveOutcome.stable);
      expect(save.state.conditions, ['unconscious', 'stable']);
      expect(save.state.deathSaveSuccesses, isNull);
      expect(save.instruction, contains('no longer dying'));
    });

    test('three failures kill, and the model is told', () {
      final save = roll('turn-2', dying(failures: 2));
      expect(save.outcome, DeathSaveOutcome.dead);
      expect(save.state.conditions, ['unconscious', 'dead']);
      expect(save.summary, 'Death save: 5, a third failure: Ari has died.');
      expect(save.instruction, contains('Ari has died. Narrate their death.'));
      final died = (save.state.json['audit_history'] as List).last as Map;
      expect(died['condition'], 'dead');
      expect(died['source'], engineMechanicalSource);
    });

    test('a two-failure 1 at two failures kills, too', () {
      expect(
        roll('turn-33', dying(failures: 2)).outcome,
        DeathSaveOutcome.dead,
      );
    });

    test('the same turn rolls the same die', () {
      expect(roll('turn-2', dying()).die, roll('turn-2', dying()).die);
    });

    test('is not rolled for a character who is not dying', () {
      for (final state in [
        hp(5, 12),
        dying(conditions: ['unconscious', 'stable']),
        dying(conditions: ['unconscious', 'dead']),
        // At 0 but awake, as a card can set.
        dying(conditions: const []),
      ]) {
        expect(rollDeathSave('Ari', state, seed: 1), isNull);
      }
    });

    test('a state that is not dying keeps no death save fields', () {
      expect(hp(5, 12).json.keys, isNot(contains('death_save_failures')));
      final cleared = clearDeathSaves(dying(failures: 1));
      expect(cleared.json.keys, isNot(contains('death_save_failures')));
    });
  });

  group('mechanical proposals', () {
    test('a fall starts the player character\'s saves, not an NPC\'s', () {
      final result = apply([
        change('player', 'damage', amount: 7),
        change('npc', 'damage', amount: 8),
      ], player: hp(5, 12));

      final ari = result.characters['player']!.state;
      expect((ari.deathSaveSuccesses, ari.deathSaveFailures), (0, 0));
      expect(result.characters['npc']!.state.deathSaveFailures, isNull);
      expect(result.outcomes.first.summary, endsWith(', dying.'));
    });

    test('massive damage kills outright', () {
      final result = apply([
        change('player', 'damage', amount: 17),
      ], player: hp(5, 12));
      final ari = result.characters['player']!.state;
      expect(ari.conditions, ['unconscious', 'dead']);
      expect(result.outcomes.single.summary, 'Ari takes 17 damage and dies.');
    });

    test('damage while dying is a failed save, and the third kills', () {
      final once = apply([
        change('player', 'damage', amount: 2),
      ], player: dying(failures: 1));
      expect(once.characters['player']!.state.deathSaveFailures, 2);
      expect(
        once.outcomes.single.summary,
        'Ari takes 2 damage while dying: a failed death save (2 failures).',
      );

      final twice = apply([
        change('player', 'damage', amount: 2),
        change('player', 'damage', amount: 2),
      ], player: dying(failures: 1));
      expect(twice.characters['player']!.state.conditions, [
        'unconscious',
        'dead',
      ]);
      expect(twice.outcomes.last.summary, 'Ari takes 2 damage and dies.');
    });

    test('damage to a stable character makes them dying again', () {
      final result = apply([
        change('player', 'damage', amount: 3),
      ], player: dying(conditions: ['unconscious', 'stable']));
      final ari = result.characters['player']!.state;
      expect(ari.conditions, ['unconscious']);
      expect((ari.deathSaveSuccesses, ari.deathSaveFailures), (0, 1));
    });

    test('someone stabilizing a dying character ends the saves', () {
      final result = apply([
        change('player', 'condition_added', condition: 'Stable'),
      ], player: dying(successes: 1, failures: 2));
      final ari = result.characters['player']!.state;
      expect(ari.conditions, ['unconscious', 'stable']);
      expect(ari.deathSaveFailures, isNull);
      expect(result.outcomes.single.summary, 'Ari is now stable.');
    });

    test('stabilizing a character who is not dying changes nothing', () {
      final result = apply([
        change('player', 'condition_added', condition: 'stable'),
      ], player: hp(5, 12));
      expect(result.changed, isEmpty);
      expect(result.rejected, isEmpty);
    });

    test('healing wakes the character and clears the saves', () {
      for (final player in [
        dying(successes: 2, failures: 1),
        dying(conditions: ['unconscious', 'stable']),
      ]) {
        final result = apply([
          change('player', 'healing', amount: 3),
        ], player: player);
        final ari = result.characters['player']!.state;
        expect(ari.hitPointsCurrent, 3);
        expect(ari.conditions, isEmpty);
        expect(ari.deathSaveFailures, isNull);
      }
    });

    test('the dead stay dead', () {
      final result = apply([
        change('player', 'healing', amount: 5),
        change('player', 'condition_removed', condition: 'dead'),
        change('player', 'condition_added', condition: 'stable'),
      ], player: dying(conditions: ['unconscious', 'dead']));
      expect(result.changed, isEmpty);
      expect(
        [for (final r in result.rejected) r.problem],
        ['the character is dead', 'the character is dead'],
      );
    });

    test('the prompt explains dying only when someone is at 0', () {
      MechanicalCharacter ari(MechanicalState state) =>
          MechanicalCharacter(characterId: userId, name: 'Ari', state: state);
      expect(
        mechanicsInstructions(player: ari(hp(5, 12)), npc: null),
        isNot(contains(deathSaveInstruction)),
      );
      final text = mechanicsInstructions(
        player: ari(dying(failures: 2)),
        npc: null,
      );
      expect(text, contains(deathSaveInstruction));
      expect(
        text,
        contains(
          '0 of 12 hit points; unconscious; dying (death saves: 0 '
          'successes, 2 failures)',
        ),
      );
    });
  });

  group('a direct turn', () {
    late MemoryDatabase database;
    late EngineStateStore state;
    late List<Map<String, dynamic>> requests;

    setUp(() async {
      database = MemoryDatabase();
      state = EngineStateStore(database);
      requests = [];
      await saveCampaignRows(database, campaignId);
    });

    DirectTurnProvider direct(List<String> replies, {bool checks = false}) {
      var next = 0;
      return DirectTurnProvider(
        store: LocalTurnStore(database, recapLabel: 'Recap'),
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

    Future<List<String>> play(TurnProvider provider, String turnId) async {
      final outcomes = <String>[];
      await for (final event in provider.stream(
        TurnTrace('r'),
        campaignId: campaignId,
        playerInput: 'hold on',
        turnId: turnId,
      )) {
        if (event case TurnStateOutcome(:final summary)) outcomes.add(summary);
      }
      return outcomes;
    }

    String system(int request) =>
        messageText((requests[request]['messages'] as List).first);

    test('rolls, shows and saves the save, and tells the model', () async {
      await state.saveMechanicalState(campaignId, userId, dying(failures: 1));
      final provider = direct([reply('You slip toward the dark.')]);

      final shown = await play(provider, 'turn-2');

      expect(shown, ['Death save: 5, a failure (0 successes, 2 failures).']);
      expect(system(0), contains('[death save]'));
      expect(system(0), contains('Death save: 5, a failure'));
      final ari = (await state.mechanicalState(campaignId, userId))!;
      expect(ari.deathSaveFailures, 2);
      final turn = (await provider.loadTurns(campaignId)).single;
      expect(turn.checks, [
        'Death save: 5, a failure (0 successes, 2 failures).',
      ]);
    });

    test('a third failure is told to the model as death', () async {
      await state.saveMechanicalState(campaignId, userId, dying(failures: 2));
      final provider = direct([reply('Ari breathes their last.')]);

      await play(provider, 'turn-2');

      expect(system(0), contains('Ari has died. Narrate their death.'));
      final ari = (await state.mechanicalState(campaignId, userId))!;
      expect(ari.conditions, contains('dead'));
      expect((await provider.loadTurns(campaignId)).single.warnings, [
        'Ari has died.',
      ]);
    });

    test('a dying character makes no check', () async {
      await state.saveMechanicalState(campaignId, userId, dying());
      // Only the narration is asked for: no check decision request.
      final provider = direct([reply('You lie still.')], checks: true);

      await play(provider, 'turn-2');

      expect(requests, hasLength(1));
    });

    test('a dead character makes no check, and the model is told', () async {
      await state.saveMechanicalState(
        campaignId,
        userId,
        dying(conditions: ['unconscious', 'dead']),
      );
      final provider = direct([reply('The others carry on.')], checks: true);

      final shown = await play(provider, 'turn-2');

      expect(shown, isEmpty);
      expect(requests, hasLength(1));
      final sent = [
        for (final message in requests.single['messages'] as List)
          messageText(message as Object),
      ].join('\n');
      expect(sent, contains('is dead. They cannot act, speak or move'));
      expect(sent, contains('None of it happens, because'));
      expect(sent, isNot(contains('Player action:')));
    });

    test('a Story campaign rolls no saves', () async {
      final row = (await database.get('campaigns', campaignId))!;
      await database.put('campaigns', campaignId, {
        ...row,
        'play_style': 'narrative',
      });
      await state.saveMechanicalState(campaignId, userId, dying());
      final provider = direct([reply('The story goes on.')]);

      final shown = await play(provider, 'turn-2');

      expect(shown, isEmpty);
      expect(system(0), isNot(contains('[death save]')));
      final ari = (await state.mechanicalState(campaignId, userId))!;
      expect(ari.deathSaveFailures, 0);
    });

    test('a saved turn shows its death save before its checks', () {
      final record = TurnRecord.fromJson({
        'id': 't',
        'outcomes': [
          rollDeathSave(
            'Ari',
            dying(),
            seed: deathSaveSeed('turn-2'),
          )!.turnOutcome().json,
        ],
      });
      expect(record.checks, [
        'Death save: 5, a failure (0 successes, 1 failure).',
      ]);
    });
  });

  test('the Characters view shows the saves while dying', () {
    PlaySheet sheet(MechanicalState story) => playSheetOf(
      PlayCharacter(
        id: userId,
        role: PlayCharacterRole.player,
        card: const {'name': 'Ari'},
        story: story,
      ),
    );
    List<String> vitals(PlaySheet sheet) =>
        sheet.sections.firstWhere((section) => section.id == 'vitals').lines;

    expect(
      vitals(sheet(dying(successes: 1, failures: 2))),
      contains('Death saves: 1 success, 2 failures'),
    );
    expect(
      vitals(sheet(hp(5, 12))),
      isNot(contains(startsWith('Death saves'))),
    );
    expect(
      sheet(dying(conditions: ['unconscious', 'dead'])).sections
          .firstWhere((section) => section.id == 'conditions')
          .lines,
      ['unconscious, dead'],
    );
  });
}
