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

  test("a player's line that plainly spends time sets the least", () {
    const minutes = {
      'They ride over the pass to the lighthouse village, a long journey.': 240,
      'Ari waits on the dock for a good hour until the ferry comes in.': 60,
      'I spend the whole afternoon in the archives.': 240,
      'I walk across town to the smithy.': 10,
      'We sit and share a long supper.': 60,
      'An hour later I have the kitchen clean.': 60,
      'I wait for two days.': 2 * 24 * 60,
    };
    for (final MapEntry(:key, :value) in minutes.entries) {
      expect(statedTime(key).minutes, value, reason: key);
    }
    for (final line in [
      'Ari takes a room and sleeps through until the next morning.',
      'I turn in early. When I wake, it is morning.',
      'We make camp and set out again at first light.',
    ]) {
      expect(statedTime(line).toMorning, isTrue, reason: line);
    }
  });

  test('talk, questions, plans and memories spend no time', () {
    for (final line in [
      'Ari asks Edrin how his work is going.',
      'Did you ride all day?',
      'We could sleep until morning.',
      'I remember we walked for hours.',
      '"I waited for an hour," she tells him.',
      "I won't wait for an hour.",
      'It has been an hour of nonsense.',
    ]) {
      final stated = statedTime(line);
      expect((stated.minutes, stated.toMorning), (0, false), reason: line);
    }
  });

  test('a stated time is a minimum, not added to what was proposed', () {
    final day = _proposal(timeProposal, {'amount': 'hours'});
    int moved(String line, [List<TurnProposal> said = const []]) =>
        timePassed(said, playerLine: line).minutes;
    expect(moved('I wait for an hour.'), 60);
    expect(moved('I wait for an hour.', [day]), 240);
    expect(moved('I sleep until morning.'), 24 * 60);
    expect(
      timePassed([], playerLine: 'I wait for an hour.', inFight: true).minutes,
      0,
    );
  });

  test('time said to run into the evening reaches it', () {
    int moved(String line, [WorldClock from = const WorldClock()]) =>
        timePassed([], from: from, playerLine: line).minutes;
    for (final line in [
      'Ari spends the afternoon and most of the evening in the ledgers.',
      'We walk until dark.',
      'march north until the sun goes down',
    ]) {
      expect(moved(line), 11 * 60, reason: line);
    }
    // Already evening, or only spoken of: the clock is not wound on.
    expect(moved('We walk until dark.', const WorldClock(minute: 20 * 60)), 0);
    expect(moved('Shall we walk until dark?'), 0);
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
