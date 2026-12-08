import 'package:flutter_test/flutter_test.dart';

import 'package:azerpg_client/services/local_randomizer.dart';

void main() {
  test('same seed produces the same character draft', () {
    final randomizer = LocalCharacterRandomizer();
    final first =
        randomizer.generate(seed: 42, concept: 'A retired sky captain');
    final second =
        randomizer.generate(seed: 42, concept: 'A retired sky captain');

    expect(first, second);
    expect(first['name'], 'A retired sky captain');
    expect((first['provenance'] as Map)['seed'], 42);
  });

  test('randomizer constrains role and preserves the concept', () {
    final draft = LocalCharacterRandomizer().generate(
      seed: 7,
      role: 'invalid',
      concept: 'A lighthouse keeper',
    );

    expect(draft['role'], 'user');
    expect(draft['name'], 'A lighthouse keeper');
  });
}
