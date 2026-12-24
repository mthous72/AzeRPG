// The NPC action draw (#835) was removed, but turns played with it still show
// what was drawn in the director's journal.
import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a saved draw is one line, with the winner marked', () {
    final lines = savedNpcIntentLines([
      {
        'kind': npcIntentOutcomeKind,
        'payload': {
          'npcs': [
            {
              'name': 'Edrin',
              'chosen': 1,
              'candidates': [
                for (final (action, weight, chance) in [
                  ('mends the net', 3, 0.3),
                  ('watches the sea', 7, 0.7),
                ])
                  {
                    'action': action,
                    'goal': 'keep busy',
                    'weight': weight,
                    'chance': chance,
                  },
              ],
            },
          ],
        },
      },
      {'kind': 'rule_check', 'payload': <String, Object?>{}},
    ]);
    expect(lines, [
      'Edrin: mends the net (keep busy, weight 3, 30%) | '
          '>> watches the sea (keep busy, weight 7, 70%)',
    ]);
  });

  test('anything unreadable is left out', () {
    expect(savedNpcIntentLines(null), isEmpty);
    expect(savedNpcIntentLines('x'), isEmpty);
    expect(
      savedNpcIntentLines([
        {'kind': npcIntentOutcomeKind, 'payload': 'x'},
      ]),
      isEmpty,
    );
  });
}
