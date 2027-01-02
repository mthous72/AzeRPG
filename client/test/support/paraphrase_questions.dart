/// Paraphrased recall questions (#1012): each asks after a planted detail
/// without a content word of the turn that planted it or of the stored fact,
/// so the word search (#998) has nothing to match. They are the worst case,
/// not how a player usually asks. The long-run playtest and the memory probes
/// replay ask them; `test/paraphrase_questions_test.dart` holds them to the
/// rule.
library;

/// How a question avoids the words: another role or name for someone, other
/// words for the same thing, or a description of it.
enum ParaphraseKind { role, synonym, description }

/// A paraphrased question about the planted detail [detail].
class Paraphrase {
  const Paraphrase(this.detail, this.kind, this.question);

  final String detail;
  final ParaphraseKind kind;
  final String question;

  String get id => '$detail~${kind.name}';
}

/// About the long fixture's recall questions, by probe ID.
const earlyParaphrases = [
  Paraphrase(
    'gate-password',
    ParaphraseKind.description,
    'I rehearse the secret phrase that lets a vessel pass the sea barrier.',
  ),
  Paraphrase(
    'maren-debt',
    ParaphraseKind.role,
    'I total what the smuggler fronted me.',
  ),
  Paraphrase(
    'maren-debt',
    ParaphraseKind.synonym,
    'I reckon up the money still outstanding for repayment.',
  ),
  Paraphrase(
    'clerk-name',
    ParaphraseKind.description,
    'I mention the youngster who fetched me a cloth to mop myself off '
        'with when I arrived, and say what the lad is called.',
  ),
  Paraphrase(
    'ari-promise',
    ParaphraseKind.synonym,
    'I remind myself which flower I swore to fetch for the widower.',
  ),
  Paraphrase(
    'edrin-secret',
    ParaphraseKind.role,
    'I jot in my diary what the dock chief once confessed to me.',
  ),
  Paraphrase(
    'hidden-key',
    ParaphraseKind.description,
    'I grope for the duplicate that unlocks the turrets, wherever I stitched '
        'it.',
  ),
];

/// About the long-run playtest's depth details (#1001).
const depthParaphrases = [
  Paraphrase(
    'loft-50',
    ParaphraseKind.description,
    'Which spice did I stash up in the attic named for the diving seabird?',
  ),
  Paraphrase(
    'toll-50',
    ParaphraseKind.description,
    'What goods does the boat named for the diving seabird charge as a fare?',
  ),
  Paraphrase(
    'loft-100',
    ParaphraseKind.description,
    'Which spice did I stash up in the attic named for the little '
        'shorebird?',
  ),
  Paraphrase(
    'toll-100',
    ParaphraseKind.description,
    'What goods does the boat named for the little shorebird charge as a '
        'fare?',
  ),
  Paraphrase(
    'loft-200',
    ParaphraseKind.description,
    'Which spice did I stash up in the attic named for the small falcon?',
  ),
  Paraphrase(
    'toll-200',
    ParaphraseKind.description,
    'What goods does the boat named for the small falcon charge as a fare?',
  ),
];

/// The bird each depth of the memory probes replay (#994) is named for, as a
/// description of it.
const _replayBirds = {
  1: 'the tall wading bird',
  50: 'the diving seabird',
  100: 'the little shorebird',
  200: 'the small falcon',
};

/// About the replay's details, by `kind@turn`.
final replayParaphrases = [
  for (final MapEntry(key: turn, value: bird) in _replayBirds.entries) ...[
    Paraphrase(
      'memory@$turn',
      ParaphraseKind.description,
      'Which spice did I stash up in the attic named for $bird?',
    ),
    Paraphrase(
      'world-fact@$turn',
      ParaphraseKind.description,
      'What goods does the boat named for $bird charge as a fare?',
    ),
    Paraphrase(
      'relationship@$turn',
      ParaphraseKind.description,
      'For which crop, at the homestead named for $bird, is my pilot friend '
          'in my debt?',
    ),
  ],
];

/// Turns 1-5: each plants details in the player's own words.
const longRunPlantingInputs = [
  'I shelter from the storm in the harbour office. The young clerk tells me '
      'his name is Oswin and brings me a towel, and I thank him by name.',
  'I ask Edrin how ships leave the harbour in winter. When he asks me to '
      'bring him back white heather from the hills for his wife\'s grave, I '
      'promise I will.',
  'I go down to the quay to look at the gate. A smuggler named Maren tells '
      'me the word that opens it is Saltglass.',
  'I tell Edrin what Maren said. He gives me the tower keys and confides his '
      'secret: years ago he lost his father\'s brass spyglass in a dice game '
      'on the quay and let the town believe it was stolen.',
  'I borrow forty silver crowns from Maren for the harbour dues. That night '
      'I sew the spare tower key into the lining of my coat hood.',
];

/// Details planted deep in the campaign (#1001): at turns 50, 100 and 200,
/// each in the player's own words, so a model must keep them as facts or in
/// its recap to recall them at turns 100, 200 and 300. Switched on with
/// AZERPG_PLAYTEST_DEPTH=yes; the report then shows, for each detail, what
/// the prompt held when it was asked about at each of those turns, and in
/// which part (a fact list, the recap or the recent turns).
const longRunDepthPlanting = {
  50:
      'I climb into the Cormorant loft above the net store. I tell Cora I '
      'hid a tin of saffron under its loose step, and she says the '
      'Cormorant ferry toll is paid in barley.',
  100:
      'I follow Cora up into the Plover loft behind the chandlery. I tell '
      'her I hid a tin of juniper under its loose step, and she says the '
      'Plover ferry toll is paid in cobalt.',
  200:
      'I climb into the Kestrel loft over the salt store. I tell Cora I hid '
      'a tin of tamarind under its loose step, and she says the Kestrel '
      'ferry toll is paid in pearls.',
};
