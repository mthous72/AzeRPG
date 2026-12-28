// The same turn gives the same dice (docs/plans/dice-and-story-lookup.md):
// a story of every kind of roll is played in two campaigns, and what was
// rolled and what it did is compared with what was recorded. A change here is
// a change of play: UPDATE_SAME_DICE=1 records it, and the diff is the review.
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/settings/advanced_features_store.dart';
import 'package:azerpg_client/services/settings/encounters_store.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'engine/srd_support.dart' as srd;
import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/message_text.dart';
import 'support/sse.dart';

const _id = 'c';
const _people = {'user-c': 'Ari', 'npc-c': 'Edrin', 'mara': 'Mara'};

/// How many turns, after the first [_drawnFrom], ask for an encounter.
const _drawn = 16;
const _drawnFrom = 22;
final _recorded = File('../fixtures/campaigns/same-dice.json');

/// What the rules check answers, and what the story then reports.
typedef _Turn = (Map<String, dynamic> plan, List<Map<String, dynamic>> story);

Map<String, dynamic> _check(
  String kind,
  String ability, {
  String? skill,
  String difficulty = 'moderate',
  String? who,
}) => {
  'kind': kind,
  'ability': ability,
  'skill': skill,
  'difficulty': difficulty,
  'reason': 'It is not sure.',
  'character': ?who,
};

Map<String, dynamic> _change(String who, String change, [Map? more]) => {
  'type': 'mechanical_change',
  'updates': {'character': who, 'change': change, ...?more},
};

Map<String, dynamic> _attack(String who, String whom, [String? using]) => {
  'attacker': who,
  'target': whom,
  'with': ?using,
};

const _trap = {
  'type': 'hazard',
  'updates': {
    'name': 'Dart Trap',
    'trigger': 'stepping on the loose flagstone',
    'ability': 'dexterity',
    'difficulty': 'moderate',
    'severity': 'serious',
  },
};
const _lock = {
  'type': 'feature',
  'updates': {
    'kind': 'lock',
    'name': 'Iron Gate',
    'opens': 'the vault',
    'difficulty': 'moderate',
  },
};
const _secret = {
  'type': 'feature',
  'updates': {
    'kind': 'secret',
    'name': 'Sliding Panel',
    'opens': 'a dry cellar',
    'difficulty': 'moderate',
  },
};

/// A story of every roll of the plan's first table. [a] is who acts most,
/// [b] the bard and [target] how a change names someone.
List<_Turn> _story(String a, String b, String Function(String) target) {
  final gameMaster = target(a) == a;
  final by = gameMaster ? a : null;
  Map<String, dynamic> meets(String id, String how, [Map? more]) => {
    'id': id,
    'how': how,
    'character': ?by,
    ...?more,
  };
  Map<String, dynamic> gear(String item, bool on) => {
    'name': a,
    'item': item,
    'on': on,
  };
  final sneak = _check('skill', 'dexterity', skill: 'stealth', who: by);
  final bandits = [
    {'name': 'Bandit', 'like': 'Bandit'},
    {'name': 'Wolf', 'like': 'Wolf'},
    // One that lasts, and one whose breath recharges.
    {'name': 'Ogre', 'like': 'Ogre'},
    {'name': 'Hound', 'like': 'Hell Hound'},
  ];
  return [
    // Checks and saves, as they are and with what the action takes off.
    ({'check': sneak}, [_trap, _lock, _secret]),
    (
      {
        'check': sneak,
        'gear': [gear('Chain Mail', false)],
      },
      [],
    ),
    ({'check': _check('saving_throw', 'constitution', who: by)}, []),
    (
      {'check': _check('ability', 'strength', who: by, difficulty: 'hard')},
      [
        _change(target(a), 'condition_added', {
          'condition': 'poisoned',
          'save': 'constitution',
          'difficulty': 'hard',
          'lasts': 'minute',
          'from': 'the dart',
        }),
      ],
    ),
    // With the condition, if the save failed, and its repeat save.
    (
      {
        'check': sneak,
        'gear': [gear('Chain Mail', true)],
      },
      [],
    ),
    // A trap, a lock and a secret.
    ({'check': null, 'hazard': meets('H1', 'searches')}, []),
    ({'check': null, 'hazard': meets('H1', 'triggers')}, []),
    ({'check': null, 'feature': meets('F1', 'opens')}, []),
    ({'check': null, 'feature': meets('F2', 'searches')}, []),
    (
      {
        'check': null,
        'feature': meets('F1', 'unlocks', {'with': 'knock'}),
      },
      [],
    ),
    // Healing, and what the story rolls.
    (
      {'check': null},
      [
        _change(target(a), 'damage', {'severity': 'deadly'}),
        _change(target(a), 'healing', {
          'with': 'Healing Word',
          'by': target(b),
        }),
        _change(target(b), 'damage', {'severity': 'serious'}),
        _change(target(b), 'healing', {'with': 'Potion of Healing'}),
      ],
    ),
    // A held die on a check, from this turn's gift.
    (
      {
        'check': _check('ability', 'intelligence', difficulty: 'hard', who: by),
        'inspire': [
          {'by': b, 'to': a},
        ],
      },
      [],
    ),
    // A fight: weapons, a bow, a spell, cover, gear changed first, then on.
    (
      {
        'check': null,
        'attacks': [
          _attack(a, 'Bandit', 'Longsword'),
          _attack(b, 'Wolf', 'Vicious Mockery'),
        ],
        'foes': bandits,
      },
      [],
    ),
    (
      {
        'check': null,
        'attacks': [_attack(a, 'Ogre', 'Longbow')],
        'gear': [gear('Longbow', true), gear('Shield', false)],
        'cover': {'Ogre': 'half', b: 'three-quarters'},
      },
      [],
    ),
    (
      {
        'check': sneak,
        'attacks_need_check': true,
        'attacks': [_attack(a, 'Ogre'), _attack('Mara', 'Hound', 'fists')],
        'inspire': [
          {'by': b, 'to': 'Mara'},
        ],
      },
      [],
    ),
    (
      {
        'check': null,
        'attacks': [
          _attack(b, 'Hound', 'Healing Word'),
          _attack(b, 'Hound', 'Rapier'),
          _attack(a, 'Ogre', 'Longsword'),
        ],
      },
      [
        _change(target(b), 'healing', {
          'with': 'Healing Word',
          'by': target(b),
        }),
      ],
    ),
    for (var n = 0; n < 4; n++)
      (
        {
          'check': null,
          'attacks': [
            _attack(a, n.isEven ? 'Ogre' : 'Hound', 'Longsword'),
            _attack(b, 'Hound', 'Vicious Mockery'),
          ],
        },
        [],
      ),
    // A hazard nobody set, in the armor of that same action.
    (
      {
        'check': null,
        'gear': [gear('Leather Armor', true)],
        'hazard': {
          'id': null,
          'how': 'triggers',
          'character': ?by,
          'name': 'Rockfall',
          'trigger': 'a shout',
          'ability': 'dexterity',
          'difficulty': 'hard',
          'severity': 'minor',
        },
      },
      [],
    ),
    // Rests, then dying.
    (
      {'check': null},
      [
        _change(target(a), 'short_rest', {'amount': 2}),
      ],
    ),
    ({'check': sneak}, [_change(target(a), 'long_rest')]),
    // What the engine brings (see [_drawn]).
    for (var n = 0; n < _drawn; n++)
      (
        {
          'check': null,
          'gear': [gear('Shield', n.isEven)],
        },
        [_change(target(a), 'long_rest')],
      ),
    for (var n = 0; n < 5; n++)
      (
        {'check': null},
        [
          _change(target(a), 'damage', {'severity': 'deadly'}),
        ],
      ),
    for (var n = 0; n < 3; n++) ({'check': null}, []),
  ];
}

Future<void> _save(MemoryDatabase database, {required bool gameMaster}) async {
  await saveCampaignRows(
    database,
    _id,
    campaign: {
      'play_style': 'rules',
      'additional_npc_ids': ['mara'],
      if (gameMaster) 'story_kind': 'game_master',
    },
  );
  await database.put('characters', 'mara', {
    'id': 'mara',
    'name': 'Mara',
    'role': 'npc',
    'description': 'A guard.',
    'mechanical': {
      'armor_class': 12,
      'hit_points_current': 11,
      'hit_points_maximum': 11,
    },
  });
  for (final (id, json) in [
    (
      'user-c',
      srd.sheetJson(
        level: 5,
        subclass: 'champion',
        equipment: [
          srd.item('chain-mail', 'Chain Mail', equipped: true),
          srd.item('shield', 'Shield', equipped: true),
          srd.item('longsword', 'Longsword', equipped: true),
          srd.item('longbow', 'Longbow'),
          srd.item('arrows-20', 'Arrows (20)'),
          srd.item('leather-armor', 'Leather Armor'),
        ],
      ),
    ),
    (
      'npc-c',
      srd.sheetJson(
        cls: 'bard',
        subclass: 'lore',
        level: 3,
        base: const [8, 14, 13, 10, 12, 15],
        bonuses: const {'charisma': 2, 'dexterity': 1},
        equipment: [
          srd.item('leather-armor', 'Leather Armor', equipped: true),
          srd.item('rapier', 'Rapier', equipped: true),
          srd.item('potion-of-healing', 'Potion of Healing', quantity: 2),
        ],
        spells: [srd.spell('healing-word'), srd.spell('vicious-mockery')],
      ),
    ),
  ]) {
    final row = (await database.get('characters', id))!;
    await database.put('characters', id, {
      ...row,
      if (gameMaster) 'role': 'npc',
      'mechanical': sheetMechanical(
        deriveSheet(CharacterSheet.validate(json), srd.loadSrdRules()),
        const {},
      ),
      'extensions': {...?row['extensions'] as Map?, characterSheetKey: json},
    });
  }
  if (gameMaster) {
    final row = (await database.get('campaigns', _id))!
      ..remove('user_character_id')
      ..['additional_npc_ids'] = ['user-c', 'mara'];
    await database.put('campaigns', _id, row);
  }
  await database.putSetting(AdvancedFeaturesStore.key, true);
}

Future<void> _heal(EngineStateStore states) async {
  for (final id in _people.keys) {
    final state = await states.mechanicalState(_id, id);
    if (state == null || !isDown(state)) continue;
    await states.saveMechanicalState(
      _id,
      id,
      MechanicalState.validate({
        ...state.json,
        'hit_points_current': state.hitPointsMaximum,
        'conditions': <String>[],
        'death_save_successes': null,
        'death_save_failures': null,
      }),
    );
  }
}

/// Plays the story and says what each turn showed, asked the story, and left.
Future<List<Map<String, dynamic>>> _play({required bool gameMaster}) async {
  final database = MemoryDatabase();
  await _save(database, gameMaster: gameMaster);
  final store = LocalTurnStore(database, recapLabel: 'Recap');
  final states = EngineStateStore(database);
  final encounters = EncountersStore(database);
  final played = <Map<String, dynamic>>[];
  final turns = _story(
    'Ari',
    'Edrin',
    (name) => gameMaster
        ? name
        : const {'Ari': 'player', 'Edrin': 'npc'}[name] ?? name,
  );
  for (final (index, (plan, story)) in turns.indexed) {
    // The engine brings something of its own in these.
    final drawn = index > _drawnFrom && index <= _drawnFrom + _drawn;
    await encounters.set(_id, on: drawn);
    // One is asked for, the rest are rolled.
    if (index == _drawnFrom + _drawn) {
      await encounters.request(_id, on: true);
    }
    // Everyone is well again, so that one bad turn does not end the story.
    if (index <= _drawnFrom + _drawn) await _heal(states);
    var asked = '';
    var requests = 0;
    final provider = DirectTurnProvider(
      store: store,
      sx5: Sx5Loader(sourceUrl: ''),
      narrativeChecks: true,
      openRouter: OpenRouterClient(
        keyStore: FakeKeyStore(key: 'sk-test'),
        httpClient: MockClient.streaming((request, body) async {
          final sent = jsonDecode(await utf8.decoder.bind(body).join()) as Map;
          final messages = [
            for (final message in sent['messages'] as List)
              messageText(message as Object),
          ];
          requests++;
          final String answer;
          if (messages.first.startsWith('Say where the characters are')) {
            answer =
                '{"place": "enemy", "threat": "close", "terrain": "mountain"}';
          } else if (messages.first.contains('"attacks"') &&
              !messages.first.contains('"narration"')) {
            answer = jsonEncode(plan);
          } else {
            asked = messages.join('\n\n');
            answer = jsonEncode({
              'narration': 'The rain goes on over the camp.',
              'proposals': [
                for (final one in story) {...one, 'reason': 'It happens.'},
              ],
            });
          }
          return sseResponse([openRouterDelta(answer), openRouterDone]);
        }),
      ),
    );
    final shown = <String>[];
    await for (final event in provider.stream(
      TurnTrace('r'),
      campaignId: _id,
      playerInput: 'We press on.',
      turnId: 'dice-${gameMaster ? 'gm' : 'player'}-$index',
    )) {
      if (event case TurnStateOutcome(:final summary)) shown.add(summary);
    }
    final fight = savedFight(await store.listTurns(_id));
    played.add({
      'turn': index,
      'shown': shown,
      if (Platform.environment['SAME_DICE_PROMPTS'] == '1') ...{
        'requests': requests,
        'prompt': asked,
      },
      'after': {
        for (final MapEntry(:key, :value) in _people.entries)
          if (await states.mechanicalState(_id, key) case final state?)
            value: {
              for (final MapEntry(:key, :value) in state.json.entries)
                if (const {
                  'hit_points_current',
                  'conditions',
                  'gear_worn',
                  'resources',
                  'death_save_failures',
                  'armor_class',
                }.contains(key))
                  key: value,
            },
        if (fight != null)
          'foes': [for (final foe in fight.foes) '${foe.name}: ${foe.status}'],
      },
    });
  }
  return played;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every kind of roll gives the dice it gave before', () async {
    final played = {
      'player': await _play(gameMaster: false),
      'game master': await _play(gameMaster: true),
    };
    const encoder = JsonEncoder.withIndent(' ');
    if (Platform.environment['SAME_DICE_OUT'] case final out?) {
      await File(out).writeAsString('${encoder.convert(played)}\n');
      return;
    }
    if (Platform.environment['UPDATE_SAME_DICE'] == '1') {
      await _recorded.writeAsString('${encoder.convert(played)}\n');
    }
    final before = jsonDecode(await _recorded.readAsString()) as Map;
    for (final MapEntry(:key, :value) in played.entries) {
      for (final (index, turn) in value.indexed) {
        expect(
          jsonDecode(jsonEncode(turn)),
          (before[key] as List)[index],
          reason: '$key turn $index',
        );
      }
    }
  });
}
