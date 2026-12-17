// NPC death saves in the turn flow (#847, phase 2 of #784): in a game master
// story played with the rules, every dying NPC rolls a death save at the
// start of the turn, each with its own seeded die. Player stories, narrative
// game master stories and opening turns are unchanged. Tests build the story
// rows directly, so they bypass the refusal of D&D 5e game master stories.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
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
const edrinId = 'npc-c';
const maraId = 'npc-mara';

MechanicalState dying({int successes = 0, int failures = 0}) =>
    MechanicalState.validate({
      'hit_points_current': 0,
      'hit_points_maximum': 12,
      'conditions': ['unconscious'],
      'death_save_successes': successes,
      'death_save_failures': failures,
    });

String reply(String narration) =>
    jsonEncode({'narration': narration, 'proposals': []});

/// The die [state] rolls for [characterId] on [turnId].
int die(String turnId, String characterId, MechanicalState state) =>
    rollDeathSave(
      'x',
      state,
      seed: deathSaveSeed(turnId, characterId: characterId),
    )!.die;

/// The first turn ID whose dice for [ids] satisfy [test].
String turnWhere(
  List<String> ids,
  MechanicalState state,
  bool Function(List<int> dice) test,
) {
  for (var i = 0; i < 500; i++) {
    final id = 'turn-$i';
    if (test([for (final c in ids) die(id, c, state)])) return id;
  }
  throw StateError('no turn found');
}

void main() {
  late MemoryDatabase database;
  late EngineStateStore state;
  late List<Map<String, dynamic>> requests;

  Future<void> story({String style = 'rules'}) async {
    await saveCampaignRows(
      database,
      campaignId,
      campaign: {
        'story_kind': 'game_master',
        'play_style': style,
        'additional_npc_ids': [maraId],
      },
    );
    await database.put('characters', maraId, {
      'id': maraId,
      'name': 'Mara',
      'role': 'npc',
      'description': 'A smuggler.',
    });
    final row = (await database.get('campaigns', campaignId))!
      ..remove('user_character_id');
    await database.put('campaigns', campaignId, row);
  }

  DirectTurnProvider direct() => DirectTurnProvider(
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
          openRouterDelta(reply('The night goes on.')),
          openRouterDone,
        ]);
      }),
    ),
  );

  Future<List<String>> play(
    TurnProvider provider,
    String turnId, {
    bool opening = false,
  }) async {
    final shown = <String>[];
    await for (final event in provider.stream(
      TurnTrace('r'),
      campaignId: campaignId,
      playerInput: opening ? '' : 'The night wears on.',
      turnId: turnId,
      opening: opening,
    )) {
      if (event case TurnStateOutcome(:final summary)) shown.add(summary);
    }
    return shown;
  }

  String system() =>
      messageText((requests.first['messages'] as List).first as Object);

  setUp(() {
    database = MemoryDatabase();
    state = EngineStateStore(database);
    requests = [];
  });

  test('the player seed is unchanged and an NPC has its own', () {
    expect(deathSaveSeed('t'), checkSeed('t:death-save'));
    expect(
      deathSaveSeed('t', characterId: 'a'),
      isNot(deathSaveSeed('t', characterId: 'b')),
    );
    expect(
      deathSaveSeed('t', characterId: 'a'),
      deathSaveSeed('t', characterId: 'a'),
    );
  });

  test('a roll carries its character ID only for an NPC', () {
    final npc = rollDeathSave('Mara', dying(), seed: 1, characterId: maraId)!;
    expect(npc.json['character_id'], maraId);
    expect(
      rollDeathSave('Ari', dying(), seed: 1)!.json,
      isNot(contains('character_id')),
    );
  });

  group('a game master story played with the rules', () {
    setUp(story);

    test('rolls a dying NPC a seeded save, shown, told and saved', () async {
      await state.saveMechanicalState(campaignId, edrinId, dying(failures: 1));
      const turnId = 'turn-2';
      final expected = rollDeathSave(
        'Edrin',
        dying(failures: 1),
        seed: deathSaveSeed(turnId, characterId: edrinId),
        characterId: edrinId,
      )!;
      final provider = direct();

      final shown = await play(provider, turnId);

      expect(shown, [expected.summary]);
      expect(system(), contains('[death save]'));
      expect(system(), contains(expected.summary));
      final edrin = (await state.mechanicalState(campaignId, edrinId))!;
      expect(edrin.deathSaveFailures, expected.state.deathSaveFailures);
      final record = (await provider.loadTurns(campaignId)).single;
      expect(record.checks, [expected.summary]);
      expect(record.deathSaveCharacters, [edrinId]);
      final saved = (await database.list('turns')).single['outcomes'] as List;
      expect(
        [
          for (final o in saved)
            if ((o as Map)['kind'] == deathSaveOutcomeKind)
              (o['payload'] as Map)['character_id'],
        ],
        [edrinId],
      );
    });

    test('rolls a different die for each dying NPC', () async {
      final turnId = turnWhere(
        [edrinId, maraId],
        dying(),
        (dice) => dice[0] != dice[1] && dice.every((d) => d > 1 && d < 20),
      );
      await state.saveMechanicalState(campaignId, edrinId, dying());
      await state.saveMechanicalState(campaignId, maraId, dying());
      final provider = direct();

      final shown = await play(provider, turnId);

      expect(shown, hasLength(2));
      expect(
        shown[0],
        contains('Death save: ${die(turnId, edrinId, dying())}'),
      );
      expect(shown[1], contains('Death save: ${die(turnId, maraId, dying())}'));
      expect(shown[0], isNot(shown[1]));
      expect(system().split('[death save]'), hasLength(3));
      final record = (await provider.loadTurns(campaignId)).single;
      expect(record.deathSaveCharacters, [edrinId, maraId]);
      for (final id in [edrinId, maraId]) {
        final saved = (await state.mechanicalState(campaignId, id))!;
        expect(
          (saved.deathSaveSuccesses ?? 0) + (saved.deathSaveFailures ?? 0),
          greaterThan(0),
        );
      }
    });

    test('three failures kill, and the model is told', () async {
      final turnId = turnWhere(
        [maraId],
        dying(failures: 2),
        (dice) => dice.single < 20 && dice.single < 10,
      );
      await state.saveMechanicalState(campaignId, maraId, dying(failures: 2));

      await play(direct(), turnId);

      expect(system(), contains('Mara has died. Narrate their death.'));
      final mara = (await state.mechanicalState(campaignId, maraId))!;
      expect(mara.conditions, contains('dead'));
    });

    test('a stable NPC rolls none', () async {
      await state.saveMechanicalState(
        campaignId,
        edrinId,
        MechanicalState.validate({
          'hit_points_current': 0,
          'hit_points_maximum': 12,
          'conditions': ['unconscious', 'stable'],
        }),
      );

      final shown = await play(direct(), 'turn-2');

      expect(shown, isEmpty);
      expect(system(), isNot(contains('[death save]')));
    });

    test('the opening turn rolls none', () async {
      await state.saveMechanicalState(campaignId, edrinId, dying());

      final shown = await play(direct(), 'turn-2', opening: true);

      expect(shown, isEmpty);
      expect(system(), isNot(contains('[death save]')));
    });
  });

  test('a narrative game master story rolls none', () async {
    await story(style: 'narrative');
    await state.saveMechanicalState(campaignId, edrinId, dying());

    final shown = await play(direct(), 'turn-2');

    expect(shown, isEmpty);
    expect(system(), isNot(contains('[death save]')));
    final saved =
        (await database.list('turns')).single['outcomes'] as List? ?? [];
    expect(
      saved.where((o) => (o as Map)['kind'] == deathSaveOutcomeKind),
      isEmpty,
    );
  });

  test('a player story keeps its roll with no character ID', () async {
    await saveCampaignRows(database, campaignId);
    await state.saveMechanicalState(campaignId, 'user-c', dying());
    final provider = direct();

    final shown = await play(provider, 'turn-2');

    expect(shown, ['Death save: 5, a failure (0 successes, 1 failure).']);
    final record = (await provider.loadTurns(campaignId)).single;
    expect(record.deathSaveCharacters, [null]);
    final saved = (await database.list('turns')).single['outcomes'] as List;
    final payload =
        (saved.firstWhere((o) => (o as Map)['kind'] == deathSaveOutcomeKind)
                as Map)['payload']
            as Map;
    expect(payload, isNot(contains('character_id')));
  });

  test('a saved turn reloads the character ID of each save', () {
    final record = TurnRecord.fromJson({
      'id': 't',
      'outcomes': [
        rollDeathSave(
          'Mara',
          dying(),
          seed: 3,
          characterId: maraId,
        )!.turnOutcome().json,
        rollDeathSave('Ari', dying(), seed: 3)!.turnOutcome().json,
      ],
    });
    expect(record.checks, hasLength(2));
    expect(record.deathSaveCharacters, [maraId, null]);
  });
}
