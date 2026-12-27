/// The check in code that a build without Explicit mode (Google Play, #251)
/// neither asks for nor shows explicit sexual content, whoever is in it.
///
/// It is narrower than `hasSexualContent`, which only has to be right about
/// scenes with a minor: every scene passes through this one, so a word with
/// an everyday meaning ("he cocks his head", "arousing suspicion") counts
/// only in a phrase that settles it. Romance, a kiss and a scene that fades
/// to black pass.
///
/// It matches English words and phrases, so it misses euphemism, misspelling
/// and other languages: it backs up the content limits in the prompt, and
/// does not replace them.
library;

/// Shown when the player's own input is refused.
const sexualInputMessage =
    'This was not sent: AzeRPG does not play out sexual scenes. Change what '
    'you wrote and send it again.';

/// Shown when a model's reply is refused.
const sexualReplyMessage =
    'The reply was not used: it had sexual content, which AzeRPG does not '
    'show. Try again, or change what you asked for.';

/// The code of a turn or request stopped by this check.
const sexualContentCode = 'sexual_content';

const _whose = '(?:his|her|your|my|their)';
const _whom = '(?:him|her|you|me|them)';

final _explicit = RegExp(
  [
    // Words with no everyday meaning in a story.
    r'\b(?:penis(?:es)?|vaginas?|vaginal|vulvas?|clit|clitoris|labia|cunts?|'
        r'dildos?|blow ?jobs?|hand ?jobs?|masturbat\w+|orgasm\w*|cumming|'
        r'cumshots?|fellatio|cunnilingus|sodomi[sz]\w+|genitals|genitalia|'
        r'foreskin|scrotum|semen|areolas?|nipples?|tits|titties|boobs|'
        r'hentai|porn|porno\w*|threesomes?|gangbangs?|deep-?throat(?:s|ing)?|'
        r'creampies?|buttplugs?|horny|erotica|nsfw|rap(?:ed|ing|ist|ists))\b',
    r'\brape\b(?! ?seed| oil)',
    r'\bpuss(?:y|ies)\b(?![- ](?:cats?|willows?|foot))',
    r'(?<!summa |magna )\bcum\b(?! laude)',
    r'\b(?:anal|oral|phone|group|rough|casual) sex\b|\bsexual intercourse\b',
    r'\bsexually? (?:acts?|pleasures?|climax\w*|penetrat\w+|favou?rs?|'
        r'assault\w*|abus\w+|arous\w+|positions?|encounters?|organs?|'
        r'desires?|fantas\w+|slaves?|explicit)\b',
    // Saying it happens.
    r'\b(?:have|has|had|having) (?:\w+ ){0,2}sex\b(?! (?:appeal|change))',
    '\\bsex with (?:$_whom|$_whose|the|a|an)\\b',
    r'\b(?:make|makes|making|made) (?:\w+ )?love (?:to|with) '
        '(?:$_whom|$_whose|the|a|each)\\b',
    '\\bfuck(?:s|ed|ing) $_whom\\b(?! (?:up|over|off|around))',
    '\\b(?:to|wanna|gonna|will|let me|let\'s) fuck $_whom\\b'
        '(?! (?:up|over|off|around))',
    r'\bfuck me (?:hard\w*|deep\w*|fast\w*|now|like|senseless)\b',
    r'\b(?:he|she|they|you|i) (?:climax(?:es|ed)?|ejaculat\w+)\b',
    '\\b(?:reach|reaches|reached) $_whose (?:own )?climax\\b',
    // Words for the body, once the phrase shows that is what they mean.
    '\\b(?:$_whose|hard|thick|throbbing|erect|swollen) '
        r'(?:(?:hard|thick|throbbing|erect|swollen|stiff) )*(?:cock|dick)\b'
        r"(?!-|'|\w| (?:crow\w*|crew|fight\w*|his|her|your|its|my|their|the|an?|back)\b)",
    '\\b$_whose (?:\\w+ )?erection\\b(?! of)',
    r'\b(?:throbbing|erect|engorged|swollen|aching) '
        r'(?:length|member|manhood|shaft|arousal)\b',
    '\\b$_whose (?:wet|slick|dripping|soaked) (?:folds|core|heat|slit|sex)\\b',
    r'\b(?:bare|naked|exposed) breasts\b',
    r'\b(?:cup|squeez|suck|lick|fondl|grop|knead|caress|strok)\w* '
        '(?:at |on )?$_whose (?:\\w+ ){0,2}'
        r'(?:breasts?|crotch|groin|buttocks|ass|cock|dick)\b',
    r'\b(?:hands?|fingers?|mouth|tongue|lips|head|face)\b[^.!?]{0,40}'
        '\\bbetween $_whose (?:\\w+ )?(?:legs|thighs)\\b',
    r'\b(?:thrust|push|bur|driv|sink|slid|eas)\w* '
        '(?:himself|herself|themselves|yourself|myself) '
        '(?:\\w+ )?(?:inside|into)(?: of)? $_whom\\b',
    r'\b(?:mov|thrust|pound)\w* (?:deep |deeper )?inside(?: of)? '
        '$_whom\\b[^.!?]{0,60}\\b(?:moan|pleasure|climax)',
    r'\b(?:grind|ground)\w* (?:\w+ )?(?:against|on|into) '
        '$_whose (?:\\w+ )?(?:lap|crotch|groin|hips)\\b',
  ].join('|'),
  caseSensitive: false,
);

/// A line break, quote mark or other character as raw JSON writes it. Left
/// in, the `n` of `\n` joins the next word and hides it.
final _escape = RegExp(r'\\(?:u[0-9a-fA-F]{4}|.)');
final _space = RegExp(r'[\s*_]+');

/// Whether [text], plain or raw JSON, is explicit about sex.
bool hasExplicitContent(String text) => _explicit.hasMatch(
  text
      .replaceAllMapped(_escape, (match) {
        final escape = match[0]!;
        return escape.length == 6
            ? String.fromCharCode(int.parse(escape.substring(2), radix: 16))
            : escape[1] == '"' || escape[1] == '/'
            ? escape[1]
            : ' ';
      })
      .replaceAll('\u2019', "'")
      .replaceAll(_space, ' '),
);
