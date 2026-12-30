/// Promises and plans (#1152): what one character has told another they will
/// do, kept until it is met or broken, in relationship campaigns.
///
/// The model proposes a `commitment` when one is made, kept or broken; the
/// engine keeps them, works out from the story's clock (#1110) when each is
/// due, and lists the open ones in every prompt, outside the fact limits. They
/// live on the turns that changed them, so Undo, restore, branches and exports
/// need nothing more. Only what the story or the player's line said is kept, so
/// a record holds nothing hidden (ADR-006). The player may remove one; what
/// was removed is on the campaign's row. A device-only feature (ADR-009), so it
/// has no parity fixtures.
library;

import 'models.dart' show TurnProposal;
import 'py_text.dart';
import 'relationship_status.dart';
import 'world_clock.dart';

/// The proposal's type, and the kind of the turn outcome that keeps it.
const commitmentProposal = 'commitment';
const commitmentOutcomeKind = 'commitments';

/// The key of a campaign's row that holds what the player removed.
const removedCommitmentsKey = 'removed_commitments';

/// The most open ones the prompt lists, the most closed ones it recalls, and
/// the most one turn may make.
const maxCommitmentsListed = 8;
const maxCommitmentsRecalled = 3;
const maxCommitmentsMade = 2;

const _maxWhat = 160;
const _maxName = 60;

/// The furthest ahead a due day is kept, in days.
const _furthest = 365;

/// What the model is told to propose.
const commitmentContract =
    'Promises and plans: when this turn a character plainly gives their word '
    'to another, or the two agree on a plan, such as a date, a visit or a '
    'letter, include a proposal {"type": "commitment", "updates": {"change": '
    '"made", "by": "<who promised>", "to": "<who they promised>", "what": '
    '"<what they will do, in a few words, starting with a verb>", "days": '
    '<whole days from today: 0 today, 1 tomorrow>, "time": '
    '"morning|midday|afternoon|evening|night"}, "reason": ""}. Leave out '
    '"days" and "time" when no time was agreed. An offer, a wish, an invitation '
    'nobody has accepted, or something for this same scene is not a promise. '
    'When this turn or the player\'s line shows a listed promise carried out, '
    'propose {"type": '
    '"commitment", "updates": {"change": "kept", "id": "<its id>"}, "reason": '
    '""}. When this turn shows that it was not kept, or whoever made it goes '
    'back on it, propose the same with "change": "broken". Putting it off by '
    'agreement is neither: propose "change": "moved" with the id and the new '
    '"days" and "time". Never write an id in the story.';

enum CommitmentStatus { open, kept, broken }

/// How a commitment's time stands against the clock.
enum CommitmentDue { none, later, now, passed }

/// One promise or plan.
class Commitment {
  const Commitment({
    required this.number,
    required this.by,
    required this.to,
    required this.what,
    this.dueDay,
    this.dueTime,
    this.status = CommitmentStatus.open,
  });

  /// Counted from 1 in the order they were made.
  final int number;
  final String by;
  final String to;
  final String what;

  /// The story day it is due, and the part of that day, or null for none.
  final int? dueDay;
  final String? dueTime;
  final CommitmentStatus status;

  String get id => 'p$number';

  Commitment _with({
    CommitmentStatus? status,
    int? dueDay,
    String? dueTime,
    bool moved = false,
  }) => Commitment(
    number: number,
    by: by,
    to: to,
    what: what,
    dueDay: moved ? dueDay : this.dueDay,
    dueTime: moved ? dueTime : this.dueTime,
    status: status ?? this.status,
  );

  Map<String, dynamic> get payload => {
    'number': number,
    'by': by,
    'to': to,
    'what': what,
    'due_day': ?dueDay,
    'due_time': ?dueTime,
  };

  static Commitment? _read(Object? value) {
    if (value is! Map) return null;
    final number = value['number'];
    final by = value['by'];
    final to = value['to'];
    final what = value['what'];
    if (number is! int || by is! String || to is! String || what is! String) {
      return null;
    }
    final day = value['due_day'];
    final time = value['due_time'];
    return Commitment(
      number: number,
      by: pyPromptLine(by, _maxName),
      to: pyPromptLine(to, _maxName),
      what: pyPromptLine(what, _maxWhat),
      dueDay: day is int && day >= 1 ? day : null,
      dueTime: _parts.containsKey(time) ? time as String : null,
    );
  }

  /// How its time stands at [clock].
  CommitmentDue due(WorldClock clock) {
    final day = dueDay;
    if (day == null) return CommitmentDue.none;
    final (from, until) = _parts[dueTime] ?? (0, 24 * 60);
    final now = (clock.day - day) * 24 * 60 + clock.minute;
    if (now < from) return CommitmentDue.later;
    return now < until ? CommitmentDue.now : CommitmentDue.passed;
  }

  /// When it is due, told from [clock], or '' when no time was agreed.
  String dueText(WorldClock clock) {
    final day = dueDay;
    if (day == null) return '';
    final word = switch (day - clock.day) {
      0 => 'today',
      1 => 'tomorrow',
      -1 => 'yesterday',
      > 1 && final ahead => 'in $ahead days',
      final behind => '${-behind} days ago',
    };
    return dueTime == null ? word : '$word, $dueTime';
  }
}

/// The parts of a day a promise may be due in: from and until, in minutes
/// since midnight. A night runs into the small hours.
const _parts = <String, (int, int)>{
  'morning': (5 * 60, 12 * 60),
  'midday': (12 * 60, 14 * 60),
  'afternoon': (14 * 60, 18 * 60),
  'evening': (18 * 60, 22 * 60),
  'night': (21 * 60, 29 * 60),
};

/// Every commitment the turns [existing], oldest first, made, as they left it.
/// Without those in [removed], the campaign row's [removedCommitmentsKey].
List<Commitment> savedCommitments(
  List<Map<String, dynamic>> existing, {
  Object? removed,
}) {
  final found = <int, Commitment>{};
  for (final turn in existing) {
    final outcomes = turn['outcomes'];
    if (outcomes is! List) continue;
    for (final outcome in outcomes) {
      if (outcome is! Map || outcome['kind'] != commitmentOutcomeKind) continue;
      final payload = outcome['payload'];
      if (payload is! Map) continue;
      for (final one in _list(payload['made'])) {
        final made = Commitment._read(one);
        if (made != null) found[made.number] = made;
      }
      for (final one in _list(payload['moved'])) {
        final moved = Commitment._read(one);
        if (moved != null && found.containsKey(moved.number)) {
          found[moved.number] = moved;
        }
      }
      for (final status in [CommitmentStatus.kept, CommitmentStatus.broken]) {
        for (final number in _list(payload[status.name])) {
          if (found[number] case final one?) {
            found[one.number] = one._with(status: status);
          }
        }
      }
    }
  }
  final gone = _list(removed);
  return [
    for (final one in found.values)
      if (!gone.any((other) => _isRemoval(other, one))) one,
  ];
}

List<Object?> _list(Object? value) => value is List ? value : const [];

/// The number the next commitment gets. A removed one's is not used again.
int _nextNumber(List<Map<String, dynamic>> existing) =>
    savedCommitments(
      existing,
    ).fold(0, (highest, one) => one.number > highest ? one.number : highest) +
    1;

/// What a removal is known by: its number and wording, not a turn's ID, so a
/// copied campaign keeps it, and one made after an Undo is not caught by it.
Map<String, dynamic> commitmentRemoval(Commitment one) => {
  'number': one.number,
  'what': one.what,
};

bool _isRemoval(Object? removal, Commitment one) =>
    removal is Map &&
    removal['number'] == one.number &&
    removal['what'] == one.what;

/// What a turn does to the commitments.
class CommitmentChanges {
  const CommitmentChanges({
    this.made = const [],
    this.moved = const [],
    this.kept = const [],
    this.broken = const [],
    this.appliedIds = const [],
  });

  final List<Commitment> made;
  final List<Commitment> moved;
  final List<Commitment> kept;
  final List<Commitment> broken;

  /// The IDs of the proposals that were read.
  final List<String> appliedIds;

  bool get isEmpty =>
      made.isEmpty && moved.isEmpty && kept.isEmpty && broken.isEmpty;

  Map<String, dynamic> get payload => {
    if (made.isNotEmpty) 'made': [for (final one in made) one.payload],
    if (moved.isNotEmpty) 'moved': [for (final one in moved) one.payload],
    if (kept.isNotEmpty) 'kept': [for (final one in kept) one.number],
    if (broken.isNotEmpty) 'broken': [for (final one in broken) one.number],
  };
}

/// What [proposals] do to the commitments of the turns [existing].
///
/// A promise is kept when it names who made it and to whom, one of them
/// [player] or among [names], and when a word of it is in [said]: the
/// player's line and the story. One already open, or that the player
/// [removed], is not made again. Only an open one can be moved, kept or
/// broken, once a turn, and only when [said] names what was promised. A due day
/// is counted from [clock].
CommitmentChanges commitmentChanges(
  List<TurnProposal> proposals, {
  required List<Map<String, dynamic>> existing,
  required String said,
  required String? player,
  required List<String> names,
  required WorldClock clock,
  Object? removed,
}) {
  final known = savedCommitments(existing, removed: removed);
  final gone = [
    for (final one in savedCommitments(existing))
      if (_list(removed).any((other) => _isRemoval(other, one))) one,
  ];
  final open = _openIn(known);
  final made = <Commitment>[];
  final moved = <Commitment>[];
  final kept = <Commitment>[];
  final broken = <Commitment>[];
  final appliedIds = <String>[];
  final settled = <int>{};
  final told = _words(said);
  var number = _nextNumber(existing);
  for (final proposal in proposals) {
    if (proposal.type != commitmentProposal) continue;
    final payload = proposal.payload;
    final change = _changeOf(payload);
    if (change == 'made') {
      if (made.length == maxCommitmentsMade) continue;
      final by = _name(payload['by'], player, names);
      final to = _name(payload['to'], player, names);
      final given = payload['what'];
      final what = given is String ? pyPromptLine(given, _maxWhat) : '';
      if (by.isEmpty || to.isEmpty || what.length < 3) continue;
      if (_same(by, to)) continue;
      final everyone = [?player, ...names];
      if (!everyone.any((name) => _same(name, by) || _same(name, to))) continue;
      final words = _words(what);
      if (words.isNotEmpty && !words.any(told.contains)) continue;
      final (day, time) = _dueOf(payload, clock);
      final one = Commitment(
        number: number,
        by: by,
        to: to,
        what: what,
        dueDay: day,
        dueTime: time,
      );
      if ([...open, ...gone, ...made].any((other) => _repeats(one, other))) {
        continue;
      }
      made.add(one);
      number++;
    } else {
      final one = _named(payload, open);
      if (one == null || settled.contains(one.number)) continue;
      // Not one the player could not have read of (#1152).
      if (!_tells(told, one)) continue;
      switch (change) {
        case 'kept':
          kept.add(one);
        case 'broken':
          broken.add(one);
        case 'moved':
          final (day, time) = _dueOf(payload, clock);
          moved.add(one._with(dueDay: day, dueTime: time, moved: true));
        default:
          continue;
      }
      settled.add(one.number);
    }
    appliedIds.add(proposal.id);
  }
  return CommitmentChanges(
    made: made,
    moved: moved,
    kept: kept,
    broken: broken,
    appliedIds: appliedIds,
  );
}

List<Commitment> _openIn(List<Commitment> known) => [
  for (final one in known)
    if (one.status == CommitmentStatus.open) one,
];

String _changeOf(Map<Object?, Object?> payload) {
  final change = payload['change'];
  return change is String ? change.trim().toLowerCase() : '';
}

/// The one of [open] that [payload] names, by its ID or its wording.
Commitment? _named(Map<Object?, Object?> payload, List<Commitment> open) {
  final digits = RegExp(r'^p?(\d+)$')
      .firstMatch('${payload['id']}'.trim().toLowerCase())?[1];
  if (digits == null) {
    // Said again in words instead of by its ID.
    final what = payload['what'];
    if (what is! String) return null;
    final fits = open.where((one) => _alike(what, one.what)).toList();
    return fits.length == 1 ? fits.single : null;
  }
  return open.where((one) => '${one.number}' == digits).firstOrNull;
}

bool _same(String a, String b) => a.toLowerCase() == b.toLowerCase();

const _player = {'you', 'player', 'the player', 'me', 'i'};

/// [given] as a character's full name: "you" is [player], and a first name
/// that fits one of [names] alone is theirs.
String _name(Object? given, String? player, List<String> names) {
  if (given is! String) return '';
  final name = pyPromptLine(given, _maxName);
  if (name.isEmpty) return '';
  if (player != null && _player.contains(name.toLowerCase())) return player;
  final everyone = {?player, ...names};
  for (final one in everyone) {
    if (_same(one, name)) return one;
  }
  final fits = [
    for (final one in everyone)
      if (one.toLowerCase().split(RegExp(r'\s+')).contains(name.toLowerCase()))
        one,
  ];
  return fits.length == 1 ? fits.single : name;
}

/// The due day and part of the day [payload] gives, from [clock].
(int?, String?) _dueOf(Map<Object?, Object?> payload, WorldClock clock) {
  final given = payload['time'];
  final word = given is String ? given.trim().toLowerCase() : '';
  final time = _parts.containsKey(word) ? word : null;
  final days = switch (payload['days']) {
    final num value when value.isFinite => value.round(),
    final String value => switch (value.trim().toLowerCase()) {
      'today' || 'tonight' => 0,
      'tomorrow' => 1,
      final other => int.tryParse(other),
    },
    _ => null,
  };
  if (days == null) {
    if (time == null) return (null, null);
    // A time alone is the next one to come.
    final today = Commitment(
      number: 0,
      by: '',
      to: '',
      what: '',
      dueDay: clock.day,
      dueTime: time,
    );
    final gone = today.due(clock) == CommitmentDue.passed;
    return (clock.day + (gone ? 1 : 0), time);
  }
  if (days < 0 || days > _furthest) return (null, null);
  return (clock.day + days, time);
}

const _plain = {
  'will', 'with', 'that', 'this', 'them', 'they', 'their', 'have', 'from',
  'some', 'when', 'then', 'into', 'about', 'your', 'promise', 'promised', //
};

/// The words of [text] that say something, cut so that "meeting" is "meet".
Set<String> _words(String text) => {
  for (final match in RegExp(
    r'[\p{L}\p{N}]{3,}',
    unicode: true,
  ).allMatches(text.toLowerCase()))
    if (match[0] case final word? when !_plain.contains(word) && word != 'the')
      pySlice(word, 0, 4),
};

/// Verbs too common to show that a promise is what was spoken of.
final _verbs = _words(
  'bring come meet visit help give take tell show make keep send write talk '
  'speak return share find look wait stay spend join',
);

/// Whether [told], the words of a text, name what [one] promises. The names of
/// the two do not count, nor do common verbs when it has other words.
bool _tells(Set<String> told, Commitment one) {
  final words = _words(one.what).difference(_words('${one.by} ${one.to}'));
  final nouns = words.difference(_verbs);
  final long = {
    for (final word in nouns)
      if (word.length > 3) word,
  };
  final telling = long.isNotEmpty
      ? long
      : nouns.isNotEmpty
      ? nouns
      : words;
  return telling.isEmpty || telling.any(told.contains);
}

/// Whether [one] says again what [other] does.
bool _repeats(Commitment one, Commitment other) {
  // A plan the two agree on may be put down to either of them.
  final sameTwo =
      (_same(one.by, other.by) && _same(one.to, other.to)) ||
      (_same(one.by, other.to) && _same(one.to, other.by));
  return sameTwo && _alike(one.what, other.what);
}

/// Whether two wordings say the same promise.
bool _alike(String one, String other) {
  if (_same(one, other)) return true;
  final a = _words(one);
  final b = _words(other);
  if (a.isEmpty || b.isEmpty) return false;
  final fewer = a.length < b.length ? a.length : b.length;
  return a.intersection(b).length >= fewer * 0.6;
}

/// What the prompt says of [known], or '' for nothing: the open ones, those
/// whose time has come first, and the last few that were kept or broken.
String commitmentsText(List<Commitment> known, WorldClock clock) {
  int rank(Commitment one) => switch (one.due(clock)) {
    CommitmentDue.now => 0,
    CommitmentDue.passed => 1,
    CommitmentDue.later => 2,
    CommitmentDue.none => 3,
  };
  final open = _openIn(known)
    ..sort((a, b) {
      final by = rank(a).compareTo(rank(b));
      if (by != 0) return by;
      final day = (a.dueDay ?? 0).compareTo(b.dueDay ?? 0);
      return day != 0 ? day : b.number.compareTo(a.number);
    });
  final listed = open.take(maxCommitmentsListed).toList();
  final closed =
      [
        for (final one in known)
          if (one.status != CommitmentStatus.open) one,
      ]..sort((a, b) {
        final by = b.status.index.compareTo(a.status.index);
        return by != 0 ? by : b.number.compareTo(a.number);
      });
  if (listed.isEmpty && closed.isEmpty) return '';
  return [
    if (listed.isNotEmpty) ...[
      'Promises and plans still open. The characters remember them, and '
          'nothing in the story goes against them unnoticed:',
      for (final one in listed)
        '- ${one.id}: ${_line(one)}'
            '${switch (one.dueText(clock)) {
              '' => '',
              final due when one.due(clock) == CommitmentDue.passed => ' (was due $due)',
              final due => ' (due $due)',
            }}',
    ],
    if (closed.isNotEmpty) ...[
      'Promises they remember from before:',
      for (final one in closed.take(maxCommitmentsRecalled))
        '- ${_line(one)}: ${one.status.name}',
    ],
  ].join('\n');
}

String _line(Commitment one) => '${one.by} to ${one.to}: ${one.what}';

/// How many turns pass before the same promise is asked for again, and how
/// many days after its time it is still asked for.
const _cueEvery = 3;
const _cueDays = 3;

/// What the end of the prompt asks of this turn, or '' for nothing: that the
/// one of [known] whose time has come, or gone by, is spoken of. Not one that
/// a line of [recent], the last few narrations, names already: the story has
/// it in hand.
String commitmentCue(
  List<Commitment> known,
  WorldClock clock, {
  required List<String> recent,
  String? player,
}) {
  final last = recent.length > _cueEvery
      ? recent.sublist(recent.length - _cueEvery)
      : recent;
  final told = _words(last.join('\n'));
  final open = _openIn(known)
    ..sort((a, b) => (b.dueDay ?? 0).compareTo(a.dueDay ?? 0));
  for (final one in open) {
    final due = one.due(clock);
    final passed = due == CommitmentDue.passed;
    if (!passed && due != CommitmentDue.now) continue;
    if (clock.day - one.dueDay! > _cueDays) continue;
    if (_tells(told, one)) continue;
    final mine = player != null && _same(one.by, player);
    // Whoever is not the player speaks of it.
    final speaker = mine ? one.to : one.by;
    final promise = '${one.by} promised ${one.to}: ${one.what}';
    return [
      passed
          ? '$promise. That was for ${one.dueText(clock)}, and the story has '
                'not shown it done.'
          : '$promise. The time for it is now.',
      if (!passed && !mine)
        'In this turn $speaker sets about it, and the narration names it.'
      else
        'If $speaker is in the scene, one of the lines $speaker says aloud in '
            'this reply must be about that promise and name the thing '
            'promised, in their own manner, whatever else is going on.',
      if (mine) 'Do not decide for $player whether they keep it.',
      if (passed)
        'If it was not done and nothing explains it, propose "broken" for '
            '${one.id}.',
    ].join(' ');
  }
  return '';
}

/// [proposals], a reply's own, with the fall that [playerName] breaking a
/// promise to [npcName] brings, when they do not lower the score enough
/// themselves: a full step down (see `limitRelationships`, which still caps
/// it). The NPC's own broken promise does not make them like the player less.
List<Map<String, dynamic>> withBrokenPromises(
  List<Map<String, dynamic>> proposals, {
  required List<Commitment> known,
  required String said,
  required String playerName,
  required String npcName,
  required Map<String, Object?> relationships,
  double step = relationshipStep,
  double? rise,
}) {
  final open = _openIn(known);
  Map<Object?, Object?> updates(Map<String, dynamic> proposal) =>
      proposal['updates'] is Map ? proposal['updates'] as Map : const {};
  final told = _words(said);
  final settled = <int>{};
  Commitment? broken;
  for (final proposal in proposals) {
    if (proposal['type'] != commitmentProposal) continue;
    final change = _changeOf(updates(proposal));
    if (!const {'kept', 'broken', 'moved'}.contains(change)) continue;
    final one = _named(updates(proposal), open);
    if (one == null || !_tells(told, one)) continue;
    if (!settled.add(one.number)) continue;
    if (change != 'broken') continue;
    if (_same(one.by, playerName) && _same(one.to, npcName)) broken ??= one;
  }
  if (broken == null) return proposals;
  final before = playerScore(relationships, playerName) ?? 0.0;
  final fall = before > 0 && rise != null ? rise * fallPerRise : step;
  final least = (before - fall).clamp(-1.0, 1.0);
  Map<String, Object?>? given;
  for (final proposal in proposals) {
    if (proposal['type'] != 'npc_state') continue;
    final scores = updates(proposal)['relationships'];
    if (scores is! Map) continue;
    final read = {for (final e in scores.entries) '${e.key}': e.value};
    if (playerScore(read, playerName) != null) given = read;
  }
  final scored = given == null ? null : playerScore(given, playerName);
  if (scored != null && scored <= least) return proposals;
  return [
    ...proposals,
    {
      'type': 'npc_state',
      'updates': {
        'relationships': {
          ...relationships,
          ...?given,
          playerName: (least * 10000).round() / 10000,
        },
      },
      'reason': pyPromptLine('A broken promise: ${broken.what}.', 200),
    },
  ];
}
