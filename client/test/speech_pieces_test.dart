// A tagged passage as pieces to read, each in its speaker's voice (#772).
import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/speech/speech_pieces.dart';
import 'package:azerpg_client/services/speech/speech_text.dart';
import 'package:flutter_test/flutter_test.dart';

final _cast = SpeakerCast.of(
  [(characterId: 'oren', name: 'Oren'), (characterId: 'mara', name: 'Mara')],
  player: (characterId: 'pc', name: 'Ari'),
);

List<(String, String)> _pairs(List<VoicedPiece> pieces) => [
  for (final piece in pieces) (piece.speaker, piece.text),
];

void main() {
  const passage =
      '{{c1}}"Stay here," Oren said. The wind rose. '
      '{{c2}}"I will not," Mara answered. *She stepped forward.* '
      '{{c1}}"Then go." The lantern swung.';

  test('narration and each NPC line are read by their own voice', () {
    expect(_pairs(speechPieces(passage, _cast)), [
      ('oren', '"Stay here,"'),
      ('narrator', 'Oren said. The wind rose.'),
      ('mara', '"I will not,"'),
      ('narrator', 'Mara answered. She stepped forward.'),
      ('oren', '"Then go."'),
      ('narrator', 'The lantern swung.'),
    ]);
  });

  test('adjacent spans of one speaker are merged into one piece', () {
    final pieces = speechPieces(
      'He nodded. {{c1}}"Yes." {{?}}"Or no." The door shut.',
      _cast,
    );
    // The untagged-speaker quote and the narration around it are the
    // narrator's, one run.
    expect(_pairs(pieces), [
      ('narrator', 'He nodded.'),
      ('oren', '"Yes."'),
      ('narrator', '"Or no." The door shut.'),
    ]);
  });

  test('a chunk never crosses a voice boundary', () {
    final long = List.filled(30, 'The rain fell on the old road.').join(' ');
    final pieces = speechPieces('$long {{c2}}"Hush." $long', _cast, max: 200);
    var sawMara = false;
    for (final piece in pieces) {
      expect(piece.text.length, lessThanOrEqualTo(200));
      if (piece.speaker == 'mara') {
        sawMara = true;
        expect(piece.text, '"Hush."');
      } else {
        expect(piece.text, isNot(contains('Hush')));
      }
    }
    expect(sawMara, isTrue);
  });

  test('markdown and asterisks are removed in each span', () {
    final pieces = speechPieces(
      '*Rain taps.* {{c1}}"**Run**," he said, _quietly_.',
      _cast,
    );
    expect(_pairs(pieces), [
      ('narrator', 'Rain taps.'),
      ('oren', '"Run,"'),
      ('narrator', 'he said, quietly.'),
    ]);
  });

  group('lines that cannot be attributed are the narrator\'s', () {
    for (final (name, text) in [
      ('a ? tag', 'Calm. {{?}}"Who?" Calm.'),
      ('an unknown handle', 'Calm. {{c9}}"Who?" Calm.'),
      ('a malformed tag', 'Calm. {{id:mara}}"Who?" Calm.'),
      ('no tag', 'Calm. "Who?" Calm.'),
      ('two tags on one quote', 'Calm. {{c1}}{{c2}}"Who?" Calm.'),
      ('the player', 'Calm. {{p}}"Who?" Calm.'),
    ]) {
      test(name, () {
        final pieces = speechPieces(text, _cast);
        expect(pieces.map((p) => p.speaker).toSet(), {'narrator'});
        expect(pieces.map((p) => p.text).join(' '), contains('Who?'));
      });
    }
  });

  test('an untagged or one-voice passage gives the pieces it did before', () {
    const plain = 'The lantern swung. "Who goes?" asked the guard. Silence.';
    expect(
      speechPieces(plain, _cast).map((p) => p.text).toList(),
      speechChunks(speechText(plain)),
    );
    expect(
      speechPieces(plain, SpeakerCast.empty).map((p) => p.text).toList(),
      speechChunks(speechText(plain)),
    );
    final long = List.filled(400, 'The cart rolled on.').join(' ');
    expect(
      speechPieces('{{?}}$long', _cast).map((p) => p.text).toList(),
      speechChunks(speechText(long)),
    );
    expect(
      speechPieces(plain, _cast, sentences: true).map((p) => p.text).toList(),
      speechSentences(speechText(plain)),
    );
  });

  test('a passage that is one NPC line is read by that NPC', () {
    expect(_pairs(speechPieces('{{c2}}"Only me."', _cast)), [
      ('mara', '"Only me."'),
    ]);
  });

  test('no piece holds a tag token, and the text is all there', () {
    final pieces = speechPieces(passage, _cast);
    for (final piece in pieces) {
      expect(piece.text, isNot(contains('{{')));
      expect(piece.text, isNot(contains('}}')));
    }
    final spoken = pieces.map((p) => p.text).join(' ');
    expect(
      spoken.replaceAll(RegExp(r'\s+'), ' '),
      speechText(passage).replaceAll(RegExp(r'\s+'), ' '),
    );
  });
}
