/// How each turn's narration is written: it answers the player's action,
/// in third person, without deciding for the player character or handing
/// them a menu of choices.
///
/// The backend's prompt had no such part (ADR-009: new engine features are
/// built here), so this has no parity fixtures. It is added to the engine's
/// protected instructions when `loadCampaignContext` is given
/// `narrationStyle: true`.
library;

/// The narration rules. [userName] is the player character's name.
String narrationStyleContract(String userName) =>
    'Write the narration as the story\'s narrator. Each reply answers the player\'s latest action.\n'
    '- Start with what happens as a result. Do not restate or paraphrase what the player wrote.\n'
    '- Write in the third person and call the player character $userName, even when the player writes "I".\n'
    '- Be concrete. When $userName looks, reads, listens or asks, say what they find: the actual words, names, objects and details. '
    'Reveal something real and let it raise the next question, rather than hinting vaguely.\n'
    '- Keep the world moving. Other characters act, speak and pursue their own aims without waiting for $userName.\n'
    '- Never narrate $userName\'s thoughts, feelings, realisations, decisions or next actions, and never speak for them. '
    'Describe only what they perceive and what others say and do.\n'
    '- Never end with a question to the player, a list of options or a summary of what $userName could do. '
    'A character may ask $userName something, but do not end every reply that way, and never as a choice between options. '
    'End on a concrete moment: a line of dialogue, an action, a change in the scene.\n'
    '- Keep each reply to one to three short paragraphs. Do not repeat details already described.';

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
