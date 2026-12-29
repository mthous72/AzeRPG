// Font of Magic and the Pearl of Power, picked from the Use menu (#1376).
import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'engine/srd_support.dart' show sheetJson;

const env = EngineEnv();

final sorcerer = CharacterSheet.validate(
  sheetJson(cls: 'sorcerer', subclass: 'draconic-sorcery', level: 5),
);

MechanicalState state(
  Map<String, int> spent, {
  List<String> inventory = const [],
  List<String> attuned = const [],
}) => MechanicalState.validate({
  'resources': {
    'spell_slots_1': 4,
    'spell_slots_2': 3,
    'spell_slots_3': 2,
    'sorcery_points': 5,
  },
  'resources_spent': spent,
  'inventory': inventory,
  if (attuned.isNotEmpty) 'attuned': attuned,
}, env);

void main() {
  test('a slot becomes points, up to the most they can have', () {
    final after = useMagic(
      'Convert a level 3 slot',
      state({'sorcery_points': 2}),
      sorcerer,
    ).state;
    expect(after.resourcesSpent, {'spell_slots_3': 1});
  });

  test('points become a spent slot, at its cost', () {
    final after = useMagic(
      'Create a level 2 slot',
      state({'spell_slots_2': 1}),
      sorcerer,
    ).state;
    expect(after.resourcesSpent, {'sorcery_points': 3});
  });

  test('what would do nothing is not listed', () {
    expect(magicOptions(state({}), sorcerer), isEmpty);
    expect(
      [
        for (final one in magicOptions(
          state({'sorcery_points': 1, 'spell_slots_1': 4}),
          sorcerer,
        ))
          one.name,
      ],
      [
        'Convert a level 2 slot',
        'Convert a level 3 slot',
        'Create a level 1 slot',
      ],
    );
  });

  test('a pearl gives back the highest slot, once', () {
    final held = state(
      {'spell_slots_1': 1, 'spell_slots_3': 1},
      inventory: ['Pearl of Power'],
      attuned: ['pearl of power'],
    );
    final after = useMagic('Pearl of Power', held, sorcerer).state;
    expect(after.resourcesSpent, {'spell_slots_1': 1});
    expect(itemsOf(after), ['Pearl of Power']);
    expect(() => useMagic('Pearl of Power', after, sorcerer), throwsException);
  });

  test('a picked use changes the character and says so', () {
    final who = MechanicalCharacter(
      characterId: 'id',
      name: 'Ari',
      state: state({'sorcery_points': 2}),
    );
    final result = applyItemUse(
      const ItemUse('Convert a level 1 slot'),
      {'player': who},
      campaignId: 'c',
      turnId: 't',
      by: FighterSheet(sheet: sorcerer),
    );
    expect(result.changed, {'player'});
    expect(result.outcomes.single.summary, startsWith('Ari uses Convert'));
  });

  test('what the reply reports again is dropped, and a cast is not', () {
    Map<String, Object> change(String change, String resource) => {
      'change': change,
      'resource': resource,
    };
    const convert = 'Convert a level 2 slot';
    expect(
      repeatsMagic(change(resourceSpentChange, 'spell_slots_2'), convert),
      isTrue,
    );
    expect(
      repeatsMagic(change(resourceRestoredChange, 'sorcery_points'), convert),
      isTrue,
    );
    expect(
      repeatsMagic(change(resourceSpentChange, 'spell_slots_1'), convert),
      isFalse,
    );
    expect(
      repeatsMagic(
        change(resourceSpentChange, 'spell_slots_1'),
        'Pearl of Power',
      ),
      isFalse,
    );
  });
}
