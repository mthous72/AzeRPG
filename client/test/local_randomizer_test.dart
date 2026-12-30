import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/characters/card_greetings.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:azerpg_client/services/local_randomizer.dart';

void main() {
  test('same seed produces the same character draft', () {
    final randomizer = LocalCharacterRandomizer();
    final first = randomizer.generate(seed: 42);
    final second = randomizer.generate(seed: 42);

    expect(first, second);
    expect((first['provenance'] as Map)['seed'], 42);
  });

  test('randomizer constrains role and keeps the written description', () {
    const description =
        'A lighthouse keeper who counts every ship that '
        'passes and writes their names in a ledger.';
    final draft = LocalCharacterRandomizer().generate(
      seed: 7,
      role: 'invalid',
      description: description,
    );

    expect(draft['role'], 'user');
    expect(draft['description'], description);
    expect(draft['name'], isNot(description));
    expect(draft['name'], matches(RegExp(r'^\w+ the \w+$')));
  });

  test('an empty description is generated', () {
    final draft = LocalCharacterRandomizer().generate(seed: 7);

    expect(draft['description'], isNotEmpty);
    expect(draft['name'], matches(RegExp(r'^\w+ the \w+$')));
  });

  test('an NPC is a full card with a voice, and an adult', () {
    final draft = LocalCharacterRandomizer().generate(seed: 7, role: 'npc');

    expect(cardGreetings(draft).first, contains('{{char}}'));
    expect(cardScenario(draft), isNotEmpty);
    expect(cardExampleDialogue(draft), startsWith('<START>'));
    final story = storyDetailsOf(draft)!;
    expect(story.background, isNotEmpty);
    expect(story.speechStyle, isNotEmpty);
    expect(characterAge(draft), greaterThanOrEqualTo(adultAge));
  });

  test('a player character gets no greeting', () {
    final draft = LocalCharacterRandomizer().generate(seed: 7);

    expect(cardGreetings(draft).where((text) => text.isNotEmpty), isEmpty);
    expect(cardExampleDialogue(draft), isNotEmpty);
  });

  test('a written description gets no rolled age', () {
    final draft = LocalCharacterRandomizer().generate(
      seed: 7,
      role: 'npc',
      description: 'Keeps the old mill.',
    );

    expect(characterAge(draft), isNull);
  });

  test('no roll has sexual words or a stock name (#1442)', () {
    final randomizer = LocalCharacterRandomizer();
    for (var seed = 0; seed < 500; seed++) {
      final draft = randomizer.generate(seed: seed, role: 'npc');
      expect(hasSexualContent('$draft'), isFalse, reason: 'seed $seed');
      expect(stockNamesIn(draft), isEmpty, reason: 'seed $seed');
    }
  });
}
