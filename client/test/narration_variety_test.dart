// Narration variety: reading and drawing openings, and finding what the
// last replies overuse.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

String _openings(List<Object?> openings) => jsonEncode({'openings': openings});

const _ideas = ['one', 'two', 'three', 'four', 'five'];

void main() {
  group('openings', () {
    test('are read, with a fence or a lead-in, and tidied', () {
      expect(readOpeningIdeas(_openings(_ideas)), _ideas);
      expect(
        readOpeningIdeas('Here:\n```json\n${_openings(_ideas)}\n```'),
        _ideas,
      );
      expect(readOpeningIdeas(_openings([' a \n b ', 'c', 'd'])).first, 'a b');
    });

    test('a reply that cannot be used gives none', () {
      for (final text in [
        '',
        'no',
        '}{',
        '{"openings": 3}',
        '[]',
        _openings(['one', 'two']),
        _openings(['one', 'one', 'one', 'one']),
        _openings(['one', 2, null, '  ']),
      ]) {
        expect(readOpeningIdeas(text), isEmpty, reason: text);
      }
    });

    test('are capped in number and length', () {
      final read = readOpeningIdeas(
        _openings(['x' * 900, for (var i = 0; i < 9; i++) 'idea $i']),
      );
      expect(read, hasLength(openingIdeaCount));
      expect(read.first.length, lessThanOrEqualTo(maxOpeningIdeaLength));
    });

    test('the draw is the same for a turn and spreads over turns', () {
      final counts = <String, int>{};
      for (var i = 0; i < 500; i++) {
        final idea = drawOpeningIdea(_ideas, 'turn-$i')!;
        expect(drawOpeningIdea(_ideas, 'turn-$i'), idea);
        counts[idea] = (counts[idea] ?? 0) + 1;
      }
      expect(counts.keys.toSet(), _ideas.toSet());
      for (final count in counts.values) {
        expect(count, inInclusiveRange(60, 140));
      }
      expect(drawOpeningIdea(const [], 'turn'), isNull);
    });

    test('the request keeps the adults-only rule and names the player', () {
      final messages = openingIdeaMessages(
        premise: 'A letter must go out.',
        cast: ['Edrin: harbour master'],
        player: 'Ari',
      );
      expect(messages.first.content, contains('Never decide what Ari does'));
      expect(messages.first.content, contains(adultsOnlyRule));
      expect(messages.last.content, contains('A letter must go out.'));
      final story = openingIdeaMessages(premise: '', cast: const []);
      expect(story.first.content, isNot(contains('Never decide what')));
      expect(story.last.content, isNot(contains('Premise')));
    });

    test('the text is empty without a draw', () {
      expect(openingIdeaText(null), '');
      expect(openingIdeaText('A rope snaps.'), contains('- A rope snaps.'));
    });
  });

  group('overused wording', () {
    test('needs three replies', () {
      const text = 'The cold lamp burns in the window.';
      expect(overusedWording([text, text]).count, 0);
      expect(overusedWordingText(const OverusedWording()), '');
    });

    test('finds a phrase three replies share, once', () {
      final found = overusedWording([
        'Dust falls. He taps the brass rail with one boot, waiting.',
        'Nobody moves. She taps the brass rail with one boot.',
        'A cart passes and Tam taps the brass rail with one boot again.',
        'Something else happens entirely here.',
      ]);
      expect(found.phrases, ['taps the brass rail with one']);
    });

    test('names and plain words alone are not a phrase', () {
      final found = overusedWording(
        [
          'Edrin of the Silver Gate is in the hall.',
          'Then Edrin of the Silver Gate is up.',
          'So Edrin of the Silver Gate is out.',
        ],
        names: ['Edrin', 'The Silver Gate'],
      );
      expect(found.phrases, isEmpty);
    });

    test('finds first words, gestures and spoken endings', () {
      final found = overusedWording([
        for (final verb in ['lifts', 'turns', 'drops', 'folds'])
          'Edrin $verb a page, his eyes narrow. "The $verb tide," he says. "Go."',
      ]);
      expect(found.starts, ['edrin']);
      expect(found.gestures, ['any mention of eyes, a gaze or a glance']);
      expect(found.endsOnSpeech, isTrue);
      final text = overusedWordingText(found);
      expect(text, contains('- "edrin" as its first word'));
      expect(text, contains('- a spoken line at its end'));
      expect(text, contains('Never mention this note.'));
    });

    test('a habit that has stopped is no longer named', () {
      final found = overusedWording([
        for (var i = 0; i < 3; i++) 'His eyes find mark $i.',
        for (final thing in ['rope', 'bell', 'plank', 'gull', 'coin'])
          'A $thing drops and rolls away.',
      ]);
      expect(found.gestures, isEmpty);
    });

    test('hidden speaker tags are not wording', () {
      final found = overusedWording([
        for (final word in ['Stay', 'Wait', 'Run', 'Look'])
          '{{c1}}"$word," someone calls from $word lane.',
      ]);
      expect(overusedWordingText(found), isNot(contains('c1')));
    });

    test('names at most a few phrases', () {
      final reply = [
        for (var i = 0; i < 30; i++) 'word${i}a word${i}b word${i}c word${i}d.',
      ].join(' ');
      expect(
        overusedWording([reply, reply, reply]).phrases.length,
        lessThanOrEqualTo(maxOverusedPhrases),
      );
    });
  });
}
