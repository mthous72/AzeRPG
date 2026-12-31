// A stalled scene: several turns on one beat without it finishing (#236).
import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

const activated = '2026-12-09T10:00:00Z';

/// An outline whose first beat became active at [since].
OutlineDraft started({String since = activated}) {
  final outline = startOutline(
    const DeterministicOutlineProvider().build(
      OutlineRequest.validate({
        'mode': 'guided',
        'brief': 'Reach the harbour.',
        'campaign_id': 'c',
        'act_count': 1,
      }),
    ),
    source: 'review',
    reason: 'Approved.',
  );
  return outline.copyWith({
    'beats': [
      for (final beat in outline.beats)
        {
          ...beat.json,
          'transition_history': [
            for (final transition in beat.transitionHistory)
              {...transition.json, 'created_at': since},
          ],
        },
    ],
  });
}

/// The times of [count] turns, one a minute from [from] minutes after the
/// beat became active.
List<String> turns(int count, {int from = 1}) => [
  for (var minute = from; minute < from + count; minute++)
    '2026-12-09T10:${minute.toString().padLeft(2, '0')}:00Z',
];

void main() {
  group('a relationship beat is passed over (#1306)', () {
    List<int> passedOn(String? direction, {bool movedColder = false}) => [
      for (var turns = 1; turns <= 9; turns++)
        if (passesOver(
          direction: direction,
          turns: turns,
          movedColder: movedColder,
        ))
          turns,
    ];

    test('from the fourth turn when it needs a strain that never came', () {
      expect(passedOn(BeatDirection.colder), [4, 5, 6, 7, 8, 9]);
    });

    test('only from the eighth while the strain is being played', () {
      expect(passedOn(BeatDirection.colder, movedColder: true), [8, 9]);
    });

    test('only from the eighth when it needs no strain', () {
      for (final direction in [
        BeatDirection.warmer,
        BeatDirection.either,
        null,
      ]) {
        expect(passedOn(direction), [8, 9], reason: '$direction');
      }
    });
  });

  test('a beat is brought to its point from its sixth turn (#1454)', () {
    List<int> closedOn(String? direction) => [
      for (var turns = 1; turns <= beatTurnLimit; turns++)
        if (closesBeat(direction: direction, turns: turns)) turns,
    ];

    expect(closedOn(BeatDirection.warmer), [6, 7, 8]);
    expect(closedOn(BeatDirection.either), [6, 7, 8]);
    expect(closedOn(BeatDirection.colder), isEmpty);
    // It does not say whether it is a strain.
    expect(closedOn(null), isEmpty);
  });

  late OutlinePosition position;

  setUp(() => position = outlinePosition(started())!);

  group('turns on a beat', () {
    test('are the turns played after it became active', () {
      expect(turnsOnBeat(position.beat, const []), 0);
      expect(turnsOnBeat(position.beat, turns(3)), 3);
      expect(
        turnsOnBeat(position.beat, [
          '2026-12-09T09:58:00Z',
          '2026-12-09T09:59:59.999999Z',
          ...turns(2),
        ]),
        2,
      );
    });

    test('do not include the turn that made it active', () {
      // The turn that finished the beat before is saved with the move, and
      // is never later than it.
      expect(turnsOnBeat(position.beat, [activated]), 0);
    });

    test('do not include a turn with no readable time', () {
      expect(
        turnsOnBeat(position.beat, [null, 7, '', 'yesterday', ...turns(1)]),
        1,
      );
    });

    test('read times with a fraction or an offset', () {
      expect(
        turnsOnBeat(position.beat, [
          '2026-12-09T10:00:00.000001Z',
          '2026-12-09T12:00:01+02:00',
          '2026-12-09T11:59:59+02:00',
        ]),
        2,
      );
    });

    test('count from the latest time the beat became active', () {
      final beat = position.beat.copyWith({
        'transition_history': [
          ...position.beat.json['transition_history'] as List,
          {
            ...position.beat.transitionHistory.single.json,
            'created_at': '2026-12-09T10:02:30Z',
          },
        ],
      });

      expect(turnsOnBeat(beat, turns(4)), 2);
    });

    test('are none for a beat that is not active', () {
      final outline = started();
      final planned = outline.beats.firstWhere(
        (beat) => beat.status == BeatStatus.planned,
      );
      final finished = position.beat.copyWith({'status': BeatStatus.completed});

      expect(beatActiveSince(planned), isNull);
      expect(turnsOnBeat(planned, turns(9)), 0);
      expect(turnsOnBeat(finished, turns(9)), 0);
    });

    test('are none when the beat\'s history does not say when', () {
      final noHistory = position.beat.copyWith({'transition_history': []});
      final unreadable = position.beat.copyWith({
        'transition_history': [
          {
            ...position.beat.transitionHistory.single.json,
            'created_at': 'sometime',
          },
        ],
      });

      expect(turnsOnBeat(noHistory, turns(9)), 0);
      expect(turnsOnBeat(unreadable, turns(9)), 0);
    });
  });

  group('a stalled scene', () {
    test('is one with the threshold of turns on its beat', () {
      expect(stalledTurnCount, 4);
      expect(stalledSuggestion(position, turns(stalledTurnCount - 1)), isNull);

      final suggestion = stalledSuggestion(position, turns(stalledTurnCount))!;

      expect(suggestion.sceneId, position.scene.id);
      expect(suggestion.beatId, position.beat.id);
      expect(suggestion.dismissible, isTrue);
      expect(
        suggestion.message,
        const PacingSuggestionEngine()
            .suggest(position.scene, position.beat)!
            .message,
      );
      expect(suggestion.message, contains(position.beat.title));
      expect(suggestion.message, contains(position.beat.objective));
      expect(stalledSuggestion(position, turns(9)), isNotNull);
    });

    test('never shows the director\'s notes', () {
      final outline = started();
      final secret = outline.copyWith({
        'beats': [
          for (final beat in outline.beats)
            {...beat.json, 'director_notes': 'The guard is the traitor.'},
        ],
        'scenes': [
          for (final scene in outline.scenes)
            {...scene.json, 'director_notes': 'The ship has sailed.'},
        ],
      });

      final message = stalledSuggestion(
        outlinePosition(secret),
        turns(6),
      )!.message;

      expect(message, isNot(contains('traitor')));
      expect(message, isNot(contains('sailed')));
    });

    test('is not one with no position, or only a planned beat', () {
      final planned = const DeterministicOutlineProvider().build(
        OutlineRequest.validate({
          'mode': 'guided',
          'brief': 'Reach the harbour.',
          'campaign_id': 'c',
          'act_count': 1,
        }),
      );

      expect(stalledSuggestion(null, turns(9)), isNull);
      expect(stalledSuggestion(outlinePosition(planned), turns(9)), isNull);
    });

    test('changes nothing in the outline', () {
      final outline = started();
      final before = OutlineDraft.validate(outline.json).json.toString();

      stalledSuggestion(outlinePosition(outline), turns(9));

      expect(outline.json.toString(), before);
    });
  });
}
