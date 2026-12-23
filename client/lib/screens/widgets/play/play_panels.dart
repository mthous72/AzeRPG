import 'package:material_ui/material_ui.dart';

import '../../../services/campaigns/content_limits_service.dart';
import '../../../services/campaign_prompt_settings.dart' show ModelChoice;
import '../../../services/settings/refusal_flag_store.dart';
import '../content_limits_editor.dart';
import '../play_style_choice.dart';
import '../refusal_flag_notice.dart';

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
    this.ages = CampaignAges.adults,
  });

  /// What is known of the characters' ages, which limits what is played
  /// (#1049).
  final CampaignAges ages;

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

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (widget.ages == CampaignAges.minor)
        const Padding(
          padding: EdgeInsets.only(bottom: 12),
          child: Text(
            'A character in this campaign is under 18, so romance and '
            'Explicit mode stay off, whatever is chosen here.',
            key: Key('content-limits-minor'),
          ),
        )
      else if (widget.ages == CampaignAges.unknown && _limits.explicitMode)
        const Padding(
          padding: EdgeInsets.only(bottom: 12),
          child: Text(
            'Explicit mode stays off until every character in this campaign '
            'has an age of 18 or over on their card.',
            key: Key('content-limits-unknown-age'),
          ),
        ),
      ContentLimitsEditor(
        value: _limits,
        explicitMode: widget.explicitMode,
        onChanged: (limits) => setState(() => _limits = limits),
      ),
      if (_limits.explicitMode &&
          widget.refusals != null &&
          widget.storyModel?.model != null)
        RefusalFlagNotice(
          store: widget.refusals!,
          provider: widget.storyModel!.provider,
          model: widget.storyModel!.model!,
          message: RefusalFlagNotice.campaignMessage,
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
