// Reading turn replies from less exact models (#407): a short lead-in
// before the JSON is hidden, text after it is ignored, and loose proposal
// envelopes are read. The port (`parseProviderResponse`, `NarrationStream`)
// is unchanged.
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

const leadInReply = 'Here is my reply:\n```json\n'
    '{"narration": "The door creaks.", "proposals": '
    '[{"type": "location", "updates": {"name": "The Mill"}}]}\n```';

void main() {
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
              jsonEncode(plain(reply.proposals)), jsonEncode(ok['proposals']),
              reason: name);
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
        expect(reply.repairs, contains(TurnReplyRepair.textBeforeRemoved),
            reason: name);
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
          '{"narration": "x", "Proposals": [{"type": "memory"}]}');
      expect(reply.proposals, [
        {'type': 'memory'}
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
        TurnReplyProblem.proposalsNotList
      ),
      ('a cut-off lead-in', 'Sure! {"narration": "x"', TurnReplyProblem.cutOff),
      (
        'a lead-in that is not JSON',
        'Sure! {"narration": "x",}',
        TurnReplyProblem.notJson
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

  group('envelopes', () {
    List<Map<String, dynamic>> proposals(List<Map<String, dynamic>> given,
        [Set<String>? repairs]) {
      final reply =
          readTurnReply(jsonEncode({'narration': 'x', 'proposals': given}));
      repairs?.addAll(reply.repairs);
      return reply.proposals;
    }

    test('location and move types are normalised', () {
      final repairs = <String>{};
      final read = proposals([
        for (final type in ['Location', ' place ', 'MOVE', 'move-to'])
          {
            'type': type,
            'updates': {'name': 'The Mill'}
          },
      ], repairs);

      expect([for (final proposal in read) proposal['type']],
          ['location', 'location', 'move', 'move']);
      expect(repairs, {TurnReplyRepair.proposalTypeNormalized});
    });

    test('other types are left as sent', () {
      final repairs = <String>{};
      final read = proposals([
        {'type': 'NPC_State', 'updates': {}},
        {'type': 'memory', 'updates': {}},
      ], repairs);

      expect([for (final proposal in read) proposal['type']],
          ['NPC_State', 'memory']);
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
          'reason': null
        },
        {
          'type': 'move',
          'updates': {'name': 'X'},
          'reason': 'r' * 1200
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
      ]) {
        expect(TurnReplyRepair.values, containsAll(readTurnReply(raw).repairs));
      }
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
      'pretty lead-in': 'Here is the response in the requested format:\n\n'
          '```json\n${const JsonEncoder.withIndent('  ').convert({
            'narration': 'Ari steps in.',
            'proposals': [],
          })}\n```',
      'long plain': 'The rain ${'falls ' * 100}',
      'braces in prose': 'She lets out a {sigh} and writes {"hi"}.',
      'just over the limit': '${'a' * (leadInLimit + 1)}{"narration": "x"}',
    };

    for (final MapEntry(key: name, value: raw) in replies.entries) {
      test(name, () {
        final reply = readTurnReply(raw);
        for (final chunks in splits(raw)) {
          final (deltas, stream) = streamed(chunks);
          expect(deltas.join(), stream.emitted);
          if (reply.problem == null) {
            expect(stream.emitted, reply.narration,
                reason: '${chunks.length} chunks');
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
        for (final chunks in splits(raw)) {
          final port = NarrationStream();
          final expected = [
            for (final chunk in chunks) port.feed(chunk),
            port.finish(),
          ];
          final (deltas, _) = streamed(chunks);
          expect(deltas, expected, reason: name);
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
          leadInObjectStart('{sigh} {"narration": "x"}', complete: false), 7);
    });
  });

  test('the turn reply file imports no Flutter', () {
    final source = File('lib/engine/src/turn_reply.dart').readAsStringSync();
    expect(source, isNot(contains('package:flutter')));
    expect(source, isNot(contains('dart:ui')));
    expect(source, isNot(contains('dart:io')));
  });
}
