// Time in the story (#1110): adding it, reading it and keeping it.
import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

TurnProposal _proposal(String type, Map<String, dynamic> updates) =>
    TurnProposal.validate({'type': type, 'updates': updates});

void main() {
  test('a story starts on the morning of day 1 and time rolls over', () {
    const start = WorldClock();
    expect(savedWorldClock(const []), start);
    expect(start.partOfDay, 'morning');
    expect(start.add(4 * 60).partOfDay, 'midday');
    expect(start.add(17 * 60), const WorldClock(day: 2, minute: 60));
    expect(start.add(24 * 60).day, 2);
    expect(worldClockText(start), contains('day 1, morning'));
  });

  test('the latest turn that moved the clock holds it', () {
    Map<String, dynamic> turn(int day) => {
      'outcomes': [
        {
          'kind': worldClockOutcomeKind,
          'payload': {'day': day, 'minute': 60},
        },
      ],
    };
    final turns = [turn(2), turn(3), <String, dynamic>{}];
    expect(savedWorldClock(turns).day, 3);
    // Undo takes the turn away, and the clock with it.
    expect(savedWorldClock(turns.sublist(0, 1)).day, 2);
    expect(savedWorldClock([turn(0)]).day, 1);
  });

  test('a turn moves by what the reply names, once', () {
    final hour = _proposal(timeProposal, {'amount': 'An Hour'});
    final time = timePassed([
      hour,
      _proposal(timeProposal, {'amount': 'day'}),
    ]);
    expect(time.minutes, 60);
    expect(time.appliedId, hour.id);
    final unknown = timePassed([
      _proposal(timeProposal, {'amount': 'a while'}),
    ]);
    expect(unknown.minutes, 0);
    expect(unknown.appliedId, isNull);
  });

  test('a day ends the next morning', () {
    WorldClock after(WorldClock from) => from.add(
      timePassed([
        _proposal(timeProposal, {'amount': 'day'}),
      ], from: from).minutes,
    );
    expect(after(const WorldClock(minute: 20 * 60)), const WorldClock(day: 2));
    expect(after(const WorldClock(minute: 9 * 60)), const WorldClock(day: 2));
    // In the small hours, the morning still to come.
    expect(
      after(const WorldClock(day: 2, minute: 60)),
      const WorldClock(day: 2),
    );
  });

  test('a rest takes its own time, and a fight none', () {
    final rest = _proposal('mechanical_change', {
      'change': 'long_rest',
      'character': 'Ari',
      'amount': 0,
    });
    final slept = {rest.id};
    expect(timePassed([rest], applied: slept).minutes, longRestMinutes);
    expect(timePassed([rest]).minutes, 0);
    expect(
      timePassed([
        rest,
        _proposal(timeProposal, {'amount': 'day'}),
      ], applied: slept).minutes,
      24 * 60,
    );
    expect(timePassed([rest], applied: slept, inFight: true).minutes, 0);
  });
}
