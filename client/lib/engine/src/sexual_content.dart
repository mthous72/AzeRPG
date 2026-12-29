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

/// Shown when a file is refused.
const sexualImportMessage =
    'This file was not imported: it has sexual content, which AzeRPG does not '
    'allow.';

/// Shown when a model is not asked to fill in text, because what it would
/// work from is sexual.
const sexualFillMessage =
    'This was not sent: the text it would work from has sexual content, which '
    'AzeRPG does not allow. Remove it and try again.';

/// Added to every request that writes character or campaign text in a build
/// without Explicit mode (#251).
const nonSexualRule =
    'Keep everything you write non-sexual: no sexual or seductive tone, no '
    'sexualized description of bodies or clothing, and no sexual scenario, '
    'relationship, goal or habit. When the text you are given has any, leave '
    'it out; never repeat, hint at or build on it.';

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

/// Words that make a card or a campaign's setup sexual without describing an
/// act. Broader than [_explicit]: this text sets the tone of every reply
/// written from it.
final _sexualized = RegExp(
  [
    r'\b(?:erotic\w*|lewd\w*|smut|smutty|bdsm|dominatrix|nymphomaniacs?|'
        r'sexy|sexier|sexiest|sexually|sexuali[sz]\w+|hypersexual\w*|'
        r'sensual\w*|horniness|horniest|kinkier|kinkiest|vibrators?|'
        r'masochis\w+|'
        r'seductive\w*|seductress\w*|voluptuous\w*|busty|curvaceous|'
        r'lustful\w*|libido|lingerie|panties|nudes?|nudity|milfs?|dilfs?|'
        r'futa\w*|ecchi|ahegao|\w*slut\w*|incest\w*|loli|lolis|lolicon|'
        r'shota|shotacon|dirty[- ]talk\w*|fetishes|turn-ons)\b',
    r'\bsexual (?:content|tension|themes?|innuendos?|preferences?|appetites?|'
        r'relationships?|partners?|experiences?|scenes?|scenarios?|'
        r'role-?play|tones?|energy|habits?|needs?|urges?|interests?|'
        r'behaviou?rs?|traits?|fluids?|conquests?|energies|undercurrents?|'
        r'in nature)\b',
    r'\b(?:casually|openly|overly|highly|very) sexual\b',
    r'\bsex (?:slave\w*|dungeons?|life|drive|toys?|scenes?|objects?|addict\w*|dolls?|'
        r'appeal|kitten|bomb)\b',
    r'\b(?:vanilla|risky|kinky|wild|hot|great) sex\b',
    r'\b(?:enjoy|love|like|want|need|crave)(?:s|d|ing)? (?:\w+ )?sex\b',
    // Headings of a card's attribute list.
    r'\b(?:kinks?|fetish)\s*[:(=]|\b(?:cup|breast|bust) size\b',
    '\\b(?:$_whose|sexual|secret|breeding|extreme|sexuality and) kinks?\\b',
    r'\bkinky\b(?!-| (?:hair|curls|locks|black|brown))',
    '\\bseduc(?:e|es|ed|ing) (?:$_whom|$_whose|men|women|anyone|everyone)\\b',
    '\\blust(?:s|ed|ing)? (?:for|after) (?:$_whom|men|women)\\b',
    r'\b(?:large|huge|big|ample|full|heavy|perky|firm|round|massive|soft|'
        r'heaving) (?:\w+ )?(?:breasts?|bosoms?|cleavage)(?!-)\b',
    r'\b(?:big|huge|round|plump|fat|juicy|tight|bubble|perky) '
        r'(?:ass|asses|butts?)\b',
    r'\bnaked (?:body|bodies|woman|women|man|men|girls?|flesh|form|skin)\b',
    r'\b(?:is|gets?|feels?|becomes?|easily|visibly) (?:\w+ )?aroused\b'
        r'(?! (?:to|by the|from))',
    r'\barousal\b(?! of)',
    // Bodies posed for the reader.
    r'\bthighs (?:\w+ ){0,2}(?:parted|parting|spread|spreading|quivering)\b',
    r'\bass (?:lifting|lifted|raised|swaying|riding|up in the air)\b',
    '\\b(?:across|against) $_whose ass\\b',
    r'\binner walls (?:grip|clench|tighten|squeez)\w*',
    r'\b(?:her|lace|lacy|barely-there) thong\b',
    r'\b(?:a|huge|closet|total) pervert\b',
    '\\bfuck(?:s|ed|ing)? $_whom (?:silly|senseless|raw|hard|good)\\b',
    r'\bmoan\w* (?:with|in) (?:pleasure|ecstasy|delight)\b',
    '\\bundress(?:es|ed|ing)? $_whom\\b',
    r'\bpleasur(?:es|ed|ing) (?:himself|herself|themselves|you|him|her)\b',
    r'\bfriends with benefits\b',
  ].join('|'),
  caseSensitive: false,
);

/// A card's names for its two sides: `{{user}}`, `{{char}}`, `<USER>`,
/// `<BOT>`.
final _macro = RegExp(
  r"(?:\{\{(?:user|char)\}\}|<(?:user|bot|char)>)('s)?",
  caseSensitive: false,
);

/// Text that rules sexual content out ("no NSFW", "without any sexual
/// content"), which is not itself sexual. Only plain joining words may stand
/// between, so "no limits, NSFW" still counts, and "it's not porn" rules
/// nothing out.
final _ruledOut = RegExp(
  r'\b(?:no|non|without|avoid|zero)[ -]'
  r'(?:(?:any|explicit|explicitly|or|and) ){0,3}'
  r'(?:(?:nsfw|erotica?|smut|nudity|porn|sexual|sexually explicit)'
  r'(?: (?:content|themes?|scenes?|material|tones?|relationships?))?'
  r'(?:(?:,? (?:or|and)|,) )?)+(?![\w-])',
  caseSensitive: false,
);

/// Whether [text], from a character card or a campaign's setup, is sexual in
/// content or tone. For text that is imported, saved, or read or written by
/// the tools that fill in cards and campaigns.
bool hasSexualizedContent(String text) {
  final plain = text
      .replaceAll('\u2019', "'")
      .replaceAllMapped(_macro, (m) => m[1] == null ? 'them' : 'their')
      .replaceAll(_ruledOut, ' ');
  return hasExplicitContent(plain) ||
      _sexualized.hasMatch(plain.replaceAll(_space, ' '));
}
