/// The time inside the story (#1110): a day number and a time of day that
/// move with play, for every campaign type.
///
/// The model says roughly how long a turn took, from a fixed list, with a
/// `time_passed` proposal; the engine adds it. A rest adds its own time.
/// The clock is kept on the turn that moved it, so Undo, restore, branches
/// and exports need nothing more. During a fight the clock stands still:
/// its rounds are seconds, and the fight counts them itself.
library;

import 'models.dart';
import 'rests.dart';

const timeProposal = 'time_passed';
const worldClockOutcomeKind = 'world_clock';

/// How long each amount the model may name is, in minutes.
const timeAmounts = <String, int>{
  'moments': 0,
  'minutes': 10,
  'hour': 60,
  'hours': 4 * 60,
  'day': 24 * 60,
};

/// How long a rest takes, in minutes (SRD 5.2.1).
const shortRestMinutes = 60;
const longRestMinutes = 8 * 60;

/// What the model is told to propose, on every turn: asked only when time had
/// passed, models left it out when it had (playtest, 2026-12-25).
const worldClockContract =
    'Time in the story: every reply includes exactly one proposal {"type": '
    '"time_passed", "updates": {"amount": "moments|minutes|hour|hours|day"}, '
    '"reason": ""} for how long this turn\'s events took. "moments": talk, a '
    'question, a look or a sip, which is most turns. "minutes": a walk across '
    'a town. "hour": a meal, a wait or a job of about an hour. "hours": a '
    'journey or work of half a day. "day": sleeping until the next morning.';

/// A day, counted from 1, and the minutes since its midnight.
class WorldClock {
  const WorldClock({this.day = 1, this.minute = 8 * 60});

  final int day;
  final int minute;

  WorldClock add(int minutes) {
    final total = minute + minutes;
    return WorldClock(day: day + total ~/ 1440, minute: total % 1440);
  }

  String get partOfDay => switch (minute ~/ 60) {
    >= 5 && < 8 => 'early morning',
    >= 8 && < 12 => 'morning',
    >= 12 && < 14 => 'midday',
    >= 14 && < 18 => 'afternoon',
    >= 18 && < 22 => 'evening',
    _ => 'night',
  };

  Map<String, dynamic> get payload => {'day': day, 'minute': minute};

  @override
  bool operator ==(Object other) =>
      other is WorldClock && other.day == day && other.minute == minute;

  @override
  int get hashCode => Object.hash(day, minute);
}

/// What the prompt states each turn.
String worldClockText(WorldClock clock) =>
    'In the story it is now day ${clock.day}, ${clock.partOfDay}. Keep the '
    'light, the hour and what people are doing true to that.';

/// The clock after the turns [existing], oldest first. A story that has
/// none saved, as one from before the clock, is at the morning of day 1.
WorldClock savedWorldClock(List<Map<String, dynamic>> existing) {
  for (final turn in existing.reversed) {
    final outcomes = turn['outcomes'];
    if (outcomes is! List) continue;
    for (final outcome in outcomes) {
      if (outcome is! Map || outcome['kind'] != worldClockOutcomeKind) continue;
      final payload = outcome['payload'];
      if (payload is! Map) continue;
      final day = payload['day'];
      final minute = payload['minute'];
      if (day is int && day >= 1 && minute is int && minute >= 0) {
        return WorldClock(day: day, minute: minute % 1440);
      }
    }
  }
  return const WorldClock();
}

/// The minutes from [from] to the next morning at 8: the coming one in the
/// small hours, otherwise tomorrow's.
int _toMorning(WorldClock from) {
  const morning = 8 * 60;
  return from.minute < 5 * 60
      ? morning - from.minute
      : 24 * 60 - from.minute + morning;
}

/// How far [proposals] move the clock [from], and the ID of the `time_passed`
/// proposal that was read, if one was. A rest among [applied] takes at
/// least its own time; it is not added on top of what was proposed, since
/// the model names the rest's hours too. Nothing moves [inFight].
({int minutes, String? appliedId}) timePassed(
  List<TurnProposal> proposals, {
  WorldClock from = const WorldClock(),
  Set<String> applied = const {},
  bool inFight = false,
}) {
  if (inFight) return (minutes: 0, appliedId: null);
  var minutes = 0;
  String? id;
  for (final proposal in proposals) {
    if (proposal.type != timeProposal || id != null) continue;
    final amount = proposal.payload['amount'];
    final word = amount is String
        ? amount.trim().toLowerCase().replaceFirst(RegExp(r'^(an?|a few) '), '')
        : null;
    final named = timeAmounts[word];
    if (named == null) continue;
    // A "day" ends in the morning, not at the same hour a day on.
    minutes = word == 'day' ? _toMorning(from) : named;
    id = proposal.id;
  }
  for (final proposal in proposals) {
    if (!applied.contains(proposal.id)) continue;
    final rest = switch (proposal.payload['change']) {
      shortRestChange => shortRestMinutes,
      longRestChange => longRestMinutes,
      _ => 0,
    };
    if (rest > minutes) minutes = rest;
  }
  return (minutes: minutes, appliedId: id);
}
