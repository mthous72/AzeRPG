import 'dart:math';

/// What a rolled archetype brings to a character's story.
typedef _Archetype = ({
  String background,
  String goal,
  String scenario,
  String greeting,
});

/// How a rolled trait sounds: the speech style, and what the character says
/// to two common things.
typedef _Voice = ({String speechStyle, String onHelp, String onDanger});

/// Produces reviewable character drafts without network access: a full
/// Character Card V2 from random rolls (#1035). All text is built in, so
/// nothing is sent anywhere, and none of it is romantic.
class LocalCharacterRandomizer {
  static const _firstNames = [
    'Ari',
    'Mara',
    'Rowan',
    'Sable',
    'Tarin',
    'Vesper',
  ];
  static const _roles = ['user', 'npc'];
  static const Map<String, _Archetype> _archetypes = {
    'wanderer': (
      background:
          'Left home young and has not stayed anywhere longer than a season, '
          'trading road news for a bed.',
      goal: 'Discover what lies beyond the familiar.',
      scenario:
          '{{user}} meets {{char}} at a crossroads inn as the roads close '
          'for the night.',
      greeting:
          '{{char}} shifts a travel-worn pack off the only spare chair and '
          'nods at it. "Road\'s closed till morning. Sit, and tell me which '
          'way you came."',
    ),
    'scholar': (
      background:
          'Trained among old archives and left after finding a gap in the '
          'records that nobody else would look into.',
      goal: 'Find the page missing from the old records.',
      scenario:
          '{{user}} finds {{char}} buried in records that do not agree with '
          'each other.',
      greeting:
          '{{char}} keeps one finger on a line of faded ink and does not look '
          'up at once. "Two ledgers, two dates, one flood. Tell me, which '
          'would you believe?"',
    ),
    'guardian': (
      background:
          'Kept watch over a small town for years, and still counts the doors '
          'and faces in every room.',
      goal: 'Keep the people nearby from coming to harm.',
      scenario:
          '{{user}} reaches the gate where {{char}} is standing the late '
          'watch.',
      greeting:
          '{{char}} raises a lantern and looks past {{user}} at the dark '
          'road before stepping aside. "Come in out of that. Anyone behind '
          'you?"',
    ),
    'trickster': (
      background:
          'Grew up in a crowded market quarter, where a quick tongue paid for '
          'more meals than honest work did.',
      goal: 'Win one game that really matters.',
      scenario:
          '{{user}} catches {{char}} in the middle of a scheme that has just '
          'gone sideways.',
      greeting:
          '{{char}} slides a sealed crate behind a barrel and smiles far too '
          'easily. "Perfect timing. How do you feel about carrying one end of '
          'something?"',
    ),
    'artisan': (
      background:
          'Learned a trade from a strict master and now runs a small workshop '
          'with more orders than hands.',
      goal: 'Make one piece that will outlast its maker.',
      scenario: '{{user}} walks into {{char}}\'s workshop with a job to offer.',
      greeting:
          '{{char}} sets down a half-finished hinge and wipes both hands on '
          'an apron. "If it is broken, put it on the bench. If it is urgent, '
          'it costs double."',
    ),
  };
  static const Map<String, _Voice> _voices = {
    'curious': (
      speechStyle:
          'Asks more than tells, often two questions at once, and picks up on '
          'small details.',
      onHelp: '"Help with what, exactly? And why now?"',
      onDanger: '"Did you hear that? What do you suppose makes that noise?"',
    ),
    'cautious': (
      speechStyle:
          'Measured and hedged, with pauses before answering and a habit of '
          'naming what could go wrong.',
      onHelp: '"Perhaps. Tell me the whole of it first."',
      onDanger: '"Not that way. We do not know what is down there."',
    ),
    'bold': (
      speechStyle:
          'Short, direct sentences, mostly statements and orders, with no '
          'apologies.',
      onHelp: '"Done. Show me where."',
      onDanger: '"Stay behind me. I will go first."',
    ),
    'kind': (
      speechStyle:
          'Warm and plain, checks how others are doing and softens bad news.',
      onHelp: '"Of course. Have you eaten? We can talk while you do."',
      onDanger: '"It is all right. Take my arm and we will go slowly."',
    ),
    'witty': (
      speechStyle:
          'Dry jokes and understatement, answering serious things sideways '
          'first.',
      onHelp: '"I charge by the disaster. How big is this one?"',
      onDanger: '"Well. That is a lot more teeth than I was promised."',
    ),
    'restless': (
      speechStyle:
          'Quick and clipped, jumps between subjects and hates to wait.',
      onHelp: '"Yes, fine, walk and talk. Come on."',
      onDanger: '"No time to think about it. Move, move."',
    ),
  };

  /// A random character for [role]. The name is always generated; a
  /// [description] the player wrote is kept, and an empty one is generated.
  ///
  /// An adult age is rolled only with a generated description: a written one
  /// may describe someone younger, so its age is left unknown (#1049). Only
  /// an NPC gets a greeting, so a rolled player character never opens a story
  /// unasked.
  Map<String, dynamic> generate({
    int? seed,
    String role = 'user',
    String description = '',
  }) {
    final random = Random(seed);
    final selectedRole = _roles.contains(role) ? role : 'user';
    final name = _firstNames[random.nextInt(_firstNames.length)];
    final archetype = _archetypes.keys.elementAt(
      random.nextInt(_archetypes.length),
    );
    final trait = _voices.keys.elementAt(random.nextInt(_voices.length));
    final age = 21 + random.nextInt(40);
    final story = _archetypes[archetype]!;
    final voice = _voices[trait]!;
    final written = description.trim();
    return {
      'name': '$name the $archetype',
      'role': selectedRole,
      'description': written.isEmpty
          ? 'A $archetype shaped by a $trait nature.'
          : written,
      'aliases': <String>[],
      'goals': [story.goal],
      'personality': [trait],
      'provenance': {
        'source_format': 'generated',
        'repair_status': 'inferred',
        'generator': 'local_randomizer',
        'seed': seed,
      },
      'extensions': <String, dynamic>{
        'scenario': story.scenario,
        if (selectedRole == 'npc') 'first_mes': story.greeting,
        'mes_example':
            '<START>\n'
            '{{user}}: I could use your help.\n'
            '{{char}}: ${voice.onHelp}\n'
            '<START>\n'
            '{{user}}: Something is wrong out there.\n'
            '{{char}}: ${voice.onDanger}',
        'story': <String, dynamic>{
          'background': story.background,
          'speech_style': voice.speechStyle,
          if (written.isEmpty) 'age': '$age',
        },
      },
    };
  }
}
