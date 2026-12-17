// Text prepared for the on-device Kokoro voice (#898): everything that is not
// an ordinary word is written out, because the engine drops what it does not
// know.
import 'package:azerpg_client/services/speech/kokoro/kokoro_text.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  String say(String text) => kokoroReadable(text);

  group('numbers', () {
    test('are written as words', () {
      expect(say('You gain 15 gold.'), 'You gain fifteen gold.');
      expect(say('There are 3 doors.'), 'There are three doors.');
      expect(say('0'), 'zero');
      expect(say('100'), 'one hundred');
      expect(say('342'), 'three hundred forty two');
      expect(say('2500'), 'two thousand five hundred');
      expect(say('12345'), 'twelve thousand three hundred forty five');
      expect(say('1,500,000'), 'one million five hundred thousand');
    });

    test('years are read in pairs, other four digit numbers are not', () {
      expect(say('in 1492'), 'in fourteen ninety two');
      expect(say('1900'), 'nineteen hundred');
      expect(say('1905'), 'nineteen oh five');
      expect(say('2024'), 'twenty twenty four');
      expect(say('2000'), 'two thousand');
      expect(say('3000'), 'three thousand');
    });

    test('hyphens in the words are dropped: the engine has none', () {
      expect(say('21'), 'twenty one');
    });

    test('with a leading zero, or too long, are read digit by digit', () {
      expect(say('007'), 'zero zero seven');
      expect(say('1234567890'), contains('one two three four'));
    });

    test('decimals, negatives and ranges', () {
      expect(say('3.5 miles'), 'three point five miles');
      expect(say('0.25'), 'zero point two five');
      expect(say('It is -5 degrees.'), 'It is minus five degrees.');
      expect(say('5-10 goblins'), 'five to ten goblins');
    });

    test('ordinals', () {
      expect(say('the 1st'), 'the first');
      expect(say('the 2nd'), 'the second');
      expect(say('the 3rd'), 'the third');
      expect(say('the 5th'), 'the fifth');
      expect(say('the 12th'), 'the twelfth');
      expect(say('the 20th'), 'the twentieth');
      expect(say('the 22nd'), 'the twenty second');
      expect(say('the 101st'), 'the one hundred first');
    });

    test('fractions, percent and money', () {
      expect(say('HP 12/20'), 'hit points twelve out of twenty');
      expect(say('50%'), 'fifty percent');
      expect(say(r'It costs $5.'), 'It costs five dollars.');
      expect(say(r'$1,200'), 'one thousand two hundred dollars');
      expect(say(r'$2.50'), 'two dollars and fifty cents');
    });
  });

  group('times and dice', () {
    test('times', () {
      expect(say('at 3:15 pm'), 'at three fifteen p m');
      expect(say('at 9:05 a.m.'), 'at nine oh five a m.');
      expect(say('at 12:00'), "at twelve o'clock");
      expect(say('at 3:00 pm'), 'at three p m');
    });

    test('dice', () {
      expect(say('Roll a d20.'), 'Roll a d twenty.');
      expect(say('2d6+3 damage'), 'two d six plus three damage');
      expect(say('1d8 - 1'), 'one d eight minus one');
      expect(say('d100'), 'd one hundred');
    });

    test('a word that only ends in a d and digits is not dice', () {
      expect(say('Mod12'), 'Mod twelve');
      expect(say('x2'), 'x two');
    });
  });

  group('abbreviations and symbols', () {
    test('game abbreviations', () {
      expect(say('Your AC is 15.'), 'Your armor class is fifteen.');
      expect(say('You lose 4 HP.'), 'You lose four hit points.');
      expect(say('The NPC waits.'), 'The N P C waits.');
      expect(say('Make a DC 12 check'), 'Make a D C twelve check');
      expect(say('STR and DEX'), 'strength and dexterity');
    });

    test('a shouted word stays a word; a run with no vowel is spelled', () {
      expect(say('STOP!'), 'STOP!');
      expect(say('RUN NOW'), 'RUN NOW');
      expect(say('the TNT'), 'the T N T');
    });

    test('symbols', () {
      expect(say('salt & pepper'), 'salt and pepper');
      expect(say('2 + 2'), 'two plus two');
      expect(say('item #4'), 'item number four');
      expect(say('half-elf'), 'half elf');
      expect(say('e.g. this'), 'for example this');
    });

    test('quotes, apostrophes and plural possessives', () {
      expect(say('it’s'), "it's");
      expect(say("the elves' camp"), 'the elves camp');
      expect(say("the dragon's lair"), "the dragon's lair");
      expect(say("'tis"), 'tis');
      expect(say('a – b'), 'a, b');
    });
  });

  group('punctuation the engine would turn into a lost word', () {
    test('dialogue quotes are removed', () {
      expect(say('"Hello world," she said.'), 'Hello world, she said.');
      expect(say('She said, “Hello” and left.'), 'She said, Hello and left.');
      expect(say('a "b" c'), 'a b c');
    });

    test('brackets and dashes become a pause', () {
      expect(say('Hello (quietly) again.'), 'Hello, quietly, again.');
      expect(say('(quietly) hello'), 'quietly, hello');
      expect(say('door—and then'), 'door, and then');
      expect(say('door — and then'), 'door, and then');
      expect(say('Wait—'), 'Wait,');
      expect(say('a [b] c'), 'a, b, c');
    });

    test('single quote marks go, apostrophes in words stay', () {
      expect(say("'hello' she said"), 'hello she said');
      expect(say("don't and dragon's"), "don't and dragon's");
    });

    test('a comma is never left before the end of a sentence', () {
      expect(say('Quietly (very).'), 'Quietly, very.');
      expect(say('Hello,,, world'), 'Hello, world');
    });

    test('characters with no sound become spaces', () {
      expect(say('a @ b'), 'a b');
      expect(say('a | b'), 'a b');
    });

    test('words, end punctuation and the ellipsis are kept', () {
      expect(
        say('Wait... what?! Yes; no: maybe.'),
        'Wait... what?! Yes; no: maybe.',
      );
      expect(say('Wait… what?'), 'Wait… what?');
    });
  });

  group('sentences', () {
    test('are cut after the words are written out', () {
      expect(prepareKokoroText('You roll a d20. It is a 17! Nice.'), [
        'You roll a d twenty.',
        'It is a seventeen!',
        'Nice.',
      ]);
    });

    test('dialogue is cut into sentences without its quotes', () {
      expect(prepareKokoroText('"Hello," she said. "Goodbye." He left.'), [
        'Hello, she said.',
        'Goodbye.',
        'He left.',
      ]);
    });

    test('an abbreviation full stop does not end a sentence', () {
      expect(prepareKokoroText('Mr. Vale nods.'), ['Mr. Vale nods.']);
    });

    test('blank text gives none', () {
      expect(prepareKokoroText('  \n '), isEmpty);
    });

    test('a very long sentence is cut at a space', () {
      final long = List.filled(200, 'word').join(' ');
      final sentences = prepareKokoroText(long);
      expect(sentences.length, greaterThan(1));
      for (final sentence in sentences) {
        expect(sentence.length, lessThanOrEqualTo(kokoroSentenceChars));
      }
      expect(sentences.join(' '), long);
    });
  });

  group('numberWords and ordinalWords', () {
    test('cover the edges', () {
      expect(numberWords(19), 'nineteen');
      expect(numberWords(20), 'twenty');
      expect(numberWords(21), 'twenty-one');
      expect(numberWords(999), 'nine hundred ninety-nine');
      expect(numberWords(1000), 'one thousand');
      expect(numberWords(1001), 'one thousand one');
      expect(numberWords(1000000000), 'one billion');
      expect(ordinalWords(100), 'one hundredth');
      expect(ordinalWords(40), 'fortieth');
    });
  });
}
