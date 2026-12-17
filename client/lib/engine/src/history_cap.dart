/// Caps on the history lists a campaign's rows only ever grew (#577), so a
/// long campaign's turns validate and store a bounded amount.
library;

import 'campaign_facts.dart' show pinImportance;
import 'relationship_status.dart' show RelationshipBand;

/// The most mechanical changes a character's `audit_history` keeps, the
/// newest.
const maxAuditHistory = 100;

/// The most proposals an NPC's `update_history` keeps besides the ones kept
/// for the relationship (see [capUpdateHistory]), the newest.
const maxUpdateHistory = 100;

/// The most memories an NPC's own state stores, the newest; pinned ones
/// ([pinImportance]) are never dropped.
const maxStoredNpcMemories = 200;

/// The most player stat overrides a sheet's `override_history` keeps, the
/// newest.
const maxOverrideHistory = 100;

/// The last [max] of [items].
List<T> capRecent<T>(List<T> items, int max) =>
    items.length <= max ? items : items.sublist(items.length - max);

/// [memories] (raw JSON, oldest first) cut to [maxStoredNpcMemories]:
/// the pinned ones and the newest others, in their order.
List<Object?> capMemories(List<Object?> memories) {
  if (memories.length <= maxStoredNpcMemories) return memories;
  bool pinned(Object? memory) =>
      memory is Map &&
      memory['importance'] is num &&
      (memory['importance'] as num) >= pinImportance;
  final pins = memories.where(pinned).length;
  var room = maxStoredNpcMemories - pins;
  if (room < 0) room = 0;
  final keep = <Object?>[];
  for (var i = memories.length - 1; i >= 0; i--) {
    if (pinned(memories[i])) {
      keep.add(memories[i]);
    } else if (room > 0) {
      keep.add(memories[i]);
      room--;
    }
  }
  return keep.reversed.toList();
}

/// [history] (raw JSON proposals, oldest first) cut to the newest
/// [maxUpdateHistory] plus, from the older ones, what is read from the
/// whole history:
///
/// - the last proposal that set `relationships`, which says whether the
///   player set the relationship (`relationshipSetInstructions`);
/// - for each name in `relationships`, the first proposal that gave it the
///   warmest band it reached, so `warmestBand` counts the bands the dropped
///   proposals reached. Only bands warmer than uncertain count there.
///
/// At most one proposal per name is kept for that, so the list stays
/// bounded however long the campaign runs.
List<Object?> capUpdateHistory(List<Object?> history) {
  if (history.length <= maxUpdateHistory) return history;
  final cut = history.length - maxUpdateHistory;
  final uncertain = RelationshipBand.rank(RelationshipBand.uncertain);
  final keep = <int>{};
  final best = <String, (int rank, int index)>{};
  var lastRelationships = -1;
  for (var i = 0; i < cut; i++) {
    final proposal = history[i];
    final updates = proposal is Map ? proposal['updates'] : null;
    final relationships = updates is Map ? updates['relationships'] : null;
    if (relationships is! Map) continue;
    lastRelationships = i;
    for (final entry in relationships.entries) {
      final score = entry.value;
      if (score is! num) continue;
      final rank = RelationshipBand.rank(RelationshipBand.of(score.toDouble()));
      if (rank <= uncertain) continue;
      final name = '${entry.key}'.trim().toLowerCase();
      final known = best[name];
      if (known == null || rank > known.$1) best[name] = (rank, i);
    }
  }
  if (lastRelationships >= 0) keep.add(lastRelationships);
  for (final (_, index) in best.values) {
    keep.add(index);
  }
  return [
    for (final i in (keep.toList()..sort())) history[i],
    ...history.sublist(cut),
  ];
}
