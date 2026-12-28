// A natural 20 on a death save wakes the character, and the check of that same
// turn is made awake: the stored state still has them unconscious.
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
import 'support/sse.dart';

const _id = 'c';

final _dying = MechanicalState.validate({
  'hit_points_current': 0,
  'hit_points_maximum': 20,
  'conditions': ['unconscious'],
  'death_save_successes': 0,
  'death_save_failures': 0,
});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Plays a turn in which [who] is dying, on an ID whose save wakes them
  /// ([wakes]) or does not, and gives what it shows.
  Future<List<String>> play(
    String kind, {
    required String who,
    bool gameMaster = false,
    bool wakes = true,
  }) async {
    final turnId = [for (var i = 0; i < 900; i++) 'turn-$i'].firstWhere(
      (id) =>
          (rollDeathSave(
                'x',
                _dying,
                seed: deathSaveSeed(id, characterId: gameMaster ? who : null),
              )!.outcome ==
              DeathSaveOutcome.revived) ==
          wakes,
    );
    final database = MemoryDatabase();
    await saveCampaignRows(
      database,
      _id,
      campaign: {
        'play_style': 'rules',
        if (gameMaster) 'story_kind': 'game_master',
        if (gameMaster) 'additional_npc_ids': ['mara'],
      },
    );
    if (gameMaster) {
      await database.put('characters', 'mara', {
        'id': 'mara',
        'name': 'Mara',
        'role': 'npc',
        'description': 'A guard.',
      });
      final row = (await database.get('campaigns', _id))!
        ..remove('user_character_id');
      await database.put('campaigns', _id, row);
    }
    await EngineStateStore(database).saveMechanicalState(_id, who, _dying);
    final replies = [
      if (wakes || gameMaster)
        jsonEncode({
          'check': {
            'kind': kind,
            'ability': 'dexterity',
            'skill': null,
            'difficulty': 'easy',
            'reason': 'The roof falls.',
            if (gameMaster) 'character': 'Edrin',
          },
        }),
      jsonEncode({'narration': 'Dust settles.', 'proposals': <Object>[]}),
    ];
    var next = 0;
    final provider = DirectTurnProvider(
      store: LocalTurnStore(database, recapLabel: 'Recap'),
      sx5: Sx5Loader(sourceUrl: ''),
      narrativeChecks: true,
      openRouter: OpenRouterClient(
        keyStore: FakeKeyStore(key: 'sk-test'),
        httpClient: MockClient.streaming((request, body) async {
          await body.drain<void>();
          return sseResponse([
            openRouterDelta(replies[next++]),
            openRouterDone,
          ]);
        }),
      ),
    );
    return [
      await for (final event in provider.stream(
        TurnTrace('r'),
        campaignId: _id,
        playerInput: 'Roll clear of the beam.',
        turnId: turnId,
      ))
        if (event case TurnStateOutcome(:final summary)) summary,
    ];
  }

  for (final (kind, says) in [
    ('saving_throw', 'Dexterity saving throw: d20 '),
    ('ability', 'Dexterity check: d20 '),
  ]) {
    test('the player character, awake again, rolls their $kind', () async {
      final shown = await play(kind, who: 'user-c');
      expect(shown.first, 'Death save: 20! Ari regains 1 hit point and wakes.');
      expect(shown[1], startsWith(says));
      expect(shown[1], isNot(contains('unconscious')));
    });
  }

  test('so does a character of a game master story', () async {
    final shown = await play('saving_throw', who: 'npc-c', gameMaster: true);
    expect(shown.first, contains('Edrin regains 1 hit point and wakes.'));
    expect(shown[1], startsWith('Edrin: Dexterity saving throw: d20 '));
  });

  test('one still down rolls no check', () async {
    for (final gameMaster in [false, true]) {
      final shown = await play(
        'saving_throw',
        who: gameMaster ? 'npc-c' : 'user-c',
        gameMaster: gameMaster,
        wakes: false,
      );
      expect(shown.join('\n'), contains('Death save: '));
      expect(shown.join('\n'), isNot(contains('saving throw')));
    }
  });
}
