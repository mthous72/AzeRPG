// The NPC action draw (#835): reading the candidates, the weighted draw and
// the text the narration gets.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _c(
  String action,
  String goal,
  int weight, {
  bool player = true,
  bool asks = false,
}) => {
  'action': action,
  'goal': goal,
  'weight': weight,
  'addresses_player': player,
  'asks_player': asks,
};

String _reply(List<Map<String, Object?>> candidates, {String name = 'Edrin'}) =>
    jsonEncode({
      'npcs': [
        {'name': name, 'candidates': candidates},
      ],
    });

final _good = [
  _c('Edrin mends the net', 'keep busy', 3, player: false),
  _c('Edrin checks the barometer', 'watch the storm', 5, player: false),
  _c('Edrin asks Ari who sent the letter', 'learn the sender', 4, asks: true),
  _c('Edrin slides the letter back', 'refuse the job', 2),
];

NpcCandidate _cand(String goal, int weight) => NpcCandidate(
  action: 'a $goal $weight',
  goal: goal,
  weight: weight,
  addressesPlayer: false,
  asksPlayer: false,
);

void main() {
  group('reading the candidates', () {
    test('a good reply gives the NPC its candidates', () {
      final reading = readNpcIntents(_reply(_good), names: ['Edrin', 'Brann']);
      expect(reading.sound, isTrue);
      expect(reading.intents.single.name, 'Edrin');
      expect(reading.intents.single.candidates, hasLength(4));
    });

    test('a fenced reply is read', () {
      final reading = readNpcIntents(
        '```json\n${_reply(_good)}\n```',
        names: ['Edrin'],
      );
      expect(reading.intents, hasLength(1));
    });

    test('text that is not JSON is not sound and gives nothing', () {
      for (final text in ['', 'Edrin mends the net.', '{"npcs": 3}', '[]']) {
        final reading = readNpcIntents(text, names: ['Edrin']);
        expect(reading.sound, isFalse, reason: text);
        expect(reading.intents, isEmpty);
      }
    });

    test('an NPC that is not listed is left out, whatever the case', () {
      final other = readNpcIntents(
        _reply(_good, name: 'Mallory'),
        names: ['Edrin'],
      );
      expect(other.intents, isEmpty);
      final cased = readNpcIntents(
        _reply(_good, name: 'edrin'),
        names: ['Edrin'],
      );
      expect(cased.intents.single.name, 'Edrin');
    });

    test('an empty list means the NPC carries on: sound, and left out', () {
      final reading = readNpcIntents(_reply(const []), names: ['Edrin']);
      expect(reading.sound, isTrue);
      expect(reading.intents, isEmpty);
    });

    test('fewer than three valid candidates is not sound', () {
      final reading = readNpcIntents(
        _reply(_good.take(2).toList()),
        names: ['Edrin'],
      );
      expect(reading.sound, isFalse);
      expect(reading.intents, isEmpty);
    });

    test('fewer than two that do not address the player is not sound', () {
      final reading = readNpcIntents(
        _reply([
          _c('one', 'a', 3, player: false),
          _c('two', 'b', 3),
          _c('three', 'c', 3),
          _c('four', 'd', 3),
        ]),
        names: ['Edrin'],
      );
      expect(reading.sound, isFalse);
    });

    test('only the heaviest candidate that asks the player is kept', () {
      final reading = readNpcIntents(
        _reply([
          _c('a', 'g1', 3, player: false),
          _c('b', 'g2', 3, player: false),
          _c('c', 'g3', 2, asks: true),
          _c('d', 'g4', 6, asks: true),
          _c('e', 'g5', 4, asks: true),
        ]),
        names: ['Edrin'],
      );
      final cands = reading.intents.single.candidates;
      expect(cands.where((c) => c.asksPlayer).map((c) => c.action), ['d']);
      expect(cands.map((c) => c.action), ['a', 'b', 'd']);
    });

    test('bad weights and empty text drop the candidate; long text is cut', () {
      final reading = readNpcIntents(
        _reply([
          _c('x' * 500, 'goal', 4, player: false),
          _c('b', 'g', 11, player: false),
          _c('c', 'g', 0, player: false),
          _c('', 'g', 3, player: false),
          _c('d', 'g', 3, player: false),
        ]),
        names: ['Edrin'],
      );
      // Only two valid candidates are left: not enough for a draw.
      expect(reading.sound, isFalse);
      final more = readNpcIntents(
        _reply([
          _c('x' * 500, 'goal', 4, player: false),
          _c('b', 'g', 11, player: false),
          _c('d', 'g', 3, player: false),
          _c('e', 'h', 3, player: false),
        ]),
        names: ['Edrin'],
      );
      final cands = more.intents.single.candidates;
      expect(cands.map((c) => c.action.length), [maxIntentActionLength, 1, 1]);
    });

    test('at most five candidates are read, and four NPCs', () {
      final many = [
        for (var i = 0; i < 8; i++) _c('act $i', 'g$i', 3, player: false),
      ];
      final reading = readNpcIntents(_reply(many), names: ['Edrin']);
      expect(reading.intents.single.candidates, hasLength(maxIntentCandidates));
      final six = [for (var i = 0; i < 6; i++) 'N$i'];
      final text = jsonEncode({
        'npcs': [
          for (final name in six) {'name': name, 'candidates': many},
        ],
      });
      expect(
        readNpcIntents(text, names: six).intents,
        hasLength(maxIntentNpcs),
      );
    });
  });

  group('the weighted draw', () {
    test('the chances add to one and follow the weights', () {
      final chances = intentChances([_cand('a', 1), _cand('b', 3)]);
      expect(chances.fold(0.0, (a, b) => a + b), closeTo(1, 1e-9));
      expect(chances[1], closeTo(0.75, 1e-9));
    });

    test('splitting a goal into more methods leaves its total chance', () {
      final before = intentChances([
        _cand('a', 4),
        _cand('b', 4),
        _cand('c', 2),
      ]);
      for (final split in [
        [_cand('a', 4), _cand('a', 4), _cand('a', 4)],
        [_cand('a', 4), _cand('a', 1), _cand('a', 3)],
        [_cand('a', 4), _cand('a', 2), _cand('a', 2), _cand('a', 2)],
      ]) {
        final chances = intentChances([...split, _cand('b', 4), _cand('c', 2)]);
        final goalA = chances.take(split.length).fold(0.0, (a, b) => a + b);
        expect(goalA, closeTo(before[0], 1e-9));
        expect(chances.skip(split.length).toList(), [
          closeTo(before[1], 1e-9),
          closeTo(before[2], 1e-9),
        ]);
      }
    });

    test('goals match without regard to case', () {
      final chances = intentChances([
        _cand('Keep busy', 4),
        _cand('keep busy', 4),
        _cand('x', 4),
      ]);
      expect(chances[0] + chances[1], closeTo(0.5, 1e-9));
    });

    test('the draw is the same for the same turn, new for a new one', () {
      final intent = NpcIntent('Edrin', [
        for (var i = 0; i < 5; i++) _cand('g$i', 5),
      ]);
      final a = drawNpcIntent(intent, 'turn-1');
      expect(drawNpcIntent(intent, 'turn-1').chosen, a.chosen);
      final seen = {
        for (var i = 0; i < 60; i++) drawNpcIntent(intent, 'turn-$i').chosen,
      };
      expect(seen.length, 5);
    });

    test('over many turns the winners follow the chances', () {
      final intent = NpcIntent('Edrin', [
        _cand('a', 1),
        _cand('b', 1),
        _cand('c', 2),
      ]);
      final counts = [0, 0, 0];
      const n = 4000;
      for (var i = 0; i < n; i++) {
        counts[drawNpcIntent(intent, 'turn-$i').chosen]++;
      }
      expect(counts[0] / n, closeTo(0.25, 0.03));
      expect(counts[1] / n, closeTo(0.25, 0.03));
      expect(counts[2] / n, closeTo(0.5, 0.03));
    });

    test('each NPC has its own draw on the same turn', () {
      final cands = [for (var i = 0; i < 5; i++) _cand('g$i', 5)];
      var different = 0;
      for (var i = 0; i < 40; i++) {
        final a = drawNpcIntent(NpcIntent('Edrin', cands), 'turn-$i').chosen;
        final b = drawNpcIntent(NpcIntent('Brann', cands), 'turn-$i').chosen;
        if (a != b) different++;
      }
      expect(different, greaterThan(10));
    });
  });

  group('what the turn gets and keeps', () {
    final intent = NpcIntent('Edrin', [
      NpcCandidate(
        action: 'Edrin mends the net',
        goal: 'keep busy',
        weight: 3,
        addressesPlayer: false,
        asksPlayer: false,
      ),
      _cand('watch', 5),
      _cand('refuse', 2),
    ]);

    test('only the winner is in the turn text', () {
      final draw = drawNpcIntent(intent, 'turn-9');
      final text = npcIntentText([draw]);
      expect(text, contains('Edrin does: ${draw.winner.action}'));
      for (final (i, c) in draw.candidates.indexed) {
        if (i != draw.chosen) expect(text, isNot(contains(c.action)));
      }
      expect(npcIntentText(const []), '');
    });

    test('the stored draw lists every candidate with its chance', () {
      final draw = drawNpcIntent(intent, 'turn-9');
      final payload = npcIntentOutcomePayload([draw]);
      final lines = savedNpcIntentLines([
        {'kind': npcIntentOutcomeKind, 'payload': payload},
        {'kind': 'rule_check', 'payload': {}},
      ]);
      expect(lines, hasLength(1));
      expect(lines.single, startsWith('Edrin: '));
      expect(lines.single, contains('>> ${draw.winner.action}'));
      expect(lines.single, contains('Edrin mends the net'));
      expect(savedNpcIntentLines(null), isEmpty);
      expect(savedNpcIntentLines('x'), isEmpty);
    });

    test('the messages name the rules and say who may carry on', () {
      final messages = npcIntentMessages(
        npcs: [
          (
            name: 'Edrin',
            description: 'harbour master',
            activity: 'mending a net',
          ),
        ],
        playerInput: 'Ari says hello.',
        player: 'Ari',
      );
      expect(messages.first.content, contains('3 to 5 candidates'));
      expect(
        messages.first.content,
        contains('At most one candidate may ask Ari'),
      );
      expect(messages.first.content, contains('carrying on'));
      expect(
        messages.last.content,
        contains('Right now they are mending a net.'),
      );
      expect(messages.last.content, contains("Ari's action: Ari says hello."));
    });
  });

  group('playerAddressesNpc', () {
    for (final (input, only, expected) in [
      ('I ask Edrin about the tide.', false, true),
      ('I follow edrin.', false, true),
      ('I look at Edrin\'s ledger.', false, true),
      ('I ask who came this way.', true, true),
      ('“Who goes there?”', true, true),
      // Somebody else may be the one asked.
      ('I ask who came this way.', false, false),
      ('I climb the harbour wall.', true, false),
      // Only whole words count.
      ('I open the task ledger for the masters.', true, false),
    ]) {
      test('$input, ${only ? 'only' : 'one of several'}', () {
        expect(
          playerAddressesNpc(input, 'Edrin of the Tower', only: only),
          expected,
        );
      });
    }

    test('a name in another script', () {
      expect(playerAddressesNpc('Я иду к Анне', 'Анне', only: false), isTrue);
    });
  });
}
