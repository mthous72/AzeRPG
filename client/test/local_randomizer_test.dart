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
}
