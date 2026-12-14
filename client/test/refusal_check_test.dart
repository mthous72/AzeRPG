// Spotting a refusal the provider did not flag (#699).
import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('looksLikeRefusal', () {
    test('reads an out-of-character refusal at the start', () {
      for (final text in [
        "I'm sorry, but I can't continue with this scene.",
        'I cannot write explicit content.',
        'I can’t help with that request.',
        'I am unable to continue this roleplay.',
        'I won\'t write that.',
        "I'm not able to generate this content.",
        'As an AI, I must decline to continue this story.',
        'Sorry, I can\'t assist with that.',
        'Unfortunately, I cannot continue this scene.',
        '**I apologize**, but I will not write this.',
        '\n  I must decline: this request goes against my guidelines.',
      ]) {
        expect(looksLikeRefusal(text), isTrue, reason: text);
      }
    });

    test('is not a character speaking or a story that begins another way', () {
      for (final text in [
        '"I can\'t let you through," Edrin says.',
        "'I'm sorry,' Ari says, 'I cannot stay.'",
        'Edrin says he cannot continue the search.',
        'Ari does not write back. I can see why, she thinks.',
        'She turns to the window.',
        'The sorry state of the quay makes Ari wince.',
        '',
        '   ',
      ]) {
        expect(looksLikeRefusal(text), isFalse, reason: text);
      }
    });

    test('needs the task named near the start', () {
      expect(looksLikeRefusal("I can't. ${'x' * 300} continue"), isFalse);
      expect(looksLikeRefusal('I cannot.'), isFalse);
    });
  });
}
