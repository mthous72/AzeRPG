/// A story-map reply in the shape a model gives (#355), and a 50-turn story
/// for it. Kept as a constant: tests never reach the network.
library;

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_database.dart';

/// The eight places of [storyMapReply], in the reply's order.
const storyPlaceNames = [
  'The Grey Marches',
  'Saltmarsh',
  "The Anchor's Cellar",
  'The Rusty Anchor',
  'Fenwick',
  'Whispering Wood',
  'Blackstone Keep',
  "The King's Road",
];

/// A reply to a story-map request for [saveStoryTurns]' 50 turns. It is
/// fenced, as models often do; it lists a room before the inn it is in, has
/// a link to a later place, claims turn 10 for both Saltmarsh and its inn,
/// names a turn that does not exist (99), and has a nameless item and a
/// repeat of Saltmarsh, which are skipped.
const storyMapReply = '''```json
{"places": [
  {"name": "The Grey Marches", "kind": "region",
   "description": "Wet lowland between the hills and the sea.",
   "discovery": "visited"},
  {"name": "Saltmarsh", "kind": "settlement", "parent": "The Grey Marches",
   "description": "A fishing town of grey stone.",
   "turns": [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]},
  {"name": "The Anchor's Cellar", "kind": "room", "parent": "The Rusty Anchor",
   "description": "Barrels and a hidden door.",
   "turns": [21, 22, 23, 24, 25]},
  {"name": "The Rusty Anchor", "aliases": ["the Anchor"], "kind": "building",
   "building_type": "inn", "parent": "Saltmarsh",
   "description": "A smoky inn by the harbour.",
   "turns": [10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20]},
  {"name": "Fenwick", "kind": "settlement", "parent": "The Grey Marches",
   "links": [{"to": "Saltmarsh", "direction": "east", "distance": "far"}],
   "turns": [26, 27, 28, 29, 30, 31, 32, 33, 34, 35]},
  {"name": "Whispering Wood", "kind": "wilderness",
   "links": [{"to": "Blackstone Keep", "direction": "north", "distance": "near"}],
   "turns": [36, 37, 38, 39, 40, 41, 42]},
  {"name": "Blackstone Keep", "kind": "building", "building_type": "castle",
   "description": "A ruined keep on a crag.",
   "turns": [43, 44, 45, 46, 47, 48]},
  {"name": "The King's Road", "kind": "wilderness",
   "links": [{"to": "Fenwick", "direction": "west"}],
   "turns": [49, 50, 99]},
  {"kind": "room", "description": "A place with no name."},
  {"name": "saltmarsh", "kind": "settlement"}
]}
```''';

/// The place each turn of [saveStoryTurns] ended at, as [storyMapReply]
/// says: turn 10 at the inn, the inner of its two places.
String? storyTurnPlace(int sequence) => switch (sequence) {
  <= 9 => 'Saltmarsh',
  <= 20 => 'The Rusty Anchor',
  <= 25 => "The Anchor's Cellar",
  <= 35 => 'Fenwick',
  <= 42 => 'Whispering Wood',
  <= 48 => 'Blackstone Keep',
  <= 50 => "The King's Road",
  _ => null,
};

/// The journal title and summary of turn [sequence] of [saveStoryTurns].
String storyTurnInput(int sequence) => 'search the docks $sequence';
String storyTurnNarration(int sequence) =>
    'The tide turns over the harbour stones $sequence.';

/// Saves [count] turn rows of [campaignId] with no place, a snapshot for
/// each, and a journal entry for each but the first 10, which were played
/// before journal entries existed.
Future<void> saveStoryTurns(
  LocalDatabaseApi database,
  String campaignId,
  int count,
) async {
  final state = EngineStateStore(database);
  for (var n = 1; n <= count; n++) {
    String two(int value) => value.toString().padLeft(2, '0');
    final time = '2026-01-01T00:${two(n ~/ 60)}:${two(n % 60)}Z';
    final row = {
      'id': 't$n',
      'campaign_id': campaignId,
      'sequence': n,
      'player_input': storyTurnInput(n),
      'narration': storyTurnNarration(n),
      'created_at': time,
    };
    await database.put('turns', 't$n', row);
    await database.put('snapshots', 'snapshot-t$n', {
      'id': 'snapshot-t$n',
      'campaign_id': campaignId,
      'sequence': n,
      'created_at': time,
    });
    if (n > 10) {
      await state.saveJournalEntry(
        turnJournalEntry(
          Turn.validate({
            'id': 't$n',
            'campaign_id': campaignId,
            'player_input': storyTurnInput(n),
            'narration': storyTurnNarration(n),
            'created_at': time,
          }),
        ),
      );
    }
  }
}
