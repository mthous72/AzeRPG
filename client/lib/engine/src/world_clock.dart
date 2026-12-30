/// The time inside the story (#1110): a day number and a time of day that
/// move with play, for every campaign type.
///
/// The model says roughly how long a turn took, from a fixed list, with a
/// `time_passed` proposal; the engine adds it. A rest, and a player's line
/// that plainly states a journey, a sleep or a wait, set the least it can be.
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

/// Words that mean a sentence speaks of time without spending it: a
/// question, a plan, a memory, a refusal or talk about it.
final _notNow = RegExp(
  r"\?|n't\b|'ll\b|\b(not|no|never|if|would|could|should|might|will|shall|"
  r'can|cannot|may|must|want\w*|plan\w*|hope\w*|need\w*|going to|about to|'
  r'ask\w*|says?|saying|said|tells?|telling|told|remember\w*|recall\w*|'
  r'imagin\w*|dream\w*|yesterday|tomorrow|ago|once|used to|how|'
  r'last (night|week|month|year|time))\b',
);

/// What a character says aloud, which spends no time of its own.
final _speech = RegExp('"[^"]*"?|\u201c[^\u201d]*\u201d?');

const _moving =
    r'\b(ride|rides|rode|riding|travel|travels|travell?ed|travell?ing|'
    r'journey\w*|march\w*|sail\w*|hike|hikes|hiked|hiking|trek\w*|walk\w*|'
    r'drive|drives|drove|driving)\b';

final _journey = RegExp(
  '$_moving.*'
  r'\b(long (journey|ride|walk|road|march|voyage|way)|all day|whole day|'
  r'all morning|all afternoon|all night|half (a|the) day|'
  r'over the (pass|mountains?))\b',
);

final _across = RegExp(
  r'\b(walk|stroll|wander|cross|head|jog|run|climb|go|goes|went|took|take)\w*'
  r'\b.*\b(whole length of|from one end .* to the other|on foot|'
  r'(to|on) the (far|other) (side|end)|streets away|all the way to the top|'
  r'across (the )?(whole )?(town|city|village|harbou?r|market|camp|island))\b',
);

/// Travel or work that lasts most of a day.
final _halfDay = RegExp(
  r'\b(ride|rode|travel|march|sail|hike|trek|walk|drive|drove|work|dig|dug|'
  r'search|spend|spent|read|train|practi[cs]e|fish|hunt|climb)\w*\b.*'
  r'\b(most of the (day|afternoon|morning)|(the )?(whole|entire) '
  r'(afternoon|morning|day)|all (afternoon|day)|(full|double) shift)\b',
);

/// Time spent that the line says runs into the evening.
final _intoEvening = RegExp(
  r'\b(ride|rode|travel|march|sail|hike|trek|walk|drive|drove|work|dig|dug|'
  r'search|spend|spends|spent|wait|sit|sat|read|stud(y|ies)|train|practi[cs]e|'
  r'fish|hunt|climb)\w*\b.*\b((until|till) (dusk|dark|nightfall|sundown|'
  r'sunset|evening|the sun (goes down|sets|went down))|most of the evening|'
  r'all evening|(the )?(whole|entire) evening)\b',
);

/// When the evening such a line ends in is reached: 7 in the evening.
const _evening = 19 * 60;

final _meal = RegExp(
  r'\b(eat|eats|eating|ate|have|having|share|shares|shared)\b'
  r'.{0,30}\b(dinner|lunch|supper|breakfast|meal|feast)\b|\bwe all eat\b',
);

final _sleeping = RegExp(
  r'\b(sleep|sleeps|sleeping|slept|bed down|beds down|bunk down|bunks down|'
  r'goes to bed|go to bed|turns? in|crash|crashes|make camp|makes camp)\b.*'
  r'(\b(until|till)\b.{0,25}\b(morning|dawn|sunrise|daybreak|breakfast|'
  r'roosters?)\b|\b(through|all) (the )?night\b|\b(wake|wakes|woke|rise|rises|'
  r'set out|sets out)\b.{0,40}\b(morning|next day|first light|dawn|sunrise)\b)|'
  r'\b(bed down|beds down|bunk down|bunks down|turns? in) .{0,25}\bfor the '
  r'night\b|\bwakes? (up )?(the )?next (day|morning)\b',
);

const _counts = <String, double>{
  'half an': 0.5,
  'a': 1,
  'an': 1,
  'one': 1,
  'a couple of': 2,
  'two': 2,
  'three': 3,
  'a few': 3,
  'four': 4,
  'several': 4,
  'five': 5,
  'six': 6,
  'seven': 7,
  'eight': 8,
  'nine': 9,
  'ten': 10,
  'eleven': 11,
  'twelve': 12,
};

final _duration = RegExp(
  r'\b(?:(?:for|spends?|spent|spending|put in|puts in|(?:drive|ride|walk|sail)'
  r's? the) (?:the next )?(?:about |nearly |almost |over )?)?'
  '(${_counts.keys.join('|')}|\\d{1,3}) '
  r'(?:(?:good|full|whole|solid|long) )?(minute|hour|day)s?\b',
);

/// Whether [sentence] says the time [match] names goes by.
bool _spends(String sentence, RegExpMatch match) =>
    _leadIn.hasMatch(match[0]!) ||
    sentence.substring(match.end).startsWith(' later');

final _leadIn = RegExp(
  r'^(for|spends?|spent|spending|puts? in|drive|ride|walk|sail)',
);

final _doing = RegExp(
  r'\b(wait\w*|sit|sits|sat|sitting|stand|stands|stood|standing|rest\w*|'
  r'work\w*|search\w*|sleep\w*|slept|nap\w*|spend\w*|spent|watch\w*|'
  r'practi[cs]\w*|train\w*|read\w*|stud(y|ies|ied|ying)|fish\w*|talk\w*|'
  r'chat\w*|play\w*|pick\w*|put in|puts in|dig\w*)\b|'
  '$_moving',
);

/// The least time [line], the player's own, plainly states is spent on this
/// turn: minutes, whether it sleeps to the next morning and whether it runs
/// into the evening. Only clear
/// English wording is read; anything else is left to the model.
({int minutes, bool toMorning, bool toEvening}) statedTime(String line) {
  var minutes = 0;
  var toMorning = false;
  var toEvening = false;
  final spoken = line.toLowerCase().replaceAll('\u2019', "'");
  final sentences = [
    for (final sentence
        in spoken.replaceAll(_speech, ' ').split(RegExp(r'(?<=[.!?;])\s+|\n+')))
      if (!_notNow.hasMatch(sentence)) sentence,
  ];
  void atLeast(int value) => minutes = value > minutes ? value : minutes;
  // Going to sleep and waking are often two sentences.
  if (_sleeping.hasMatch(sentences.join(' '))) toMorning = true;
  for (final sentence in sentences) {
    if (_intoEvening.hasMatch(sentence)) toEvening = true;
    if (_journey.hasMatch(sentence) || _halfDay.hasMatch(sentence)) {
      atLeast(timeAmounts['hours']!);
    }
    if (_across.hasMatch(sentence)) atLeast(timeAmounts['minutes']!);
    if (_meal.hasMatch(sentence)) atLeast(timeAmounts['hour']!);
    for (final duration in _duration.allMatches(sentence)) {
      if (!_spends(sentence, duration)) continue;
      if (!_doing.hasMatch(sentence) &&
          !sentence.substring(duration.end).startsWith(' later')) {
        continue;
      }
      final count = _counts[duration[1]] ?? double.parse(duration[1]!);
      final unit = switch (duration[2]) {
        'minute' => 1,
        'hour' => 60,
        _ => 24 * 60,
      };
      final stated = (count * unit).round();
      atLeast(stated > _longest ? _longest : stated);
    }
  }
  return (minutes: minutes, toMorning: toMorning, toEvening: toEvening);
}

/// The most a player's line can move the clock: a week.
const _longest = 7 * 24 * 60;

/// How far [proposals] move the clock [from], and the ID of the `time_passed`
/// proposal that was read, if one was. A rest among [applied] takes at
/// least its own time, and so does what [playerLine] states (see
/// [statedTime]); neither is added on top of what was proposed, since the
/// model names those hours too. Nothing moves [inFight].
({int minutes, String? appliedId}) timePassed(
  List<TurnProposal> proposals, {
  WorldClock from = const WorldClock(),
  Set<String> applied = const {},
  String playerLine = '',
  bool inFight = false,
  // The time a broken-off rest took (#1326), which is all that passed,
  // whatever the reply or the line say.
  int? brokenRest,
}) {
  if (brokenRest != null) return (minutes: brokenRest, appliedId: null);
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
  final stated = statedTime(playerLine);
  var least = stated.toMorning ? _toMorning(from) : stated.minutes;
  // Only from earlier the same day: an evening already reached stays.
  if (stated.toEvening && !stated.toMorning && from.minute >= 5 * 60) {
    final until = _evening - from.minute;
    if (until > least) least = until;
  }
  if (least > minutes) minutes = least;
  return (minutes: minutes, appliedId: id);
}
