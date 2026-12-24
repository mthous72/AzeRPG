/// Reads the NPC action draws that earlier versions saved with a turn.
///
/// The draw itself (#835) was removed on 2026-12-24: playtests found stories
/// no better with it, and often worse (`docs/research/narration-variety.md`).
library;

/// The outcome kind that recorded a turn's draw.
const npcIntentOutcomeKind = 'npc_intent';

/// The draws stored in [outcomes] (a turn's `outcomes`), as one line each:
/// `Edrin: <winner>`, for a director-only view. Anything unreadable is left
/// out.
List<String> savedNpcIntentLines(Object? outcomes) {
  if (outcomes is! List) return const [];
  final lines = <String>[];
  for (final outcome in outcomes) {
    if (outcome is! Map || outcome['kind'] != npcIntentOutcomeKind) continue;
    final payload = outcome['payload'];
    final npcs = payload is Map ? payload['npcs'] : null;
    if (npcs is! List) continue;
    for (final npc in npcs) {
      if (npc is! Map) continue;
      final candidates = npc['candidates'];
      final chosen = npc['chosen'];
      if (candidates is! List || chosen is! int) continue;
      final parts = <String>[];
      for (final (i, c) in candidates.indexed) {
        if (c is! Map) continue;
        final percent = ((c['chance'] as num? ?? 0) * 100).round();
        parts.add(
          '${i == chosen ? '>> ' : ''}${c['action']} '
          '(${c['goal']}, weight ${c['weight']}, $percent%)',
        );
      }
      lines.add('${npc['name']}: ${parts.join(' | ')}');
    }
  }
  return lines;
}
