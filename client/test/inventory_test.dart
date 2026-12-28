// Items and gold that change during play (#570): a character picks up,
// uses and loses items and gains and spends gold, the story keeps the list,
// and the prompt and the Characters view show it.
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

import 'campaign_characters_test.dart' show giveSheet, wizardSheet;
import 'engine/srd_support.dart';
import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/message_text.dart';
import 'support/sse.dart';

const campaignId = 'c';
const userId = 'user-c';
const npcId = 'npc-c';

Map<String, dynamic> change(
  String type, {
  String character = 'player',
  String? item,
  int? amount,
}) => {
  'type': 'mechanical_change',
  'updates': {
    'character': character,
    'change': type,
    'item': ?item,
    'amount': ?amount,
  },
  'reason': 'The story says so.',
};

String reply(String narration, [List<Object?> proposals = const []]) =>
    jsonEncode({'narration': narration, 'proposals': proposals});

/// A character carrying [inventory].
MechanicalState carrying(List<String> inventory) => MechanicalState.validate({
  'hit_points_current': 10,
  'hit_points_maximum': 10,
  'inventory': inventory,
});

MechanicalResult apply(
  List<Map<String, dynamic>> proposals, {
  required MechanicalState player,
}) => applyMechanicalProposals(
  Turn.validate({
    'id': 'turn-1',
    'campaign_id': campaignId,
    'player_input': 'act',
    'narration': 'Time passes.',
    'proposed_updates': proposals,
  }),
  {
    MechanicalTarget.player: MechanicalCharacter(
      characterId: userId,
      name: 'Ari',
      state: player,
    ),
    MechanicalTarget.npc: MechanicalCharacter(
      characterId: npcId,
      name: 'Edrin',
      state: carrying(['Lantern', '3 GP']),
    ),
  },
);

List<String> inventoryOf(
  MechanicalResult result, [
  String target = MechanicalTarget.player,
]) => result.characters[target]!.state.inventory;

List<String> problems(MechanicalResult result) => [
  for (final rejected in result.rejected) rejected.problem,
];

void main() {
  group('items', () {
    test('picking up an item adds it, before the gold', () {
      final result = apply([
        change(itemGainedChange, item: 'Rope'),
      ], player: carrying(['Dagger', '10 GP']));

      expect(inventoryOf(result), ['Dagger', 'Rope', '10 GP']);
      expect(result.outcomes.single.summary, 'Ari gets Rope.');
      expect(result.changed, {MechanicalTarget.player});
      // Not in the audit history: its change types are the backend's.
      expect(
        result.characters[MechanicalTarget.player]!.state.auditHistory,
        isEmpty,
      );
    });

    test('an item already carried has its quantity raised', () {
      final result = apply([
        change(itemGainedChange, item: 'arrows', amount: 5),
      ], player: carrying(['Arrows (x20)', 'Dagger']));

      expect(inventoryOf(result), ['Arrows (x25)', 'Dagger']);
      expect(result.outcomes.single.summary, 'Ari gets 5 arrows.');
    });

    test('a second of an item is a quantity', () {
      final result = apply([
        change(itemGainedChange, item: 'Dagger'),
      ], player: carrying(['Dagger']));

      expect(inventoryOf(result), ['Dagger (x2)']);
    });

    test('drinking a potion removes it', () {
      final result = apply([
        change(itemUsedChange, item: 'Healing Potion'),
      ], player: carrying(['Healing Potion', 'Rope']));

      expect(inventoryOf(result), ['Rope']);
      expect(result.outcomes.single.summary, 'Ari uses Healing Potion.');
    });

    test('using one of several leaves the rest', () {
      final result = apply([
        change(itemUsedChange, item: 'healing potion'),
      ], player: carrying(['Healing Potion (x3)']));

      expect(inventoryOf(result), ['Healing Potion (x2)']);
    });

    test('losing an item, or some of it, takes it away', () {
      final result = apply([
        change(itemLostChange, item: 'Rope'),
        change(itemLostChange, item: 'Arrows', amount: 15),
      ], player: carrying(['Rope', 'Arrows (x20)']));

      expect(inventoryOf(result), ['Arrows (x5)']);
      expect(
        [for (final o in result.outcomes) o.summary],
        ['Ari loses Rope.', 'Ari loses 15 Arrows.'],
      );
    });

    test('an item is found by part of its name when that is unambiguous', () {
      final result = apply([
        change(itemUsedChange, item: 'potion'),
      ], player: carrying(['Potion of Healing', 'Rope']));

      expect(inventoryOf(result), ['Rope']);
      expect(result.outcomes.single.summary, 'Ari uses Potion of Healing.');
    });

    test('is refused for an item the character lacks, too few, or two', () {
      final result = apply(
        [
          change(itemUsedChange, item: 'Healing Potion'),
          change(itemLostChange, item: 'Arrows', amount: 30),
          change(itemUsedChange, item: 'Potion'),
        ],
        player: carrying([
          'Arrows (x20)',
          'Potion of Healing',
          'Potion of Speed',
        ]),
      );

      expect(problems(result), [
        'the character does not have it',
        'the character has too few of it',
        'it names more than one item',
      ]);
      expect(result.changed, isEmpty);
    });

    test('an NPC\'s items change too, by name', () {
      final result = apply([
        change(itemLostChange, character: 'npc', item: 'Lantern'),
      ], player: carrying(const []));

      expect(inventoryOf(result, MechanicalTarget.npc), ['3 GP']);
    });

    group('a change with no character (#1274)', () {
      Map<String, dynamic> unnamed(String type, {String? item, int? amount}) {
        final proposal = change(type, item: item, amount: amount);
        (proposal['updates'] as Map).remove('character');
        return proposal;
      }

      test('is the player\'s', () {
        final result = apply([
          unnamed(itemGainedChange, item: 'Dagger'),
          unnamed(goldChangedChange, amount: -4),
        ], player: carrying(['10 GP']));

        expect(problems(result), isEmpty);
        expect(inventoryOf(result), ['Dagger', '6 GP']);
        expect(result.changed, {MechanicalTarget.player});
      });

      test('is refused with no player character, as in a game master '
          'story', () {
        final result = applyMechanicalProposals(
          Turn.validate({
            'id': 'turn-1',
            'campaign_id': campaignId,
            'player_input': 'act',
            'narration': 'Time passes.',
            'proposed_updates': [unnamed(itemGainedChange, item: 'Dagger')],
          }),
          {
            'Edrin': MechanicalCharacter(
              characterId: npcId,
              name: 'Edrin',
              state: carrying(const []),
            ),
          },
        );

        expect(problems(result), ['it names no character of the campaign']);
        expect(result.changed, isEmpty);
      });

      test('a potion a healing already used is not used again', () {
        final result = applyMechanicalProposals(
          Turn.validate({
            'id': 'turn-1',
            'campaign_id': campaignId,
            'player_input': 'act',
            'narration': 'Time passes.',
            'proposed_updates': [
              {
                'type': 'mechanical_change',
                'updates': {
                  'character': 'player',
                  'change': 'healing',
                  'with': 'Potion of Healing',
                },
                'reason': 'The story says so.',
              },
              unnamed(itemUsedChange, item: 'Potion of Healing'),
            ],
          }),
          {
            MechanicalTarget.player: MechanicalCharacter(
              characterId: userId,
              name: 'Ari',
              state: carrying(['Potion of Healing (x2)']),
            ),
          },
          harm: RolledHarm(
            roll: (severity, index) => 1,
            heal: (using, by, caster, index, {paidLevel, size, missing = 0}) =>
                (amount: 1, cost: HealingCost.none),
          ),
        );

        expect(problems(result), isEmpty);
        expect(inventoryOf(result), ['Potion of Healing (x2)']);
      });
    });

    test('a bad item or amount is refused', () {
      final result = apply([
        change(itemGainedChange),
        change(itemGainedChange, item: '10 GP'),
        change(itemGainedChange, item: 'Rope (x2)'),
        change(itemGainedChange, item: 'x' * 101),
        change(itemGainedChange, item: 'Rope', amount: 0),
        change(itemGainedChange, item: 'Rope', amount: 100),
        change(itemGainedChange, item: 'Rope', character: 'nobody'),
      ], player: carrying(const []));

      expect(result.rejected, hasLength(7));
      expect(result.changed, isEmpty);
    });

    test('a field a change does not have is refused', () {
      final result = apply([
        {
          'type': 'mechanical_change',
          'updates': {
            'character': 'player',
            'change': itemGainedChange,
            'item': 'Rope',
            'condition': 'prone',
          },
        },
      ], player: carrying(const []));

      expect(problems(result), ['it has fields a change does not have']);
    });

    test('a character carries only so many things', () {
      final full = carrying([
        for (var i = 0; i < maxInventoryEntries; i++) 'Item $i',
      ]);
      final result = apply([
        change(itemGainedChange, item: 'Item 3'),
        change(itemGainedChange, item: 'One more'),
      ], player: full);

      // More of what is carried still fits; a new thing does not.
      expect(inventoryOf(result).length, maxInventoryEntries);
      expect(problems(result), ['the character carries too many things']);
    });
  });

  group('gold', () {
    test('gaining gold adds to what there is, or starts it', () {
      final more = apply([
        change(goldChangedChange, amount: 5),
      ], player: carrying(['Dagger', '10 GP']));
      final first = apply([
        change(goldChangedChange, amount: 5),
      ], player: carrying(['Dagger']));

      expect(inventoryOf(more), ['Dagger', '15 GP']);
      expect(more.outcomes.single.summary, 'Ari gains 5 GP (15 GP).');
      expect(inventoryOf(first), ['Dagger', '5 GP']);
    });

    test('spending gold takes it, and the last of it takes the entry', () {
      final result = apply([
        change(goldChangedChange, amount: -4),
        change(goldChangedChange, amount: -6),
      ], player: carrying(['10 GP', 'Dagger']));

      expect(inventoryOf(result), ['Dagger']);
      expect(
        [for (final o in result.outcomes) o.summary],
        ['Ari loses 4 GP (6 GP left).', 'Ari loses 6 GP (0 GP left).'],
      );
    });

    test('spending more than there is, or nothing, is refused', () {
      final result = apply([
        change(goldChangedChange, amount: -11),
        change(goldChangedChange, amount: 0),
        change(goldChangedChange, amount: 100001),
        change(goldChangedChange),
        change(goldChangedChange, item: 'Rope', amount: 1),
      ], player: carrying(['10 GP']));

      expect(problems(result), [
        'the character has too little money',
        'its amount is not a whole number in range',
        'its amount is not a whole number in range',
        'its amount is not a whole number in range',
        'it has fields a change does not have',
      ]);
      expect(inventoryOf(result), ['10 GP']);
    });

    test('gold in several entries is added up', () {
      final result = apply([
        change(goldChangedChange, amount: 1),
      ], player: carrying(['4 GP', 'Rope', '6 GP']));

      expect(inventoryOf(result), ['Rope', '11 GP']);
    });

    test('a sale is an item and gold', () {
      final result = apply([
        change(itemLostChange, item: 'Gem'),
        change(goldChangedChange, amount: 50),
      ], player: carrying(['Gem', '2 GP']));

      expect(inventoryOf(result), ['52 GP']);
    });
  });

  group('coins (#1275)', () {
    Map<String, dynamic> paid(int amount, Object? coin) {
      final proposal = change(goldChangedChange, amount: amount);
      (proposal['updates'] as Map)['coin'] = coin;
      return proposal;
    }

    test('a price in silver and copper costs that much, with change', () {
      final result = apply([
        paid(-4, 'silver'),
        paid(-3, 'copper pieces'),
      ], player: carrying(['Rope', '12 GP']));

      expect(inventoryOf(result), ['Rope', '11 GP', '5 SP', '7 CP']);
      expect(
        [for (final o in result.outcomes) o.summary],
        [
          'Ari loses 4 SP (11 GP, 6 SP left).',
          'Ari loses 3 CP (11 GP, 5 SP, 7 CP left).',
        ],
      );
    });

    test('coins gained add up into larger ones', () {
      final result = apply([
        paid(15, 'Silvers'),
        paid(1, 'platinum'),
        paid(1, 'EP'),
      ], player: carrying(['5 CP']));

      expect(inventoryOf(result), ['12 GP', '5 CP']);
    });

    test('with no coin named it is gold', () {
      final result = apply([
        change(goldChangedChange, amount: -2),
      ], player: carrying(['3 GP', '1 SP']));

      expect(inventoryOf(result), ['1 GP', '1 SP']);
    });

    test('more than is carried, or an unknown coin, is refused', () {
      final result = apply([
        paid(-11, 'silver'),
        paid(-1, 'shells'),
        paid(-1, 7),
      ], player: carrying(['1 GP']));

      expect(problems(result), [
        'the character has too little money',
        'its coin is not one of the coins',
        'its coin is not one of the coins',
      ]);
      expect(inventoryOf(result), ['1 GP']);
    });

    test('a coin put on an item change is passed over', () {
      final proposal = change(itemGainedChange, item: 'Bread');
      (proposal['updates'] as Map)['coin'] = 'copper';

      final result = apply([proposal], player: carrying(const []));

      expect(inventoryOf(result), ['Bread']);
    });

    test('money is not an item', () {
      final state = carrying(['Rope', '2 GP', '4 SP', '5 CP']);

      expect(itemsOf(state), ['Rope']);
      expect(copperOf(state), 245);
      expect(isItemName('4 SP'), isFalse);
    });
  });

  group('the words decide the coin (#1275)', () {
    MechanicalResult turn(
      String input, {
      String narration = 'Done.',
      List<Map<String, dynamic>> updates = const [],
      bool payments = true,
    }) => applyMechanicalProposals(
      Turn.validate({
        'id': 'turn-1',
        'campaign_id': campaignId,
        'player_input': input,
        'narration': narration,
        'proposed_updates': updates,
      }),
      {
        MechanicalTarget.player: MechanicalCharacter(
          characterId: userId,
          name: 'Ari',
          state: carrying(['12 GP']),
          sheet: '12 GP',
        ),
      },
      payments: payments,
    );

    Map<String, dynamic> gold(int amount, [String? coin]) {
      final proposal = change(goldChangedChange, amount: amount);
      if (coin != null) (proposal['updates'] as Map)['coin'] = coin;
      return proposal;
    }

    test('amounts are read in words, figures and short forms', () {
      List<String> read(String text) => [
        for (final money in moneyNamed(text))
          '${money.amount} ${money.coin.short}',
      ];

      expect(read('the two copper pieces the baker asks'), ['2 CP']);
      expect(read('one gold and five silver, and we cross'), ['1 GP', '5 SP']);
      expect(read('"Four silvers," he says.'), ['4 SP']);
      expect(read('twenty-five gp or a dozen silver coins'), [
        '25 GP',
        '12 SP',
      ]);
      expect(read('I give her a silver dagger and two gold rings.'), isEmpty);
    });

    test('a coin the model left off or got wrong is the one named', () {
      for (final update in [gold(-4), gold(-4, 'gold')]) {
        final result = turn(
          'I pay him.',
          narration: '"Four silvers," he says, and takes them.',
          updates: [update],
        );

        expect(inventoryOf(result), ['11 GP', '6 SP']);
      }
    });

    test('the stated price is charged whatever the model converted', () {
      final result = turn(
        'I pay one gold and five silver.',
        updates: [gold(-15, 'silver')],
      );

      expect(inventoryOf(result), ['10 GP', '5 SP']);
      expect(
        result.outcomes.single.summary,
        'Ari pays 1 GP, 5 SP (10 GP, 5 SP left).',
      );
    });

    test('a stated payment the model left out is taken', () {
      final result = turn('I pay the ferryman one gold and five silver.');

      expect(inventoryOf(result), ['10 GP', '5 SP']);
      expect(
        result.outcomes.single.summary,
        'Ari pays 1 GP, 5 SP (10 GP, 5 SP left).',
      );
    });

    test('it is charged once, whatever the model records', () {
      final once = turn(
        'I pay the innkeeper five silver.',
        updates: [gold(-5, 'silver'), gold(-5, 'silver'), gold(-50)],
      );
      final off = turn('I pay the innkeeper five silver.', payments: false);

      expect(inventoryOf(once), ['11 GP', '5 SP']);
      expect(off.changed, isEmpty);
    });

    test('money the action states is given is kept once', () {
      const action =
          'A grateful pilgrim presses three silver into my hand and I pocket '
          'them.';
      for (final updates in [
        <Map<String, dynamic>>[],
        [gold(3, 'silver'), gold(3, 'silver')],
      ]) {
        final result = turn(action, updates: updates);

        expect(inventoryOf(result), ['12 GP', '3 SP']);
      }
      expect(statedPayment(action), isNull);
      expect(statedReceipt('I take a room for five silver.'), isNull);
    });

    test('an unclear or unaffordable payment takes nothing', () {
      for (final action in [
        'I offer him five silver.',
        'Do I pay five silver?',
        "I won't pay five silver.",
        'I refuse, and tell him I would not pay five silver.',
        'I pay him 5 gold instead of 10 gold.',
        'He says I owe five silver.',
        'I pay him.',
      ]) {
        expect(statedPayment(action), isNull, reason: action);
      }
      final poor = turn('I pay him fifty gold.');

      expect(poor.changed, isEmpty);
      expect(problems(poor), ['the character has too little money']);
    });
  });

  group('campaign state', () {
    test('the story keeps the items it gave and took', () {
      final card = carrying(['Dagger', '5 GP']);
      final story = carrying(['Dagger', 'Rope', '9 GP']);

      expect(campaignMechanicalState(card: card, story: story).inventory, [
        'Dagger',
        'Rope',
        '9 GP',
      ]);
    });
  });

  group('the prompt', () {
    String instructions({String? sheet}) => mechanicsInstructions(
      player: MechanicalCharacter(
        characterId: userId,
        name: 'Ari',
        state: carrying(['Dagger', '5 GP']),
        sheet: sheet,
      ),
      npc: null,
    );

    test('explains items and gold to a character with a Sheet line', () {
      expect(
        instructions(sheet: 'AC 12; 5 GP; carries Dagger'),
        contains(inventoryInstruction),
      );
    });

    test(
      'says nothing of them without one, so those prompts are as before',
      () {
        expect(instructions(), isNot(contains(inventoryInstruction)));
      },
    );
  });

  group('the Characters view', () {
    late MemoryDatabase database;

    setUp(() async {
      database = MemoryDatabase();
      await saveCampaignRows(database, campaignId);
      await giveSheet(database, userId, wizardSheet());
    });

    Future<List<String>> equipment() async {
      final loaded = await CampaignCharactersService(
        database,
        rules: () async => loadSrdRules(),
      ).load(campaignId);
      return playSheetOf(
        loaded.characters.first,
        rules: loaded.rules,
      ).section('equipment')!.lines;
    }

    test('shows the sheet\'s items until the story changes them', () async {
      expect(await equipment(), [
        'Quarterstaff (equipped) — 1d6 bludgeoning; Versatile (1d8)',
        'Dagger (x2) — 1d4 piercing; Finesse, Light, Thrown (Range 20/60)',
        '5 GP',
      ]);
    });

    test('shows what the story left: used, picked up and gold', () async {
      await EngineStateStore(database).saveMechanicalState(
        campaignId,
        userId,
        MechanicalState.validate({
          'hit_points_current': 10,
          'hit_points_maximum': 10,
          'inventory': [
            'Quarterstaff',
            'Dagger',
            'Healing Potion (x2)',
            '12 GP',
          ],
        }),
      );

      expect(await equipment(), [
        'Quarterstaff (equipped) — 1d6 bludgeoning; Versatile (1d8)',
        'Dagger — 1d4 piercing; Finesse, Light, Thrown (Range 20/60)',
        'Healing Potion (x2)',
        '12 GP',
      ]);
    });

    test('an item the story took away is gone', () async {
      await EngineStateStore(database).saveMechanicalState(
        campaignId,
        userId,
        MechanicalState.validate({
          'hit_points_current': 10,
          'hit_points_maximum': 10,
          'inventory': ['Dagger (x2)'],
        }),
      );

      expect(await equipment(), [
        'Dagger (x2) — 1d4 piercing; Finesse, Light, Thrown (Range 20/60)',
      ]);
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
      await state.saveMechanicalState(
        campaignId,
        userId,
        carrying(['Rope', '10 GP']),
      );
    });

    DirectTurnProvider direct(List<String> replies) {
      var next = 0;
      return DirectTurnProvider(
        store: LocalTurnStore(database, recapLabel: 'Recap'),
        sx5: Sx5Loader(sourceUrl: ''),
        narrativeChecks: false,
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

    Future<List<String>> play(
      TurnProvider provider,
      String id, [
      String input = 'act',
    ]) async {
      final outcomes = <String>[];
      await for (final event in provider.stream(
        TurnTrace('r'),
        campaignId: campaignId,
        playerInput: input,
        turnId: id,
      )) {
        if (event case TurnStateOutcome(:final summary)) outcomes.add(summary);
      }
      return outcomes;
    }

    Future<List<String>> inventory() async =>
        (await state.mechanicalState(campaignId, userId))!.inventory;

    test('a stated payment with no money change is taken (#1275)', () async {
      await giveSheet(database, userId, wizardSheet());
      final provider = direct([reply('The ferry crosses.')]);

      final outcomes = await play(provider, 't1', 'I pay him five silver.');

      expect(outcomes, ['Ari pays 5 SP (9 GP, 5 SP left).']);
      expect(await inventory(), ['Rope', '9 GP', '5 SP']);
    });

    test('buys potions, then drinks one', () async {
      final provider = direct([
        reply('Ari buys two potions.', [
          change(itemGainedChange, item: 'Healing Potion', amount: 2),
          change(goldChangedChange, amount: -3),
        ]),
        reply('Ari drinks one.', [
          change(itemUsedChange, item: 'healing potion'),
        ]),
      ]);

      final bought = await play(provider, 't1');
      expect(bought, [
        'Ari gets 2 Healing Potion.',
        'Ari loses 3 GP (7 GP left).',
      ]);
      expect(await inventory(), ['Rope', 'Healing Potion (x2)', '7 GP']);

      final drunk = await play(provider, 't2');
      expect(drunk, ['Ari uses Healing Potion.']);
      expect(await inventory(), ['Rope', 'Healing Potion', '7 GP']);
    });
  });

  test('the prompt of a turn with a sheet explains the changes', () async {
    final database = MemoryDatabase();
    await saveCampaignRows(database, campaignId);
    await giveSheet(database, userId, wizardSheet());
    final requests = <Map<String, dynamic>>[];
    final provider = DirectTurnProvider(
      store: LocalTurnStore(database, recapLabel: 'Recap'),
      sx5: Sx5Loader(sourceUrl: ''),
      narrativeChecks: false,
      openRouter: OpenRouterClient(
        keyStore: FakeKeyStore(key: 'sk-test'),
        httpClient: MockClient.streaming((request, body) async {
          requests.add(
            jsonDecode(await utf8.decoder.bind(body).join())
                as Map<String, dynamic>,
          );
          return sseResponse([
            openRouterDelta(reply('Nothing happens.')),
            openRouterDone,
          ]);
        }),
      ),
    );

    await for (final _ in provider.stream(
      TurnTrace('r'),
      campaignId: campaignId,
      playerInput: 'look',
      turnId: 't1',
    )) {}

    final system = messageText((requests.single['messages'] as List).first);
    expect(system, contains(inventoryInstruction));
  });
}
