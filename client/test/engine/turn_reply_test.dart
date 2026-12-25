// Reading turn replies from less exact models (#407): a short lead-in
// before the JSON is hidden, text after it is ignored, and loose proposal
// envelopes are read. Turn-reply JSON on a line after longer text is never
// shown, and its proposals are read (#653). The port
// (`parseProviderResponse`, `NarrationStream`) is unchanged.
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

/// The `output.parse` fixture cases, by name.
Map<String, Map<String, dynamic>> parseCases() => {
  for (final item in readCases('turn_output'))
    if (item['op'] == 'output.parse') item['name'] as String: item,
};

String rawOf(Map<String, dynamic> item) =>
    (item['input'] as Map)['raw'] as String;

/// [raw] fed to a [TurnReplyStream] in [chunks]: the deltas, then the
/// stream.
(List<String>, TurnReplyStream) streamed(List<String> chunks) {
  final stream = TurnReplyStream();
  final deltas = [for (final chunk in chunks) stream.feed(chunk)];
  deltas.add(stream.finish());
  return (deltas, stream);
}

/// Three ways to cut [raw]: whole, every character, and at its first `{`.
List<List<String>> splits(String raw) {
  final brace = raw.indexOf('{');
  return [
    [raw],
    [for (final rune in raw.runes) String.fromCharCode(rune)],
    if (brace > 0) [raw.substring(0, brace), raw.substring(brace)],
  ];
}

const leadInReply =
    'Here is my reply:\n```json\n'
    '{"narration": "The door creaks.", "proposals": '
    '[{"type": "location", "updates": {"name": "The Mill"}}]}\n```';

/// About 1,000 characters of story with no JSON, past [leadInLimit] (#653).
final lateProse = [
  for (var i = 0; i < 9; i++)
    'The lantern sways on its hook and the orchard path glows amber; '
        'somewhere past the gate a dog barks twice and falls quiet.',
].join(' ');

/// A second telling of the moment, with director-only proposals.
final lateObject = jsonEncode({
  'narration': 'The lantern sways again.',
  'proposals': [
    {
      'type': 'npc_state',
      'updates': {
        'emotions': {'trust': 0.4},
      },
      'reason': 'She relaxes.',
    },
    {'type': 'memory', 'content': 'The dog barked twice.'},
  ],
});

/// [lateProse], a blank line, then [lateObject], as in #653.
final lateReply = '$lateProse\n\n$lateObject';

/// [lateProse], then a block cut off part way through its proposals.
final lateCutOffReply =
    '$lateProse\n\n'
    '{"narration": "The lantern sways again.", "proposals": '
    '[{"type": "npc_state", "updates": {"emotions": {"tru';

/// [lateProse] with braces in it that open no turn reply.
final lateBracesReply =
    '$lateProse\n'
    '{She hums under her breath.}\n'
    '"Write {"hi"} on the slate," she says.\n'
    '{"mood": "calm"} is chalked on the door.';

/// A plain-text story whose first words are speech (#1181).
const tagFirstReply =
    '{{c1}}"Eleven years," Edrin said, and pulled his coat on. '
    '{{c1}}"My father kept it before me."';

void main() {
  group('readRecoveredUpdates (#694)', () {
    const shown = 'Edrin nods.';
    const proposal = {
      'type': 'npc_state',
      'updates': {
        'emotions': {'trust': 0.5},
      },
    };

    test('reads the proposals, with the narration shown', () {
      final read = readRecoveredUpdates(
        jsonEncode({
          'proposals': [proposal],
        }),
        shown,
      )!;

      expect(read.narration, shown);
      expect(read.proposals, [proposal]);
      expect(read.problem, isNull);
    });

    test('in a fence, after text, or with its own narration', () {
      for (final reply in [
        '```json\n{"proposals": []}\n```',
        'Here it is: {"proposals": []} Done.',
        '{"narration": "Other words.", "proposals": []}',
        '{"Proposals": null}',
      ]) {
        final read = readRecoveredUpdates(reply, shown);
        expect(read?.narration, shown, reason: reply);
        expect(read?.proposals, isEmpty, reason: reply);
      }
    });

    test('envelopes are read as in a reply', () {
      final read = readRecoveredUpdates(
        '{"proposals": {"type": "Location", "name": "The Gull"}}',
        shown,
      )!;

      expect(read.proposals.single['type'], 'location');
      expect(read.proposals.single['updates'], {'name': 'The Gull'});
      expect(read.repairs, contains(TurnReplyRepair.proposalsWrapped));
    });

    test('null without a readable proposals object', () {
      for (final reply in [
        'Edrin nods again.',
        '{"narration": "Edrin nods."}',
        '{"proposals": "none"}',
        '{"proposals": [1]}',
        '{"proposals": [',
        '',
      ]) {
        expect(readRecoveredUpdates(reply, shown), isNull, reason: reply);
      }
      expect(readRecoveredUpdates('{"proposals": []}', '  '), isNull);
    });
  });

  group('the same as the port', () {
    // Error cases that are now read, and plain cases with a
    // `{"narration":` object in the lead-in.
    const nowRead = {'parse 14', 'parse 15', 'parse 21', 'parse 23'};
    const nowReadAfter = {'parse 28', 'parse 42', 'parse 46'};
    const leadIns = {'parse 9', 'parse 33', 'parse 41', 'parse 45'};

    test('for every fixture case but those listed', () {
      for (final MapEntry(key: name, value: item) in parseCases().entries) {
        if ({...nowRead, ...nowReadAfter, ...leadIns}.contains(name)) continue;
        final reply = readTurnReply(rawOf(item));
        final expected = item['expected'] as Map<String, dynamic>;
        if (expected['ok'] case final Map<String, dynamic> ok) {
          expect(reply.problem, isNull, reason: name);
          expect(reply.narration, ok['narration'], reason: name);
          expect(
            jsonEncode(plain(reply.proposals)),
            jsonEncode(ok['proposals']),
            reason: name,
          );
          expect(reply.repairs, isEmpty, reason: name);
        } else {
          expect(reply.problem, isNotNull, reason: name);
        }
      }
    });

    test('the listed cases differ only as listed', () {
      final cases = parseCases();
      for (final name in [...nowRead, ...nowReadAfter]) {
        expect(cases[name]!['expected'], contains('error'), reason: name);
        final reply = readTurnReply(rawOf(cases[name]!));
        expect(reply.problem, isNull, reason: name);
        expect(reply.narration, 'x', reason: name);
        expect(reply.format, TurnReplyFormat.structured, reason: name);
      }
      for (final name in leadIns) {
        final ok = cases[name]!['expected']['ok'] as Map;
        expect(ok['narration'], contains('{"narration"'), reason: name);
        final reply = readTurnReply(rawOf(cases[name]!));
        expect(reply.problem, isNull, reason: name);
        expect(reply.format, TurnReplyFormat.afterText, reason: name);
        expect(
          reply.repairs,
          contains(TurnReplyRepair.textBeforeRemoved),
          reason: name,
        );
      }
    });
  });

  group('now read', () {
    TurnReply read(String name) => readTurnReply(rawOf(parseCases()[name]!));

    test('text after the object', () {
      for (final name in ['parse 14', 'parse 15', 'parse 28']) {
        final reply = read(name);
        expect(reply.narration, 'x', reason: name);
        expect(reply.repairs, {TurnReplyRepair.textAfterRemoved}, reason: name);
      }
    });

    test('a single proposal object', () {
      final reply = read('parse 21');
      expect(reply.proposals, [<String, dynamic>{}]);
      expect(reply.repairs, {TurnReplyRepair.proposalsWrapped});
    });

    test('null proposals', () {
      final reply = read('parse 23');
      expect(reply.proposals, isEmpty);
      expect(reply.repairs, {TurnReplyRepair.proposalsNull});
    });

    test('a "Proposals" key', () {
      final reply = readTurnReply(
        '{"narration": "x", "Proposals": [{"type": "memory"}]}',
      );
      expect(reply.proposals, [
        {'type': 'memory'},
      ]);
      expect(reply.repairs, {TurnReplyRepair.proposalsKeyCase});
    });
  });

  group('still refused', () {
    for (final (name, raw, problem) in [
      ('parse 27', null, TurnReplyProblem.cutOff),
      ('parse 29', null, TurnReplyProblem.notJson),
      ('a trailing comma', '{"narration":"x",}', TurnReplyProblem.notJson),
      ('parse 16', null, TurnReplyProblem.noNarration),
      ('parse 17', null, TurnReplyProblem.noNarration),
      ('parse 18', null, TurnReplyProblem.noNarration),
      ('parse 19', null, TurnReplyProblem.noNarration),
      ('parse 20', null, TurnReplyProblem.noNarration),
      ('parse 22', null, TurnReplyProblem.proposalNotObject),
      ('parse 48', null, TurnReplyProblem.noNarration),
      (
        'proposals that are text',
        '{"narration":"x","proposals":"none"}',
        TurnReplyProblem.proposalsNotList,
      ),
      ('a cut-off lead-in', 'Sure! {"narration": "x"', TurnReplyProblem.cutOff),
      (
        'a lead-in that is not JSON',
        'Sure! {"narration": "x",}',
        TurnReplyProblem.notJson,
      ),
    ]) {
      test(name, () {
        final reply = readTurnReply(raw ?? rawOf(parseCases()[name]!));
        expect(reply.problem, problem);
        expect(TurnReplyProblem.values, contains(problem));
        expect(reply.narration, '');
      });
    }
  });

  group('a lead-in', () {
    test('before a fenced object is hidden, and the object is read', () {
      final reply = readTurnReply(leadInReply);

      expect(reply.problem, isNull);
      expect(reply.narration, 'The door creaks.');
      expect(reply.proposals.single['type'], 'location');
      expect(reply.format, TurnReplyFormat.afterText);
      expect(reply.repairs, {TurnReplyRepair.textBeforeRemoved});
    });

    test('with text after the object records both', () {
      final reply = readTurnReply('$leadInReply\nEnjoy!');

      expect(reply.narration, 'The door creaks.');
      expect(reply.repairs, {
        TurnReplyRepair.textBeforeRemoved,
        TurnReplyRepair.textAfterRemoved,
      });
    });

    test('"Sure!" before the object (parse 33)', () {
      final reply = readTurnReply('Sure! {"narration":"x"}');
      expect(reply.narration, 'x');
      expect(reply.format, TurnReplyFormat.afterText);
    });

    test('of more than the limit stays plain', () {
      final raw = '${'a' * (leadInLimit + 1)}{"narration": "x"}';
      final reply = readTurnReply(raw);
      expect(reply.format, TurnReplyFormat.plain);
      expect(reply.narration, raw);
      expect(reply.proposals, isEmpty);

      final atLimit = readTurnReply('${'a' * leadInLimit}{"narration": "x"}');
      expect(atLimit.narration, 'x');
    });

    test('prose with braces but no narration object stays plain', () {
      const raw = 'She lets out a {sigh} and writes {"hi"} on the wall.';
      final reply = readTurnReply(raw);
      expect(reply.format, TurnReplyFormat.plain);
      expect(reply.narration, raw);
      expect(reply.repairs, isEmpty);
    });
  });

  group('turn-reply JSON after longer text (#653)', () {
    test('keeps the text as the narration and reads the proposals', () {
      expect(lateProse.length, greaterThan(900));
      final reply = readTurnReply(lateReply);

      expect(reply.problem, isNull);
      expect(reply.narration, lateProse);
      expect(reply.narration, isNot(contains('{')));
      expect(
        [for (final proposal in reply.proposals) proposal['type']],
        ['npc_state', 'memory'],
      );
      expect(reply.format, TurnReplyFormat.textThenObject);
      expect(reply.repairs, {TurnReplyRepair.lateObjectRead});
    });

    test('in a fence, pretty, or with text after it', () {
      final pretty = const JsonEncoder.withIndent('  ')
          .convert(jsonDecode(lateObject));
      for (final raw in [
        '$lateProse\n\n```json\n$pretty\n```',
        '$lateProse\n  $lateObject\n',
        '$lateProse\n$lateObject\n\nWhat next?',
      ]) {
        final reply = readTurnReply(raw);
        expect(reply.narration, lateProse, reason: raw);
        expect(reply.proposals, hasLength(2), reason: raw);
      }
      expect(readTurnReply('$lateProse\n$lateObject\nWhat next?').repairs, {
        TurnReplyRepair.lateObjectRead,
        TurnReplyRepair.textAfterRemoved,
      });
    });

    test('an object that starts with its proposals', () {
      final reply = readTurnReply(
        '$lateProse\n\n{"proposals": '
        '[{"type": "memory", "content": "x"}], "narration": "y"}',
      );
      expect(reply.narration, lateProse);
      expect(reply.proposals.single['type'], 'memory');
    });

    test('a cut-off block saves only the text', () {
      final reply = readTurnReply(lateCutOffReply);

      expect(reply.problem, isNull);
      expect(reply.narration, lateProse);
      expect(reply.proposals, isEmpty);
      expect(reply.format, TurnReplyFormat.plain);
      expect(reply.repairs, {TurnReplyRepair.lateJsonRemoved});
    });

    test('a block that is not a turn reply is hidden too', () {
      for (final block in [
        '{"narration": 5, "proposals": []}',
        '{"type": "npc_state", "updates": {}}',
        '{"proposals": "none"}',
      ]) {
        final reply = readTurnReply('$lateProse\n$block');
        expect(reply.problem, isNull, reason: block);
        expect(reply.narration, lateProse, reason: block);
        expect(reply.repairs, {TurnReplyRepair.lateJsonRemoved}, reason: block);
      }
    });

    test('a bare proposals list is read and hidden (#694)', () {
      const list =
          '[{"type":"location","updates":{"name":"Gull and Lantern",'
          '"kind":"building"},"reason":"Brann named it."}]';
      for (final raw in [
        '$lateProse\n\n\n$list',
        '$lateProse\n```json\n$list\n```',
        '$lateProse\n[ {"type": "memory", "content": "x"}, '
            '{"type": "npc_state", "updates": {}} ]',
      ]) {
        final reply = readTurnReply(raw);
        expect(reply.problem, isNull, reason: raw);
        expect(reply.narration, lateProse, reason: raw);
        expect(reply.proposals, isNotEmpty, reason: raw);
        expect(reply.format, TurnReplyFormat.textThenObject, reason: raw);
        expect(
          reply.repairs,
          contains(TurnReplyRepair.lateObjectRead),
          reason: raw,
        );

        final stream = TurnReplyStream();
        for (final chunk in splits(raw)[1]) {
          stream.feed(chunk);
          expect(stream.emitted, isNot(contains('"type"')), reason: raw);
        }
        stream.finish();
        expect(stream.emitted, lateProse, reason: raw);
      }
      expect(
        readTurnReply('$lateProse\n$list').proposals.single['type'],
        'location',
      );
    });

    test('a proposal of any known type on its own line is hidden (#694)', () {
      const block =
          '{"type": "continuity_warning", "updates": '
          '{"problem": "Ari has no pack."}, "reason": "x"}';
      final reply = readTurnReply('$lateProse\n\n$block');
      expect(reply.narration, lateProse);
      expect(reply.repairs, {TurnReplyRepair.lateJsonRemoved});
    });

    test('a cut-off list saves only the text, and prose in brackets stays', () {
      final cut = readTurnReply('$lateProse\n[{"type": "memory", "cont');
      expect(cut.narration, lateProse);
      expect(cut.repairs, {TurnReplyRepair.lateJsonRemoved});
      for (final raw in [
        '$lateProse\n[She hums a tune.]',
        '$lateProse\n[{"name": "not a proposal"}]',
        '$lateProse\n[1, 2]',
      ]) {
        expect(readTurnReply(raw).narration, raw, reason: raw);
      }
    });

    test('braces in the prose are not cut', () {
      final reply = readTurnReply(lateBracesReply);
      expect(reply.format, TurnReplyFormat.plain);
      expect(reply.narration, lateBracesReply);
      expect(reply.repairs, isEmpty);
    });

    test('a fence line before prose is not cut', () {
      final raw = '$lateProse\n```\nA song, set apart.\n```';
      expect(readTurnReply(raw).narration, raw);
    });

    test('the stream shows no JSON', () {
      for (final raw in [lateReply, lateCutOffReply]) {
        for (final chunks in [
          ...splits(raw),
          [lateProse, '\n', '\n', '{', lateObject.substring(1)],
        ]) {
          final stream = TurnReplyStream();
          for (final chunk in [...chunks, null]) {
            if (chunk == null) {
              stream.finish();
            } else {
              stream.feed(chunk);
            }
            expect(stream.emitted, isNot(contains('{')));
            expect(stream.emitted, isNot(contains('"proposals"')));
            expect(stream.emitted, isNot(contains('npc_state')));
          }
          expect(stream.emitted, lateProse);
          expect(stream.structured, isFalse);
        }
      }
    });
  });

  group('proposals that run on from the story (#1174)', () {
    const updates = [
      {
        'type': 'npc_state',
        'updates': {
          'relationships': {'Ari': 0.15},
        },
        'reason': 'A flicker of "goodwill".',
      },
      {
        'type': 'memory',
        'updates': {'content': 'He refused.', 'visibility': 'director'},
        'reason': 'Said aloud.',
      },
    ];
    final tail = '", "proposals": ${jsonEncode(updates)}}';

    /// A schema reply whose narration swallowed its own proposals.
    String swallowed(String story, {String after = '', Object? own}) =>
        jsonEncode({'narration': '$story$tail$after', 'proposals': own ?? []});

    test('inside the narration are hidden and read', () {
      // As Qwen4 35B wrote it in the #1141 playtest, run 3 turn 4.
      final reply = readTurnReply(
        swallowed('He blots a page. {{c1}}"All of it?"', after: ']}assistant{'),
      );
      expect(reply.problem, isNull);
      expect(reply.narration, 'He blots a page. {{c1}}"All of it?"');
      expect(reply.proposals, updates);
      expect(reply.repairs, {TurnReplyRepair.runOnProposalsRemoved});
    });

    test('after plain text on the same line are hidden and read', () {
      final reply = readTurnReply('$lateProse$tail');
      expect(reply.narration, lateProse);
      expect(reply.proposals, updates);
      expect(reply.format, TurnReplyFormat.textThenObject);
    });

    test('are not read when the reply has its own', () {
      final own = [
        {'type': 'memory', 'updates': <String, Object?>{}},
      ];
      final reply = readTurnReply(swallowed('The rain falls.', own: own));
      expect(reply.narration, 'The rain falls.');
      expect(reply.proposals, own);
    });

    test('are hidden and not read when cut off', () {
      final cut = tail.substring(0, tail.length - 20);
      final structured = readTurnReply(
        jsonEncode({'narration': 'The rain falls.$cut', 'proposals': []}),
      );
      expect(structured.narration, 'The rain falls.');
      expect(structured.proposals, isEmpty);
      final plain = readTurnReply('$lateProse$cut');
      expect(plain.narration, lateProse);
      expect(plain.proposals, isEmpty);
      // So the updates are asked for again (#694).
      expect(plain.format, TurnReplyFormat.plain);
    });

    test('an empty list is hidden', () {
      final reply = readTurnReply(
        jsonEncode({'narration': 'Rain.", "proposals": []}', 'proposals': []}),
      );
      expect(reply.narration, 'Rain.');
    });

    test('a quote mark that also ends speech is kept', () {
      expect(
        readTurnReply(swallowed('{{c1}}"Stay.')).narration,
        '{{c1}}"Stay."',
      );
      expect(
        readTurnReply(swallowed('"Go."\n\nShe left')).narration,
        '"Go."\n\nShe left',
      );
    });

    test('with no story before them make the reply unreadable', () {
      expect(
        readTurnReply(swallowed('')).problem,
        TurnReplyProblem.noNarration,
      );
    });

    test('dialogue and JSON the story quotes are not cut', () {
      for (final story in [
        '"Two things", "proposals" and "plans", he said.',
        '"Fine", "proposals": [three] of them.',
        'You say {"narration": "x", "proposals": []}.',
        'You say {"narration": "x", "proposals": [{"type": "move"}]}.',
        'She draws a {brace} and says "proposals".',
        'It ends on speech: "Stay."',
        'It ends on "Stay",',
      ]) {
        final raw = jsonEncode({'narration': story, 'proposals': []});
        expect(readTurnReply(raw).narration, story);
        for (final chunks in splits(raw)) {
          expect(streamed(chunks).$2.emitted, story);
        }
      }
    });

    test('the stream shows none of it, however it is cut', () {
      for (final raw in [
        swallowed('He nods. {{c1}}"All of it?"', after: ']}assistant{'),
        swallowed('{{c1}}"Stay.'),
        '$lateProse$tail',
      ]) {
        final reply = readTurnReply(raw);
        for (final chunks in [
          ...splits(raw),
          for (var at = 1; at < raw.length; at++)
            [raw.substring(0, at), raw.substring(at)],
        ]) {
          final (deltas, stream) = streamed(chunks);
          expect(deltas.join(), reply.narration);
          expect(stream.emitted, reply.narration);
        }
      }
    });

    test('speech at the end is shown once the narration ends', () {
      final stream = TurnReplyStream();
      expect(stream.feed('{"narration": "\\"Stay.\\"'), '"Stay.');
      expect(stream.feed('"'), '"');
    });

    test('a line cut short at its tag is still seen as one (#1162)', () {
      final stream = TurnReplyStream()..feed(swallowed('He turns. {{c1}}'));
      expect(stream.cutAtTag, isTrue);
    });
  });

  group('lateObjectCut', () {
    test('waits while a line could still open the JSON', () {
      for (final text in [
        'Prose.\n',
        'Prose.\n  ',
        'Prose.\n{',
        'Prose.\n{ "narr',
        'Prose.\n{"type": "npc',
        'Prose.\n``',
        'Prose.\n```json',
        'Prose.\n```json\n\n',
      ]) {
        expect(lateObjectCut(text, complete: false), (
          end: 6,
          object: null,
        ), reason: text);
        expect(lateObjectCut(text, complete: true), (
          end: text.length,
          object: null,
        ), reason: text);
      }
    });

    test('finds the JSON at the start of a line', () {
      expect(lateObjectCut('Prose.\n\n{"narration":', complete: false), (
        end: 6,
        object: 8,
      ));
      expect(
        lateObjectCut('Prose.\n```json\n{\n "proposals" :', complete: true),
        (end: 6, object: 15),
      );
      expect(lateObjectCut('Prose.\n\t{"Proposals":', complete: true), (
        end: 6,
        object: 8,
      ));
    });

    test('lets a line that opens anything else through', () {
      for (final text in [
        'Prose.\n{sigh}',
        'Prose.\n{"mood": "calm"}',
        // Not a proposal type the engine knows (#694 hides the known ones).
        'Prose.\n{"type": "spell"}',
        'Prose.\n```\nsong',
        'Prose. {"narration": "x"}',
      ]) {
        expect(lateObjectCut(text, complete: false), (
          end: text.length,
          object: null,
        ), reason: text);
      }
    });

    test('never goes down, nor past the whole reply\'s end', () {
      for (final raw in [
        lateReply,
        lateCutOffReply,
        lateBracesReply,
        '$lateProse\n\n```json\n$lateObject\n```',
        'A line.\n\n``` \nAnother.\n  \n{x}\n',
      ]) {
        final whole = lateObjectCut(raw, complete: true).end;
        var last = 0;
        for (var i = 0; i <= raw.length; i++) {
          final (:end, object: _) = lateObjectCut(
            raw.substring(0, i),
            complete: false,
          );
          expect(end, greaterThanOrEqualTo(last), reason: '$i');
          expect(end, lessThanOrEqualTo(whole), reason: '$i');
          last = end;
        }
      }
    });
  });

  group('envelopes', () {
    List<Map<String, dynamic>> proposals(
      List<Map<String, dynamic>> given, [
      Set<String>? repairs,
    ]) {
      final reply = readTurnReply(
        jsonEncode({'narration': 'x', 'proposals': given}),
      );
      repairs?.addAll(reply.repairs);
      return reply.proposals;
    }

    test('location and move types are normalised', () {
      final repairs = <String>{};
      final read = proposals([
        for (final type in ['Location', ' place ', 'MOVE', 'move-to'])
          {
            'type': type,
            'updates': {'name': 'The Mill'},
          },
      ], repairs);

      expect(
        [for (final proposal in read) proposal['type']],
        ['location', 'location', 'move', 'move'],
      );
      expect(repairs, {TurnReplyRepair.proposalTypeNormalized});
    });

    test('other types are left as sent', () {
      final repairs = <String>{};
      final read = proposals([
        {'type': 'NPC_State', 'updates': {}},
        {'type': 'memory', 'updates': {}},
      ], repairs);

      expect(
        [for (final proposal in read) proposal['type']],
        ['NPC_State', 'memory'],
      );
      expect(repairs, isEmpty);
    });

    test('a flat location proposal gets its fields in updates', () {
      final repairs = <String>{};
      final read = proposals([
        {'type': 'location', 'name': 'X', 'reason': 'Seen.'},
      ], repairs);

      expect(read.single, {
        'type': 'location',
        'reason': 'Seen.',
        'updates': {'name': 'X'},
      });
      expect(repairs, {TurnReplyRepair.proposalFieldsMoved});
    });

    test('a move with its place as updates gets a name', () {
      final read = proposals([
        {'type': 'move', 'updates': 'The Mill'},
      ]);
      expect(read.single['updates'], {'name': 'The Mill'});
    });

    test('a reason that is not text is left out, and a long one cut', () {
      final repairs = <String>{};
      final read = proposals([
        {
          'type': 'location',
          'updates': {'name': 'X'},
          'reason': null,
        },
        {
          'type': 'move',
          'updates': {'name': 'X'},
          'reason': 'r' * 1200,
        },
      ], repairs);

      expect(read.first.containsKey('reason'), isFalse);
      expect((read.last['reason'] as String).length, 1000);
      expect(repairs, {TurnReplyRepair.reasonDropped});
    });

    test('read proposals pass the turn proposal schema', () {
      final read = proposals([
        {'type': 'Place', 'name': 'X', 'reason': 5},
        {'type': 'Move', 'updates': 'X'},
      ]);
      for (final proposal in read) {
        expect(() => TurnProposal.validate(proposal), returnsNormally);
      }
    });

    test('every repair word is listed', () {
      for (final raw in [
        leadInReply,
        '$leadInReply\nEnjoy!',
        '{"narration": "x", "Proposals": {"type": "Place", "name": "A", '
            '"reason": 1}}',
        '{"narration": "x", "proposals": null}',
        lateReply,
        '$lateReply\nEnjoy!',
        lateCutOffReply,
        '$lateProse", "proposals": []}',
      ]) {
        expect(TurnReplyRepair.values, containsAll(readTurnReply(raw).repairs));
      }
    });
  });

  group('a story that opens with a speaker tag (#1181)', () {
    test('is read as plain narration, unchanged', () {
      for (final tag in ['{{c1}}', '{{?}}', '{{p}}', '{{Edrin}}', '{{c1}']) {
        final raw = '$tag"Eleven years," Edrin said.';
        final reply = readTurnReply(raw);

        expect(reply.problem, isNull, reason: tag);
        expect(reply.format, TurnReplyFormat.plain, reason: tag);
        expect(reply.narration, raw);
        expect(reply.repairs, isEmpty);
      }
    });

    test('keeps the updates that follow the story', () {
      final story = '$tagFirstReply ${'The rain falls. ' * 40}'.trim();
      final reply = readTurnReply('$story\n\n$lateObject');

      expect(reply.problem, isNull);
      expect(reply.narration.trim(), story);
      expect(reply.proposals, readTurnReply(lateReply).proposals);
      expect(reply.proposals, isNotEmpty);
    });

    test('is not mistaken for a badly written object', () {
      for (final raw in [
        '{{"mood": "wary"}}',
        "{{'mood': 'wary'}}",
        '{{mood: wary}}',
        '{{ }}',
        '{mood}',
        '{',
        '{{c1',
      ]) {
        expect(readTurnReply(raw).problem, isNotNull, reason: raw);
      }
    });

    test('shows nothing until the start is decided, then streams', () {
      final stream = TurnReplyStream();
      expect(stream.feed('{'), '');
      expect(stream.feed('{c1'), '');
      expect(stream.structured, isFalse);
      final more = '}}"Eleven years." ${'The rain falls. ' * 40}';
      expect(stream.feed(more), startsWith('{{c1}}"Eleven years."'));
      expect(stream.structured, isFalse);
    });

    test('an object split after its first brace still streams', () {
      final stream = TurnReplyStream();
      expect(stream.feed('{'), '');
      expect(stream.feed('"narration": "The gate'), 'The gate');
      expect(stream.structured, isTrue);
    });
  });

  group('the stream agrees with the reader', () {
    final replies = <String, String>{
      for (final MapEntry(key: name, value: item) in parseCases().entries)
        // A duplicated key streams the first and decodes the last, as the
        // port does; the turn is refused for it.
        if (name != 'parse 26') name: rawOf(item),
      'lead-in': leadInReply,
      'lead-in then text': '$leadInReply\nEnjoy!',
      'pretty lead-in':
          'Here is the response in the requested format:\n\n'
          '```json\n${const JsonEncoder.withIndent('  ').convert({'narration': 'Ari steps in.', 'proposals': []})}\n```',
      'long plain': 'The rain ${'falls ' * 100}',
      'braces in prose': 'She lets out a {sigh} and writes {"hi"}.',
      'just over the limit': '${'a' * (leadInLimit + 1)}{"narration": "x"}',
      'long text then the object': lateReply,
      'long text then a fenced object':
          '$lateProse\n\n```json\n$lateObject\n```\nEnjoy!',
      'long text then a cut-off block': lateCutOffReply,
      'long text with braces': lateBracesReply,
      'a short lead-in then a later object': 'Sure!\n$lateObject',
      'plain text ending in blank lines': 'The rain falls.\n\n  \n',
      'a story that opens with a tag (#1181)': tagFirstReply,
      'a tag first, in a fence': '```\n$tagFirstReply\n```',
      'a tag first, after white space': '\n $tagFirstReply',
      'a tag first, then the object': '$tagFirstReply\n\n$lateObject',
      'a tag first, then the object, long':
          '$tagFirstReply ${'The rain falls. ' * 40}\n\n$lateObject',
      'a tag first that lacks a brace': '{{c1}"Tolan." He nods.',
      'only an open brace': '{',
      'only half a tag': '{{c1',
      'an object in two braces': '{{"narration": "x"}}',
    };

    for (final MapEntry(key: name, value: raw) in replies.entries) {
      test(name, () {
        final reply = readTurnReply(raw);
        for (final chunks in splits(raw)) {
          final (deltas, stream) = streamed(chunks);
          expect(deltas.join(), stream.emitted);
          if (reply.problem == null) {
            expect(
              stream.emitted,
              reply.narration,
              reason: '${chunks.length} chunks',
            );
          }
          if (reply.format == TurnReplyFormat.afterText) {
            final leadIn = raw.substring(0, raw.indexOf('{'));
            if (leadIn.trim().isNotEmpty) {
              expect(stream.emitted, isNot(contains(leadIn.trim())));
            }
            expect(stream.structured, isTrue);
          }
        }
      });
    }

    test('a reply that starts with the object streams as the port does', () {
      for (final MapEntry(key: name, value: raw) in replies.entries) {
        if (!stripCodeFence(raw).startsWith('{')) continue;
        // The port takes a story that opens with a tag for JSON (#1181).
        if (raw.contains('{{c1')) continue;
        for (final chunks in splits(raw)) {
          final port = NarrationStream();
          final expected = [
            for (final chunk in chunks) port.feed(chunk),
            port.finish(),
          ];
          final (deltas, _) = streamed(chunks);
          // The same text; a quote mark may come a chunk later (#1174).
          expect(deltas.join(), expected.join(), reason: name);
        }
      }
    });
  });

  group('leadInObjectStart', () {
    test('waits while more text could make an object', () {
      for (final text in ['Hi {', 'Hi {"narr', 'Hi { "narration" ', 'Hi']) {
        expect(leadInObjectStart(text, complete: false), isNull, reason: text);
        expect(leadInObjectStart(text, complete: true), -1, reason: text);
      }
    });

    test('finds the object with white space around the key', () {
      expect(leadInObjectStart('Hi { "narration" :', complete: false), 3);
      expect(leadInObjectStart('Hi {\n  "narration": "x"}', complete: true), 3);
    });

    test('gives up past the limit', () {
      final text = '${'a' * (leadInLimit + 1)}{"narration":';
      expect(leadInObjectStart(text, complete: false), -1);
      expect(leadInObjectStart(text, complete: true), -1);
      expect(leadInObjectStart('a' * (leadInLimit + 1), complete: false), -1);
    });

    test('skips a brace that opens something else', () {
      expect(
        leadInObjectStart('{sigh} {"narration": "x"}', complete: false),
        7,
      );
    });
  });

  test('the turn reply file imports no Flutter', () {
    final source = File('lib/engine/src/turn_reply.dart').readAsStringSync();
    expect(source, isNot(contains('package:flutter')));
    expect(source, isNot(contains('dart:ui')));
    expect(source, isNot(contains('dart:io')));
  });
}
