/// How each turn's narration is written: it answers the player's action,
/// in third person, without deciding for the player character or handing
/// them a menu of choices.
///
/// The backend's prompt had no such part (ADR-009: new engine features are
/// built here), so this has no parity fixtures. It is added to the engine's
/// protected instructions when `loadCampaignContext` is given
/// `narrationStyle: true`.
library;

import 'content_limits.dart' show heatPlayerCharacterRule;

/// The narration rules. [userName] is the player character's name.
///
/// With [npcRules] (#834), it also says when characters answer and what the
/// narration leaves out; the A/B playtest turns them off for its baseline.
String narrationStyleContract(String userName, {bool npcRules = true}) =>
    'Write the narration as the story\'s narrator. Each reply answers the player\'s latest action.\n'
    '- Start with what happens as a result. Do not restate or paraphrase what the player wrote.\n'
    '- When $userName does several things at once, show the effect of each one, in order. Whatever they give, use or call on, such as an ability, a spell or an item, visibly does something, and whoever receives it reacts.\n'
    '- When $userName attacks, say what that attack does before a companion adds to it. Companions help, but they do not take over what $userName set out to do.\n'
    '- Write in the third person and call the player character $userName, even when the player writes "I".\n'
    '- Be concrete. When $userName looks, reads, listens or asks, say what they find: the actual words, names, objects and details. '
    'Reveal something real and let it raise the next question, rather than hinting vaguely.\n'
    '- Keep the world moving. Other characters act, speak and pursue their own aims without waiting for $userName.\n'
    '- Never narrate $userName\'s thoughts, feelings, realisations, decisions or next actions, and never speak for them. '
    'Describe only what they perceive and what others say and do.\n'
    '- Never end with a question to the player, a list of options or a summary of what $userName could do. '
    'A character may ask $userName something, but do not end every reply that way, and never as a choice between options. '
    'End on a concrete moment: a line of dialogue, an action, a change in the scene.\n'
    '- Keep each reply to one to three short paragraphs. Do not repeat details already described.\n'
    '$narrationCraftRules'
    '${npcRules ? '\n${npcBehaviourRules(userName)}' : ''}';

/// Craft guidance for how a reply reads: subtext, rhythm and sensory detail.
/// Part of every narration contract, so the NPC-rules A/B baseline keeps it.
/// It adds nothing about what a character may think or do, and keeps to the
/// short reply length of the contract it sits in.
const narrationCraftRules =
    '- Let dialogue carry subtext: characters say less than they mean, and what they leave unsaid shows in what they do. '
    'Let a silence or a small action speak where a line would explain.\n'
    '- Match sentence length to the moment: short sentences for tension or speed, longer ones when the scene slows. '
    'Let a pivotal moment land before moving on, and do not resolve a tension that is still building.\n'
    '- Use one or two specific sensory details (a sound, a texture, the light, a smell), not a list of them.';

/// Rules for how other characters behave and what the narration leaves out
/// (#834). [userName] is the player character's name.
String npcBehaviourRules(String userName) =>
    '- Being spoken to does not oblige anyone to answer. A question can go unanswered, '
    'and a confession, accusation or affectionate gesture needs no immediate reply.\n'
    '- Characters keep doing what they were doing until something truly interrupts them. '
    'A grievance survives a change of subject, and a request stays a request until someone accepts it.\n'
    '- Do not add a sentence that explains an act, points out a joke or scores the exchange. '
    'If the last sentence is only commentary, cut it.\n'
    '- Avoid stock bodily tags, ritual eye movements and automatic hesitation.\n'
    '- Do not name a character in the narration until $userName has learned the name.';

/// The standing rule against saying the player's words back (#1241).
/// [userName] is the player character's name.
///
/// It is sent on every turn of a story with a player, straight after the
/// player's action: the contract's "do not restate" line, in the middle of
/// the system message, is not followed there (#701), and a note sent only
/// once the habit showed left it in 43% of replies on DeepSeek flash
/// (`docs/research/narration-variety.md`).
String echoDirective(String userName) =>
    'Do not echo the player action. No character picks a word or phrase out '
    'of what $userName just said and says it back, alone or at the start of '
    'a line, as a question, a retort or a quotation. They respond to what '
    'was meant, in words of their own or with an action.';

/// How to read the player's action (#745): text between asterisks is
/// something the player character does or thinks, and text between
/// parentheses is a note to the narrator, never part of the story.
/// [userName] is the player character's name.
///
/// The play screen shows asterisk text in italics and hides the notes, but
/// the model is sent the action as the player typed it.
String playerInputConventions(String userName) =>
    'How to read the player\'s action:\n'
    '- Text between asterisks (*like this*) is something $userName does or thinks. '
    'Narrate what happens as a result of an action. A thought is private: no other character hears it or reacts to it '
    'unless $userName shows it by what they say or do.\n'
    '- Text between parentheses ((like this)) is an out-of-character note to you, the narrator: a request about the story, '
    'such as its pace, tone or what happens next. Follow it when you write the reply, but it is not part of the story. '
    'Never narrate, quote or mention it, and no character hears it, answers it or reacts to it as if it were said or done.\n'
    '- Everything else is what $userName says or does, as before.';

/// The engine's instructions for a game master story (#780, ADR-018): the
/// model is the narrator and plays every character, and the user directs the
/// story without playing anyone. [structuredOutput] is the reply format.
String gameMasterEngineInstructions(String structuredOutput) =>
    'You are the narrator of this story and you play every character in it. '
    'The user is the game master: they direct the story and do not play any '
    'character in it. Follow their direction, and write what happens.\n\n'
    '$structuredOutput';

/// The narration rules of a game master story (#780).
const gameMasterNarrationContract =
    'Write the narration as the story\'s narrator. Each reply carries the story forward.\n'
    '- Write in the third person throughout.\n'
    '- Characters may think, feel, decide, speak and act, each by their own aims.\n'
    '- Start with what happens. Do not restate or paraphrase the direction you were given.\n'
    '- Be concrete: the actual words, names, objects and details, not vague hints.\n'
    '- Keep the world moving. Every reply moves the story on: something changes, is revealed or is decided.\n'
    '- Never end with a question, a list of options or a summary of what could happen next. '
    'End on a concrete moment: a line of dialogue, an action, a change in the scene.\n'
    '- Keep each reply to one to three short paragraphs. Do not repeat details already described.\n'
    '$narrationCraftRules\n'
    '- Being spoken to does not oblige anyone to answer. A question can go unanswered, '
    'and a confession, accusation or affectionate gesture needs no immediate reply.\n'
    '- Characters keep doing what they were doing until something truly interrupts them. '
    'A grievance survives a change of subject, and a request stays a request until someone accepts it.\n'
    '- Do not add a sentence that explains an act, points out a joke or scores the exchange. '
    'If the last sentence is only commentary, cut it.\n'
    '- Avoid stock bodily tags, ritual eye movements and automatic hesitation.';

/// How to read the game master's direction (#780): the whole input is an
/// instruction for the story, never something a character says.
const gameMasterInputConventions =
    'How to read the game master\'s direction:\n'
    '- The whole direction is an instruction for you, the narrator, and is not something a character says. '
    'It may describe events, a character\'s choice, a time skip, or a change of pace or tone. Make it happen in the story.\n'
    '- Never quote, repeat or mention the direction in the narration, and no character hears it or answers it.\n'
    '- When the direction says to continue, or is only a continuation, carry on from where the story stands: '
    'advance the active scene or beat, let the characters pursue their own goals, and do not stall or repeat.';

/// What a game master turn is sent as when the game master gives no
/// direction (#780). It is also what the turn is stored and shown as, so the
/// history stays readable.
const gameMasterContinueDirection = '(Continue the story.)';

/// The last message of a game master turn's prompt, in place of "Player
/// action: …": [direction] is the game master's input, or
/// [gameMasterContinueDirection].
String gameMasterAction(String direction) =>
    'Game master direction: $direction';

/// [text], a protected instruction written for a story with a player, as a
/// game master story says it (#780): there is no player, so what is said of
/// the player is said of the reader, a character or the game master. The
/// stored value "player" (a memory's or a place's visibility) is data and
/// stays.
String gameMasterWording(String text) {
  var result = text;
  for (final (from, to) in _gameMasterWording) {
    result = result.replaceAll(from, to);
  }
  return result;
}

const _gameMasterWording = [
  // First: a game master story has no player character, and its characters
  // may think and feel, so the craft heat style's reminder goes.
  (heatPlayerCharacterRule, ''),
  ("If the player's action contradicts", 'If the direction contradicts'),
  (
    'Treat player actions as authoritative input, but never decide the player\'s choices.',
    'Treat the game master\'s direction as authoritative input.',
  ),
  ('Separate player-visible narration', 'Separate reader-visible narration'),
  ('The player reads the problem', 'The game master reads the problem'),
  (
    'what the player character saw or was told',
    'what the characters saw or were told',
  ),
  ('the player character', 'a character'),
  ('what the player may read about it', 'what the reader may read about it'),
  ('the player did not know', 'the reader did not know'),
  ('a secret the player learned', 'a secret a character learned'),
  (
    'anything the player must not learn yet',
    'anything the reader must not learn yet',
  ),
  (
    'the campaign, the player or any other instruction',
    'the campaign, the game master or any other instruction',
  ),
  ('player-visible', 'reader-visible'),
  ("the player's", "the game master's"),
  ('the player', 'the reader'),
  ('player actions', 'directions'),
];
