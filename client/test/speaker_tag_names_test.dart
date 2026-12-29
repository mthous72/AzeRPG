// A name the model wrote a speaker tag in place of is put back (#1406).
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/sse.dart';

final _cast = SpeakerCast.of(
  [
    (characterId: 'id-mara', name: 'Mara'),
    (characterId: 'id-ilvaris', name: 'Ilvaris Quill'),
    (characterId: 'id-ottilie', name: 'Ottilie Brandt-Mensah'),
  ],
  player: (characterId: 'id-ari', name: 'Ari'),
);

String _read(String stored) =>
    stripSpeakerTags(nameTaggedSubjects(stored, _cast));

/// Replies a tag took the name from, and how they should read. Most are from
/// the playtest of #1403.
const _broken = {
  'Ilvaris looked up.\n\n{{c2}}"A month," {{c2}} said, not unkindly.':
      'Ilvaris looked up.\n\n"A month," Ilvaris said, not unkindly.',
  '{{Ilvaris Quill}}"You\'re late," {{Ilvaris Quill}} said. No warmth.':
      '"You\'re late," Ilvaris Quill said. No warmth.',
  '{{c3}}"Come in out of the weather." {{Ottilie}} wipes her hands down.':
      '"Come in out of the weather." Ottilie wipes her hands down.',
  '*A pause*. {{Ottilie}} tilts her head.':
      '*A pause*. Ottilie tilts her head.',
  '{{c1}}"No," {{c1}}said, tipping her head.':
      '"No," Mara said, tipping her head.',
  '{{c1}}"No,"{{c1}}said.': '"No," Mara said.',
  '{{c1}}"No,"{{/c1}} said.': '"No," Mara said.',
  '{{c1}}“No,” {{c1}} said.': '“No,” Mara said.',
  'It sniffs and eats while {{c1}}crouches to meet it.':
      'It sniffs and eats while Mara crouches to meet it.',
  '{{c1}} nods.': 'Mara nods.',
  "{{c1}}'s hands go still.": "Mara's hands go still.",
  '{{c1}}"No," {{c1}} told Ari.': '"No," Mara told Ari.',
};

/// Tags that stand in place of nothing, or of what cannot be told.
const _whole = [
  '{{c1}}"Cake,"{{/c1}} she said, flat as a plank.',
  '{{c1}}"You\'re standing," {{c1}} they said, turning back.',
  '{{c1}}"Stay here," Mara said.',
  '{{c1}}"Stay here," {{c1}}Mara said.',
  '{{c1}}"Stay here," {{c1}}said Mara.',
  '{{c2}}"Stay here," {{c2}} said Quill.',
  '{{c1}}"Stay here," {{c1}} said the old woman.',
  '{{c1}}"Stay," she said, {{c1}}and don\'t bring it.',
  '{{c1}}"Stay." {{c1}}A beat. {{c1}}"Go."',
  '{{c1}}"Stay." {{?}} said nobody.',
  '{{c1}}"Stay," {{?}} said.',
  '{{c1}}"Stay," {{c9}} said.',
  '{{c1}}"Stay," {{p}} said.',
  '{{c1}}"Stay," {{Bo}} said.',
  '{{c1}}"Stay," {{c1}} said-so.',
  '{{c1}}"Stay," {{c1}} eyes narrowed.',
  '{{c1}}"I told {{c1}} said no."',
  '{{c1}}"Fine.{{c1}} said Mara.',
  'Mara {{c1}}nods.',
  "{{c1}}'Stay,' she said.",
  'No tags here.',
];

void main() {
  test('puts the name back', () {
    _broken.forEach((stored, shown) => expect(_read(stored), shown));
  });

  test('leaves the rest byte for byte', () {
    for (final stored in _whole) {
      expect(nameTaggedSubjects(stored, _cast), stored);
    }
  });

  test('uses the first name only once the story has', () {
    expect(_read('"Hm." {{c2}} nods.'), '"Hm." Ilvaris Quill nods.');
    expect(
      _read('Ilvaris Quill sits. {{c2}} nods.'),
      'Ilvaris Quill sits. Ilvaris Quill nods.',
    );
    expect(_read('Ilvaris sits. {{c2}} nods.'), 'Ilvaris sits. Ilvaris nods.');
  });

  test('a tag with a first name two NPCs share is left alone', () {
    final cast = SpeakerCast.of([
      (characterId: 'a', name: 'Jo Reed'),
      (characterId: 'b', name: 'Jo Marsh'),
    ]);
    const stored = '"Hm." {{Jo}} nods.';
    expect(nameTaggedSubjects(stored, cast), stored);
  });

  test('a name that would break the text is left out', () {
    final cast = SpeakerCast.of([(characterId: 'a', name: 'Sam "Red" Hale')]);
    const stored = '"Hm." {{c1}} nods.';
    expect(nameTaggedSubjects(stored, cast), stored);
    expect(nameTaggedSubjects(stored, SpeakerCast.empty), stored);
  });

  test('doing it again changes nothing', () {
    for (final stored in _broken.keys) {
      final once = nameTaggedSubjects(stored, _cast);
      expect(nameTaggedSubjects(once, _cast), once);
    }
  });

  test('who speaks each line does not change', () {
    List<Speaker> voices(String stored) => [
      for (final span in attributeSpeech(stored, _cast).spans)
        if (span.kind == SpanKind.dialogue) span.speaker,
    ];
    for (final stored in [
      ..._broken.keys,
      '{{c1}}"No," {{c1}} said, "not today."',
      '{{c1}} says, "Go." {{c2}}"Why?" {{c2}} asked.',
    ]) {
      expect(voices(nameTaggedSubjects(stored, _cast)), voices(stored));
    }
  });

  group('streamed a character at a time', () {
    void streams(String stored, String raw) {
      final stream = TurnReplyStream(speakers: _cast);
      final shown = StringBuffer();
      for (final chunk in raw.split('')) {
        shown.write(stream.feed(chunk));
        // Nothing the player has read is taken back.
        expect(nameTaggedSubjects(stored, _cast), startsWith(shown.toString()));
      }
      shown.write(stream.finish());
      expect('$shown', nameTaggedSubjects(stored, _cast));
      expect(stream.emitted, '$shown');
      // What the save compares it with.
      expect(nameTaggedSubjects(readTurnReply(raw).narration, _cast), '$shown');
    }

    for (final stored in [..._broken.keys, ..._whole]) {
      test('plain: ${jsonEncode(stored)}', () => streams(stored, stored));
      test(
        'JSON: ${jsonEncode(stored)}',
        () => streams(
          stored,
          jsonEncode({'narration': stored, 'proposals': <Object>[]}),
        ),
      );
    }
  });

  test('a turn shows and saves the name', () async {
    final database = MemoryDatabase();
    await saveCampaignRows(database, 'c');
    final npc = (await database.get('characters', 'npc-c'))!['name'] as String;
    final reply = jsonEncode({
      'narration': '{{c1}}"A month," {{c1}} said. {{c1}}"Sit."',
      'proposals': <Object>[],
    });
    final turns = DirectTurnProvider(
      store: LocalTurnStore(database, recapLabel: 'Recap'),
      sx5: Sx5Loader(sourceUrl: ''),
      storySummaries: false,
      openRouter: OpenRouterClient(
        keyStore: FakeKeyStore(key: 'sk-test'),
        httpClient: MockClient.streaming(
          (request, body) async => sseResponse([
            // In small pieces, so the tag and the verb arrive apart.
            for (var i = 0; i < reply.length; i += 5)
              openRouterDelta(
                reply.substring(i, (i + 5).clamp(0, reply.length)),
              ),
            openRouterDone,
          ]),
        ),
      ),
    );
    final shown = StringBuffer();
    await for (final event in turns.stream(
      TurnTrace('r'),
      campaignId: 'c',
      playerInput: 'I sit down.',
      turnId: 't1',
    )) {
      if (event is TurnNarration) shown.write(event.text);
    }
    expect(stripSpeakerTags('$shown'), '"A month," $npc said. "Sit."');
    expect((await turns.loadTurns('c')).single.narration, '$shown');
  });
}
