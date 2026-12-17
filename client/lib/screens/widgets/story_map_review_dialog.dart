// The review of the places a model found in the story so far (#355): the
// player picks the ones to add to the map. Pops the picked indexes, or null
// on Cancel.
import 'package:material_ui/material_ui.dart';

import '../../services/places/story_map_builder.dart';
import '../../theme/storybook_theme.dart';
import 'place_labels.dart';

/// Lists [items], each checked to start, and pops the
/// [StoryMapItem.index]es of those still checked on Add places.
class StoryMapReviewDialog extends StatefulWidget {
  const StoryMapReviewDialog({required this.items, super.key});

  final List<StoryMapItem> items;

  @override
  State<StoryMapReviewDialog> createState() => _StoryMapReviewDialogState();
}

class _StoryMapReviewDialogState extends State<StoryMapReviewDialog> {
  late final Set<int> _kept = {for (final item in widget.items) item.index};

  void _toggle(int index, bool keep) => setState(() {
    if (keep) {
      _kept.add(index);
    } else {
      _kept.remove(index);
    }
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Places in the story so far'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Pick the places to add to the map. Places already '
                'on the map only gain other names and routes.',
              ),
              const SizedBox(height: StorybookSpacing.small),
              for (final item in widget.items) _tile(item),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('story-map-keep'),
          onPressed: _kept.isEmpty
              ? null
              : () => Navigator.of(context).pop(Set<int>.of(_kept)),
          child: const Text('Add places'),
        ),
      ],
    );
  }

  Widget _tile(StoryMapItem item) {
    final lines = [
      placeKindLabel(item.kind, item.buildingType),
      if (item.parentName case final parent?) 'In $parent',
      if (item.onMap) 'Already on the map',
      if (item.turnCount == 1)
        'Ended 1 turn'
      else if (item.turnCount > 1)
        'Ended ${item.turnCount} turns',
    ];
    return CheckboxListTile(
      key: Key('story-map-item-${item.index}'),
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      secondary: ExcludeSemantics(child: Icon(placeKindIcon(item.kind))),
      title: Text(item.name),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(lines.join('\n')),
          if (item.description.trim().isNotEmpty)
            Text(
              item.description,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
        ],
      ),
      value: _kept.contains(item.index),
      onChanged: (value) => _toggle(item.index, value ?? false),
    );
  }
}
