import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('starting prompts (#834)', () {
    test('the list is about 30 to 40 distinct short prompts', () {
      expect(startingPrompts.length, inInclusiveRange(30, 40));
      expect(startingPrompts.toSet().length, startingPrompts.length);
      for (final item in startingPrompts) {
        expect(item.length, lessThan(80));
      }
    });

    test('a turn is dealt two different prompts, the same every time', () {
      final dealt = dealStartingPrompts('turn-1');
      expect(dealt.length, startingPromptCount);
      expect(dealt.toSet().length, startingPromptCount);
      expect(startingPrompts, containsAll(dealt));
      expect(dealStartingPrompts('turn-1'), dealt);
    });

    test('another turn ID is dealt other prompts (Regenerate)', () {
      final seen = {
        for (var i = 0; i < 20; i++) dealStartingPrompts('turn-$i').join('|'),
      };
      expect(seen.length, greaterThan(10));
    });

    test('the text offers them as optional and names no player', () {
      final text = startingPromptsText(['a debt they remember']);
      expect(text, contains('- a debt they remember'));
      expect(text, contains('optional'));
      expect(text.toLowerCase(), isNot(contains('player')));
      expect(startingPromptsText(const []), '');
    });
  });
}
