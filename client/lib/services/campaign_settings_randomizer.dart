import 'dart:math';

/// The parts of the campaign settings the randomizer can fill.
enum RandomizerSection {
  premise('Premise and hook'),
  tone('Tone and pacing'),
  world('World rules');

  const RandomizerSection(this.label);

  final String label;
}

/// A proposed configuration: the seed that made it and the two text fields it
/// fills. Content boundaries and custom instructions are never part of it.
class RandomizedSettings {
  const RandomizedSettings({
    required this.seed,
    required this.sections,
    required this.storyTone,
    required this.worldRules,
  });

  final int seed;
  final Set<RandomizerSection> sections;
  final String storyTone;
  final String worldRules;
}

/// One choice in a pool. [themes] are matched against the player's content
/// boundaries: an option touching a theme the player wants to avoid is never
/// chosen.
class _Option {
  const _Option(this.text, [this.themes = const []]);

  final String text;
  final List<String> themes;
}

/// Generates campaign settings offline, reproducibly from a seed.
///
/// Each section draws from its own generator derived from the seed, so the
/// same seed gives the same premise whether or not tone and world rules are
/// generated with it. Only story-and-tone and world-rules text is produced:
/// the randomizer never writes custom (system) instructions or content
/// boundaries, so it cannot add protected instructions or loosen a boundary.
class CampaignSettingsRandomizer {
  const CampaignSettingsRandomizer();

  /// Largest seed accepted, so seeds are easy to read and type.
  static const maxSeed = 2147483647;

  static const _premisePrefix = 'Premise:';
  static const _hookPrefix = 'Opening hook:';
  static const _tonePrefix = 'Tone:';
  static const _pacingPrefix = 'Pacing:';

  static const _premises = [
    _Option(
      'A lighthouse keeper on a storm-cut island finds the lamp has '
      'started answering ships that no longer exist.',
    ),
    _Option(
      'A travelling library arrives in a mountain town, and one of its '
      'books is missing a chapter about the town itself.',
    ),
    _Option(
      'Two rival guilds must share one airship to cross a desert that '
      'moves at night.',
    ),
    _Option(
      'The harbour city holds a festival for a sea god nobody remembers '
      'inventing.',
    ),
    _Option(
      'A border fort is ordered to surrender to an army that never '
      'arrives.',
      ['war'],
    ),
    _Option('A plague village asks a healer to find who poisoned the well.', [
      'disease',
      'death',
    ]),
    _Option(
      'An old house keeps rearranging its rooms around a grief no one '
      'will name.',
      ['horror', 'grief'],
    ),
    _Option(
      'A crime family hires an outsider to find who is selling their '
      'secrets.',
      ['crime', 'violence'],
    ),
  ];

  static const _hooks = [
    _Option(
      'A stranger arrives with a letter addressed to the player '
      'character, sealed thirty years ago.',
    ),
    _Option('The bells ring at midnight, though no one is in the tower.'),
    _Option(
      'A map left on a tavern table marks the player\'s own house with '
      'an X.',
    ),
    _Option(
      'A child asks the player character to help find a cat that turns '
      'out to be a minor spirit.',
    ),
    _Option(
      'A body is found on the docks, holding the player character\'s '
      'name on a scrap of paper.',
      ['death', 'violence', 'crime'],
    ),
    _Option(
      'Smoke rises from the next village, and the road is suddenly '
      'full of refugees.',
      ['war', 'violence'],
    ),
  ];

  static const _tones = [
    _Option('Warm and curious, with small wonders and quiet humour.'),
    _Option('Bright adventure: brave choices, narrow escapes, loyal friends.'),
    _Option(
      'Melancholy and reflective, about memory and what is left behind.',
      ['grief'],
    ),
    _Option('Tense mystery: every answer opens a sharper question.'),
    _Option('Gritty and dangerous; choices have real costs.', ['violence']),
    _Option('Creeping dread, where the ordinary turns slightly wrong.', [
      'horror',
    ]),
  ];

  static const _pacing = [
    _Option('Slow burn: let scenes breathe and conversations run long.'),
    _Option('Brisk: keep each scene short and end on a turn or a question.'),
    _Option(
      'Episodic: each session resolves one problem and hints at the '
      'next.',
    ),
    _Option('Building: start calm and raise the stakes every few scenes.'),
  ];

  static const _worldRules = [
    _Option('Magic is rare and always costs the caster a memory.'),
    _Option('The dead cannot speak, but their belongings remember them.', [
      'death',
    ]),
    _Option('Oaths are binding: breaking one leaves a visible mark.'),
    _Option('Travel by sea is safe; travel by land at night is not.'),
    _Option('Machines run on bottled weather, traded like coin.'),
    _Option('Gods are real but distant, and answer only in dreams.'),
    _Option('Monsters are animals; most avoid people unless cornered.', [
      'violence',
    ]),
    _Option(
      'Writing something in true ink makes it slightly more likely to '
      'happen.',
    ),
  ];

  /// Proposes settings for [sections] from [seed].
  ///
  /// [currentStoryTone] and [currentWorldRules] are what the page holds now:
  /// sections that are not selected keep their current text, and lines the
  /// player wrote themselves in story and tone are kept. [contentBoundaries]
  /// rules out options with matching themes.
  RandomizedSettings generate({
    required int seed,
    required Set<RandomizerSection> sections,
    String contentBoundaries = '',
    String currentStoryTone = '',
    String currentWorldRules = '',
  }) {
    if (seed < 0 || seed > maxSeed) {
      throw RangeError.range(seed, 0, maxSeed, 'seed');
    }
    final avoid = _avoidedThemes(contentBoundaries);

    final current = _StoryLines.parse(currentStoryTone);
    var premiseLines = current.premise;
    var toneLines = current.tone;
    if (sections.contains(RandomizerSection.premise)) {
      final random = _random(seed, RandomizerSection.premise);
      premiseLines = [
        '$_premisePrefix ${_pick(_premises, random, avoid)}',
        '$_hookPrefix ${_pick(_hooks, random, avoid)}',
      ];
    }
    if (sections.contains(RandomizerSection.tone)) {
      final random = _random(seed, RandomizerSection.tone);
      toneLines = [
        '$_tonePrefix ${_pick(_tones, random, avoid)}',
        '$_pacingPrefix ${_pick(_pacing, random, avoid)}',
      ];
    }
    var worldRules = currentWorldRules;
    if (sections.contains(RandomizerSection.world)) {
      final random = _random(seed, RandomizerSection.world);
      final pool = _allowed(_worldRules, avoid).toList();
      final rules = <String>[];
      while (rules.length < 3 && pool.isNotEmpty) {
        rules.add(pool.removeAt(random.nextInt(pool.length)).text);
      }
      worldRules = rules.map((rule) => '- $rule').join('\n');
    }
    return RandomizedSettings(
      seed: seed,
      sections: Set.unmodifiable(sections),
      storyTone: [
        ...premiseLines,
        ...toneLines,
        ...current.other,
      ].join('\n').trim(),
      worldRules: worldRules,
    );
  }

  /// The text of [storyTone]'s "Opening hook:" line, trimmed, or null when it
  /// has none or the line is empty.
  static String? openingHook(String storyTone) {
    for (final line in storyTone.split('\n')) {
      final trimmed = line.trim();
      if (trimmed.startsWith(_hookPrefix)) {
        final hook = trimmed.substring(_hookPrefix.length).trim();
        return hook.isEmpty ? null : hook;
      }
    }
    return null;
  }

  /// A fresh seed for "Regenerate".
  static int newSeed([Random? random]) => (random ?? Random()).nextInt(maxSeed);

  static Random _random(int seed, RandomizerSection section) =>
      Random(seed * 31 + section.index);

  static String _pick(List<_Option> pool, Random random, Set<String> avoid) {
    final allowed = _allowed(pool, avoid).toList();
    return allowed[random.nextInt(allowed.length)].text;
  }

  /// Options whose themes the player has not ruled out. Each pool keeps
  /// several options with no themes, so this is never empty.
  static Iterable<_Option> _allowed(List<_Option> pool, Set<String> avoid) =>
      pool.where((option) => !option.themes.any(avoid.contains));

  /// Themes named in the boundaries, matched by keyword.
  static Set<String> _avoidedThemes(String boundaries) {
    final text = boundaries.toLowerCase();
    const keywords = {
      'violence': ['violen', 'gore', 'blood', 'combat', 'fight', 'kill'],
      'death': ['death', 'dead', 'dying', 'die', 'corpse', 'murder'],
      'horror': ['horror', 'scary', 'dread', 'creepy', 'haunt'],
      'war': ['war', 'battle', 'army', 'soldier'],
      'disease': ['disease', 'plague', 'illness', 'sick', 'poison'],
      'crime': ['crime', 'criminal', 'gang', 'mafia', 'murder'],
      'grief': ['grief', 'loss', 'mourning', 'bereave'],
    };
    return {
      for (final entry in keywords.entries)
        if (entry.value.any(text.contains)) entry.key,
    };
  }
}

/// Story-and-tone text split into the randomizer's labelled lines and the
/// player's own lines, so regenerating one section leaves the rest alone.
class _StoryLines {
  _StoryLines(this.premise, this.tone, this.other);

  factory _StoryLines.parse(String text) {
    final premise = <String>[];
    final tone = <String>[];
    final other = <String>[];
    for (final line in text.split('\n')) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;
      if (trimmed.startsWith(CampaignSettingsRandomizer._premisePrefix) ||
          trimmed.startsWith(CampaignSettingsRandomizer._hookPrefix)) {
        premise.add(trimmed);
      } else if (trimmed.startsWith(CampaignSettingsRandomizer._tonePrefix) ||
          trimmed.startsWith(CampaignSettingsRandomizer._pacingPrefix)) {
        tone.add(trimmed);
      } else {
        other.add(trimmed);
      }
    }
    return _StoryLines(premise, tone, other);
  }

  final List<String> premise;
  final List<String> tone;
  final List<String> other;
}
