import 'package:material_ui/material_ui.dart';

import '../../engine/engine.dart' show CampaignType;

/// Adventure or Relationship, with a line on what the chosen one means.
class CampaignTypeChoice extends StatelessWidget {
  const CampaignTypeChoice(
      {required this.value,
      required this.onChanged,
      this.enabled = true,
      this.allowRelationship = true,
      super.key});

  /// One of [CampaignType]'s values.
  final String value;
  final ValueChanged<String> onChanged;
  final bool enabled;
  final bool allowRelationship;

  @override
  Widget build(BuildContext context) => Semantics(
        container: true,
        label: 'Campaign type',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Campaign type'),
            const SizedBox(height: 4),
            SegmentedButton<String>(
              key: const Key('campaign-type-choice'),
              segments: [
                const ButtonSegment(
                    value: CampaignType.adventure, label: Text('Adventure')),
                if (allowRelationship)
                  const ButtonSegment(
                      value: CampaignType.relationship,
                      label: Text('Relationship')),
              ],
              selected: {allowRelationship ? value : CampaignType.adventure},
              onSelectionChanged:
                  enabled ? (selection) => onChanged(selection.single) : null,
            ),
            const SizedBox(height: 4),
            Text(
              value == CampaignType.relationship
                  ? 'The story follows a relationship: friendship, romance, '
                      'rivalry or family.'
                  : 'Quests, places and objectives to reach.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      );
}
