/// How things stand: where the people and things that matter are, and what
/// lasting condition they are in, with or without a character card (step 2 of
/// `docs/plans/dice-and-story-lookup.md`).
///
/// The check decision before a turn reads the narration before it and says what
/// changed, so no request is added. It is given only what the player was told,
/// so a record holds nothing hidden (ADR-006). The records live only on the
/// turns, as the hazards and locks do, so Undo, restore and export need nothing
/// of their own. A device-only feature (ADR-009), so it has no parity fixtures.
library;

import 'dart:convert';

import 'context.dart' show estimateTokens;
import 'fight_round.dart' show decisionReply;
import 'models.dart' show TurnProposal;
import 'py_text.dart';

/// The kind of the turn outcome that keeps what a turn learned.
const standingOutcomeKind = 'standing';

/// The key of the check decision's reply, and the type of the story reply's
/// proposal, that say what changed.
const standingProposal = 'standing';

/// The most changes one turn keeps, and the most records a check decision's
/// request lists.
const maxStandingChanges = 8;
const maxStandingListed = 24;

/// The key of the check decision's reply that names what the action is about,
/// and the most names one turn looks up.
const aboutKey = 'about';
const maxAbout = 4;

/// The most of the player's line before that it quotes.
const maxStandingLine = 400;

/// The most tokens the story prompt spends on them.
const standingTokenBudget = 250;

const _maxName = 60;
const _maxWhere = 80;
const _maxState = 120;

enum StandingKind { person, thing }

/// One person or thing, or a change to one.
class Standing {
  const Standing({
    required this.name,
    required this.kind,
    this.where = '',
    this.state = '',
    this.age = 0,
    this.was = '',
    this.toldAt,
  });

  final String name;
  final StandingKind kind;

  /// A place, or who has it.
  final String where;
  final String state;

  /// How many turns ago the story last said something of it.
  final int age;

  /// In a change, the name it is recorded under, when the story has since given
  /// it another: "hooded man", now "cook".
  final String was;

  /// The ID of the place the story was at when it said [where], or null. Not
  /// saved: it is read from the turns.
  final String? toldAt;

  Map<String, dynamic> get json => {
    'name': name,
    'kind': kind.name,
    if (where.isNotEmpty) 'where': where,
    if (state.isNotEmpty) 'state': state,
    if (was.isNotEmpty) 'was': was,
  };

  /// It as [change] says it is now, under the name it has unless the change
  /// renames it. A change that does
  /// not say where leaves it where it was; one with no condition ends the last.
  Standing after(Standing change) => Standing(
    name: change.was.isEmpty ? name : change.name,
    kind: kind,
    where: change.where.isEmpty ? where : change.where,
    state: change.state,
    age: change.age,
    toldAt: change.where.isEmpty ? toldAt : change.toldAt,
  );

  Standing _told(int age, String? placeId) => Standing(
    name: name,
    kind: kind,
    where: where,
    state: state,
    age: age,
    was: was,
    toldAt: placeId,
  );

  Standing get _kept =>
      Standing(name: name, kind: kind, where: where, state: state, age: age);

  /// The one [json] describes, or null when it cannot be read or says nothing.
  static Standing? read(Object? json) {
    if (json is! Map) return null;
    String line(String key, int most) => switch (json[key]) {
      final String value => pyPromptLine(value, most),
      _ => '',
    };
    final name = line('name', _maxName);
    final kind = StandingKind.values
        .where((one) => one.name == line('kind', 20).toLowerCase())
        .firstOrNull;
    final where = line('where', _maxWhere);
    final state = line('state', _maxState);
    if (name.isEmpty || kind == null || (where.isEmpty && state.isEmpty)) {
      return null;
    }
    return Standing(
      name: name,
      kind: kind,
      where: where,
      state: state,
      was: line('was', _maxName),
    );
  }

  String get _line =>
      '$name: ${[where, state].where((part) => part.isNotEmpty).join('; ')}';
}

final _article = RegExp(r'^(the|a|an) ');
final _notWord = RegExp(r"[^\p{L}\p{N}']+", unicode: true);

List<String> _words(String text) => text
    .toLowerCase()
    .split(_notWord)
    .where((word) => word.isNotEmpty)
    .toList();

String _key(String name) => _words(name).join(' ').replaceFirst(_article, '');

/// The place in [known] of the one [change] is about, or -1.
int _find(List<Standing> known, Standing change) {
  final exact = _named(known, change.name, change.kind, forms: false);
  if (exact >= 0) return exact;
  if (change.was.isNotEmpty) return _renamed(known, change);
  return _named(known, change.name, change.kind);
}

/// The place in [known] of the one called [name], or -1. The same name, or,
/// with [forms], the only one of [kind] (any, when null) whose name is a longer
/// or shorter form of it: "Corin" and "Corin Hale", "strongbox" and
/// "iron-bound strongbox".
int _named(
  List<Standing> known,
  String name,
  StandingKind? kind, {
  bool forms = true,
}) {
  final key = _key(name);
  if (key.isEmpty) return -1;
  final exact = known.indexWhere((one) => _key(one.name) == key);
  if (exact >= 0 || !forms) return exact;
  bool form(Standing one, String longer, String shorter) =>
      longer.endsWith(' $shorter') ||
      (one.kind == StandingKind.person && longer.startsWith('$shorter '));
  final close = [
    for (final (index, one) in known.indexed)
      if ((kind == null || one.kind == kind) &&
          (form(one, _key(one.name), key) || form(one, key, _key(one.name))))
        index,
  ];
  return close.length == 1 ? close.single : -1;
}

/// The one of [known] that [change] gives a new name, or -1.
int _renamed(List<Standing> known, Standing change) => known.indexWhere(
  (one) => one.kind == change.kind && _key(one.name) == _key(change.was),
);

/// [known] with [changes], the one changed last at the end.
List<Standing> withStanding(List<Standing> known, List<Standing> changes) {
  final after = [...known];
  for (final change in changes) {
    final index = _find(after, change);
    after.add(index < 0 ? change : after.removeAt(index).after(change));
  }
  return after;
}

/// Every record the turns [existing], oldest first, have kept, as it is now,
/// the one changed last at the end. What cannot be read is passed over.
///
/// [placeKey] is the key a turn keeps the place it ended at under, for
/// [Standing.toldAt].
List<Standing> savedStanding(
  List<Map<String, dynamic>> existing, {
  String? placeKey,
}) {
  var known = <Standing>[];
  for (final (index, turn) in existing.indexed) {
    final outcomes = turn['outcomes'];
    if (outcomes is! List) continue;
    for (final outcome in outcomes) {
      if (outcome is! Map || outcome['kind'] != standingOutcomeKind) continue;
      if (outcome['payload'] case {'changed': final List changed}) {
        known = withStanding(known, [
          for (final one in changed)
            // A turn's changes are of the narration before it.
            ?Standing.read(one)?._told(
              existing.length - index,
              placeKey == null || index == 0
                  ? null
                  : switch (existing[index - 1][placeKey]) {
                      final String id when id.isNotEmpty => id,
                      _ => null,
                    },
            ),
        ]);
      }
    }
  }
  return known;
}

/// [changes] as this turn's check decision read them, of a narration told at
/// [placeId].
List<Standing> standingToldAt(List<Standing> changes, String? placeId) => [
  for (final change in changes) change._told(change.age, placeId),
];

/// The record in [known] of the thing called [name], or null.
Standing? thingCalled(List<Standing> known, String name) {
  final index = _named(known, name, StandingKind.thing);
  return index < 0 || known[index].kind != StandingKind.thing
      ? null
      : known[index];
}

/// Whether [text] says [name], as whole words: "Ari's pack" says "Ari".
bool saysName(String text, String name) {
  final key = _key(name);
  return key.isNotEmpty &&
      ' ${_words(text).map((word) => word.replaceFirst(RegExp(r"'s?$"), '')).join(' ')} '
          .contains(' ${key.replaceAll(RegExp(r"'s?(?= |$)"), '')} ');
}

/// What a turn that learned [changes] keeps.
Map<String, dynamic> standingPayload(List<Standing> changes) => {
  'changed': [for (final change in changes) change.json],
};

/// The changes in the check decision's reply [raw], or null when it cannot be
/// read. [said] is the narration it was asked about. See [_changes].
List<Standing>? readStanding(
  String raw, {
  required List<Standing> known,
  required String said,
  String? player,
  List<String> hidden = const [],
}) {
  final reply = decisionReply(raw);
  if (reply == null) return null;
  final listed = reply[standingProposal];
  return _changes(
    listed is List ? listed : const [],
    known: known,
    said: said,
    player: player,
    hidden: hidden,
  );
}

/// The changes a story reply's own [proposals] report, told in its narration
/// [said], and the IDs of those it reports them in.
({List<Standing> changes, List<String> appliedIds}) proposedStanding(
  List<TurnProposal> proposals, {
  required List<Standing> known,
  required String said,
  String? player,
  List<String> hidden = const [],
}) {
  var changes = const <Standing>[];
  final appliedIds = <String>[];
  for (final proposal in proposals) {
    if (proposal.type != standingProposal) continue;
    final found = _changes(
      [proposal.payload],
      known: withStanding(known, changes),
      said: said,
      player: player,
      hidden: hidden,
    );
    if (found.isEmpty || changes.length == maxStandingChanges) continue;
    changes = [...changes, ...found];
    appliedIds.add(proposal.id);
  }
  return (changes: changes, appliedIds: appliedIds);
}

/// What [listed] changes. Left out are those that leave one of [known] as it
/// was, anything of [player], whom the engine keeps itself, one whose name
/// [said] never used, and one that tells of something in [hidden], which the
/// player has not been told, unless [said] told it.
List<Standing> _changes(
  List<Object?> listed, {
  required List<Standing> known,
  required String said,
  required String? player,
  required List<String> hidden,
}) {
  final told = _words(said);
  final words = told.toSet();
  final text = told.join(' ');
  final secret = [
    for (final one in hidden)
      if (_key(one) case final key when key.isNotEmpty && !text.contains(key))
        key,
  ];
  final changes = <Standing>[];
  for (final one in listed) {
    if (changes.length == maxStandingChanges) break;
    var change = Standing.read(one);
    if (change == null) continue;
    final key = _key(change.name);
    if (key.isEmpty || (player != null && key == _key(player))) continue;
    if (!text.contains(key) &&
        !key
            .split(' ')
            .any((word) => word.length > 2 && words.contains(word))) {
      continue;
    }
    final line = _words(change._line).join(' ');
    if (secret.any(line.contains)) continue;
    // Only a recorded one, not recorded under the new name already, is renamed.
    if (change.was.isNotEmpty &&
        (_renamed(known, change) < 0 ||
            known.any((other) => _key(other.name) == key))) {
      change = change._kept;
    }
    final index = _find(known, change);
    if (index >= 0) {
      final before = known[index];
      final after = before.after(change);
      if (after.name == before.name &&
          after.where == before.where &&
          after.state == before.state) {
        continue;
      }
    }
    changes.add(change);
  }
  return changes;
}

/// Tells the story model how to report how things stand, when no check
/// decision asks: a campaign with no dice, or with the checks switched off.
const standingContract =
    'Where people and things are: when the narration moves someone or an important object, or changes the condition they are in, and a later scene could depend on it, report it:\n'
    '{"type": "$standingProposal", "updates": {"name": "<short name>", "kind": "<person or thing>", "where": "<place, or who holds it>", "state": "<lasting condition, or empty>"}, "reason": "<what showed it>"}\n'
    'One proposal for each, the player character left out. Only what the narration tells: never report anything hidden from the player.';

/// Asks the check decision what the narration before the action changed.
/// [known] are the records so far, and [player] is the player character's name.
/// [before] is the player's line that narration answered: it often names whom
/// the narration only calls "he". It is no source of its own, as a player may
/// say anything.
String standingRequest(
  List<Standing> known, {
  String? player,
  String before = '',
}) {
  final line = pyPromptLine(before, maxStandingLine);
  final listed = known.length > maxStandingListed
      ? known.sublist(known.length - maxStandingListed)
      : known;
  final others = player == null ? 'person' : 'person other than $player';
  return 'Also add to the same JSON object "$standingProposal", a list that says who and what is where at the end of "What just happened": {"name": "<short name>", "kind": "person" or "thing", "where": "<place, or who holds it>", "state": "<condition>", "was": "<the recorded name of the same one, when the story now calls it something else, or null>"}.\n'
      'Write one entry for each $others whose place or condition it shows or tells, also one who is only spoken of, and one for each important object, such as a box, a key, a weapon set down or a door. At most $maxStandingChanges, the most important first. '
      '"where" is short: a room, building or spot in the words of the story, or a name. Never guess one: use "" when it is not told. "state" is only a lasting condition in at most five words: an injury, asleep, trapped, dead, freed, locked, open, empty, broken. Use "" when there is none; what they are doing, saying or feeling, or what a thing looks like, is not one. '
      'Read it only from "What just happened": the action has not happened yet.\n'
      '${line.isEmpty ? '' : 'It answered this line of the player, which tells you only whom "he", "she" or "it" means there: $line\n'}'
      '${listed.isEmpty ? '' : 'Recorded before it:\n${[for (final one in listed) jsonEncode(one.json)].join('\n')}\n'
                'Your entry replaces the recorded one of the same name, so use that name, keep what still holds and drop what no longer does.\n'}'
      'Always write the "$standingProposal" key, [] when it shows nobody and nothing.';
}

/// Asks the check decision whom and what the action is about, so that what is
/// kept of them is looked up (step 4 of the plan).
String aboutRequest({String? player}) =>
    'Also add to the same JSON object "$aboutKey": ["<name>"], the people and things${player == null ? '' : ' other than $player'} that the player\'s action is about, at most $maxAbout, the most important first: whom it speaks to, asks after or acts on, and what it uses, seeks or mentions. '
    'Name also one it only calls "he", "she" or "it", and one who is somewhere else. '
    'Use the recorded name when there is one, else a short name from the story. Use [] when it is about nobody and nothing.';

/// The names in the check decision's reply [raw], without the [player]'s. A
/// reply that has none, as one in the form before this, looks up nothing.
List<String> readAbout(String raw, {String? player}) {
  final listed = decisionReply(raw)?[aboutKey];
  if (listed is! List) return const [];
  final seen = {if (player != null) _key(player), ''};
  return [
    for (final one in listed)
      if (one is String)
        if (pyPromptLine(one, _maxName) case final name
            when seen.add(_key(name)))
          name,
  ].take(maxAbout).toList();
}

/// Those of [about] that [known] holds no record of, to be searched for. One
/// given a new name by this turn's [changes] is known under the old one too, and
/// one that [quoted], the story the prompt quotes, names needs no search.
List<String> aboutUnrecorded(
  List<String> about,
  List<Standing> known, {
  List<Standing> changes = const [],
  String quoted = '',
}) {
  final said = ' ${_words(quoted).join(' ')} ';
  return [
    for (final name in about)
      if (_named(known, _nameNow(name, changes), null) < 0 &&
          !said.contains(' ${_key(name)} '))
        name,
  ];
}

String _nameNow(String name, List<Standing> changes) =>
    changes
        .where((one) => one.was.isNotEmpty && _key(one.was) == _key(name))
        .firstOrNull
        ?.name ??
    name;

/// How things stand, for the story prompt: first those the action is [about],
/// as the check decision named them, then those the [action] names, then
/// those at the place [here] or with one of [party], then the rest from the one
/// changed last, up to [standingTokenBudget]. '' with none.
String standingText(
  List<Standing> known, {
  String action = '',
  String? here,
  List<String> party = const [],
  List<String> about = const [],
  List<Standing> changes = const [],
}) {
  if (known.isEmpty) return '';
  final asked = <Standing>{
    for (final name in about)
      if (_named(known, _nameNow(name, changes), null) case final index
          when index >= 0)
        known[index],
  };
  final said = _words(action).toSet();
  final near = [?here, ...party];
  bool named(Standing one) =>
      _words(one.name).any((word) => word.length > 3 && said.contains(word));
  bool close(Standing one) => near.any((name) => saysName(one.where, name));

  int rank(Standing one) => named(one)
      ? 0
      : close(one)
      ? 1
      : 2;
  final latest = [
    for (final one in known.reversed)
      if (!asked.contains(one)) one,
  ];
  final ordered = [
    ...asked,
    for (var wanted = 0; wanted < 3; wanted++)
      ...latest.where((one) => rank(one) == wanted),
  ];
  var text = _heading;
  var listed = 0;
  for (final one in ordered) {
    final next =
        '$text\n- ${one._line}'
        '${one.age > 2 ? ' (as of ${one.age} turns ago)' : ''}';
    if (estimateTokens(next) > standingTokenBudget) continue;
    text = next;
    listed++;
  }
  return listed == 0 ? '' : text;
}

const _heading =
    'How things stand, as the story has shown it. Keep to it, unless newer story text says otherwise:';
