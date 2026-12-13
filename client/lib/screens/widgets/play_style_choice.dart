import 'package:material_ui/material_ui.dart';

import '../../engine/engine.dart' show PlayStyle;

/// [style]'s name as the player reads it (#668): "Story (no dice)" for
/// [PlayStyle.narrative], and "D&D 5e" for [PlayStyle.rules] and any value
/// this app does not know, which plays as rules.
String playStyleLabel(String style) =>
    style == PlayStyle.narrative ? 'Story (no dice)' : 'D&D 5e';

/// Story (no dice) or D&D 5e, with a line on what the chosen one means.
class PlayStyleChoice extends StatelessWidget {
  const PlayStyleChoice(
      {required this.value,
      required this.onChanged,
      this.enabled = true,
      super.key});

  /// One of [PlayStyle]'s values.
  final String value;
  final ValueChanged<String> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) => Semantics(
        container: true,
        label: 'Play style',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Play style'),
            const SizedBox(height: 4),
            SegmentedButton<String>(
              key: const Key('play-style-choice'),
              // Story first (#668); D&D 5e stays the default.
              segments: [
                for (final style in const [
                  PlayStyle.narrative,
                  PlayStyle.rules
                ])
                  ButtonSegment(
                      value: style, label: Text(playStyleLabel(style))),
              ],
              selected: {value},
              onSelectionChanged:
                  enabled ? (selection) => onChanged(selection.single) : null,
            ),
            const SizedBox(height: 4),
            Text(
              value == PlayStyle.narrative
                  ? 'The story alone decides what happens: no dice, hit '
                      'points or conditions.'
                  : 'Dice checks, ability scores, hit points and conditions, '
                      'using the 5e SRD.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      );
}
