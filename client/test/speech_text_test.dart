import 'package:azerpg_client/services/speech/speech_text.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('speechText', () {
    test('drops roleplay asterisks and keeps the words', () {
      expect(
        speechText('She *smiles* and says **no**.'),
        'She smiles and says no.',
      );
    });

    test('drops markdown', () {
      const narration =
          '## The Gate\n\n'
          '> An old saying.\n\n'
          '- first\n'
          '2. second\n\n'
          '---\n\n'
          'See [the map](https://example.com) and `the key`, _quietly_.';
      expect(
        speechText(narration),
        'The Gate\n\nAn old saying.\n\nfirst\nsecond\n\n'
        'See the map and the key, quietly.',
      );
    });

    test('keeps dialogue quotes, parentheses and snake_case words', () {
      const narration = '"Run," Mara says (she means it). The old_mill waits.';
      expect(speechText(narration), narration);
    });

    test('leaves arithmetic and lone asterisks alone', () {
      expect(speechText('2 * 3 * 4 is 24'), '2 * 3 * 4 is 24');
    });
  });

  group('speechChunks', () {
    test('gives nothing for blank text', () {
      expect(speechChunks('  \n '), isEmpty);
    });

    test('keeps short text in one piece', () {
      expect(speechChunks('One. Two! Three?'), ['One. Two! Three?']);
    });

    test('splits between sentences and keeps their order', () {
      final chunks = speechChunks('Aaaa aaaa. Bbbb bbbb. Cccc cccc.', max: 22);
      expect(chunks, ['Aaaa aaaa. Bbbb bbbb.', 'Cccc cccc.']);
    });

    test('does not split after an abbreviation or an initial', () {
      final chunks = speechChunks('Mr. Hale met J. Smith. Then rain.', max: 22);
      expect(chunks, ['Mr. Hale met J. Smith.', 'Then rain.']);
    });

    test('keeps ellipses and closing quotes with their sentence', () {
      final chunks = speechChunks(
        '"Wait..." she said. "Now!" He ran.',
        max: 20,
      );
      expect(chunks, ['"Wait..." she said.', '"Now!" He ran.']);
    });

    test('splits at paragraph breaks', () {
      expect(speechChunks('No stop here\n\nNext part', max: 14), [
        'No stop here',
        'Next part',
      ]);
    });

    test('keeps a last fragment without punctuation', () {
      expect(speechChunks('Done. And then', max: 6), ['Done.', 'And', 'then']);
    });

    test('cuts a sentence longer than the limit at a space', () {
      final chunks = speechChunks('one two three four five', max: 10);
      expect(chunks, ['one two', 'three four', 'five']);
      expect(chunks.every((chunk) => chunk.length <= 10), isTrue);
    });

    test('cuts a word longer than the limit', () {
      expect(speechChunks('abcdefghij', max: 4), ['abcd', 'efgh', 'ij']);
    });

    test('a long passage is read in full under the default limit', () {
      final passage = List.filled(200, 'The cart rolled on. ').join();
      final chunks = speechChunks(passage);
      expect(chunks.length, greaterThan(1));
      expect(chunks.every((chunk) => chunk.length <= 3500), isTrue);
      expect(chunks.join(' '), passage.trim());
    });
  });
}
