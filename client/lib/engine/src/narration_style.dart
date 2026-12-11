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
