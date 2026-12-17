// The names in play on a turn (#472): the other NPCs and known places the
// action or the last turns name, found as whole words.
import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

/// Whether [text] names [name], as [NamesInPlay.find] decides it.
bool finds(String text, String name, {List<String> aliases = const []}) =>
    !NamesInPlay.find(text, [PlayName(name, aliases: aliases)]).isEmpty;

void main() {
  group('a name', () {
    test('is found only as a whole word', () {
      expect(finds('I look for Bran.', 'Brandon'), isFalse);
      expect(finds('I look for Brandon.', 'Bran'), isFalse);
      expect(finds("Bran's boat is gone.", 'Bran'), isTrue);
    });

    test('is found in any case', () {
      expect(finds('WHERE IS BRANN?', 'Brann'), isTrue);
    });

    test('is found by an alias, which puts all its names in play', () {
      final inPlay = NamesInPlay.find('I hail the ferryman.', [
        const PlayName(
          'Ostler Vey',
          aliases: ['the Ferryman'],
          characterId: 'vey',
        ),
        const PlayName('Brann', characterId: 'brann'),
      ]);

      expect(inPlay.characterIds, {'vey'});
      expect(inPlay.mentionedIn('Ostler Vey owes the guild.'), isTrue);
      expect(inPlay.mentionedIn('Brann owes the guild.'), isFalse);
    });

    test('is found across any spaces or punctuation between its words', () {
      for (final text in [
        'Off to the Silver-Gate.',
        'off to the silver  gate',
        'I reach the Silver Gate.',
      ]) {
        expect(finds(text, 'The Silver Gate'), isTrue, reason: text);
      }
      expect(finds("I go to Brann's forge.", "Brann's Forge"), isTrue);
    });

    test('is found without its leading article, unless that is all of it', () {
      expect(finds('Silver Gate at dawn.', 'The Silver Gate'), isTrue);
      expect(finds('I walk to the inn.', 'The'), isTrue);
      expect(finds('I walk to an inn.', 'The'), isFalse);
    });

    test('with no letters or digits finds nothing', () {
      expect(namePattern(' -- '), isNull);
      expect(finds('-- is here.', '--'), isFalse);
    });

    test('is found in any script', () {
      expect(finds("I take Ælfric's oar.", 'Ælfric'), isTrue);
      expect(finds('An Ælfrican ship docks.', 'Ælfric'), isFalse);
    });
  });

  group('the names in play', () {
    test('are none for a blank text', () {
      final inPlay = NamesInPlay.find('  \n ', [const PlayName('Brann')]);

      expect(inPlay.isEmpty, isTrue);
      expect(inPlay.mentionedIn('Brann'), isFalse);
      expect(NamesInPlay.none.isEmpty, isTrue);
    });

    test('are none when the text names no one', () {
      expect(
        NamesInPlay.find('I wait.', [const PlayName('Brann')]).isEmpty,
        isTrue,
      );
    });
  });

  group("a lore fact's keywords (#474)", () {
    test('are found as whole words, in any case, without an article', () {
      final inPlay = NamesInPlay.find('I hail the WARDENS of the bay.', []);
      expect(inPlay.namesAny(['The Wardens']), isTrue);
      expect(inPlay.namesAny(['wardens']), isTrue);
      expect(inPlay.namesAny(['Warden']), isFalse);
      expect(inPlay.namesAny(['bay keeper', 'Ilsa']), isFalse);
    });

    test('are matched when no candidate was found', () {
      final inPlay = NamesInPlay.find('I ask about the flood.', [
        const PlayName('Brann', characterId: 'brann'),
      ]);
      expect(inPlay.isEmpty, isTrue);
      expect(inPlay.hasText, isTrue);
      expect(inPlay.namesAny(['The Great Flood', 'flood']), isTrue);
    });

    test('match nothing in blank text or with nothing in play', () {
      final blank = NamesInPlay.find('  \n ', []);
      expect(blank.hasText, isFalse);
      expect(blank.namesAny(['flood']), isFalse);
      expect(NamesInPlay.none.namesAny(['flood']), isFalse);
      expect(blank.compiledNameCount, 0);
    });

    test('give the same answers with their patterns compiled once (#588)', () {
      const text =
          'At the Silver-Gate, Ælfric asks the WARDENS about '
          "the flood and Brann's forge.";
      final inPlay = NamesInPlay.find(text, []);
      const asked = [
        'The Wardens',
        'wardens',
        'Warden',
        'The Silver Gate',
        'silver gate',
        'Ælfric',
        'Elfric',
        "Brann's Forge",
        'forge',
        'The',
        ' -- ',
        'flood',
        'The Great Flood',
        'bay keeper',
      ];
      // As namesAny answered before its patterns were kept: one fresh
      // pattern per name per call.
      bool fresh(List<String> names) =>
          names.any((name) => namePattern(name)?.hasMatch(text) ?? false);
      for (var round = 0; round < 3; round++) {
        for (final name in asked) {
          expect(inPlay.namesAny([name]), fresh([name]), reason: name);
        }
        expect(inPlay.namesAny(asked), fresh(asked));
        expect(inPlay.namesAny(const ['Warden', 'Elfric']), isFalse);
      }
      // Each name is compiled once, however often it is asked about.
      expect(inPlay.compiledNameCount, asked.toSet().length);
    });
  });

  group('names put in play whatever the text (#658)', () {
    test('hold their IDs and names, and scan no text', () {
      final npc = NamesInPlay.of([
        const PlayName('Mara Vell', aliases: ['Mara'], characterId: 'npc'),
      ]);
      expect(npc.characterIds, {'npc'});
      expect(npc.mentionedIn("Mara's brother is the smuggler."), isTrue);
      expect(npc.mentionedIn('mara vell lied.'), isTrue);
      expect(npc.mentionedIn('Tomas lied.'), isFalse);
      expect(npc.hasText, isFalse);
      expect(npc.namesAny(['Mara']), isFalse);
    });

    test('are none when given none', () {
      expect(NamesInPlay.of(const []).isEmpty, isTrue);
      expect(NamesInPlay.of([const PlayName('...')]).isEmpty, isTrue);
    });
  });
}
