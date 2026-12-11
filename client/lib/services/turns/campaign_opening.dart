/// A campaign's opening turn: the turn played when a campaign with no turns
/// is first opened, before the player acts (#325).
library;

/// Where an opening turn's narration came from; stored on the turn row under
/// [openingKey] and logged in its turn event.
abstract final class OpeningSource {
  /// The primary NPC card's greeting, with no model call.
  static const card = 'card';

  /// Written by the model, in direct mode.
  static const generated = 'generated';

  /// The offline template (see [templateOpening]).
  static const template = 'template';
}

/// The turn-row key that marks a turn as the campaign's opening.
const openingKey = 'opening';

/// The action the engine is given for an opening turn, which has no player
/// input: the engine requires one. It is not shown or stored as the player's.
const openingAction = 'The story begins.';

/// The last message of a generated opening's prompt, in place of
/// "Player action: …". [npcName] is null for a campaign with no primary NPC
/// (#432).
String openingInstruction({
  required String userName,
  required String? npcName,
}) {
  final scene = npcName == null
      ? 'Set the opening scene: where $userName is, who or what they find '
          'there, and the hook from the premise. '
      : 'Set the opening scene: where $userName is, who $npcName is and how '
          'they meet, and the hook from the premise. ';
  return 'Open the campaign. The player has not acted yet. '
      '$scene'
      'End on a moment $userName can respond to, such as a line of dialogue '
      'or something that happens, without asking what $userName does or '
      'listing choices. '
      'Do not act or speak for $userName.';
}

/// An offline build's opening: the premise and hook, when there are any, then
/// who is there and an invitation to act. [npcName] is null for a campaign
/// with no primary NPC (#432).
String templateOpening({
  required String userName,
  required String? npcName,
  String premise = '',
  String? hook,
}) =>
    [
      'Offline opening:',
      premise.trim(),
      hook?.trim() ?? '',
      npcName == null
          ? "$userName's story begins."
          : '$userName meets $npcName.',
      'What do you do?',
    ].where((part) => part.isNotEmpty).join(' ');
