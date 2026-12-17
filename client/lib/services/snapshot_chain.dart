/// Snapshots kept as changes (#564).
///
/// A campaign's latest snapshot keeps its whole engine state in `state`, as
/// every snapshot did before. An older snapshot may instead keep only
/// `changes`: what turns the state of the snapshot after it (by sequence,
/// then ID), named by `changes_from`, back into its own. So a campaign
/// stores one whole state and a small change per turn, and storage grows
/// linearly with its turns, not with their square.
///
/// A snapshot with neither `state` nor `changes` holds no state, as one
/// taken before database schema v4 does. A snapshot with `state` is whole,
/// whatever comes after it, so a chain may mix both: an import writes whole
/// snapshots, and a merge adds them after the device's own.
///
/// Changes are written only when applying them gives the older state back
/// exactly; otherwise the older snapshot stays whole.
library;

import 'dart:convert';

/// The keys of a snapshot's state that hold rows with an `id`; their
/// changes are kept per row.
const snapshotRowKeys = [
  'npc_states',
  'mechanical_states',
  'campaign_facts',
  'locations',
];

/// Whether [a] and [b], plain JSON, are equal: maps by key, lists in order.
bool jsonEquals(Object? a, Object? b) {
  if (a is Map && b is Map) {
    if (a.length != b.length) return false;
    for (final MapEntry(:key, :value) in a.entries) {
      if (!b.containsKey(key) || !jsonEquals(value, b[key])) return false;
    }
    return true;
  }
  if (a is List && b is List) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!jsonEquals(a[i], b[i])) return false;
    }
    return true;
  }
  return a == b;
}

/// A snapshot's changes name a snapshot that is not the one after it, or
/// one with no state: the state they are changes from is not known.
class SnapshotChainException implements Exception {
  const SnapshotChainException(this.snapshotId);

  /// The snapshot whose state cannot be rebuilt.
  final String snapshotId;

  @override
  String toString() =>
      'SnapshotChainException: the state of $snapshotId cannot be rebuilt';
}

/// Orders snapshots by sequence, then by ID: the order a chain runs in.
int compareSnapshots(Map<String, dynamic> a, Map<String, dynamic> b) {
  final bySequence = _sequence(a).compareTo(_sequence(b));
  return bySequence != 0 ? bySequence : '${a['id']}'.compareTo('${b['id']}');
}

int _sequence(Map<String, dynamic> snapshot) =>
    snapshot['sequence'] is int ? snapshot['sequence'] as int : 0;

/// [value] as plain JSON (maps, lists, strings, numbers, booleans, null), as
/// it is stored and read back.
Map<String, dynamic> plainState(Map<String, dynamic> value) =>
    jsonDecode(jsonEncode(value)) as Map<String, dynamic>;

/// The changes that turn [newer], a snapshot's state, into [older], the
/// state of the snapshot before it, or null when no changes give [older]
/// back exactly. Both are plain JSON ([plainState]).
Map<String, dynamic>? snapshotStateChanges(
  Map<String, dynamic> newer,
  Map<String, dynamic> older,
) {
  final rows = <String, dynamic>{};
  final set = <String, dynamic>{};
  final unset = <String>[];
  for (final key in {...newer.keys, ...older.keys}) {
    if (!older.containsKey(key)) {
      unset.add(key);
      continue;
    }
    final from = newer[key];
    final to = older[key];
    if (newer.containsKey(key) && jsonEquals(from, to)) continue;
    final newerRows = snapshotRowKeys.contains(key) ? _rowsById(from) : null;
    final olderRows = newerRows == null ? null : _rowsById(to);
    if (newerRows != null && olderRows != null) {
      if (_sortedById(to as List)) {
        rows[key] = {
          'put': [
            for (final MapEntry(:key, :value) in olderRows.entries)
              if (!jsonEquals(newerRows[key], value)) value,
          ],
          'remove': [
            for (final id in newerRows.keys)
              if (!olderRows.containsKey(id)) id,
          ],
        };
        continue;
      }
    }
    set[key] = to;
  }
  final changes = <String, dynamic>{
    if (rows.isNotEmpty) 'rows': rows,
    if (set.isNotEmpty) 'set': set,
    if (unset.isNotEmpty) 'unset': unset,
  };
  return jsonEquals(applySnapshotStateChanges(newer, changes), older)
      ? changes
      : null;
}

/// [newer] with [changes] applied: the state of the snapshot before it.
/// Rows are kept in ID order, as a snapshot is taken.
Map<String, dynamic> applySnapshotStateChanges(
  Map<String, dynamic> newer,
  Map<String, dynamic> changes,
) {
  final state = Map<String, dynamic>.of(newer);
  if (changes['unset'] case final List<Object?> keys) {
    for (final key in keys) {
      state.remove(key);
    }
  }
  if (changes['set'] case final Map<Object?, Object?> set) {
    for (final MapEntry(:key, :value) in set.entries) {
      state['$key'] = value;
    }
  }
  if (changes['rows'] case final Map<Object?, Object?> rows) {
    for (final MapEntry(:key, :value) in rows.entries) {
      if (value is! Map) continue;
      final byId = _rowsById(state['$key']) ?? <String, Map<String, dynamic>>{};
      if (value['remove'] case final List<Object?> ids) {
        for (final id in ids) {
          byId.remove(id);
        }
      }
      if (value['put'] case final List<Object?> put) {
        for (final row in put) {
          if (row is Map && row['id'] is String) {
            byId[row['id'] as String] = Map<String, dynamic>.from(row);
          }
        }
      }
      state['$key'] = [for (final id in byId.keys.toList()..sort()) byId[id]];
    }
  }
  return state;
}

/// [value]'s rows by ID, or null when it is not a list of rows each with
/// its own string `id`.
Map<String, Map<String, dynamic>>? _rowsById(Object? value) {
  if (value is! List) return null;
  final byId = <String, Map<String, dynamic>>{};
  for (final row in value) {
    if (row is! Map || row['id'] is! String) return null;
    if (byId.containsKey(row['id'])) return null;
    byId[row['id'] as String] = Map<String, dynamic>.from(row);
  }
  return byId;
}

bool _sortedById(List<Object?> rows) {
  for (var i = 1; i < rows.length; i++) {
    final a = (rows[i - 1] as Map)['id'] as String;
    final b = (rows[i] as Map)['id'] as String;
    if (a.compareTo(b) >= 0) return false;
  }
  return true;
}

/// The whole state of each snapshot of one campaign, given its snapshots
/// newest first ([compareSnapshots], reversed): null for one that holds no
/// state. Throws a [SnapshotChainException] for a snapshot whose changes
/// cannot be applied, and stops at it.
List<Map<String, dynamic>?> snapshotStatesNewestFirst(
  List<Map<String, dynamic>> newestFirst,
) {
  final states = <Map<String, dynamic>?>[];
  Map<String, dynamic>? current;
  Object? currentId;
  for (final snapshot in newestFirst) {
    final state = snapshot['state'];
    final changes = snapshot['changes'];
    if (state is Map) {
      current = Map<String, dynamic>.from(state);
    } else if (changes is Map) {
      if (current == null || snapshot['changes_from'] != currentId) {
        throw SnapshotChainException('${snapshot['id']}');
      }
      current = applySnapshotStateChanges(
        current,
        Map<String, dynamic>.from(changes),
      );
    } else {
      current = null;
    }
    currentId = snapshot['id'];
    states.add(current);
  }
  return states;
}

/// [snapshot] keeping [state] whole: as it is exported, and as a restore
/// keeps the snapshot it restores to. With no [state], it keeps none.
Map<String, dynamic> wholeSnapshot(
  Map<String, dynamic> snapshot,
  Map<String, dynamic>? state,
) => {
  for (final MapEntry(:key, :value) in snapshot.entries)
    if (key != 'state' && key != 'changes' && key != 'changes_from') key: value,
  if (state != null) 'state': state,
};

/// [older], a snapshot whose whole state is [olderState], kept as the
/// changes from [newerState], the state of the snapshot [newerId] after it.
/// Whole when either holds no state or no changes give it back exactly.
Map<String, dynamic> snapshotAfter(
  Map<String, dynamic> older,
  Map<String, dynamic>? olderState, {
  required String newerId,
  required Map<String, dynamic>? newerState,
}) {
  if (olderState == null || newerState == null) {
    return wholeSnapshot(older, olderState);
  }
  final changes = snapshotStateChanges(newerState, olderState);
  if (changes == null) return wholeSnapshot(older, olderState);
  return {
    ...wholeSnapshot(older, null),
    'changes_from': newerId,
    'changes': changes,
  };
}

/// One campaign's [snapshots] (in any order) with each but the latest kept
/// as changes where it can be ([snapshotAfter]), in chain order. Throws a
/// [SnapshotChainException] when a state cannot be rebuilt.
List<Map<String, dynamic>> compactedSnapshots(
  List<Map<String, dynamic>> snapshots,
) {
  final newestFirst = [...snapshots]..sort((a, b) => compareSnapshots(b, a));
  final states = snapshotStatesNewestFirst(newestFirst);
  return [
    for (var i = newestFirst.length - 1; i >= 0; i--)
      i == 0
          ? wholeSnapshot(newestFirst[i], states[i])
          : snapshotAfter(
              newestFirst[i],
              states[i],
              newerId: '${newestFirst[i - 1]['id']}',
              newerState: states[i - 1],
            ),
  ];
}

/// One campaign's [snapshots], in the order given, each with its whole
/// state ([wholeSnapshot]): a bundle's, as it is read (#757). Throws a
/// [SnapshotChainException] when a state cannot be rebuilt.
List<Map<String, dynamic>> wholeSnapshots(
  List<Map<String, dynamic>> snapshots,
) {
  final newestFirst = [...snapshots]..sort((a, b) => compareSnapshots(b, a));
  final states = snapshotStatesNewestFirst(newestFirst);
  final whole = Map<Map<String, dynamic>, Map<String, dynamic>>.identity();
  for (final (index, snapshot) in newestFirst.indexed) {
    whole[snapshot] = wholeSnapshot(snapshot, states[index]);
  }
  return [for (final snapshot in snapshots) whole[snapshot]!];
}

/// The snapshot at [sequence] with its whole state ([wholeSnapshot]), given
/// one campaign's snapshots from [sequence] on (in any order), or null when
/// none is at [sequence]. With two at [sequence], the later in chain order.
/// Throws a [SnapshotChainException] when its state cannot be rebuilt.
Map<String, dynamic>? wholeSnapshotAt(
  List<Map<String, dynamic>> snapshots,
  int sequence,
) {
  final newestFirst = [...snapshots]..sort((a, b) => compareSnapshots(b, a));
  final index = newestFirst.indexWhere(
    (snapshot) => snapshot['sequence'] == sequence,
  );
  if (index < 0) return null;
  final states = snapshotStatesNewestFirst(newestFirst.sublist(0, index + 1));
  return wholeSnapshot(newestFirst[index], states[index]);
}
