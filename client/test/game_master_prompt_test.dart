// The game master prompt (#780): a game master story's turns use a prompt
// made for it, an empty direction continues the story, and a player
// campaign's prompt is as it was.
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/offline_turn_provider.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/sse.dart';

const _id = 'c';

String _reply(String narration) =>
    jsonEncode({'narration': narration, 'proposals': []});

/// The whole prompt of one request: every message's text.
String _promptOf(Map<String, dynamic> body) => [
  for (final message in body['messages'] as List)
    if ((message as Map)['content'] is String)
      message['content']
    else
      for (final part in message['content'] as List)
        if (part is Map && part['text'] is String) part['text'],
].join('\n\n');

/// [text] without the stored value "player", the name of what the reader
/// may know (a memory's visibility), which is data and not wording.
String _wording(String text) =>
    text.replaceAll('"player"', '').replaceAll('<player or director>', '');

void main() {
  late MemoryDatabase database;
  late LocalTurnStore store;
  late List<Map<String, dynamic>> requests;

  Future<void> gameMaster({String premise = 'A storm is coming.'}) async {
    await saveCampaignRows(
      database,
      _id,
      campaign: {
        'premise': premise,
        'story_kind': 'game_master',
        'play_style': 'narrative',
      },
    );
    // No player character.
    final row = (await database.get('campaigns', _id))!
      ..remove('user_character_id');
    await database.put('campaigns', _id, row);
  }

  DirectTurnProvider direct() => DirectTurnProvider(
    store: store,
    sx5: Sx5Loader(sourceUrl: ''),
    openRouter: OpenRouterClient(
      keyStore: FakeKeyStore(key: 'sk-test'),
      httpClient: MockClient.streaming((request, body) async {
        requests.add(
          jsonDecode(await utf8.decoder.bind(body).join())
              as Map<String, dynamic>,
        );
        return sseResponse([
          openRouterDelta(_reply('The harbor wakes.')),
          openRouterDone,
        ]);
      }),
    ),
  );

  Future<void> play(
    TurnProvider provider,
    String input, {
    String turnId = 't',
    bool opening = false,
  }) async {
    await for (final _ in provider.stream(
      TurnTrace('r'),
      campaignId: _id,
      playerInput: input,
      turnId: turnId,
      opening: opening,
    )) {}
  }

  setUp(() {
    database = MemoryDatabase();
    store = LocalTurnStore(database, recapLabel: 'Recap');
    requests = [];
  });

  group('a game master story', () {
    setUp(() => gameMaster());

    test('is told it narrates every character for a game master', () async {
      await play(direct(), 'Edrin hands over the key.');
      final prompt = _promptOf(requests.single);
      expect(prompt, contains('you play every character'));
      expect(prompt, contains('The user is the game master'));
      expect(prompt, contains(gameMasterNarrationContract));
      expect(prompt, contains(gameMasterInputConventions));
      expect(
        prompt,
        contains('Game master direction: Edrin hands over the key.'),
      );
      // A direction is not said to anyone, so nothing can say it back (#1241).
      expect(prompt, isNot(contains('Do not echo')));
      expect(prompt, contains('Primary NPC: Edrin'));
    });

    test('has no player, player character or player agency wording', () async {
      await play(direct(), 'Edrin hands over the key.', turnId: 't1');
      await play(direct(), '', turnId: 't2');
      for (final request in requests) {
        final prompt = _wording(_promptOf(request));
        expect(
          RegExp('player', caseSensitive: false).allMatches(prompt),
          isEmpty,
          reason: [
            for (final line in prompt.split('\n'))
              if (line.toLowerCase().contains('player')) line,
          ].join('\n'),
        );
        expect(prompt, isNot(contains('User character')));
      }
    });

    test(
      'an empty direction continues the story and is saved as such',
      () async {
        await play(direct(), 'Edrin hands over the key.', turnId: 't1');
        await play(direct(), '   ', turnId: 't2');
        final prompt = _promptOf(requests.last);
        expect(
          prompt,
          contains('Game master direction: $gameMasterContinueDirection'),
        );
        expect(prompt, contains('Edrin hands over the key.'));
        final turns = await store.listTurns(_id);
        expect(turns.last['player_input'], gameMasterContinueDirection);
      },
    );

    test('an offline empty direction is saved as the continue line', () async {
      await play(OfflineTurnProvider(store: store), '');
      expect(
        (await store.listTurns(_id)).single['player_input'],
        gameMasterContinueDirection,
      );
    });

    test('opens from the premise, with no player character', () async {
      await play(direct(), '', opening: true);
      final prompt = _promptOf(requests.single);
      expect(prompt, contains('Write the first scene from the premise.'));
      expect(prompt, contains('A storm is coming.'));
      expect(
        RegExp('player', caseSensitive: false).hasMatch(_wording(prompt)),
        isFalse,
        reason: [
          for (final line in _wording(prompt).split('\n'))
            if (line.toLowerCase().contains('player')) line,
        ].join('\n'),
      );
    });

    test('an offline opening needs no player character', () async {
      await play(OfflineTurnProvider(store: store), '', opening: true);
      final turn = (await store.listTurns(_id)).single;
      expect(turn['narration'], contains('A storm is coming.'));
    });
  });

  group('the recorded game master story', () {
    test(
      'replays with the model\'s replies, and no player in any prompt',
      () async {
        final script = jsonDecode(
          File('../fixtures/campaigns/game-master/script.json')
              .readAsStringSync(),
        ) as Map<String, dynamic>;
        final turns = script['turns'] as List;
        final campaign = script['campaign'] as Map<String, dynamic>;
        await saveCampaignRows(database, _id, campaign: campaign);
        final row = (await database.get('campaigns', _id))!
          ..remove('user_character_id');
        await database.put('campaigns', _id, row);

        var next = 0;
        final provider = DirectTurnProvider(
          store: store,
          sx5: Sx5Loader(sourceUrl: ''),
          openRouter: OpenRouterClient(
            keyStore: FakeKeyStore(key: 'sk-test'),
            httpClient: MockClient.streaming((request, body) async {
              final sent = jsonDecode(
                await utf8.decoder.bind(body).join(),
              ) as Map<String, dynamic>;
              // A story summary is no turn: it takes no recorded reply.
              if (_promptOf(sent).startsWith('You keep the story summary')) {
                return sseResponse([
                  openRouterDelta('Edrin crossed the harbor.'),
                  openRouterDone,
                ]);
              }
              requests.add(sent);
              final reply = (turns[next++] as Map)['reply'] as String;
              return sseResponse([
                openRouterDelta(_reply(reply)),
                openRouterDone,
              ]);
            }),
          ),
        );
        for (var i = 0; i < turns.length; i++) {
          final direction = (turns[i] as Map)['direction'] as String;
          await play(provider, direction, turnId: 't$i', opening: i == 0);
        }

        final saved = await store.listTurns(_id);
        expect(saved, hasLength(turns.length));
        for (var i = 1; i < turns.length; i++) {
          final direction = (turns[i] as Map)['direction'] as String;
          expect(
            saved[i]['player_input'],
            direction.isEmpty ? gameMasterContinueDirection : direction,
          );
          final prompt = _promptOf(requests[i]);
          expect(
            prompt,
            contains('Game master direction: ${saved[i]['player_input']}'),
          );
          // The turn before is in the history, as a direction and narration.
          expect(
            prompt,
            contains('Direction: ${saved[i - 1]['player_input']}'),
          );
          expect(prompt, contains(saved[i - 1]['narration'] as String));
          expect(
            RegExp('player', caseSensitive: false).hasMatch(_wording(prompt)),
            isFalse,
            reason: 'turn $i',
          );
        }
      },
    );
  });

  group('a game master story played with the rules (#784)', () {
    late List<String> replies;

    setUp(() async {
      replies = [];
      await saveCampaignRows(
        database,
        _id,
        campaign: {
          'story_kind': 'game_master',
          'play_style': 'rules',
          'additional_npc_ids': ['npc-mara'],
          // Mara is dying: 0 hit points.
        },
      );
      await database.put('characters', 'npc-mara', {
        'id': 'npc-mara',
        'name': 'Mara',
        'role': 'npc',
        'description': 'The smuggler.',
      });
      final row = (await database.get('campaigns', _id))!
        ..remove('user_character_id');
      await database.put('campaigns', _id, row);
    });

    /// Plays one turn; each request is answered by the next of [replies].
    Future<void> turn(String direction, {bool checks = true}) async {
      final provider = DirectTurnProvider(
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
              openRouterDelta(replies[requests.length - 1]),
              openRouterDone,
            ]);
          }),
        ),
      );
      await play(provider, direction, turnId: 'turn-1');
    }

    test('lists the cast by name in the engine layer', () async {
      replies = ['{"check": null}', _reply('The harbor wakes.')];
      await turn('Edrin hands over the key.');
      final prompt = _promptOf(requests.last);
      expect(prompt, contains('Current state, kept by the engine:'));
      expect(prompt, contains('- Edrin (an NPC):'));
      expect(prompt, contains('- Mara (an NPC):'));
      expect(
        prompt,
        contains('"character": "<the name of a character above>"'),
      );
    });

    test('has no player character and no XP', () async {
      replies = ['{"check": null}', _reply('The harbor wakes.')];
      await turn('Edrin hands over the key.');
      final prompt = _promptOf(requests.last);
      expect(prompt, isNot(contains('player character')));
      expect(prompt, isNot(contains('xp_gained')));
      expect(prompt, isNot(contains('Experience:')));
      expect(prompt, isNot(contains('"character": "player"')));
    });

    test('says a character at 0 hit points is dying', () async {
      final engine = EngineStateStore(database);
      await engine.saveMechanicalState(
        _id,
        'npc-mara',
        MechanicalState.validate({
          'hit_points_current': 0,
          'hit_points_maximum': 9,
          'conditions': ['unconscious'],
          'death_save_successes': 0,
          'death_save_failures': 0,
        }),
      );
      replies = ['{"check": null}', _reply('Mara lies still.')];
      await turn('Edrin kneels by Mara.');
      final prompt = _promptOf(requests.last);
      expect(prompt, contains('A character at 0 hit points is dying'));
      expect(prompt, isNot(contains('The player character at 0 hit points')));
    });

    test('the checks decision has the cast and the game master text', () async {
      replies = ['{"check": null}', _reply('The harbor wakes.')];
      await turn('Mara tries to pick the lock.');
      expect(requests, hasLength(2));
      final decision = _promptOf(requests.first);
      expect(decision, contains(checkDecisionInstructionsGameMaster));
      expect(decision, contains('Characters: Edrin, Mara'));
      expect(decision, contains('Direction: Mara tries to pick the lock.'));
      expect(decision, isNot(contains(checkDecisionInstructions)));
    });

    test(
      'a narrative game master story has no layer and no decision',
      () async {
        await database.put('campaigns', _id, {
          ...(await database.get('campaigns', _id))!,
          'play_style': 'narrative',
        });
        replies = [_reply('The harbor wakes.')];
        await turn('Edrin hands over the key.');
        expect(requests, hasLength(1));
        final prompt = _promptOf(requests.single);
        expect(prompt, isNot(contains('Current state, kept by the engine:')));
        expect(prompt, isNot(contains('mechanical_change')));
      },
    );
  });

  group('a player campaign', () {
    setUp(() => saveCampaignRows(database, _id));

    test('keeps its prompt', () async {
      await play(direct(), 'push the door');
      final prompt = _promptOf(requests.single);
      expect(prompt, contains(engineInstructions));
      expect(prompt, contains(narrationStyleContract('Ari')));
      expect(prompt, contains(playerInputConventions('Ari')));
      expect(prompt, contains('Player action: push the door'));
      expect(prompt, contains('User character: Ari'));
      expect(prompt, isNot(contains('Game master')));
      expect(prompt, isNot(contains(gameMasterNarrationContract)));
    });

    test('still refuses an empty action', () async {
      expect(() => play(direct(), '   '), throwsA(anything));
    });
  });
}
