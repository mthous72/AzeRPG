// Roleplay markup on the play screen (#745): asterisks for italics,
// parentheses for the player's notes to the narrator, which are hidden.
import 'package:azerpg_client/services/conversation/roleplay_markup.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('roleplaySpans', () {
    test('text between asterisks is italic, without the asterisks', () {
      expect(roleplaySpans('*draws her sword* Stand back!'), [
        (text: 'draws her sword', italic: true, bold: false),
        (text: ' Stand back!', italic: false, bold: false),
      ]);
    });

    test('double asterisks are bold, not two italics', () {
      expect(roleplaySpans('a **big** *small* b'), [
        (text: 'a ', italic: false, bold: false),
        (text: 'big', italic: false, bold: true),
        (text: ' ', italic: false, bold: false),
        (text: 'small', italic: true, bold: false),
        (text: ' b', italic: false, bold: false),
      ]);
    });

    test('a lone or spaced asterisk is shown as typed', () {
      for (final text in ['2 * 3 * 4', 'a star*', '* not this *', '**']) {
        expect(
            roleplaySpans(text),
            [
              (text: text, italic: false, bold: false),
            ],
            reason: text);
      }
    });

    test('italics do not run across lines', () {
      expect(roleplayPlainText('*one\ntwo*'), '*one\ntwo*');
    });

    test('a one-letter italic works', () {
      expect(roleplaySpans('*a*'), [(text: 'a', italic: true, bold: false)]);
    });

    test('plain text drops the asterisks only', () {
      expect(roleplayPlainText('*nods* Fine. **Now.**'), 'nods Fine. Now.');
      expect(roleplayPlainText(''), '');
    });
  });

  group('withoutDirectives', () {
    test('removes notes and tidies the spaces they leave', () {
      expect(
        withoutDirectives('*draws her sword* (make it tense) Stand back!'),
        '*draws her sword* Stand back!',
      );
      expect(withoutDirectives('I wait (skip to morning).'), 'I wait.');
      expect(
        withoutDirectives('(darker tone) I open the door'),
        'I open the door',
      );
    });

    test('an action of only notes is empty', () {
      expect(withoutDirectives('(skip to morning)'), isEmpty);
      expect(withoutDirectives('  (one) (two)\n\n(three)  '), isEmpty);
    });

    test('nested notes go whole', () {
      expect(withoutDirectives('Go (note (with an aside) here) now'), 'Go now');
    });

    test('an unclosed note and a stray ")" are kept as typed', () {
      expect(withoutDirectives('I agree (mostly'), 'I agree (mostly');
      expect(withoutDirectives('a) first'), 'a) first');
    });

    test('text with no notes is returned unchanged', () {
      const text = '  spaced   out  \n\n\n\nlines ';
      expect(withoutDirectives(text), same(text));
    });

    test('blank lines left by a note collapse to one', () {
      expect(withoutDirectives('Hello\n\n(note)\n\nThere'), 'Hello\n\nThere');
    });
  });
}
