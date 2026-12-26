import 'package:material_ui/material_ui.dart';

import '../../../explicit_feature.dart';
import '../../../services/campaigns/content_limits_service.dart';
import '../../../services/campaign_prompt_settings.dart' show ModelChoice;
import '../../../services/settings/refusal_flag_store.dart';
import '../content_limits_editor.dart';
import '../play_style_choice.dart';

/// The campaign's play style, as a section of the play settings sheet
/// (#953). [onSave] gets the style chosen.
class PlayStylePanel extends StatefulWidget {
  const PlayStylePanel({
    super.key,
    required this.current,
    required this.onSave,
  });

  final String current;
  final ValueChanged<String> onSave;

  @override
  State<PlayStylePanel> createState() => _PlayStylePanelState();
}

class _PlayStylePanelState extends State<PlayStylePanel> {
  late String _style = widget.current;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      PlayStyleChoice(
        value: _style,
        onChanged: (style) => setState(() => _style = style),
      ),
      const SizedBox(height: 12),
      const Text(
        'Applies from the next turn. Hit points, conditions '
        'and checks already recorded are kept, and hidden while '
        'the campaign is Story (no dice).',
      ),
      Align(
        alignment: Alignment.centerRight,
        child: TextButton(
          key: const Key('play-style-save'),
          onPressed: () => widget.onSave(_style),
          child: const Text('Save'),
        ),
      ),
    ],
  );
}

/// The campaign's content limits, as a section of the play settings sheet
/// (#953). [onSave] gets the limits chosen.
class ContentLimitsPanel extends StatefulWidget {
  const ContentLimitsPanel({
    super.key,
    required this.current,
    required this.onSave,
    this.explicitMode,
    this.refusals,
    this.storyModel,
    this.cast,
    this.onAddAge,
    this.onScene,
  });

  /// The characters under 18 or of unknown age, and the children in the
  /// scene (#1049); null when not known.
  final CampaignCastState? cast;

  /// Opens a character to add their age, and returns [cast] as it then is.
  final Future<CampaignCastState> Function(SceneMember member)? onAddAge;

  /// Records the children in the scene, as the player says.
  final Future<void> Function(Set<String> childIds, bool otherChild)? onScene;

  final ContentLimits current;
  final ValueChanged<ContentLimits> onSave;

  /// The models that refused an Explicit mode turn, and the campaign's
  /// story model (#700): with Explicit mode on and that model flagged, a
  /// warning is shown. A warning only; it never stops a save.
  final RefusalFlagStore? refusals;
  final ModelChoice? storyModel;

  /// The Explicit mode sub-menu's 18+ confirmation (#676); null hides it.
  final ExplicitModeStore? explicitMode;

  @override
  State<ContentLimitsPanel> createState() => _ContentLimitsPanelState();
}

class _ContentLimitsPanelState extends State<ContentLimitsPanel> {
  late ContentLimits _limits = widget.current;
  late CampaignCastState? _cast = widget.cast;

  Future<void> _addAge(SceneMember member) async {
    final cast = await widget.onAddAge!(member);
    if (mounted) setState(() => _cast = cast);
  }

  Future<void> _setScene(Set<String> childIds, bool otherChild) async {
    final cast = _cast!;
    setState(
      () => _cast = (
        ages: cast.ages,
        presence: ScenePresence(childIds: childIds, otherChild: otherChild),
      ),
    );
    await widget.onScene?.call(childIds, otherChild);
  }

  /// Who of the children is in the scene, for the player to correct.
  List<Widget> _whosHere(CampaignCastState cast) {
    final presence = cast.presence;
    return [
      const SizedBox(height: 8),
      const Text('Who\'s here', key: Key('content-limits-whos-here')),
      Text(
        'Nothing sexual is played while anyone under 18 is in the scene.',
        style: Theme.of(context).textTheme.bodySmall,
      ),
      for (final child in cast.ages.minors)
        if (child.role != CastRole.player)
          SwitchListTile(
            key: Key('content-limits-here-${child.id}'),
            contentPadding: EdgeInsets.zero,
            title: Text('${child.name} is in the scene'),
            value: presence.childIds.contains(child.id),
            onChanged: (here) => _setScene({
              for (final id in presence.childIds)
                if (id != child.id) id,
              if (here) child.id,
            }, presence.otherChild),
          ),
      SwitchListTile(
        key: const Key('content-limits-here-other'),
        contentPadding: EdgeInsets.zero,
        title: const Text('Another child is in the scene'),
        value: presence.otherChild,
        onChanged: (here) => _setScene(presence.childIds, here),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (_cast?.ages.playerIsMinor ?? false)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            explicitFeature?.playerIsMinorNote ??
                'Your character is under 18, so romance stays off, whatever '
                    'is chosen here.',
            key: const Key('content-limits-minor'),
          ),
        ),
      ContentLimitsEditor(
        value: _limits,
        explicitMode: widget.explicitMode,
        missingAges: _cast?.ages.unknown ?? const [],
        onAddAge: widget.onAddAge == null ? null : _addAge,
        onChanged: (limits) => setState(() => _limits = limits),
      ),
      if (_cast case final cast?
          when !cast.ages.playerIsMinor &&
              (cast.ages.minors.isNotEmpty || cast.presence.otherChild))
        ..._whosHere(cast),
      if (_limits.explicitMode &&
          widget.refusals != null &&
          widget.storyModel?.model != null)
        ?explicitFeature?.refusalNotice(
          store: widget.refusals!,
          provider: widget.storyModel!.provider,
          model: widget.storyModel!.model!,
          inCampaign: true,
        ),
      const SizedBox(height: 12),
      const Text('Applies from the next turn.'),
      Align(
        alignment: Alignment.centerRight,
        child: TextButton(
          key: const Key('content-limits-save'),
          onPressed: () => widget.onSave(_limits),
          child: const Text('Save'),
        ),
      ),
    ],
  );
}
