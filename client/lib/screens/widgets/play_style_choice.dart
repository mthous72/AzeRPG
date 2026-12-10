import 'package:material_ui/material_ui.dart';

import '../../engine/engine.dart' show PlayStyle;

/// Rules or Narrative, with a line on what the chosen one means.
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
              segments: const [
                ButtonSegment(value: PlayStyle.rules, label: Text('Rules')),
                ButtonSegment(
                    value: PlayStyle.narrative, label: Text('Narrative')),
              ],
              selected: {value},
              onSelectionChanged:
                  enabled ? (selection) => onChanged(selection.single) : null,
            ),
            const SizedBox(height: 4),
            Text(
              value == PlayStyle.narrative
                  ? 'Story alone: no dice, hit points or conditions.'
                  : 'Dice checks, ability scores, hit points and conditions.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      );
}
