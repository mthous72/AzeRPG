// What may give a slot or a feature use back outside a rest (#1327).
import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'engine/srd_support.dart' show sheetJson;

const env = EngineEnv();

CharacterSheet sheet(String cls, int level) => CharacterSheet.validate(
  sheetJson(cls: cls, level: level, subclass: null).map(
    (key, value) => MapEntry(
      key,
      key == 'subclass' && level >= 3
          ? switch (cls) {
              'wizard' => 'evoker',
              'warlock' => 'fiend-patron',
              'monk' => 'warrior-of-the-open-hand',
              _ => 'champion',
            }
          : value,
    ),
  ),
);

MechanicalCharacter one(Map<String, int> resources, Map<String, int> spent) =>
    MechanicalCharacter(
      characterId: 'id',
      name: 'Ari',
      state: MechanicalState.validate({
        'level': 4,
        'resources': resources,
        'resources_spent': spent,
      }, env),
    );

MechanicalResult restore(
  MechanicalCharacter who,
  CharacterSheet? by,
  String resource, {
  int amount = 1,
  String action = 'I wait.',
  bool shortRest = false,
}) {
  final turn = Turn.validate({
    'campaign_id': 'c',
    'player_input': action,
    'narration': '-',
    'proposed_updates': [
      {
        'type': mechanicalChangeProposal,
        'payload': {
          'character': 'player',
          'change': resourceRestoredChange,
          'resource': resource,
          'amount': amount,
        },
        'reason': 'The story says so.',
        'source': 'model',
      },
      if (shortRest)
        {
          'type': mechanicalChangeProposal,
          'payload': {'character': 'player', 'change': shortRestChange},
          'reason': 'They rest.',
          'source': 'model',
        },
    ],
  }, env);
  return applyMechanicalProposals(
    turn,
    {'player': who},
    env: env,
    aid: Aid(
      turnId: 't',
      sheets: {'player': FighterSheet(sheet: by)},
    ),
  );
}

int spent(MechanicalResult result, String key) =>
    result.characters['player']!.state.resourcesSpent[key] ?? 0;

void main() {
  final wizard = sheet('wizard', 4);
  MechanicalCharacter caster() => one(
    {'spell_slots_1': 4, 'spell_slots_2': 3, 'arcane_recovery': 1},
    {'spell_slots_1': 3, 'spell_slots_2': 2},
  );

  test('the story alone gives nothing back', () {
    final result = restore(caster(), wizard, 'spell_slots_1');
    expect(spent(result, 'spell_slots_1'), 3);
    expect(result.rejected, hasLength(1));
  });

  test('Arcane Recovery gives slot levels up to half the level, once', () {
    final result = restore(
      caster(),
      wizard,
      'spell_slots_1',
      amount: 3,
      action: 'I use Arcane Recovery.',
    );
    expect(spent(result, 'spell_slots_1'), 1);
    expect(spent(result, 'arcane_recovery'), 1);
    final again = restore(
      result.characters['player']!,
      wizard,
      'spell_slots_1',
      action: 'I use Arcane Recovery.',
    );
    expect(spent(again, 'spell_slots_1'), 1);
    expect(again.rejected, hasLength(1));
  });

  test('no more comes back than was spent', () {
    final result = restore(
      one({'spell_slots_1': 4, 'arcane_recovery': 1}, {'spell_slots_1': 1}),
      wizard,
      'spell_slots_1',
      amount: 5,
      action: 'I use Arcane Recovery.',
    );
    expect(spent(result, 'spell_slots_1'), 0);
  });

  test('a short rest taken this turn brings it', () {
    final result = restore(caster(), wizard, 'spell_slots_2', shortRest: true);
    expect(spent(result, 'spell_slots_2'), 1);
  });

  test('a feature the character lacks gives nothing', () {
    final result = restore(
      one({'focus_points': 4}, {'focus_points': 2}),
      wizard,
      'focus_points',
      action: 'Uncanny Metabolism!',
    );
    expect(spent(result, 'focus_points'), 2);
  });

  test('with no sheet, a counted resource stays spent', () {
    final result = restore(
      caster(),
      null,
      'spell_slots_1',
      action: 'I use Arcane Recovery.',
    );
    expect(spent(result, 'spell_slots_1'), 3);
  });

  test('a resource of their own is left to the story', () {
    final result = restore(
      one({'luck_stones': 3}, {'luck_stones': 2}),
      null,
      'luck_stones',
    );
    expect(spent(result, 'luck_stones'), 1);
  });

  test('initiative tops up Superior Inspiration to two', () {
    final bard = one({'bardic_inspiration': 4}, {'bardic_inspiration': 4});
    final back = restoredOnInitiative(bard, sheet('bard', 18));
    expect(back.state.remainingResources['bardic_inspiration'], 2);
    expect(back.lines.single, contains('Superior Inspiration'));
    expect(restoredOnInitiative(bard, sheet('bard', 17)).lines, isEmpty);
  });

  test('Persistent Rage waits for the last Rage, and works once', () {
    final barbarian = sheet('barbarian', 15);
    final some = one({'rage': 5, 'persistent_rage': 1}, {'rage': 4});
    expect(restoredOnInitiative(some, barbarian).lines, isEmpty);
    final none = one({'rage': 5, 'persistent_rage': 1}, {'rage': 5});
    final back = restoredOnInitiative(none, barbarian);
    expect(back.state.remainingResources['rage'], 5);
    expect(back.state.remainingResources['persistent_rage'], 0);
    final used = one(
      {'rage': 5, 'persistent_rage': 1},
      {'rage': 5, 'persistent_rage': 1},
    );
    expect(restoredOnInitiative(used, barbarian).lines, isEmpty);
    expect(classResourcesOf(barbarian)['persistent_rage'], 1);
  });

  test('a sheet counts the features', () {
    expect(classResourcesOf(wizard)['arcane_recovery'], 1);
    expect(classResourcesOf(sheet('warlock', 2))['magical_cunning'], 1);
    expect(classResourcesOf(sheet('monk', 2))['uncanny_metabolism'], 1);
  });
}
