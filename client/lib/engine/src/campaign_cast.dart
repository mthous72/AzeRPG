/// The other NPCs of a campaign: characters who take part in its story
/// besides the player character and the primary NPC. The prompt lists them
/// in a section of its own, with more about those the active scene or beat
/// names.
///
/// The backend's campaign has only its two characters, and has no
/// counterpart to this (ADR-009: new engine features are built here), so
/// this has no parity fixtures.
library;

import 'models.dart';
import 'py_text.dart';

/// The most other NPCs a campaign may have.
const maxCampaignNpcs = 6;

/// How much of an NPC's description the prompt gives when the scene names
/// them, and when it does not.
const sceneDescriptionLength = 600;
const castDescriptionLength = 160;

/// How many personality traits, goals and aliases the prompt gives for an
/// NPC the scene names, and how long each may be.
const _listItems = 5;
const _itemLength = 120;

/// One of a campaign's other NPCs, as the prompt describes them.
class CastMember {
  const CastMember({
    required this.characterId,
    required this.name,
    this.description = '',
    this.aliases = const [],
    this.personality = const [],
    this.goals = const [],
  });

  final String characterId;
  final String name;
  final String description;
  final List<String> aliases;
  final List<String> personality;
  final List<String> goals;
}

/// Whether the active [scene] or [beat] names [member], by name or alias,
/// as a whole word and without regard to case. Director notes count: they
/// shape the prompt, not what the player is shown.
bool castMemberInScene(CastMember member, {Scene? scene, Beat? beat}) {
  final text = [
    if (scene != null) ...[
      scene.title,
      scene.objective,
      scene.directorNotes,
    ],
    if (beat != null) ...[
      beat.title,
      beat.objective,
      beat.playerSummary,
      beat.directorNotes,
    ],
  ].join('\n');
  if (pyStrip(text).isEmpty) return false;
  for (final name in [member.name, ...member.aliases]) {
    final trimmed = pyStrip(name);
    if (trimmed.isEmpty) continue;
    final pattern = RegExp(
        '(?<![\\p{L}\\p{N}])${RegExp.escape(trimmed)}(?![\\p{L}\\p{N}])',
        caseSensitive: false,
        unicode: true);
    if (pattern.hasMatch(text)) return true;
  }
  return false;
}

/// The prompt's section on the campaign's other NPCs, or '' when it has
/// none. Those the active [scene] or [beat] names come first, marked as in
/// the scene and described more fully; the others get a line each.
///
/// With [primaryNpc] false, for a campaign with no primary NPC (#432), the
/// section names none, and says nothing of `npc_state` proposals.
String castText(List<CastMember> cast,
    {Scene? scene, Beat? beat, bool primaryNpc = true}) {
  if (cast.isEmpty) return '';
  final present = <CastMember>[];
  final others = <CastMember>[];
  for (final member in cast.take(maxCampaignNpcs)) {
    (castMemberInScene(member, scene: scene, beat: beat) ? present : others)
        .add(member);
  }
  String list(String label, List<String> items) {
    final kept = [
      for (final item in items.take(_listItems))
        if (pyStrip(item).isNotEmpty) _cut(item, _itemLength),
    ];
    return kept.isEmpty ? '' : ' $label: ${kept.join('; ')}.';
  }

  String described(CastMember member, int length) {
    final description = _cut(member.description, length);
    return description.isEmpty ? '' : ' $description';
  }

  return [
    primaryNpc
        ? 'Other NPCs in this campaign, besides the primary NPC:'
        : 'Other NPCs in this campaign:',
    for (final member in present)
      '- ${member.name} (in this scene):'
          '${described(member, sceneDescriptionLength)}'
          '${list('Also called', member.aliases)}'
          '${list('Personality', member.personality)}'
          '${list('Goals', member.goals)}',
    for (final member in others)
      '- ${member.name}:${described(member, castDescriptionLength)}',
    primaryNpc
        ? 'Bring them in when the story calls for them, and voice each in '
            'character. Proposals of type "npc_state" change only the primary '
            'NPC.'
        : 'Bring them in when the story calls for them, and voice each in '
            'character.',
  ].join('\n');
}

/// [text] trimmed, on one line, and cut to [length] characters.
String _cut(String text, int length) {
  final line = pyStrip(text.replaceAll(RegExp(r'\s+'), ' '));
  return line.length <= length
      ? line
      : '${pyStrip(line.substring(0, length - 1))}…';
}
