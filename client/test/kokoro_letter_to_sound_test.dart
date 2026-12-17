// Guessed pronunciations for names the Kokoro engine does not know (#898),
// and the word-list entries made from them.
import 'dart:io';

import 'package:azerpg_client/services/speech/kokoro/kokoro_lexicon.dart';
import 'package:azerpg_client/services/speech/kokoro/letter_to_sound.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  /// The symbols the engine accepts: the first column of its tokens.txt.
  final tokens = {
    for (final line in File('test/support/kokoro_tokens.txt').readAsLinesSync())
      if (line.trim().isNotEmpty) line.split(' ').first,
  };

  group('pronounce', () {
    test('writes every sound as a symbol the engine accepts', () {
      const words = [
        'thrandor',
        'eldrinwyn',
        'kaelith',
        'zephyra',
        'morgrim',
        'tavern',
        'waterdeep',
        'baldur',
        'xanthe',
        'ilmater',
        'queen',
        'phoenix',
        'knight',
        'wright',
        'gnome',
        'church',
        'night',
        'beautiful',
        'jazz',
        'yvonne',
        'quixotic',
        'sheoldred',
        'aeon',
        'ghost',
        'tchaikovsky',
      ];
      for (final word in words) {
        final sounds = pronounce(word);
        expect(sounds, isNotNull, reason: word);
        for (final symbol in sounds!.split(' ')) {
          expect(tokens, contains(symbol), reason: '$word: $symbol');
        }
      }
    });

    test('puts one stress mark before the first vowel', () {
      final sounds = pronounce('thrandor')!.split(' ');
      expect(sounds.where((s) => s == 'ˈ'), hasLength(1));
      expect(sounds, ['θ', 'ɹ', 'ˈ', 'æ', 'n', 'd', 'ɔ', 'ɹ']);
    });

    test('is the same for any capitalization, and for the same word', () {
      expect(pronounce('THRANDOR'), pronounce('thrandor'));
      expect(pronounce('Thrandor'), pronounce('thrandor'));
    });

    test('knows common patterns', () {
      expect(pronounce('name'), 'n ˈ A m');
      expect(pronounce('night'), 'n ˈ I t');
      expect(pronounce('queen'), 'k w ˈ i n');
      expect(pronounce('ship'), 'ʃ ˈ ɪ p');
      expect(pronounce('knife'), 'n ˈ I f');
      expect(pronounce('thing'), 'θ ˈ ɪ ŋ');
    });

    test('folds accents, drops what it has no sound for, and gives up', () {
      expect(pronounce('Zoë'), pronounce('zoe'));
      expect(pronounce('naïve'), pronounce('naive'));
      expect(pronounce('d20'), pronounce('d'));
      expect(pronounce(''), isNull);
      expect(pronounce('123'), isNull);
      expect(pronounce('日本'), isNull);
    });

    test('a doubled consonant is one sound', () {
      expect(pronounce('bell'), pronounce('bel'));
    });
  });

  group('possessive', () {
    test('adds s, z or iz by the last sound', () {
      expect(possessive('k ˈ æ t'), 'k ˈ æ t s');
      expect(possessive('d ˈ ɹ æ ɡ ə n'), 'd ˈ ɹ æ ɡ ə n z');
      expect(possessive('f ˈ ɑ k s'), 'f ˈ ɑ k s ᵻ z');
      expect(possessive(' '), isNull);
    });
  });

  group('the word list', () {
    late KokoroLexicon lexicon;
    late List<String> lists;

    setUp(() {
      lists = [
        'dragon d ˈ ɹ æ ɡ ə n\ncat k ˈ æ t\nfox f ˈ ɑ k s\nthe ð i\n',
        'tavern t ˈ æ v ə n\nit\'s ɪ t s\n',
      ];
      lexicon = KokoroLexicon.fromTexts(lists);
    });

    test('knows the words in its lists, in any case', () {
      expect(lexicon.contains('dragon'), isTrue);
      expect(lexicon.contains('Dragon'), isTrue);
      expect(lexicon.contains('tavern'), isTrue);
      expect(lexicon.contains("it's"), isTrue);
      expect(lexicon.contains('thrandor'), isFalse);
      expect(lexicon.contains("dragon's"), isFalse);
      expect(lexicon.length, 6);
    });

    test('learns a word added to it', () {
      lexicon.add('Thrandor');
      expect(lexicon.contains('thrandor'), isTrue);
    });

    test('finds the words in text as the engine splits them', () {
      expect(kokoroWordsIn("The dragon's lair, don't go! Zoë 15 gold."), [
        "the",
        "dragon's",
        "lair",
        "don't",
        "go",
        "zoë",
        "gold",
      ]);
    });

    test('lists no entries when every word is known', () {
      expect(
        kokoroEntriesFor(['the', 'dragon'], lexicon, () => lists),
        isEmpty,
      );
    });

    test('writes an entry for an unknown name', () {
      final lines = kokoroEntriesFor(['thrandor'], lexicon, () => lists);
      expect(lines, ['thrandor ${pronounce('thrandor')}']);
    });

    test("makes a possessive from its base word's real sounds", () {
      final lines = kokoroEntriesFor(
        ["dragon's", "cat's", "fox's"],
        lexicon,
        () => lists,
      );
      expect(lines, contains("dragon's d ˈ ɹ æ ɡ ə n z"));
      expect(lines, contains("cat's k ˈ æ t s"));
      expect(lines, contains("fox's f ˈ ɑ k s ᵻ z"));
    });

    test("makes a possessive of an unknown name from the rules", () {
      final lines = kokoroEntriesFor(["eldrinwyn's"], lexicon, () => lists);
      expect(lines.single, startsWith("eldrinwyn's "));
      expect(lines.single, endsWith(' z'));
      expect(lines.single, contains(pronounce('eldrinwyn')!));
    });

    test('reads the lists only when a possessive needs a base word', () {
      var reads = 0;
      Iterable<String> counted() {
        reads++;
        return lists;
      }

      kokoroEntriesFor(['thrandor', 'the'], lexicon, counted);
      expect(reads, 0);
      kokoroEntriesFor(["dragon's"], lexicon, counted);
      expect(reads, 1);
    });

    test('gives no entry for a word with no usable letters', () {
      expect(kokoroEntriesFor(['日本'], lexicon, () => lists), isEmpty);
    });
  });
}
