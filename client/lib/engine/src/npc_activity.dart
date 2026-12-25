/// What the primary NPC is doing and pursuing (#836): two short lines of
/// NPC state, `current_activity` and `pursuit`, that the model sets and the
/// turn prompt gives back, so an NPC carries on with what they were doing
/// and goes back to an interrupted aim without being prompted.
///
/// Device only, so the backend's output contract (parity fixtures) is left
/// as it is: this is a separate part of the engine's instructions.
library;

import 'models.dart' show maxNpcActivityLength;

/// Added to the engine's instructions for a campaign with a primary NPC.
const npcActivityContract =
    'The primary NPC\'s state may also hold two short lines, each at most $maxNpcActivityLength characters, '
    'sent in an "npc_state" proposal\'s "updates" like its other fields:\n'
    '- "current_activity": what the NPC is doing now, or has decided to do next. Send an empty string when it is finished.\n'
    '- "pursuit": what the NPC is trying to get or protect in this scene, and what last changed how much it matters. Send an empty string when it is dropped.\n'
    'Each replaces the old line. Set them when the scene changes them, not every turn. '
    'When a line is listed in the character section, the NPC carries on with that activity unless something truly interrupts it, '
    'and may return to an interrupted pursuit later without being prompted.';

/// Every this many turns the narrator is told to bring the NPC back to
/// their pursuit (#1150). Left in the character section alone, a small model
/// mostly forgets it.
const pursuitEvery = 3;

/// Whether turn [number] of a campaign, counted from 1, is one on which the
/// NPC comes back to their pursuit.
bool pursuitDue(int number) => number % pursuitEvery == 0;

/// Added to such a turn's instructions for [npcName], who is after
/// [pursuit].
String pursuitCue(String npcName, String pursuit) =>
    'On this turn $npcName comes back to what they are after: $pursuit. '
    'Answer the action first, then have $npcName act on it or speak of it in '
    'their own way. Leave it for later only when something urgent is '
    'happening.';
