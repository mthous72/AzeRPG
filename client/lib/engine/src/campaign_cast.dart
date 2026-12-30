/// The other NPCs of a campaign: characters who take part in its story
/// besides the player character and the primary NPC. The prompt lists them
/// in a section of its own, with more about those the active scene or beat
/// names.
///
/// The backend's campaign has only its two characters, and has no
/// counterpart to this (ADR-009: new engine features are built here), so
/// this has no parity fixtures.
library;

import 'cast_activity.dart';
import 'models.dart';
import 'names_in_play.dart' show namePattern;
import 'py_text.dart';

/// The most other NPCs a campaign may have.
const maxCampaignNpcs = 6;

/// The most NPCs described in full on a turn, when some are only named
/// lately (#1405). All those the scene names are, as before.
const maxCastInFull = 3;

/// How much of an NPC's description the prompt gives when they are described
/// in full, and when they are not.
const sceneDescriptionLength = 600;
const castDescriptionLength = 160;

/// How many personality traits, goals and aliases the prompt gives for an
/// NPC described in full, and how long each may be.
const _listItems = 5;
const _itemLength = 240;

/// One of a campaign's other NPCs, as the prompt describes them.
class CastMember {
  const CastMember({
    required this.characterId,
    required this.name,
    this.description = '',
    this.aliases = const [],
    this.personality = const [],
    this.goals = const [],
    this.currentActivity = '',
    this.pursuit = '',
    this.dead = false,
  });

  final String characterId;
  final String name;
  final String description;
  final List<String> aliases;
  final List<String> personality;
  final List<String> goals;

  /// What they are doing now and pursuing (#923): '' when unset.
  final String currentActivity;
  final String pursuit;

  /// Whether the engine holds them as dead (#1412).
  final bool dead;

  /// This member with their lines from [state], as the story left them, and
  /// whether they are [dead].
  CastMember withLines({
    String currentActivity = '',
    String pursuit = '',
    bool dead = false,
  }) => CastMember(
    characterId: characterId,
    name: name,
    description: description,
    aliases: aliases,
    personality: personality,
    goals: goals,
    currentActivity: currentActivity,
    pursuit: pursuit,
    dead: dead,
  );
}

/// Added to the section when it lists a dead character (#1412).
const deadCastInstruction =
    'Someone marked dead is dead: they do not act or speak.';

/// Whether the active [scene] or [beat] names [member], by name or alias,
/// as a whole word and without regard to case. Director notes count: they
/// shape the prompt, not what the player is shown.
bool castMemberInScene(CastMember member, {Scene? scene, Beat? beat}) {
  final text = castSceneText(scene, beat);
  if (pyStrip(text).isEmpty) return false;
  for (final name in [member.name, ...member.aliases]) {
    final trimmed = pyStrip(name);
    if (trimmed.isEmpty) continue;
    final pattern = RegExp(
      '(?<![\\p{L}\\p{N}])${RegExp.escape(trimmed)}(?![\\p{L}\\p{N}])',
      caseSensitive: false,
      unicode: true,
    );
    if (pattern.hasMatch(text)) return true;
  }
  return false;
}

/// What [castMemberInScene] reads.
String castSceneText(Scene? scene, Beat? beat) => [
  if (scene != null) ...[scene.title, scene.objective, scene.directorNotes],
  if (beat != null) ...[
    beat.title,
    beat.objective,
    beat.playerSummary,
    beat.directorNotes,
  ],
].join('\n');

/// A text that may name an NPC. In one the player [typed], a first name
/// counts in any case; elsewhere only as a name is written, so "will" is not
/// Will.
typedef CastMention = ({String text, bool typed});

/// First words that do not stand for a character alone, as in "the Ferryman",
/// "Captain Brand" and "Old Tom".
const _notFirstNames = {
  'the', 'old', 'young', 'big', 'little', 'mad', 'black', 'red', 'white', //
  'captain', 'commander', 'general', 'sergeant', 'lieutenant', 'colonel',
  'major', 'admiral', 'sheriff', 'constable', 'guard', 'sir', 'dame', 'lord',
  'lady', 'king', 'queen', 'prince', 'princess', 'duke', 'duchess', 'baron',
  'baroness', 'count', 'countess', 'emperor', 'empress', 'master', 'mistress',
  'miss', 'mrs', 'doctor', 'professor', 'father', 'mother', 'brother',
  'sister', 'uncle', 'aunt', 'saint', 'abbot', 'abbess', 'bishop', 'priest',
  'priestess', 'elder', 'chief', 'judge', 'mayor',
};

List<String> _words(String name) => [
  for (final word in RegExp(r'[\p{L}\p{N}]+', unicode: true).allMatches(name))
    word[0]!,
];

/// The IDs of those of [cast] that [mentions] name, newest first as the
/// mentions are, and in one mention the last named first (#1405).
///
/// A full name or an alias counts in any case, and so does a first name by
/// itself, unless it is a title or another character's name has it: one of
/// [cast], or one of [others], the campaign's two main characters.
List<String> castNamedIn(
  Iterable<CastMention> mentions,
  List<CastMember> cast, {
  Iterable<String> others = const [],
}) {
  final uses = <String, int>{};
  for (final words in [
    for (final member in cast)
      {
        for (final name in [member.name, ...member.aliases]) ..._words(name),
      },
    for (final name in others) _words(name).toSet(),
  ]) {
    for (final word in {for (final word in words) word.toLowerCase()}) {
      uses[word] = (uses[word] ?? 0) + 1;
    }
  }
  final names = <String, List<RegExp>>{};
  final firstNames = <String, String>{};
  for (final member in cast) {
    names[member.characterId] = [
      for (final name in [member.name, ...member.aliases]) ?namePattern(name),
    ];
    final words = _words(member.name);
    if (words.length < 2) continue;
    final first = words.first.toLowerCase();
    if (first.length > 2 &&
        !_notFirstNames.contains(first) &&
        uses[first] == 1) {
      firstNames[member.characterId] = words.first;
    }
  }
  final found = <String>[];
  for (final (:text, :typed) in mentions) {
    if (pyStrip(text).isEmpty) continue;
    final last = <String, int>{};
    for (final member in cast) {
      final id = member.characterId;
      if (found.contains(id)) continue;
      final patterns = [
        ...names[id]!,
        if (firstNames[id] case final first?)
          RegExp(
            '(?<![\\p{L}\\p{N}])${RegExp.escape(first)}(?![\\p{L}\\p{N}])',
            caseSensitive: !typed,
            unicode: true,
          ),
      ];
      for (final pattern in patterns) {
        for (final match in pattern.allMatches(text)) {
          if (match.start >= (last[id] ?? 0)) last[id] = match.start;
        }
      }
    }
    found.addAll(
      last.keys.toList()..sort((a, b) => last[b]!.compareTo(last[a]!)),
    );
  }
  return found;
}

/// Which of [cast] the prompt describes in full: those the active [scene] or
/// [beat] names, then those [named] lately (IDs, newest first, see
/// [castNamedIn]) while fewer than [maxCastInFull] are.
/// Never a dead one (#1412).
({List<CastMember> present, List<CastMember> named}) castInFull(
  List<CastMember> cast, {
  Scene? scene,
  Beat? beat,
  List<String> named = const [],
}) {
  final living = [
    for (final member in cast.take(maxCampaignNpcs))
      if (!member.dead) member,
  ];
  final present = [
    for (final member in living)
      if (castMemberInScene(member, scene: scene, beat: beat)) member,
  ];
  final mentioned = [
    for (final id in named)
      for (final member in living)
        if (member.characterId == id && !present.contains(member)) member,
  ];
  return (
    present: present,
    named: [
      ...mentioned.take(
        present.length < maxCastInFull ? maxCastInFull - present.length : 0,
      ),
    ],
  );
}

/// Added to the section when it gives someone in full who was only named
/// lately (#1405).
const namedCastInstruction =
    'Someone marked named lately is not said to be here. Unless the story '
    'already shows them here or the player speaks to them, they are '
    'elsewhere: while others only talk about them, they do not arrive, appear '
    'or speak.';

/// The prompt's section on the campaign's other NPCs, or '' when it has
/// none. Those the active [scene] or [beat] names come first, marked as in
/// the scene and described more fully; then, as fully, those [named] lately
/// (see [castInFull]), whom the section does not say are there. The others
/// get a line each.
///
/// A dead member is marked dead and never as in the scene, and is given no
/// personality, goals, activity or pursuit (#1412).
///
/// With [primaryNpc] false, for a campaign with no primary NPC (#432), the
/// section names none, and says nothing of `npc_state` proposals.
String castText(
  List<CastMember> cast, {
  Scene? scene,
  Beat? beat,
  List<String> named = const [],
  bool primaryNpc = true,
}) {
  if (cast.isEmpty) return '';
  final full = castInFull(cast, scene: scene, beat: beat, named: named);
  final others = [
    for (final member in cast.take(maxCampaignNpcs))
      if (!full.present.contains(member) && !full.named.contains(member))
        member,
  ];
  String list(String label, List<String> items) {
    final kept = [
      for (final item in items.take(_listItems))
        if (pyPromptLine(item, _itemLength) case final line
            when line.isNotEmpty)
          line,
    ];
    return kept.isEmpty ? '' : ' $label: ${kept.join('; ')}.';
  }

  String described(CastMember member, int length) {
    final description = pyPromptLine(member.description, length);
    return description.isEmpty ? '' : ' $description';
  }

  // What they are doing and pursuing, only when set (#923).
  String lines(CastMember member) {
    final doing = pyPromptLine(member.currentActivity, maxNpcActivityLength);
    final pursuit = pyPromptLine(member.pursuit, maxNpcActivityLength);
    final parts = [
      if (doing.isNotEmpty) ' Doing now: $doing',
      if (pursuit.isNotEmpty) ' Pursuing: $pursuit',
    ];
    return parts.isEmpty ? '' : '${parts.join('.')}.';
  }

  String inFull(CastMember member, String mark) =>
      '- ${pyPromptLine(member.name, member.name.length)} ($mark):'
      '${described(member, sceneDescriptionLength)}'
      '${list('Also called', member.aliases)}'
      '${list('Personality', member.personality)}'
      '${list('Goals', member.goals)}'
      '${lines(member)}';

  return [
    primaryNpc
        ? 'Other NPCs in this campaign, besides the primary NPC:'
        : 'Other NPCs in this campaign:',
    for (final member in full.present) inFull(member, 'in this scene'),
    for (final member in full.named) inFull(member, 'named lately'),
    for (final member in others)
      '- ${pyPromptLine(member.name, member.name.length)}'
          '${member.dead ? ' (dead)' : ''}:'
          '${described(member, castDescriptionLength)}'
          '${member.dead ? '' : lines(member)}',
    primaryNpc
        ? 'Bring them in when the story calls for them, and voice each in '
              'character. Proposals of type "npc_state" change only the primary '
              'NPC.'
        : 'Bring them in when the story calls for them, and voice each in '
              'character.',
    if (full.named.isNotEmpty) namedCastInstruction,
    if (cast.take(maxCampaignNpcs).any((member) => member.dead))
      deadCastInstruction,
    castActivityContract,
  ].join('\n');
}
