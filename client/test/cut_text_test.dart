// Text cut to a length never splits an emoji (#529). A cut between the two
// halves of a surrogate pair leaves half a pair, which validation refuses,
// so the cut text would fail wherever it is checked next.
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/card_import/lorebook_reader.dart';
import 'package:azerpg_client/services/crash/crash_reports.dart';
import 'package:azerpg_client/services/diagnostic_logger.dart';
import 'package:azerpg_client/services/engine_campaign.dart';
import 'package:azerpg_client/services/journal/journal_service.dart';
import 'package:azerpg_client/services/local_recap.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/campaign_rows.dart';
import 'support/memory_database.dart';

/// Two UTF-16 code units.
const emoji = '😀';

/// Whether [text] holds half a surrogate pair.
bool hasLoneSurrogate(String text) {
  for (var i = 0; i < text.length; i++) {
    final unit = text.codeUnitAt(i);
    if ((unit & 0xfc00) == 0xd800) {
      if (i + 1 < text.length && (text.codeUnitAt(i + 1) & 0xfc00) == 0xdc00) {
        i++;
        continue;
      }
      return true;
    }
    if ((unit & 0xfc00) == 0xdc00) return true;
  }
  return false;
}

Matcher get wholeText => isA<String>().having(
  hasLoneSurrogate,
  'holds half a surrogate pair',
  isFalse,
);

/// The cuts of text to a length that are left as `substring(0, ...)`: each
/// cuts at an index the code found by reading the text (a colon, a fence,
/// a cached prefix) or text the app made itself (IDs, numbers, times, an
/// ASCII slug). Keyed by file and the cut's end.
const _safeCuts = {
  'lib/engine/src/context.dart: cachedPrefixLength',
  'lib/engine/src/example_dialogue.dart: lineEnd',
  'lib/engine/src/outline_reply.dart: key.length - 1',
  'lib/engine/src/py_text.dart: end',
  'lib/engine/src/speaker_tag_names.dart: tag.end',
  'lib/engine/src/speaker_tag_names.dart: tag.start',
  'lib/services/turns/direct_turn_provider.dart: cut',
  'lib/engine/src/py_text.dart: point',
  'lib/engine/src/schema.dart: 8',
  'lib/engine/src/schema.dart: dot',
  'lib/engine/src/timestamp.dart: 6',
  'lib/engine/src/timestamp.dart: 19',
  'lib/engine/src/turn_output.dart: body.length - _fence.length',
  'lib/engine/src/turn_output.dart: decoded.length - 1',
  // Right after the full stop that ends a sentence.
  'lib/services/characters/card_facts.dart: sentence + 1',
  // Right after the punctuation that ends a spoken line.
  'lib/engine/src/speaker_tags.dart: at',
  'lib/engine/src/turn_reply.dart: end',
  'lib/engine/src/turn_reply.dart: runOn.end',
  'lib/screens/widgets/model_picker.dart: 10',
  'lib/services/anthropic_client.dart: cachedEnd',
  'lib/services/characters/speech_style_writer.dart: sentence + 1',
  'lib/services/card_import/local_card_parser.dart: colon',
  'lib/services/card_import/lorebook_reader.dart: also.start',
  'lib/services/card_import/lorebook_reader.dart: colon',
  'lib/services/custom_providers.dart: room',
  'lib/services/ids.dart: 8',
  'lib/services/chat_client.dart: length',
  'lib/services/local_database_io.dart: 23',
  'lib/services/openrouter_models.dart: trimmed.length - 1',
  "lib/services/speech/kokoro/kokoro_engine.dart: line.indexOf(' ')",
  'lib/services/speech/kokoro/kokoro_lexicon.dart: token.length - 2',
  'lib/services/speech/kokoro/kokoro_text.dart: last.length - 1',
  'lib/services/speech/kokoro/kokoro_text.dart: match.start',
  'lib/services/speech/kokoro/kokoro_text.dart: word.length - 1',
  'lib/services/speech/kokoro/letter_to_sound.dart: at',
  'lib/services/portable/campaign_porter.dart: colon',
  'lib/services/speech/speech_text.dart: at',
  'lib/services/speech/speech_text.dart: space',
  'lib/services/sse_parser.dart: colon',
  'lib/services/turns/last_prompt.dart: found.first.at - 2',
};

/// Each `substring(0, end)` in [source], outside comments, as its `end`.
Iterable<String> _cutEnds(String source) sync* {
  const open = 'substring(0, ';
  for (final line in source.split('\n')) {
    if (line.trimLeft().startsWith('//')) continue;
    var from = 0;
    while (true) {
      final at = line.indexOf(open, from);
      if (at < 0) break;
      var depth = 0;
      var end = at + open.length;
      for (; end < line.length; end++) {
        final char = line[end];
        if (char == '(') depth++;
        if (char == ')') {
          if (depth == 0) break;
          depth--;
        }
      }
      yield line.substring(at + open.length, end).trim();
      from = end;
    }
  }
}

void main() {
  group('pyPromptLine', () {
    test('collapses Python whitespace before applying the limit', () {
      expect(pyPromptLine(' \tA\r\n\u0085\u2028\u001f\u00a0B \t', 3), 'A B');
      expect(pyPromptLine(' \n\u0085 ', 10), isEmpty);
    });

    test('counts code points and keeps the ellipsis inside the limit', () {
      expect(pyPromptLine('ab${emoji}c', 4), 'ab${emoji}c');
      expect(pyPromptLine('ab${emoji}cdef', 6), 'ab$emoji...');
      expect(pyPromptLine('ab${emoji}cdef', 5), 'ab...');
      expect(pyPromptLine('ab cdef', 6), 'ab...');
    });

    test('handles tiny budgets and short input', () {
      expect(pyPromptLine('word', -1), isEmpty);
      expect(pyPromptLine('word', 0), isEmpty);
      expect(pyPromptLine('word', 1), '.');
      expect(pyPromptLine('word', 2), '..');
      expect(pyPromptLine('word', 3), '...');
      expect(pyPromptLine(emoji, 1), emoji);
    });
  });

  group('cutText', () {
    test('steps back rather than split an emoji', () {
      final cut = cutText('${'a' * 199}$emoji', 200);
      expect(cut, wholeText);
      expect(cut, hasLength(199));
      expect(cut, 'a' * 199);
    });

    test('keeps an emoji that fits, and text that is short enough', () {
      expect(cutText('${'a' * 198}${emoji}b', 200), '${'a' * 198}$emoji');
      expect(cutText('abc', 3), 'abc');
      expect(cutText('abc', 10), 'abc');
      expect(cutText('abcdef', 3), 'abc');
      expect(cutText(emoji, 1), '');
      expect(cutText('abc', 0), '');
    });

    test('from the start, never begins with half an emoji', () {
      final tail = cutTextStart('x$emoji${'b' * 1499}', 1500);
      expect(tail, wholeText);
      expect(tail, 'b' * 1499);
      expect(cutTextStart('x$emoji${'b' * 1498}', 1500), '$emoji${'b' * 1498}');
      expect(cutTextStart('abc', 5), 'abc');
      expect(cutTextStart('abcdef', 2), 'ef');
      expect(cutTextStart('abc', 0), '');
    });

    test('no other cut to a length uses a plain substring', () {
      final found = <String>{};
      final files = Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart'));
      for (final file in files) {
        final path = file.path.replaceAll('\\', '/');
        for (final end in _cutEnds(file.readAsStringSync())) {
          found.add('$path: $end');
        }
      }
      expect(
        found.difference(_safeCuts),
        isEmpty,
        reason:
            'Cut text that players, models or cards wrote with '
            'cutText (lib/engine/src/py_text.dart), not substring(0, ...). '
            'A cut at an index the code found by reading the text is safe: '
            'add it to _safeCuts.',
      );
    });
  });

  group('a campaign or character name', () {
    test('of 199 letters and an emoji is cut whole and validates', () {
      final title = engineTitle('${'a' * 199}$emoji', 'Untitled');
      expect(title, 'a' * 199);
      final campaign = Campaign.validate({
        'title': title,
        'user_character_id': 'pc',
      });
      expect(campaign.title, 'a' * 199);
      expect(
        Character.validate({'name': title, 'role': 'npc'}).name,
        'a' * 199,
      );
    });
  });

  group('card import', () {
    test('a lorebook entry with an emoji at the cut imports as lore', () {
      final read = readLorebook({
        'entries': [
          {
            'comment': '${'N' * (maxLorebookNameLength - 1)}$emoji',
            'keys': ['tide'],
            'content': '${'c' * (maxLorebookContentLength - 1)}$emoji',
          },
        ],
      });
      final entry = read.entries.single;
      expect(entry.name, wholeText);
      expect(entry.content, wholeText);
      expect(entry.content, hasLength(maxLorebookContentLength - 1));
      expect(read.shortened, 1);

      final changes = applyImportedLore('c', [
        (
          entry: entry.name,
          keys: entry.keys,
          content: entry.content,
          constant: false,
          characterId: 'npc',
        ),
      ]);
      final fact = changes.facts.single;
      expect(fact.isLore, isTrue);
      expect(fact.lore!.entry, entry.name);
      expect((fact.record as WorldFact).statement, contains('c' * 100));
    });
  });

  group('engine prompt text', () {
    test('a check\'s skill name is cut whole', () {
      // A saving throw's name is kept as written; a skill must be 5e's.
      final reply = parseCheckDecision(
        '{"check": {"kind": "saving_throw", '
        '"ability": "dexterity", "difficulty": "moderate", '
        '"skill": "${'s' * 99}$emoji", "reason": "x"}}',
      );
      expect(reply.readable, isTrue);
      expect(reply.decision!.skill, 's' * 99);
    });

    test('the narration a check sees starts on a whole character', () {
      final messages = checkDecisionMessages(
        playerInput: 'jump',
        lastNarration: 'x$emoji${'b' * 1499}',
      );
      final context = messages[1].content;
      expect(context, wholeText);
      expect(context, 'What just happened:\n${'b' * 1499}');
    });

    test('an avoided theme is cut whole', () {
      final themes = ContentLimits.cleanThemes([
        '${'t' * (maxAvoidedThemeLength - 1)}$emoji',
      ]);
      expect(themes.single, 't' * (maxAvoidedThemeLength - 1));
    });

    test('a story detail is flattened and its suffix fits the limit', () {
      final text = storyDetailsText([
        (
          name: 'Ari',
          background: '${'b' * (maxStoryDetailLength - 4)}${emoji}tail',
          speechStyle: 'Quiet.\u2028[Unexpected heading]\nPlain.',
        ),
      ]);
      expect(text, wholeText);
      expect(text, contains('${'b' * (maxStoryDetailLength - 4)}$emoji...'));
      expect(
        text,
        contains('speech style: Quiet. [Unexpected heading] Plain.'),
      );
      expect(text.split('\n'), hasLength(2));
    });
  });

  group('journal and recap', () {
    test('a journal entry told from an old turn is cut whole', () async {
      final database = MemoryDatabase();
      await saveCampaignRows(database, 'c');
      // `Turn: ` and the input make 200 units with the emoji's first half.
      await database.put('turns', 'old-1', {
        'id': 'old-1',
        'campaign_id': 'c',
        'sequence': 1,
        'player_input': '${'i' * 193}${emoji}more',
        'narration': '${'n' * (journalSummaryMaxLength - 1)}${emoji}more',
      });

      final item = (await JournalService(database).load('c')).single;
      expect(item.title, 'Turn: ${'i' * 193}');
      expect(item.summary, 'n' * (journalSummaryMaxLength - 1));
      // What it holds validates as a stored entry would.
      JournalEntry.validate({
        'campaign_id': 'c',
        'turn_id': 'old-1',
        'title': item.title,
        'summary': item.summary,
        'event_type': JournalEventType.narrative,
      });
    });

    test('a quoted action in a recap is cut whole', () {
      final recap = LocalRecap.build([
        {'player_input': '${'q' * 58}${emoji}tail', 'narration': 'Done.'},
      ], label: 'Recap');
      expect(recap, wholeText);
      expect(recap, contains('"${'q' * 58}…"'));
    });
  });

  group('display text', () {
    /// Words, which the redaction leaves alone, [length] units of them.
    String words(int length) => ('the tide is in ' * 40).substring(0, length);

    test('a logged message is cut whole', () {
      final records = <DiagnosticRecord>[];
      DiagnosticLogger(sink: records.add).error('${words(299)}${emoji}more');
      final message = records.single.fields['message']! as String;
      expect(message, wholeText);
      expect(message, '${words(299)}...');
    });

    test('a crash report frame is cut whole', () {
      final report = CrashReport.of(
        'x',
        null,
        kind: 'platform',
        time: DateTime.utc(2026),
        library: '${words(maxFrameLength - 1)}${emoji}more',
      );
      expect(report.library, wholeText);
      expect(report.library, '${words(maxFrameLength - 1)}...');
    });
  });
}
