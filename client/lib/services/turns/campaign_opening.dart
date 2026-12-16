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

  /// A card's greeting rewritten by the model, in direct mode (#477).
  static const rewritten = 'rewritten';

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

/// The last message of a rewritten opening's prompt (#477): rewrite
/// [greeting], a card's greeting with its macros filled, as the campaign's
/// opening, as close to it as the narration rules allow. [fromUser] is
/// whether it is from the player character's own card; [npcName] is null
/// for a campaign with no primary NPC.
///
/// Card greetings vary: written to "you" or to a name the card's author
/// chose, in `*asterisk*` markup, longer than a reply, or only instructions
/// with no scene at all. The instruction covers each.
String rewriteGreetingInstruction({
  required String userName,
  required String? npcName,
  required String greeting,
  required bool fromUser,
}) {
  final card = fromUser
      ? "$userName's own character card"
      : "${npcName ?? 'the NPC'}'s character card";
  final player = fromUser
      ? '$userName is the character the greeting is about. The person '
          'they are talking to or with, written as "you" or by name, is '
          '${npcName ?? 'whoever they meet'}. Keep what the greeting says '
          '$userName does and says, but add nothing more for them. '
      : 'The person the greeting is written to, as "you" or by any other '
          'name, is $userName: use that name. Keep where $userName is and '
          'what they see, but leave out their thoughts, feelings, decisions, '
          'actions and words. ';
  return 'Open the campaign. The player has not acted yet. '
      'Rewrite the greeting below, from $card, as the opening scene. '
      'Keep it as close to the original as you can: the same place, '
      'characters, events, dialogue and details, in the same order, and '
      'about the same length, even if that is longer than a usual reply. '
      'Change only what the narration rules need: write in the third person '
      'as plain prose, without asterisks or other markup. '
      '$player'
      'Leave out what is not part of the story, such as headings, profile '
      'notes, out-of-character notes and instructions to the reader or the '
      'model. Keep in-world text such as signs, letters and messages. '
      'If nothing of a scene is left, set the opening scene from the '
      'characters and the premise instead. '
      'End on a moment $userName can respond to, without asking what '
      '$userName does or listing choices.\n\n'
      'Greeting:\n$greeting';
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

/// The last message of a game master story's opening prompt (#780): the
/// first scene, written from the premise the game master gave. [npcName] is
/// null for a story with no primary NPC. There is no player character, so
/// the scene ends on a moment in the story.
String gameMasterOpeningInstruction({
  required String? npcName,
  required bool hasPremise,
}) {
  final from = hasPremise
      ? 'Write the first scene from the premise. '
      : 'Write the first scene from the characters and the hook. ';
  final who = npcName == null ? '' : 'Start with $npcName in the scene. ';
  return 'Open the story. The game master has not directed anything yet. '
      '$from$who'
      'Say where it is, who is there and what is happening. '
      'End on a concrete moment: a line of dialogue or something that happens, '
      'without asking a question or listing choices.';
}

/// The last message of a game master story's rewritten opening (#780):
/// [greeting], a card's greeting with its macros filled, as the first scene.
String gameMasterRewriteGreetingInstruction({
  required String? npcName,
  required String greeting,
}) =>
    'Open the story. The game master has not directed anything yet. '
    'Rewrite the greeting below, from ${npcName ?? 'the NPC'}\'s character card, as the opening scene. '
    'Keep it as close to the original as you can: the same place, characters, '
    'events, dialogue and details, in the same order, even if that is longer '
    'than a usual reply. Change only what the narration rules need: write in '
    'the third person as plain prose, without asterisks or other markup. '
    'Leave out what is not part of the story, such as headings, profile notes, '
    'out-of-character notes and instructions to the reader or the model. '
    'Keep in-world text such as signs, letters and messages. '
    'If nothing of a scene is left, set the opening scene from the characters '
    'and the premise instead. '
    'End on a concrete moment, without asking a question or listing choices.\n\n'
    'Greeting:\n$greeting';

/// An offline build's game master opening (#780): the premise and hook, then
/// who is there.
String gameMasterTemplateOpening({
  required String? npcName,
  String premise = '',
  String? hook,
}) =>
    [
      'Offline opening:',
      premise.trim(),
      hook?.trim() ?? '',
      npcName == null ? 'The story begins.' : '$npcName is here.',
    ].where((part) => part.isNotEmpty).join(' ');
