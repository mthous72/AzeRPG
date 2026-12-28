/// The locks and secrets of a place (#1128): a door that is locked, a hidden
/// compartment, and whether each has been opened or found.
///
/// The story model proposes one with a `feature` proposal; the engine checks
/// it and gives it an ID. `feature_play.dart` has what the models are told and
/// what is rolled.
///
/// They live only on the turns, as the hazards do and for the same reasons
/// (see `hazards.dart`). One that is open or found is kept, so that a later
/// visit has it as it was left. A device-only feature (ADR-009), so it has no
/// parity fixtures.
library;

import 'check_decision.dart' show checkDifficulties;
import 'models.dart';
import 'proposal_applier.dart';
import 'py_text.dart';

/// The proposal type that sets a lock or secret, and the kind of the turn
/// outcome that keeps what a turn changed.
const featureProposal = 'feature';
const featureOutcomeKind = 'feature';

/// The most one turn sets, the most shut or hidden in one place, and the most
/// open or found ones a place's prompt lists.
const maxFeaturesSet = 2;
const maxFeaturesHere = 6;
const maxFeaturesDoneShown = 6;

/// The longest name, and the longest text of what one leads to.
const maxFeatureName = 60;
const maxFeatureOpens = 160;

enum FeatureKind {
  /// Shut, and known to be.
  lock('locked', 'open'),

  /// Hidden, and known to nobody.
  secret('hidden', 'found');

  const FeatureKind(this.before, this.after);

  /// What it is when set, and what it becomes for good.
  final String before;
  final String after;
}

/// One lock or secret.
class PlaceFeature {
  const PlaceFeature({
    required this.id,
    required this.kind,
    required this.name,
    required this.opens,
    required this.difficulty,
    this.done = false,
    this.placeId,
    this.age = 0,
    this.seen = '',
  });

  /// `F1`, `F2` and so on, given by the engine.
  final String id;
  final FeatureKind kind;
  final String name;

  /// What it leads to or holds; '' when the story did not say.
  final String opens;

  /// How hard it is to open or find, one of [checkDifficulties].
  final String difficulty;

  /// Whether it has been opened or found.
  final bool done;

  /// The ID of its place, or null when the campaign had none.
  final String? placeId;

  /// How many turns ago it was set.
  final int age;

  /// Where it was last seen, when that is not simply its place: a locked box
  /// can be carried off (see `moved_locks.dart`).
  final String seen;

  /// `locked`, `open`, `hidden` or `found`.
  String get state => done ? kind.after : kind.before;

  /// It as its turn keeps it. Its place is that turn's.
  Map<String, dynamic> get json => {
    'id': id,
    'kind': kind.name,
    'name': name,
    if (opens.isNotEmpty) 'opens': opens,
    'difficulty': difficulty,
  };

  /// It once opened or found.
  PlaceFeature get finished => _with(done: true);

  PlaceFeature seenAt(String where) => _with(seen: where);

  PlaceFeature _with({bool? done, String? seen, int? age}) => PlaceFeature(
    id: id,
    kind: kind,
    name: name,
    opens: opens,
    difficulty: difficulty,
    done: done ?? this.done,
    placeId: placeId,
    age: age ?? this.age,
    seen: seen ?? this.seen,
  );

  /// The one saved as [json] by a turn that ended at [placeId], or null when
  /// it cannot be read.
  static PlaceFeature? read(Object? json, {String? placeId}) {
    if (json is! Map) return null;
    final id = json['id'];
    if (id is! String || _number(id) == null) return null;
    try {
      return _checked(json, id: id, placeId: placeId);
    } on ProposalRejection {
      return null;
    }
  }
}

final _id = RegExp(r'^F([1-9]\d{0,8})$');

int? _number(String id) => switch (_id.firstMatch(id)?[1]) {
  final digits? => int.parse(digits),
  null => null,
};

String _line(Map<Object?, Object?> fields, String key, int most) {
  final value = fields[key];
  return value is String ? pyPromptLine(value, most) : '';
}

/// The lock or secret [fields] describe, as [id] at [placeId]. Throws a
/// [ProposalRejection] when it cannot be used.
PlaceFeature _checked(
  Map<Object?, Object?> fields, {
  required String id,
  String? placeId,
}) {
  final word = _line(fields, 'kind', 40).toLowerCase();
  final kind = FeatureKind.values.where((one) => one.name == word).firstOrNull;
  final name = _line(fields, 'name', maxFeatureName);
  final difficulty = _line(
    fields,
    'difficulty',
    40,
  ).toLowerCase().replaceAll(RegExp(r'[\s-]+'), '_');
  if (kind == null) {
    throw const ProposalRejection('it is neither a lock nor a secret');
  }
  if (name.isEmpty) {
    throw const ProposalRejection('a lock or secret has no name');
  }
  if (!checkDifficulties.containsKey(difficulty)) {
    throw const ProposalRejection(
      'a lock or secret\'s difficulty is not one the engine knows',
    );
  }
  return PlaceFeature(
    id: id,
    kind: kind,
    name: name,
    opens: _line(fields, 'opens', maxFeatureOpens),
    difficulty: difficulty,
    placeId: placeId,
  );
}

/// Every lock and secret the turns [existing], oldest first, have set, as
/// they are now, in the order they were set. [placeKey] is the key a turn
/// keeps the place it ended at under. What cannot be read is passed over.
List<PlaceFeature> savedFeatures(
  List<Map<String, dynamic>> existing, {
  required String placeKey,
}) {
  final features = <String, PlaceFeature>{};
  for (final (index, turn) in existing.indexed) {
    final outcomes = turn['outcomes'];
    if (outcomes is! List) continue;
    for (final outcome in outcomes) {
      if (outcome is! Map || outcome['kind'] != featureOutcomeKind) continue;
      final payload = outcome['payload'];
      if (payload is! Map) continue;
      if (payload['done'] case final List done) {
        for (final id in done) {
          if (features[id] case final feature?) {
            features[feature.id] = feature.finished;
          }
        }
      }
      if (payload['set'] case final List set) {
        final placeId = switch (turn[placeKey]) {
          final String id when id.isNotEmpty => id,
          _ => null,
        };
        for (final one in set) {
          final feature = PlaceFeature.read(one, placeId: placeId);
          if (feature != null) {
            features.putIfAbsent(
              feature.id,
              () => feature._with(age: existing.length - index),
            );
          }
        }
      }
    }
  }
  return features.values.toList();
}

/// Those of [features] at the place [placeId], or with no place, those set
/// while the campaign had none.
List<PlaceFeature> featuresAt(
  Iterable<PlaceFeature> features,
  String? placeId,
) => [
  for (final feature in features)
    if (feature.placeId == placeId) feature,
];

/// What a turn did to the locks and secrets.
class FeatureChanges {
  const FeatureChanges({
    this.set = const [],
    this.done = const {},
    this.openedByStory = 0,
    this.appliedIds = const [],
    this.rejected = const [],
  });

  final List<PlaceFeature> set;

  /// The IDs of those opened or found.
  final Set<String> done;

  /// How many of [done] the story opened itself.
  final int openedByStory;
  final List<String> appliedIds;

  /// Why proposals were refused, for logs: fixed words.
  final List<String> rejected;

  bool get isEmpty => set.isEmpty && done.isEmpty;

  /// What the turn keeps.
  Map<String, dynamic> get payload => {
    if (set.isNotEmpty) 'set': [for (final feature in set) feature.json],
    if (done.isNotEmpty) 'done': done.toList(),
  };
}

/// The locks and secrets [turn] proposes, checked against [known], every one
/// set before. The turn began at the place [fromId] and ended at [placeId].
///
/// [tried] is the ID of the one its action tried, and [succeeded] whether it
/// is now open or found. The story cannot then open that one itself, nor set
/// any: a story has set what was just met again, under another name (see
/// `setHazards`).
///
/// [moved] are the locks of other places whose box is now at either, which
/// count as there (see `moved_locks.dart`).
///
/// One of the same name there already is passed over, open or not, so a door
/// is not locked again by being said again. This never throws for a bad
/// proposal, so the turn can still be saved.
FeatureChanges setFeatures(
  Turn turn, {
  required List<PlaceFeature> known,
  String? fromId,
  String? placeId,
  List<PlaceFeature> moved = const [],
  String? tried,
  bool succeeded = false,
  // The secrets passive Perception found before the action (#1127).
  Set<String> noticed = const {},
}) {
  final set = <PlaceFeature>[];
  final done = <String>{...noticed, if (succeeded) ?tried};
  final rejected = <String>[];
  var opened = 0;
  final here = [...featuresAt(known, placeId), ...moved];
  // Never an ID used before, so an old change cannot mean a new one.
  var number = 0;
  for (final feature in known) {
    final used = _number(feature.id) ?? 0;
    if (used > number) number = used;
  }

  bool open(Map<String, dynamic> fields) {
    final id = _line(fields, 'id', 40).toUpperCase();
    final name = _line(fields, 'name', maxFeatureName).toLowerCase();
    final lock = [...here, if (fromId != placeId) ...featuresAt(known, fromId)]
        .where(
          (one) => id.isEmpty ? one.name.toLowerCase() == name : one.id == id,
        )
        .firstOrNull;
    if (lock == null || lock.kind != FeatureKind.lock) {
      throw const ProposalRejection('it opens no lock that is here');
    }
    if (lock.id == tried) {
      throw const ProposalRejection('the lock was tried this turn');
    }
    if (lock.done || !done.add(lock.id)) return false;
    opened++;
    return true;
  }

  final applied = applyProposals(
    turn.proposedUpdates,
    accepts: (proposal) => proposal.type == featureProposal,
    cap: maxFeaturesHere,
    onRejected: (_, rejection) => rejected.add(rejection.problem),
    apply: (proposal, _) {
      final fields = proposal.payload;
      if (_line(fields, 'state', 40).toLowerCase() == FeatureKind.lock.after) {
        return open(fields);
      }
      if (tried != null) {
        throw const ProposalRejection('a lock or secret was tried this turn');
      }
      // Told of one just noticed, a story may set it again.
      if (noticed.isNotEmpty) {
        throw const ProposalRejection('a secret was noticed this turn');
      }
      final feature = _checked(fields, id: 'F${number + 1}', placeId: placeId);
      if ([...here, ...set].any(
        (other) => other.name.toLowerCase() == feature.name.toLowerCase(),
      )) {
        return false;
      }
      if (set.length >= maxFeaturesSet) {
        throw const ProposalRejection('too many in a turn');
      }
      final shut = here.where((one) => !one.done && !done.contains(one.id));
      if (shut.length + set.length >= maxFeaturesHere) {
        throw const ProposalRejection('too many locks and secrets here');
      }
      number++;
      set.add(feature);
      return true;
    },
  );
  return FeatureChanges(
    set: set,
    done: done,
    openedByStory: opened,
    appliedIds: applied,
    rejected: rejected,
  );
}
