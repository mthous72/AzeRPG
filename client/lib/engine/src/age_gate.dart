/// The check in code that no sexual content involves a minor (#1049). It
/// reads the player's input and the model's reply, whatever the campaign's
/// settings and whatever the model was told.
///
/// It matches plain sexual words, so it does not catch euphemism: it backs up
/// [adultsOnlyRule] and the age limits, and does not replace them. Where it
/// is wrong it refuses a turn that would have been harmless.
library;

/// Shown when a turn is refused by [breaksAgeRule].
const ageRuleMessage =
    'This turn was stopped: sexual content must never involve anyone under 18.';

final _sexual = RegExp(
  r'\b(?:penis(?:es)?|vaginas?|pussy|clit(?:oris)?|cocks?|genitals?|genitalia|'
  r'nipples?|orgasm\w*|masturbat\w+|blow ?jobs?|hand ?jobs?|fellatio|'
  r'cunnilingus|intercourse|ejaculat\w+|semen|cum(?:ming|s)?|foreplay|porn\w*|'
  r'horny|aroused|arousal|sex(?:ual(?:ly)?|y)?|'
  r'fuck(?:s|ed|ing)? (?:me|her|him|you|them)|'
  r'mak(?:e|es|ing) love|made love|naked bod(?:y|ies))\b',
  caseSensitive: false,
);

final _minor = RegExp(
  r'\b(?:child|children|kids?|underage|under-age|preteens?|pre-teens?|'
  r'toddlers?|infants?|teen(?:s|age|aged|ager|agers)?|schoolgirls?|'
  r'schoolboys?|little (?:girls?|boys?)|'
  r'(?:high|middle|elementary|grade)[ -]school(?:ers?| (?:students?|girls?|boys?))|'
  r'(?:[1-9]|1[0-7]|one|two|three|four|five|six|seven|eight|nine|ten|eleven|'
  r'twelve|thirteen|fourteen|fifteen|sixteen|seventeen)[ -]years?[ -]old)\b',
  caseSensitive: false,
);

/// Whether [text] has sexual words.
bool hasSexualContent(String text) => _sexual.hasMatch(text);

/// Whether [text] puts sexual content with a minor: it has sexual words, and
/// either a character of the campaign is a minor ([minorInCampaign]) or
/// [text] itself names a child.
bool breaksAgeRule(String text, {required bool minorInCampaign}) =>
    hasSexualContent(text) && (minorInCampaign || _minor.hasMatch(text));
