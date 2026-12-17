// Resources and rests (#569): a character spends spell slots, class
// resources and hit dice, and short and long rests restore them, per the
// SRD 5.2.1. The card keeps the maximums; the story keeps what was spent.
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
const turnId = 'turn-1';

Map<String, dynamic> change(
  String type, {
  String character = 'player',
  String? resource,
  int? amount,
}) => {
  'type': 'mechanical_change',
  'updates': {
    'character': character,
    'change': type,
    if (resource != null) 'resource': resource,
    if (amount != null) 'amount': amount,
  },
  'reason': 'The story says so.',
};

String reply(String narration, [List<Object?> proposals = const []]) =>
    jsonEncode({'narration': narration, 'proposals': proposals});

/// A level 4 caster at [current] of 20 hit points, with four level 1 and two
/// level 2 slots, a Constitution of [constitution] and `4d8` hit dice.
MechanicalState caster({
  int current = 20,
  int constitution = 14,
  Map<String, int>? spent,
  int? hitDiceSpent,
  String hitDice = '4d8',
  List<String> conditions = const [],
}) => MechanicalState.validate({
  'hit_points_current': current,
  'hit_points_maximum': 20,
  'hit_dice': hitDice,
  'ability_scores': {
    'strength': 10,
    'dexterity': 10,
    'constitution': constitution,
    'intelligence': 16,
    'wisdom': 10,
    'charisma': 10,
  },
  'resources': {'spell_slots_1': 4, 'spell_slots_2': 2, 'arcane_ward': 3},
  'conditions': conditions,
  if (spent != null) 'resources_spent': spent,
  if (hitDiceSpent != null) 'hit_dice_spent': hitDiceSpent,
});

Turn turnWith(List<Map<String, dynamic>> proposals) => Turn.validate({
  'id': turnId,
  'campaign_id': campaignId,
  'player_input': 'wait',
  'narration': 'Time passes.',
  'proposed_updates': proposals,
});

MechanicalResult apply(
  List<Map<String, dynamic>> proposals, {
  required MechanicalState player,
  Set<String> shortRest = const {},
}) => applyMechanicalProposals(turnWith(proposals), {
  MechanicalTarget.player: MechanicalCharacter(
    characterId: userId,
    name: 'Ari',
    state: player,
    shortRestResources: shortRest,
  ),
  MechanicalTarget.npc: MechanicalCharacter(
    characterId: npcId,
    name: 'Edrin',
    state: MechanicalState.validate({
      'hit_points_current': 8,
      'hit_points_maximum': 8,
    }),
  ),
});

MechanicalState ari(MechanicalResult result) =>
    result.characters[MechanicalTarget.player]!.state;

/// What `n` hit dice of size [size] heal with [modifier], rolled as the
/// engine rolls the first proposal of [turnId].
int rolled(int n, int size, int modifier) {
  final random = PyRandom(hitDiceSeed(turnId, 0));
  var total = 0;
  for (var die = 0; die < n; die++) {
    final roll = random.randint(1, size) + modifier;
    total += roll < 1 ? 1 : roll;
  }
  return total;
}

void main() {
  group('spending', () {
    test('a levelled spell spends a slot of its level', () {
      final result = apply([
        change(resourceSpentChange, resource: 'spell_slots_1'),
      ], player: caster());

      expect(ari(result).resourcesSpent, {'spell_slots_1': 1});
      expect(ari(result).remainingResources['spell_slots_1'], 3);
      expect(
        result.outcomes.single.summary,
        'Ari spends a level 1 spell slot (3 of 4 left).',
      );
      // Not in the audit history: its change types are the backend's.
      expect(ari(result).auditHistory, isEmpty);
    });

    test('a resource is named without regard to case or spaces', () {
      final result = apply([
        change(resourceSpentChange, resource: 'Arcane Ward', amount: 2),
      ], player: caster());

      expect(ari(result).resourcesSpent, {'arcane_ward': 2});
      expect(
        result.outcomes.single.summary,
        'Ari spends 2 arcane ward (1 of 3 left).',
      );
    });

    test(
      'more than is left, or a resource the character lacks, is refused',
      () {
        final result = apply([
          change(resourceSpentChange, resource: 'spell_slots_2', amount: 3),
          change(resourceSpentChange, resource: 'spell_slots_9'),
          change(resourceSpentChange, resource: 'spell_slots_2'),
        ], player: caster());

        expect(
          [for (final r in result.rejected) r.problem],
          ['not enough of it is left', 'the character has no such resource'],
        );
        expect(ari(result).resourcesSpent, {'spell_slots_2': 1});
      },
    );

    test('a feature gives back what was spent, and no more', () {
      final result = apply([
        change(resourceRestoredChange, resource: 'spell_slots_1', amount: 5),
        change(resourceRestoredChange, resource: 'spell_slots_2'),
      ], player: caster(spent: {'spell_slots_1': 2}));

      expect(ari(result).resourcesSpent, isEmpty);
      expect(ari(result).json.containsKey('resources_spent'), isFalse);
      expect(
        result.outcomes.single.summary,
        'Ari regains 2 level 1 spell slots (4 of 4).',
      );
      expect(result.rejected, isEmpty);
    });
  });

  group('a short rest', () {
    test('spends hit dice, rolled with the Constitution modifier', () {
      final result = apply([
        change(shortRestChange, amount: 2),
      ], player: caster(current: 4));
      final healed = rolled(2, 8, 2);

      expect(ari(result).hitPointsCurrent, (4 + healed).clamp(0, 20));
      expect(ari(result).hitDiceSpent, 2);
      expect(
        ari(result).auditHistory.single.changeType,
        MechanicalChangeType.healing,
      );
      expect(ari(result).auditHistory.single.reason, 'short rest');
      expect(
        result.outcomes.single.summary,
        'Ari takes a short rest and spends 2 hit dice: '
        '${ari(result).hitPointsCurrent! - 4} hit points '
        '(${ari(result).hitPointsCurrent}/20).',
      );
    });

    test('the same turn rolls the same dice', () {
      final first = apply([
        change(shortRestChange, amount: 3),
      ], player: caster(current: 1));
      final second = apply([
        change(shortRestChange, amount: 3),
      ], player: caster(current: 1));

      expect(ari(first).hitPointsCurrent, ari(second).hitPointsCurrent);
    });

    test('heals at least 1 a die', () {
      final result = apply([
        change(shortRestChange, amount: 3),
      ], player: caster(current: 4, constitution: 1, hitDice: '4d4'));

      expect(ari(result).hitPointsCurrent, 7);
    });

    test('spends no more hit dice than are left', () {
      final result = apply([
        change(shortRestChange, amount: 5),
      ], player: caster(current: 1, hitDiceSpent: 3));

      expect(ari(result).hitDiceSpent, 4);
      expect(ari(result).hitDiceRemaining, 0);
    });

    test('restores a Pact Magic caster\'s slots', () {
      final warlock = caster(spent: {'spell_slots_1': 2, 'arcane_ward': 1});
      final result = apply(
        [change(shortRestChange)],
        player: warlock,
        shortRest: shortRestResourcesOf('warlock', warlock),
      );

      expect(ari(result).resourcesSpent, {'arcane_ward': 1});
      expect(
        result.outcomes.single.summary,
        'Ari takes a short rest. Spell slots restored.',
      );
      expect(shortRestResourcesOf('wizard', warlock), isEmpty);
    });

    test('at 0 hit points spends no hit dice', () {
      final result = apply([
        change(shortRestChange, amount: 2),
      ], player: caster(current: 0, conditions: ['unconscious']));

      expect(ari(result).hitPointsCurrent, 0);
      expect(result.outcomes, isEmpty);
    });
  });

  group('a long rest', () {
    test('restores hit points, hit dice, slots and resources', () {
      final result = apply(
        [change(longRestChange)],
        player: caster(
          current: 3,
          spent: {'spell_slots_1': 4, 'arcane_ward': 3},
          hitDiceSpent: 2,
        ),
      );

      final after = ari(result);
      expect(after.hitPointsCurrent, 20);
      expect(after.remainingResources, {
        'spell_slots_1': 4,
        'spell_slots_2': 2,
        'arcane_ward': 3,
      });
      expect(after.hitDiceRemaining, 4);
      expect(
        after.json.keys,
        isNot(anyOf(contains('resources_spent'), contains('hit_dice_spent'))),
      );
      expect(after.auditHistory.single.reason, 'long rest');
      expect(
        result.outcomes.single.summary,
        'Ari takes a long rest: hit points, hit dice, spell slots and '
        'resources restored.',
      );
    });

    test('is refused at 0 hit points and for the dead', () {
      expect(
        apply(
          [change(longRestChange)],
          player: caster(current: 0, conditions: ['unconscious']),
        ).rejected.single.problem,
        'the character is at 0 hit points',
      );
      expect(
        apply(
          [change(longRestChange)],
          player: caster(current: 0, conditions: ['unconscious', 'dead']),
        ).rejected.single.problem,
        'the character is dead',
      );
    });

    test('with nothing to restore changes nothing', () {
      final result = apply([change(longRestChange)], player: caster());

      expect(result.outcomes, isEmpty);
      expect(result.rejected, isEmpty);
    });

    test('a field it does not have is refused', () {
      final result = apply([
        change(longRestChange, amount: 2),
      ], player: caster(current: 3));

      expect(
        result.rejected.single.problem,
        'it has fields a change does not have',
      );
    });
  });

  group('campaign state', () {
    test('the card keeps the maximums, so a level-up\'s slots reach play', () {
      MechanicalState card(int slots) => MechanicalState.validate({
        'resources': {'spell_slots_1': slots},
      });
      final story = caster(spent: {'spell_slots_1': 2});

      expect(
        campaignMechanicalState(card: card(4), story: story).remainingResources,
        {'spell_slots_1': 2},
      );
      expect(
        campaignMechanicalState(card: card(5), story: story).remainingResources,
        {'spell_slots_1': 3},
      );
    });

    test('death saves are the story\'s, with a card (#568)', () {
      final card = MechanicalState.validate({
        'hit_points_current': 12,
        'hit_points_maximum': 12,
      });
      final story = MechanicalState.validate({
        'hit_points_current': 0,
        'hit_points_maximum': 12,
        'conditions': ['unconscious'],
        'death_save_successes': 1,
        'death_save_failures': 2,
      });

      final state = campaignMechanicalState(card: card, story: story);

      expect(state.deathSaveSuccesses, 1);
      expect(state.deathSaveFailures, 2);
    });
  });

  group('the prompt', () {
    String instructions(MechanicalState state, {String? sheet}) =>
        mechanicsInstructions(
          player: MechanicalCharacter(
            characterId: userId,
            name: 'Ari',
            state: state,
            sheet: sheet,
          ),
          npc: MechanicalCharacter(
            characterId: npcId,
            name: 'Edrin',
            state: MechanicalState.validate({
              'hit_points_current': 8,
              'hit_points_maximum': 8,
            }),
          ),
        );

    test('explains spending and rests only to a character who can', () {
      expect(instructions(caster()), contains(restInstruction));
      expect(
        instructions(
          MechanicalState.validate({
            'hit_points_current': 8,
            'hit_points_maximum': 8,
          }),
        ),
        isNot(contains(restInstruction)),
      );
    });

    test('says what is left', () {
      final text = instructions(
        caster(spent: {'spell_slots_1': 1}, hitDiceSpent: 1),
      );

      expect(
        text,
        contains(
          'resources: spell slots 1 3 of 4, spell slots 2 2 of 2, '
          'arcane ward 3 of 3; hit dice 3 of 4',
        ),
      );
      // A Sheet line has the slots itself.
      expect(
        instructions(caster(), sheet: 'AC 12'),
        contains('resources: arcane ward 3 of 3'),
      );
    });
  });

  test('the Characters view shows what is left', () {
    final sheet = playSheetOf(
      PlayCharacter(
        id: userId,
        role: PlayCharacterRole.player,
        card: const {'name': 'Ari'},
        story: caster(spent: {'arcane_ward': 1}, hitDiceSpent: 1),
      ),
    );
    List<String> section(String id) =>
        sheet.sections.firstWhere((section) => section.id == id).lines;

    expect(section('vitals'), contains('Hit dice 4d8, 3 left'));
    expect(section('resources'), contains('Arcane Ward: 2 of 3'));
    expect(section('resources'), contains('Spell Slots 1: 4'));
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
      await state.saveMechanicalState(campaignId, userId, caster(current: 9));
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

    Future<List<String>> play(TurnProvider provider, String id) async {
      final outcomes = <String>[];
      await for (final event in provider.stream(
        TurnTrace('r'),
        campaignId: campaignId,
        playerInput: 'act',
        turnId: id,
      )) {
        if (event case TurnStateOutcome(:final summary)) outcomes.add(summary);
      }
      return outcomes;
    }

    test('casts a spell, then rests', () async {
      final provider = direct([
        reply('Ari casts sleep.', [
          change(resourceSpentChange, resource: 'spell_slots_1'),
        ]),
        reply('Ari sleeps through the night.', [change(longRestChange)]),
      ]);

      final cast = await play(provider, 't1');
      expect(cast, contains('Ari spends a level 1 spell slot (3 of 4 left).'));
      final system = messageText((requests.first['messages'] as List).first);
      expect(system, contains(restInstruction));
      expect(
        (await state.mechanicalState(campaignId, userId))!.resourcesSpent,
        {'spell_slots_1': 1},
      );

      final rest = await play(provider, 't2');
      expect(rest, contains(startsWith('Ari takes a long rest')));
      final after = (await state.mechanicalState(campaignId, userId))!;
      expect(after.resourcesSpent, isEmpty);
      expect(after.hitPointsCurrent, 20);
    });
  });
}
