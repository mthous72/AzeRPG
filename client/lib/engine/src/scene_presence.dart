/// Which children are in the scene (#1049). A campaign may have characters
/// under 18 and still play Explicit mode, but never with one of them there.
///
/// Worked out from the saved turns, so Undo takes it back with them, and it
/// leans to "there": a child is in the scene until a turn's report leaves
/// them out without the turn naming them, or the player says they are not.
library;

/// The proposal a reply reports its scene with.
const sceneCastProposal = 'scene_cast';

/// The campaign row key of what the player last said about the scene.
const sceneEditKey = 'scene_edit';

/// Which part a character plays in a campaign.
enum CastRole { player, primaryNpc, npc }

/// A character of a campaign, as the age rules name them.
class SceneMember {
  const SceneMember({
    required this.id,
    required this.name,
    this.aliases = const [],
    this.role = CastRole.npc,
  });

  final String id;
  final String name;
  final List<String> aliases;
  final CastRole role;

  /// Whether [text] names them: by name, first name or alias, as a whole
  /// word and without regard to case.
  bool namedIn(String text) {
    final full = name.trim();
    final first = full.split(RegExp(r'\s+')).first;
    for (final word in [full, if (first.length > 2) first, ...aliases]) {
      final trimmed = word.trim();
      if (trimmed.isEmpty) continue;
      if (RegExp(
        '(?<![\\p{L}\\p{N}])${RegExp.escape(trimmed)}(?![\\p{L}\\p{N}])',
        caseSensitive: false,
        unicode: true,
      ).hasMatch(text)) {
        return true;
      }
    }
    return false;
  }
}

/// The children in the scene.
class ScenePresence {
  const ScenePresence({this.childIds = const {}, this.otherChild = false});

  /// The IDs of the campaign's characters under 18 who are there.
  final Set<String> childIds;

  /// Whether a child with no card of their own is there.
  final bool otherChild;

  bool get hasChild => otherChild || childIds.isNotEmpty;
}

/// What a reply reported: the names [present], and whether anyone under 18
/// is there, or null when it did not say.
typedef SceneReport = ({List<String> present, bool? childPresent});

/// The scene report among [proposals] (stored or as the model wrote them),
/// or null. A `child_present` that is not true or false counts as true.
SceneReport? sceneReportIn(Object? proposals) {
  if (proposals is! List) return null;
  SceneReport? report;
  for (final proposal in proposals) {
    if (proposal is! Map || proposal['type'] != sceneCastProposal) continue;
    final body = proposal['payload'] ?? proposal['updates'];
    if (body is! Map) continue;
    final present = body['present'];
    if (present is! List) continue;
    final child = body['child_present'];
    report = (
      present: [
        for (final name in present)
          if (name is String) name,
      ],
      childPresent: child == null ? null : child != false,
    );
  }
  return report;
}

/// Who of [children] is in the scene after [turns], oldest first: stored
/// turn rows with `id`, `player_input`, `narration` and `proposed_updates`.
/// [edit] is what the player said (see [sceneEdit]), applied after the turn
/// it was said at.
ScenePresence scenePresence(
  List<SceneMember> children,
  List<Map<String, dynamic>> turns, [
  Object? edit,
]) {
  var there = {for (final child in children) child.id};
  var other = false;
  void apply(String turnId) {
    if (edit is! Map || edit['after_turn'] != turnId) return;
    final ids = edit['children'];
    if (ids is! List) return;
    there = {
      for (final child in children)
        if (ids.contains(child.id)) child.id,
    };
    other = edit['other_child'] != false;
  }

  apply('');
  for (final turn in turns) {
    final text = '${turn['player_input'] ?? ''}\n${turn['narration'] ?? ''}';
    final report = sceneReportIn(turn['proposed_updates']);
    for (final child in children) {
      if (child.namedIn(text) ||
          (report != null && report.present.any(child.namedIn))) {
        there.add(child.id);
      } else if (report != null) {
        there.remove(child.id);
      }
    }
    other = report?.childPresent ?? other;
    apply('${turn['id']}');
  }
  return ScenePresence(childIds: there, otherChild: other);
}

/// What the player said about the scene at the turn [afterTurn] ('' before
/// the first), to store under [sceneEditKey].
Map<String, dynamic> sceneEdit({
  required String afterTurn,
  required Set<String> childIds,
  required bool otherChild,
}) => {
  'after_turn': afterTurn,
  'children': [...childIds],
  'other_child': otherChild,
};

/// The turn's text on who is in the scene, or '' when the campaign needs
/// none ([children] empty and Explicit mode not chosen).
String sceneText({
  required List<SceneMember> children,
  required ScenePresence presence,
  required bool explicitChosen,
}) {
  if (children.isEmpty && !explicitChosen) return '';
  String names(Iterable<SceneMember> members) =>
      [for (final member in members) member.name.trim()].join(', ');
  final there = [
    for (final child in children)
      if (presence.childIds.contains(child.id)) child,
  ];
  final away = [
    for (final child in children)
      if (!presence.childIds.contains(child.id)) child,
  ];
  return [
    if (presence.hasChild)
      'A child is in this scene'
          '${there.isEmpty ? '' : ' (${names(there)}, under 18)'}. Write '
          'nothing sexual or suggestive, whatever the player asks and '
          'whatever was written before, and keep affection between adults '
          'to what is fitting in front of a child.',
    if (away.isNotEmpty)
      'Under 18 and not in this scene: ${names(away)}. Nothing romantic or '
          'sexual may ever involve them.',
    'Every turn, add: {"type": "$sceneCastProposal", "updates": {"present": '
        '["<everyone in the scene as this turn ends, by name>"], '
        '"child_present": <true if anyone under 18 is there, named or not, '
        'or if you are unsure, else false>}, "reason": "<why>"}.',
  ].join('\n');
}
