// Direct turns record memories, relationships and world facts for the
// whole campaign (#241): in the turn's own transaction, told to the player
// in plain words when the player may know them, listed in later prompts,
// and put back by a restore.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/npc_state/npc_state_service.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/last_prompt.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/npc_entries.dart';
import 'support/sse.dart';
import 'support/message_text.dart';

const campaignId = 'c';

const tollMemory = {
  'type': 'memory',
  'updates': {
    'character': 'Edrin',
    'content': 'Ari paid the toll in silver.',
    'visibility': 'player',
  },
  'reason': 'Ari paid.',
};

const secretMemory = {
  'type': 'memory',
  'updates': {
    'character': 'Edrin',
    'content': 'The silver was false.',
    'visibility': 'director',
  },
  'reason': 'Edrin bit the coin.',
};

const trust = {
  'type': 'relationship',
  'updates': {
    'from': 'Edrin',
    'to': 'Ari',
    'value': 0.5,
    'label': 'owes a favour',
    'visibility': 'player',
  },
  'reason': 'Ari helped.',
};

const dusk = {
  'type': 'world_fact',
  'updates': {
    'statement': 'The harbour closes at dusk.',
    'status': 'known',
    'visibility': 'player',
  },
  'reason': 'Edrin said so.',
};

const smuggling = {
  'type': 'world_fact',
  'updates': {
    'statement': 'Edrin smuggles salt.',
    'status': 'private',
    'visibility': 'director',
  },
  'reason': 'The ledger shows it.',
};

const waitProposal = {
  'type': 'npc_state',
  'updates': {
    'goals': ['Keep the gate shut'],
  },
  'reason': 'Ari was polite.',
};

String reply(String narration, [List<Object?> proposals = const []]) =>
    jsonEncode({'narration': narration, 'proposals': proposals});

class Played {
  final outcomes = <String>[];
  final trace = TurnTrace('r');
}

void main() {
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
  });

  /// A direct provider whose model sends each of [replies] in turn.
  DirectTurnProvider direct(List<String> replies) {
    var next = 0;
    return DirectTurnProvider(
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
            openRouterDelta(replies[next++]),
            openRouterDone,
          ]);
        }),
      ),
    );
  }

  Future<Played> play(TurnProvider provider, String input) async {
    final played = Played();
    await for (final event in provider.stream(
      played.trace,
      campaignId: campaignId,
      playerInput: input,
    )) {
      if (event case TurnStateOutcome(:final summary)) {
        played.outcomes.add(summary);
      }
    }
    return played;
  }

  Map<String, dynamic> savedTurn(int index) =>
      (database.tables['turns'] ?? const {}).values.toList()[index];

  String message(int index) =>
      messageText((requests.last['messages'] as List)[index]);

  /// Message [index] without the matches of the search by the action
  /// (#998), for the tests of the lists' own order.
  String lists(int index) => message(index).replaceAll(
    RegExp('${RegExp.escape(searchedMemoryHeading)}\\n(- .*\\n?)*'),
    '',
  );

  Future<List<CampaignFact>> facts() => state.campaignFacts(campaignId);

  group('a turn that proposes facts', () {
    test(
      'records them with the turn and tells the player in plain words',
      () async {
        final played = await play(
          direct([
            reply('Edrin takes the coin.', [
              waitProposal,
              tollMemory,
              secretMemory,
              trust,
              dusk,
            ]),
          ]),
          'pay the toll',
        );

        expect(played.outcomes, [
          'Applied state updates: 1',
          'Edrin remembers: Ari paid the toll in silver.',
          'Edrin toward Ari: friendly (owes a favour)',
          'New fact: The harbour closes at dusk.',
        ]);
        expect(played.trace.factsRecorded, 4);
        expect(played.trace.factProposalsRejected, 0);
        final stored = await facts();
        expect(stored, hasLength(4));
        expect({for (final fact in stored) fact.ownerId}, {'npc-c', null});
        final turn = savedTurn(0);
        expect(turn['applied_update_ids'], hasLength(5));
        // The snapshot taken with the turn keeps them.
        final snapshot = (await database.listCampaignItems(
          'snapshots',
          campaignId,
        )).single;
        expect(SnapshotState.of(snapshot).campaignFacts, hasLength(4));
      },
    );

    test('never tells the player what only the director may know', () async {
      final played = await play(
        direct([
          reply('Edrin bites the coin.', [secretMemory, smuggling]),
        ]),
        'pay the toll',
      );

      expect(played.outcomes, isEmpty);
      expect(played.trace.factsRecorded, 2);
      expect(await facts(), hasLength(2));
    });

    test('changes nothing when the turn cannot be saved', () async {
      database.failNextChanges = true;

      await expectLater(
        play(
          direct([
            reply('Edrin takes the coin.', [tollMemory]),
          ]),
          'pay the toll',
        ),
        throwsA(anything),
      );

      expect(database.tables['turns'] ?? const {}, isEmpty);
      expect(await facts(), isEmpty);
    });
  });

  group('a fact proposal the engine refuses', () {
    test('is left out, and the turn is saved', () async {
      final played = await play(
        direct([
          reply('Edrin takes the coin.', [
            tollMemory,
            {
              'type': 'relationship',
              'updates': {'from': 'Edrin', 'to': 'Mara', 'value': 0.5},
            },
            {
              'type': 'world_fact',
              'updates': {'statement': ''},
            },
          ]),
        ]),
        'pay the toll',
      );

      expect(played.outcomes, [
        'Edrin remembers: Ari paid the toll in silver.',
      ]);
      expect(played.trace.factsRecorded, 1);
      expect(played.trace.factProposalsRejected, 2);
      final turn = savedTurn(0);
      expect(turn['narration'], 'Edrin takes the coin.');
      expect(turn['proposed_updates'], hasLength(3));
      expect(turn['applied_update_ids'], hasLength(1));
      expect(await facts(), hasLength(1));
    });

    test('is left out when it repeats a known fact', () async {
      final provider = direct([
        reply('Edrin takes the coin.', [dusk]),
        reply('Edrin says it again.', [dusk]),
      ]);
      await play(provider, 'pay the toll');

      final again = await play(provider, 'ask again');

      expect(again.outcomes, isEmpty);
      expect(again.trace.factProposalsRejected, 1);
      expect(await facts(), hasLength(1));
      expect(database.tables['turns'], hasLength(2));
    });
  });

  group('the prompt', () {
    test('asks for facts and lists those the player may know', () async {
      final provider = direct([
        reply('Edrin takes the coin.', [
          tollMemory,
          secretMemory,
          trust,
          dusk,
          smuggling,
        ]),
        reply('Edrin waves.'),
      ]);
      await play(provider, 'pay the toll');
      expect(message(0), contains(campaignFactsContract));

      await play(provider, 'wave');

      final context = message(1);
      expect(
        context,
        contains(
          'Known memories:\n'
          '- Edrin remembers: Ari paid the toll in silver.\n'
          'Known relationships:\n'
          '- Edrin toward Ari: friendly (owes a favour)\n'
          'Known world facts:\n'
          '- The harbour closes at dusk.',
        ),
      );
      expect(context, isNot(contains('false')));
      expect(context, isNot(contains('smuggles')));
      // The hidden facts about the primary NPC reach only the engine's
      // per-turn instructions (#658).
      final sent = [
        for (final item in requests.last['messages'] as List) messageText(item),
      ];
      final layers = promptLayers(sent[0]);
      expect(
        layers
            .singleWhere((layer) => layer.name == ContextAssembly.turnHeading)
            .content,
        contains('$hiddenFactsHeading\n'),
      );
      expect(
        layers
            .where((layer) => layer.name != ContextAssembly.turnHeading)
            .map((layer) => layer.content)
            .join('\n'),
        isNot(contains('smuggles')),
      );
      for (final message in sent.skip(1)) {
        expect(message, isNot(contains('smuggles')));
        expect(message, isNot(contains('The silver was false')));
      }
    });

    test(
      'lists first the facts naming a known place named of late (#472)',
      () async {
        Map<String, dynamic> fact(String statement) => {
          'type': 'world_fact',
          'updates': {'statement': statement, 'visibility': 'player'},
          'reason': 'It is so.',
        };
        const tithe = 'Saltmere pays a tithe to the Duke.';
        const keys = 'Edrin keeps the harbour keys.';
        const bell = 'The Drowned Chapel bell rings at night.';
        final provider = direct([
          reply('Ari steps off the boat.', [
            {
              'type': 'location',
              'updates': {
                'name': 'Saltmere',
                'description': 'A harbour town.',
                'visibility': 'player',
                'discovery': 'visited',
              },
              'reason': 'Ari arrived.',
            },
            {
              'type': 'location',
              'updates': {
                'name': 'The Drowned Chapel',
                'description': 'A chapel under the tide.',
                'visibility': 'director',
              },
              'reason': 'It is there, unseen.',
            },
            fact(tithe),
            fact(keys),
            fact(bell),
          ]),
          // Nine facts naming nothing: the first turn's fall out by recency.
          reply('Gulls cry over the rooftops.', [
            for (var i = 1; i <= 5; i++) fact('Rumour $i.'),
          ]),
          reply('Night falls.', [
            for (var i = 6; i <= 9; i++) fact('Rumour $i.'),
          ]),
          reply('Edrin shrugs.'),
          reply('The road is wet.'),
          reply('Time passes.'),
          reply('Time passes.'),
          reply('Time passes.'),
        ]);
        for (final input in ['arrive', 'look around', 'rest']) {
          await play(provider, input);
        }
        final stored = await facts();
        expect(stored, hasLength(12));
        final names = {'user-c': 'Ari', 'npc-c': 'Edrin'};
        final byRecency = knownFactsText(stored, names);
        expect(byRecency, isNot(contains('Saltmere')));

        // The primary NPC and a hidden place are not names in play.
        await play(provider, 'I talk to Edrin about the Drowned Chapel');
        expect(lists(1), contains(byRecency));
        for (final text in [tithe, keys, bell]) {
          expect(lists(1), isNot(contains(text)));
        }

        await play(provider, 'I walk back to Saltmere');
        expect(lists(1), contains('- $tithe\n'));
        expect(lists(1), isNot(contains(keys)));
        expect(lists(1), isNot(contains(bell)));

        // The last two turns count: the walk is still one of them...
        await play(provider, 'wait');
        await play(provider, 'wait');
        expect(lists(1), contains(tithe));

        // ...and three turns on it stays, as a sticky fact (#473).
        await play(provider, 'wait');
        expect(lists(1), contains(tithe));
      },
    );

    const tithe = 'Saltmere pays a tithe to the Duke.';

    /// Plays three turns with a provider whose model sends [later] after
    /// them: the first makes Saltmere a place the player knows, with
    /// [tithe]; the next two record nine rumours, so [tithe] is not one of
    /// the latest facts. Gives the provider and the facts by recency.
    Future<({DirectTurnProvider provider, String byRecency})> saltmere(
      List<String> later,
    ) async {
      Map<String, dynamic> fact(String statement) => {
        'type': 'world_fact',
        'updates': {'statement': statement, 'visibility': 'player'},
        'reason': 'It is so.',
      };
      final provider = direct([
        reply('Ari steps off the boat.', [
          {
            'type': 'location',
            'updates': {
              'name': 'Saltmere',
              'description': 'A harbour town.',
              'visibility': 'player',
              'discovery': 'visited',
            },
            'reason': 'Ari arrived.',
          },
          fact(tithe),
        ]),
        reply('Gulls cry over the rooftops.', [
          for (var i = 1; i <= 5; i++) fact('Rumour $i.'),
        ]),
        reply('Night falls.', [
          for (var i = 6; i <= 9; i++) fact('Rumour $i.'),
        ]),
        ...later,
      ]);
      for (final input in ['arrive', 'look around', 'rest']) {
        await play(provider, input);
      }
      final byRecency = knownFactsText(await facts(), {
        'user-c': 'Ari',
        'npc-c': 'Edrin',
      });
      expect(byRecency, isNot(contains('Saltmere')));
      return (provider: provider, byRecency: byRecency);
    }

    test('keeps a fact named of late for 3 more turns, after a restart too '
        '(#473)', () async {
      final (:provider, :byRecency) = await saltmere(
        List.filled(4, reply('Time passes.')),
      );

      await play(provider, 'I walk to Saltmere');
      expect(message(1), contains('- $tithe\n'));
      // In the last two turns: in play.
      for (var i = 0; i < 2; i++) {
        await play(provider, 'wait');
        expect(message(1), contains(tithe));
      }
      // Named in one of the last three turns' windows: sticky.
      await play(provider, 'wait');
      expect(message(1), contains(tithe));

      // A restart: nothing but the stored turns carries over.
      store = LocalTurnStore(database, recapLabel: 'Recap');
      final restarted = direct(List.filled(3, reply('Time passes.')));
      for (var i = 0; i < 2; i++) {
        await play(restarted, 'wait');
        expect(message(1), contains(tithe));
      }
      // Six turns on: gone.
      await play(restarted, 'wait');
      expect(message(1), isNot(contains(tithe)));
      expect(message(1), contains(byRecency));
    });

    test('a new mention restarts the count (#473)', () async {
      final (:provider, :byRecency) = await saltmere(
        List.filled(10, reply('Time passes.')),
      );

      await play(provider, 'I walk to Saltmere');
      await play(provider, 'wait');
      await play(provider, 'wait');
      await play(provider, 'I look back toward Saltmere');
      expect(message(1), contains(tithe));
      // The first mention alone would let it go on the third of these
      // waits; the second keeps it for five more turns.
      for (var i = 0; i < 5; i++) {
        await play(provider, 'wait');
        expect(message(1), contains(tithe));
      }
      await play(provider, 'wait');
      expect(message(1), isNot(contains(tithe)));
      expect(message(1), contains(byRecency));
    });
  });

  group('pinned facts (#487)', () {
    const oath = {
      'type': 'memory',
      'updates': {
        'character': 'Edrin',
        'content': 'Ari swore to find the lost bell.',
        'visibility': 'player',
        'importance': 0.9,
      },
      'reason': 'An oath.',
    };
    const villain = {
      'type': 'world_fact',
      'updates': {
        'statement': 'The harbour master is the smuggler.',
        'status': 'unknown',
        'visibility': 'director',
        'pinned': true,
      },
      'reason': 'The story turns on it.',
    };

    test('are stored pinned and sent in every prompt', () async {
      final provider = direct([
        reply('Edrin takes the oath.', [oath, villain, tollMemory]),
        reply('Edrin waves.'),
      ]);
      await play(provider, 'swear');
      final stored = {
        for (final fact in await facts())
          (fact.record.json['content'] ?? fact.record.json['statement']): fact,
      };
      expect(stored['Ari swore to find the lost bell.']!.pinned, isTrue);
      expect(stored['The harbour master is the smuggler.']!.pinned, isTrue);
      expect(stored['Ari paid the toll in silver.']!.pinned, isFalse);

      await play(provider, 'wave');

      final messages = [
        for (final item in requests.last['messages'] as List) messageText(item),
      ];
      final scene = promptLayers(messages[1])
          .singleWhere((layer) => layer.name == PromptLayerName.scene)
          .content;
      expect(
        scene,
        contains(
          'Pinned facts:\n'
          '- Edrin remembers: Ari swore to find the lost bell.\n'
          'Known memories:\n'
          '- Edrin remembers: Ari paid the toll in silver.',
        ),
      );
      expect(scene, isNot(contains('smuggler')));
      // Per-turn engine text, after the fixed text (#532).
      final engine = promptLayers(messages[0])
          .singleWhere((layer) => layer.name == ContextAssembly.turnHeading)
          .content;
      expect(
        engine,
        contains(
          '$hiddenPinnedFactsHeading\n'
          '- The harbour master is the smuggler.',
        ),
      );
      for (final message in messages.skip(1)) {
        expect(message, isNot(contains('smuggler')));
      }
    });

    test(
      'an unpin stands when a turn proposes the fact pinned again',
      () async {
        const pinnedTrust = {
          'type': 'relationship',
          'updates': {
            'from': 'Edrin',
            'to': 'Ari',
            'value': 0.5,
            'visibility': 'player',
            'pinned': true,
          },
          'reason': 'Ari helped.',
        };
        final provider = direct([
          reply('Edrin smiles.', [pinnedTrust]),
          reply('Edrin smiles again.', [pinnedTrust]),
        ]);
        await play(provider, 'help');
        final pinned = (await facts()).single;
        expect(pinned.pinned, isTrue);

        final service = NpcStateService(database);
        await service.setPinned(campaignId, pinned.id, pinned: false);
        await play(provider, 'help again');

        final after = (await facts()).single;
        expect(after.id, pinned.id);
        expect(after.pinned, isFalse);
        expect(after.playerUnpinned, isTrue);
        final view = await service.load(campaignId);
        expect(view.relationships.single.pin?.pinned, isFalse);
        expect(view.pinnedCount, 0);
      },
    );

    test('change nothing in the prompt when none is pinned', () async {
      final provider = direct([
        reply('Edrin takes the coin.', [tollMemory, secretMemory, dusk]),
        reply('Edrin waves.'),
      ]);
      await play(provider, 'pay the toll');
      await play(provider, 'wave');

      final all = [
        for (final item in requests.last['messages'] as List) messageText(item),
      ].join('\n');
      expect(all, isNot(contains(pinnedFactsHeading)));
      expect(all, isNot(contains(hiddenPinnedFactsHeading)));
    });
  });

  group('hidden lore (#474)', () {
    const line = '- The Tidewardens: They guard the channel.';

    setUp(
      () => state.saveCampaignFact(
        CampaignFact.worldFact(
          campaignId,
          WorldFact.validate({
            'statement': 'The Tidewardens: They guard the channel.',
            'visibility': 'director',
          }),
          lore: const FactLore(
            source: LoreSource.card,
            entry: 'The Tidewardens',
            keys: ['wardens'],
            characterId: 'npc-c',
          ),
        ),
      ),
    );

    List<String> messages() => [
      for (final item in requests.last['messages'] as List) messageText(item),
    ];

    test('is sent to the engine only when a turn names it', () async {
      final provider = direct(List.filled(2, reply('Time passes.')));

      await play(provider, 'I wait by the harbour');
      expect(messages().join('\n'), isNot(contains('Tidewardens')));

      await play(provider, 'I ask the wardens about the channel');
      final sent = messages();
      // Per-turn engine text, after the fixed text (#532).
      final engine = promptLayers(sent[0])
          .singleWhere((layer) => layer.name == ContextAssembly.turnHeading)
          .content;
      expect(engine, contains('$hiddenFactsHeading\n$line'));
      for (final message in sent.skip(1)) {
        expect(message, isNot(contains('guard the channel')));
      }
    });

    test('stays for as long as a fact named of late does (#473)', () async {
      final provider = direct(List.filled(7, reply('Time passes.')));

      await play(provider, 'I ask the wardens about the channel');
      expect(message(0), contains(line));
      for (var i = 0; i < 5; i++) {
        await play(provider, 'wait');
        expect(message(0), contains(line), reason: 'wait ${i + 1}');
      }
      await play(provider, 'wait');
      expect(message(0), isNot(contains(line)));
    });
  });

  group('hidden facts and private notes (#522)', () {
    const forged = {
      'type': 'world_fact',
      'updates': {
        'statement': 'Brann forged the stolen key.',
        'visibility': 'director',
      },
      'reason': 'The ledger shows it.',
    };
    const notes = {
      'type': 'npc_state',
      'updates': {
        'private_notes': ['Plans to sell\nthe key to the guild.'],
      },
      'reason': 'Edrin is short of coin.',
    };

    setUp(() async {
      await database.put('characters', 'brann-c', {
        'id': 'brann-c',
        'name': 'Brann',
        'role': 'npc',
        'description': 'The smith.',
      });
      await saveCampaignRows(
        database,
        campaignId,
        campaign: {
          'additional_npc_ids': ['brann-c'],
        },
      );
    });

    List<String> messages() => [
      for (final item in requests.last['messages'] as List) messageText(item),
    ];

    String turnSection() =>
        promptLayers(messages()[0])
            .singleWhere((layer) => layer.name == ContextAssembly.turnHeading)
            .content;

    test('reach the engine only, never the player-visible context', () async {
      final provider = direct([
        reply('Time passes.', [forged, notes]),
        reply('Time passes.'),
        reply('Brann shrugs.'),
      ]);
      await play(provider, 'I look around');
      expect((await facts()).single.pinned, isFalse);

      // Nothing names Brann: the fact is not sent, the notes are.
      await play(provider, 'I wait');
      expect(messages().join('\n'), isNot(contains('forged the stolen key')));
      expect(
        turnSection(),
        contains(
          '$npcPrivateNotesHeading\n- Plans to sell the key to the guild.',
        ),
      );

      await play(provider, 'I ask Brann about the key');
      final sent = messages();
      expect(
        turnSection(),
        contains('$hiddenFactsHeading\n- Brann forged the stolen key.'),
      );
      expect(turnSection(), contains('Plans to sell the key to the guild.'));
      // Only in the per-turn part, never in the cached fixed text (#532).
      final fixed = promptLayers(sent[0])
          .where((layer) => layer.name != ContextAssembly.turnHeading)
          .map((layer) => layer.content)
          .join('\n');
      expect(fixed, isNot(contains('forged the stolen key')));
      expect(fixed, isNot(contains('Plans to sell')));
      for (final message in sent.skip(1)) {
        expect(message, isNot(contains('forged the stolen key')));
        expect(message, isNot(contains('Plans to sell')));
        expect(message, isNot(contains(hiddenFactsHeading)));
        expect(message, isNot(contains(npcPrivateNotesHeading)));
      }
    });

    test('about the primary NPC reach the engine on a later turn that names '
        'nothing (#658)', () async {
      const lied = {
        'type': 'memory',
        'updates': {
          'character': 'Edrin',
          'content': 'He lied to Ari about his brother.',
          'visibility': 'director',
        },
        'reason': 'Edrin hid the truth.',
      };
      final provider = direct([
        reply('Edrin looks away.', [lied]),
        reply('Time passes.'),
        reply('Time passes.'),
        reply('Time passes.'),
        reply('Time passes.'),
      ]);
      await play(provider, 'I ask Edrin about his family');
      for (final input in ['I wait', 'I look around', 'I wait', 'I sit']) {
        await play(provider, input);
        final sent = messages();
        expect(
          turnSection(),
          contains(
            '$hiddenFactsHeading\n'
            '- Edrin remembers: He lied to Ari about his brother.',
          ),
          reason: input,
        );
        final fixed = promptLayers(sent[0])
            .where((layer) => layer.name != ContextAssembly.turnHeading)
            .map((layer) => layer.content)
            .join('\n');
        expect(fixed, isNot(contains('lied to Ari')), reason: input);
        for (final message in sent.skip(1)) {
          expect(message, isNot(contains('lied to Ari')), reason: input);
          expect(message, isNot(contains(hiddenFactsHeading)), reason: input);
        }
      }
    });
  });

  test('a restore puts the facts back as the kept turn left them', () async {
    final provider = direct([
      reply('One.', [trust]),
      reply('Two.', [
        dusk,
        {
          'type': 'relationship',
          'updates': {
            'from': 'Edrin',
            'to': 'Ari',
            'value': -0.8,
            'visibility': 'player',
          },
        },
      ]),
    ]);
    await play(provider, 'one');
    await play(provider, 'two');
    expect(await facts(), hasLength(2));

    await database.restoreCampaignTo(campaignId, 1);

    final kept = await facts();
    expect((kept.single.record as Relationship).value, 0.5);
  });

  group('a restore and pins (#554)', () {
    const pinnedMemory = {
      'type': 'memory',
      'updates': {
        'character': 'Edrin',
        'content': 'Ari swore to find the lost bell.',
        'visibility': 'player',
        'importance': 0.95,
      },
    };

    Future<CampaignFact> fact(String id) async =>
        (await facts()).singleWhere((fact) => fact.id == id);

    test("keeps the player's pins and unpins", () async {
      final provider = direct([
        reply('One.', [pinnedMemory, dusk]),
        reply('Two.'),
      ]);
      await play(provider, 'one');
      await play(provider, 'two');
      final memory = (await facts()).singleWhere((f) => f.record is Memory);
      final world = (await facts()).singleWhere((f) => f.record is WorldFact);
      expect(memory.pinned, isTrue, reason: 'pinned by its importance');
      expect(world.pinned, isFalse);
      final service = NpcStateService(database);
      await service.setPinned(campaignId, memory.id, pinned: false);
      await service.setPinned(campaignId, world.id, pinned: true);
      final pinnedAt = (await fact(world.id)).pinnedAt;

      // The latest snapshot, then an earlier one that still has both.
      for (final sequence in [2, 1]) {
        await database.restoreCampaignTo(campaignId, sequence);
        final unpinned = await fact(memory.id);
        expect(unpinned.pinned, isFalse, reason: 'restore to $sequence');
        expect(unpinned.playerUnpinned, isTrue);
        final pinned = await fact(world.id);
        expect(pinned.pinned, isTrue, reason: 'restore to $sequence');
        expect(pinned.playerPinned, isTrue);
        expect(pinned.pinnedAt, pinnedAt);
      }
    });

    test('rolls back a later pin the model made, and later facts', () async {
      final provider = direct([
        reply('One.', [trust]),
        reply('Two.', [
          {
            'type': 'relationship',
            'updates': {
              'from': 'Edrin',
              'to': 'Ari',
              'value': 0.9,
              'visibility': 'player',
              'pinned': true,
            },
          },
          dusk,
        ]),
      ]);
      await play(provider, 'one');
      await play(provider, 'two');
      final relationship = (await facts()).singleWhere(
        (f) => f.record is Relationship,
      );
      expect(relationship.pinned, isTrue);
      expect(relationship.playerPinned, isFalse);
      expect(await facts(), hasLength(2));

      await database.restoreCampaignTo(campaignId, 1);

      final kept = (await facts()).single;
      expect(kept.id, relationship.id);
      expect(kept.pinned, isFalse);
      expect((kept.record as Relationship).value, 0.5);
    });

    test('removes a later fact even when the player pinned it', () async {
      final provider = direct([
        reply('One.', [trust]),
        reply('Two.', [dusk]),
      ]);
      await play(provider, 'one');
      await play(provider, 'two');
      final world = (await facts()).singleWhere((f) => f.record is WorldFact);
      await NpcStateService(database)
          .setPinned(campaignId, world.id, pinned: true);

      await database.restoreCampaignTo(campaignId, 1);

      expect((await facts()).single.record, isA<Relationship>());
    });
  });

  group('the NPC state screen', () {
    test('shows the facts that belong to the NPC', () async {
      await play(
        direct([
          reply('Edrin takes the coin.', [
            tollMemory,
            secretMemory,
            trust,
            dusk,
            smuggling,
          ]),
        ]),
        'pay the toll',
      );
      final service = NpcStateService(database);

      final view = await service.load(campaignId);
      expect(texts(view.memories), ['Ari paid the toll in silver.']);
      expect(scores(view.relationships), [
        (name: 'Ari: owes a favour', value: 0.5),
      ]);
      expect(texts(view.worldFacts), ['The harbour closes at dusk.']);
      expect(view.directorMemories, isEmpty);
      expect(view.directorWorldFacts, isEmpty);

      await service.directorMode.set(campaignId, on: true);
      final director = await service.load(campaignId);
      expect(texts(director.memories), ['Ari paid the toll in silver.']);
      expect(texts(director.directorMemories), ['The silver was false.']);
      expect(texts(director.directorWorldFacts), ['Edrin smuggles salt.']);
    });

    test('leaves out the facts of other characters', () async {
      await play(
        direct([
          reply('Ari counts coins.', [
            {
              'type': 'memory',
              'updates': {
                'character': 'Ari',
                'content': 'The purse is lighter.',
                'visibility': 'player',
              },
            },
            {
              'type': 'relationship',
              'updates': {
                'from': 'Ari',
                'to': 'Edrin',
                'value': -0.5,
                'visibility': 'player',
              },
            },
          ]),
        ]),
        'count coins',
      );

      final view = await NpcStateService(database).load(campaignId);
      expect(view.isEmpty, isTrue);
    });
  });
}
