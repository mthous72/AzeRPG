import 'package:material_ui/material_ui.dart';

import '../../../services/campaigns/content_limits_service.dart';
import '../content_limits_editor.dart';
import '../play_style_choice.dart';

/// Chooses the campaign's play style. Pops the style chosen, or null.
class PlayStyleDialog extends StatefulWidget {
  const PlayStyleDialog({super.key, required this.current});

  final String current;

  @override
  State<PlayStyleDialog> createState() => _PlayStyleDialogState();
}

class _PlayStyleDialogState extends State<PlayStyleDialog> {
  late String _style = widget.current;

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Play style'),
        // Scrolls on a phone or at large text (#424), as Content limits does.
        content: SingleChildScrollView(
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PlayStyleChoice(
                    value: _style,
                    onChanged: (style) => setState(() => _style = style)),
                const SizedBox(height: 12),
                const Text('Applies from the next turn. Hit points, conditions '
                    'and checks already recorded are kept, and hidden while '
                    'the campaign is Story (no dice).'),
              ]),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel')),
          TextButton(
              key: const Key('play-style-save'),
              onPressed: () => Navigator.of(context).pop(_style),
              child: const Text('Save')),
        ],
      );
}

/// Changes the campaign's content limits. Pops the limits chosen, or null.
class ContentLimitsDialog extends StatefulWidget {
  const ContentLimitsDialog(
      {super.key, required this.current, this.explicitMode});

  final ContentLimits current;

  /// The Explicit mode sub-menu's 18+ confirmation (#676); null hides it.
  final ExplicitModeStore? explicitMode;

  @override
  State<ContentLimitsDialog> createState() => _ContentLimitsDialogState();
}

class _ContentLimitsDialogState extends State<ContentLimitsDialog> {
  late ContentLimits _limits = widget.current;

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Content limits'),
        content: SingleChildScrollView(
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ContentLimitsEditor(
                    value: _limits,
                    explicitMode: widget.explicitMode,
                    onChanged: (limits) => setState(() => _limits = limits)),
                const SizedBox(height: 12),
                const Text('Applies from the next turn.'),
              ]),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel')),
          TextButton(
              key: const Key('content-limits-save'),
              onPressed: () => Navigator.of(context).pop(_limits),
              child: const Text('Save')),
        ],
      );
}
