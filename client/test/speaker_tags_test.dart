// Hidden speaker tags in narration (#895, ADR-022): the story model writes
// {{handle}} before each spoken line; the app strips every tag from what is
// shown, copied, spoken, exported and sent to a summary, and parses the tags
// into spans, reading anything it cannot attribute in the narrator voice.
import 'dart:math';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/conversation/conversation_cache.dart';
import 'package:azerpg_client/services/conversation/roleplay_markup.dart';
import 'package:azerpg_client/services/portable/story_exporter.dart';
import 'package:azerpg_client/services/speech/speech_text.dart';
import 'package:azerpg_client/services/turns/last_prompt.dart';
import 'package:azerpg_client/services/turns/turn_record.dart';
import 'package:flutter_test/flutter_test.dart';

final _cast = SpeakerCast.of(
  [
    (characterId: 'id-mara', name: 'Mara'),
    (characterId: 'id-ren', name: 'Ren'),
  ],
  player: (characterId: 'id-kael', name: 'Kael'),
);

const _narrator = NarratorSpeaker();
const _mara = CharacterSpeaker('id-mara');
const _ren = CharacterSpeaker('id-ren');

final _anyTag = RegExp(r'\{\{[^{}\n]{0,40}\}\}');

/// The speakers of [stored]'s dialogue spans, in order.
List<Speaker> _voices(String stored) => [
  for (final span in attributeSpeech(stored, _cast).spans)
    if (span.kind == SpanKind.dialogue) span.speaker,
];

void main() {
  group('stripSpeakerTags', () {
    test('removes only the tokens', () {
      expect(
        stripSpeakerTags('Rain. {{c1}}"Stay," said Mara. {{?}}"Hm."'),
        'Rain. "Stay," said Mara. "Hm."',
      );
    });

    test('removes the malformed shapes models wrote', () {
      expect(
        stripSpeakerTags('{{/teo}}"a" {{id:mara}}"b" {{}}"c"'),
        '"a" "b" "c"',
      );
    });

    test('leaves a brace pair that is not a tag', () {
      final long = '{{${'x' * 41}}}';
      expect(stripSpeakerTags('{{a\nb}} $long {x}'), '{{a\nb}} $long {x}');
    });

    test('holds back a tag still arriving, only while streaming', () {
      for (final partial in ['{', '{{', '{{c', '{{c2}']) {
        expect(stripSpeakerTags('Rain. $partial', streaming: true), 'Rain. ');
      }
      expect(stripSpeakerTags('A {{c2}', streaming: false), 'A {{c2}');
      expect(stripSpeakerTags('Rain {{c1}}', streaming: true), 'Rain ');
    });

    test('never drops or duplicates a visible character (property)', () {
      final random = Random(895);
      const visiblePieces = [
        'Rain tapped. ',
        '"Stay here," ',
        '*Teo shrugs.* ',
        '{{',
        '}}',
        '{',
        '}',
        '\n',
        'é “curly” ',
        '😀',
      ];
      const tags = ['{{c1}}', '{{?}}', '{{/teo}}', '{{id:mara}}', '{{}}'];
      for (var run = 0; run < 300; run++) {
        final stored = StringBuffer();
        for (var i = 0; i < random.nextInt(14); i++) {
          if (random.nextBool()) {
            stored.write(tags[random.nextInt(tags.length)]);
          } else {
            final piece = visiblePieces[random.nextInt(visiblePieces.length)];
            stored.write(piece);
          }
        }
        final stripped = stripSpeakerTags(stored.toString());
        // Only whole tag tokens go: what is left is the visible pieces,
        // plus any loose braces that joined into a token by chance.
        expect(
          stripped,
          stored.toString().replaceAll(_anyTag, ''),
          reason: stored.toString(),
        );
        expect(stripped.length, lessThanOrEqualTo(stored.length));
        // The parser reads the same tag-free text, and its spans cover it
        // with no gap and no overlap.
        final parsed = attributeSpeech(stored.toString(), _cast);
        expect(parsed.text, stripped);
        var at = 0;
        for (final span in parsed.spans) {
          expect(span.start, at);
          expect(span.end, greaterThan(span.start));
          at = span.end;
        }
        expect(at, stripped.length);
      }
    });

    test('a tag-free text is returned as it is', () {
      const text = 'Rain *tapped* "the" window.\n\nA second {paragraph}.';
      expect(stripSpeakerTags(text), text);
    });
  });

  group('tags models get wrong around a line', () {
    /// [stored] read whole, and every start of it read as it streams in.
    void reads(String stored, String shown) {
      expect(stripSpeakerTags(stored), shown, reason: stored);
      expect(attributeSpeech(stored, _cast).text, shown, reason: stored);
      for (var end = 0; end <= stored.length; end++) {
        final partial = stripSpeakerTags(
          stored.substring(0, end),
          streaming: true,
        );
        // Nothing wrong shows on the way: only the start of the end result.
        expect(shown, startsWith(partial.trimRight()), reason: '$end $stored');
      }
    }

    test('a tag in place of the closing quote mark becomes it (#1175)', () {
      reads(
        '{{c1}}"Fine.{{c1}} He turned. {{c1}}"You want to stay."',
        '"Fine." He turned. "You want to stay."',
      );
      reads('{{c1}}“Fine,{{c1}} he said.', '“Fine,” he said.');
      reads('{{c1}}*"Go!{{c1}}* He left.', '*"Go!"* He left.');
      reads('{{c1}}"Fine.{{/c1}} He turned.', '"Fine." He turned.');
    });

    test('at the end of a line or of the text too', () {
      expect(stripSpeakerTags('{{c1}}"Fine.{{c1}}'), '"Fine."');
      reads('{{c1}}"Fine.{{c1}}\n\nHe left.', '"Fine."\n\nHe left.');
      reads('{{c1}}"Fine.{{c1}}\n\n"Go."', '"Fine."\n\n"Go."');
    });

    test('the narration after it is not read as speech', () {
      const stored = '{{c1}}"Fine.{{c1}} He turned. {{c2}}"You stay."';
      final result = attributeSpeech(stored, _cast);

      expect(
        [for (final span in result.spans) span.textIn(result.text)],
        ['"Fine."', ' He turned. ', '"You stay."'],
      );
      expect(_voices(stored), [_mara, _ren]);
    });

    test('a tag before the closing mark goes, and opens nothing', () {
      const stored = '{{c1}}"Tomas.{{c1}}" He waited. {{c2}}"Who?"';
      reads(stored, '"Tomas." He waited. "Who?"');
      expect(_voices(stored), [_mara, _ren]);
    });

    test('a tag in the middle of a line adds no quote mark', () {
      reads('{{c1}}"I saw {{c2}} there."', '"I saw  there."');
    });

    test('a tag after a closed line adds no quote mark', () {
      reads('{{c1}}"Fine."{{c1}} He turned.', '"Fine." He turned.');
      reads('{{c1}}"Fine."{{/c1}} He turned.', '"Fine." He turned.');
      reads('"Fine. He turned.{{c1}} Rain.', '"Fine. He turned. Rain.');
    });

    test('a tag that lacks a closing brace is hidden (#1176)', () {
      const stored = '{{c1}"Tolan." He says the name once.';
      reads(stored, '"Tolan." He says the name once.');
      expect(_voices(stored), [_mara]);
      reads('{{?}“Who?”', '“Who?”');
    });

    test('braces after a tagged line are hidden (#1176)', () {
      const stored = '{{c1}}"The army."}} Edrin waited. {{c2}}"Well?"}}';
      reads(stored, '"The army." Edrin waited. "Well?"');
      expect(_voices(stored), [_mara, _ren]);
    });

    test('other braces are left alone', () {
      for (final text in [
        'She writes {"hi"}.',
        'A {sigh} and {{sigh}"what".',
        '"Untagged."}} Rain.',
        '{{c1} waits.',
        '{{c1}}"Fine." Rain }} falls.',
        '{{c1}}"Fine."} Rain.',
      ]) {
        expect(
          stripSpeakerTags(text),
          text.replaceAll(_anyTag, ''),
          reason: text,
        );
      }
    });
  });

  group('attributeSpeech', () {
    test('the #814 fixture reads narrator, Mara, narrator, Ren, narrator', () {
      const stored =
          'Rain tapped the window. {{c1}}"Stay here," Mara said. '
          '{{c2}}"I\'ll check the door," replied Ren. '
          'Someone whispered, {{?}}"Too late."';
      final result = attributeSpeech(stored, _cast);
      expect(
        [for (final span in result.spans) span.speaker],
        [
          _narrator, // Rain tapped the window.
          _mara,
          _narrator, // Mara said.
          _ren,
          _narrator, // replied Ren. Someone whispered,
          _narrator, // "Too late." (fallback)
        ],
      );
      expect(result.spans[1].textIn(result.text), '"Stay here,"');
      expect(result.spans[3].textIn(result.text), '"I\'ll check the door,"');
      expect(result.tagged, isTrue);
    });

    test('unknown, malformed, missing and ? tags give the narrator', () {
      for (final stored in [
        '{{c9}}"Hi."',
        '{{/c1}}"Hi."',
        '{{id:c1}}"Hi."',
        '{{}}"Hi."',
        '{{?}}"Hi."',
        '"Hi."',
        '{{c1}}{{c2}}"Hi."', // two tags reach one quote: ambiguous
      ]) {
        expect(_voices(stored), [_narrator], reason: stored);
      }
    });

    test('a handle is read in any case and trimmed', () {
      expect(_voices('{{C1}}"Hi."'), [_mara]);
      expect(_voices('{{ c2 }}"Hi."'), [_ren]);
    });

    test('a tag binds to the next quote in its paragraph, past markup', () {
      expect(_voices('{{c1}}*Mara nods.* "Yes."'), [_mara]);
      expect(_voices('{{c1}}  "Yes."'), [_mara]);
      // Not across a paragraph break.
      expect(_voices('{{c1}}Mara nods.\n\n"Yes."'), [_narrator]);
      // A tag with no quote after it binds to nothing.
      expect(_voices('"Yes." {{c1}}'), [_narrator]);
    });

    test('the second half of a split line has the first half\'s speaker', () {
      expect(_voices('{{c1}}"Stay here," Mara said, "and wait."'), [
        _mara,
        _mara,
      ]);
      // A full stop between the quotes ends the line.
      expect(_voices('{{c1}}"Stay," Mara said. "Wait."'), [_mara, _narrator]);
      // Its own tag wins.
      expect(_voices('{{c1}}"Stay," Mara said, {{c2}}"I will."'), [
        _mara,
        _ren,
      ]);
    });

    test('quote marks: straight and curly', () {
      expect(_voices('{{c1}}“Stay.” {{c2}}"Go."'), [_mara, _ren]);
    });

    test('the player handle is accepted but never offered', () {
      expect(_voices('{{p}}"Hi."'), [const PlayerSpeaker('id-kael')]);
      expect(speakerListText(_cast), isNot(contains('Kael')));
      expect(speakerListText(_cast), contains('- c1: Mara'));
      expect(speakerListText(_cast), contains('- c2: Ren'));
    });

    test('a turn with no tag is all narrator and says so', () {
      final result = attributeSpeech('"Stay here," Mara said.', _cast);
      expect(result.tagged, isFalse);
      expect({for (final span in result.spans) span.speaker}, {_narrator});
    });

    test('spans are over the tag-free text, in UTF-16 offsets', () {
      final result = attributeSpeech('😀 {{c1}}"Hi."', _cast);
      expect(result.text, '😀 "Hi."');
      final dialogue = result.spans.last;
      expect(dialogue.textIn(result.text), '"Hi."');
      expect(dialogue.start, 3);
    });
  });

  group('the prompt', () {
    Campaign campaign() => Campaign.validate({
      'id': 'c',
      'title': 'Ash Coast',
      'user_character_id': 'u',
      'primary_npc_id': 'n',
    });

    LoadedCampaignContext load({SpeakerCast? cast}) => loadCampaignContext(
      campaign: campaign(),
      user: Character.validate({'id': 'u', 'name': 'Ari', 'role': 'user'}),
      npc: Character.validate({'id': 'n', 'name': 'Edrin', 'role': 'npc'}),
      sx5Instructions: 'SX-5',
      speakerCast: cast,
    );

    test('has the rule in the fixed layer and the cast in the turn text', () {
      final loaded = load(
        cast: SpeakerCast.of([(characterId: 'n', name: 'Edrin')]),
      );
      expect(loaded.assembly.fixedText, contains(speakerTagContract));
      expect(loaded.assembly.turnText, contains('- c1: Edrin'));
      expect(loaded.assembly.fixedText, isNot(contains('- c1: Edrin')));
    });

    test('is unchanged with no cast', () {
      final without = load();
      expect(without.assembly.protectedText, isNot(contains('Speaker tags')));
      expect(
        load(cast: SpeakerCast.empty).assembly.protectedText,
        without.assembly.protectedText,
      );
    });
  });

  group('every reader of stored narration', () {
    const stored = 'Rain. {{c1}}"Stay here," Mara said. {{?}}"Hm."';
    const clean = 'Rain. "Stay here," Mara said. "Hm."';

    test('a conversation message shows, copies and keeps', () {
      final message = ConversationMessage.story(stored);
      expect(message.text, clean);
      expect(message.source, stored);
      final again = ConversationMessage.fromJson(message.toJson());
      expect(again.text, clean);
      expect(again.source, stored);
      // A message the cache saved before tags is read as it was.
      final old = ConversationMessage.fromJson({
        'text': clean,
        'player': false,
      });
      expect(old.text, clean);
      expect(old.source, clean);
    });

    test('the Markdown export', () {
      final markdown = storyMarkdown(
        title: 'T',
        player: 'Kael',
        exported: DateTime(2026, 12, 17),
        turns: const [TurnRecord(id: 't1', narration: stored)],
      );
      expect(markdown, contains(clean));
      expect(markdown, isNot(contains('{{')));
    });

    test('speech text and the screen-reader text', () {
      expect(speechText(stored), clean);
      expect(roleplayPlainText(ConversationMessage.story(stored).text), clean);
    });

    test('the story summary request', () {
      final turn = Turn.validate({
        'id': 't',
        'campaign_id': 'c',
        'player_input': 'Look',
        'narration': stored,
      });
      final request = storySummaryMessages(
        campaignTitle: 'T',
        playerName: 'Ari',
        previous: '',
        turns: [(number: 1, turn: turn)],
      ).last.content;
      expect(request, contains('Stay here'));
      expect(request, isNot(contains('{{')));
    });

    test('the last-prompt view hides tags in earlier turns', () {
      final message = PromptMessage.of(
        ChatMessage.joined('user', [
          const TurnHistory(recent: ['Narrator: $stored']).text,
        ]),
      );
      final shown = message.layers.map((layer) => layer.content).join();
      expect(shown, contains(clean));
      expect(shown, isNot(contains('{{')));
    });
  });
}
