import 'package:material_ui/material_ui.dart';

import '../../engine/engine.dart' show NewPlaces;

/// The **New places** setting (#806, #788): whether a new place the story
/// finds waits for the player to add it to the map or skip it, or goes on
/// the map by itself.
class NewPlacesField extends StatelessWidget {
  const NewPlacesField({
    required this.value,
    required this.onChanged,
    this.enabled = true,
    super.key,
  });

  /// A [NewPlaces] word.
  final String value;
  final ValueChanged<String> onChanged;
  final bool enabled;

  static String label(String value) =>
      value == NewPlaces.ask ? 'Ask me' : 'Add automatically';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Semantics(
      container: true,
      label: 'New places',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('New places'),
          Text(
            'Ask me: a new place the story finds waits for you to add it to '
            'the map or skip it. Add automatically: it goes on the map. '
            'Applies from the next turn.',
            style: theme.bodySmall,
          ),
          DropdownButton<String>(
            key: const Key('new-places-setting'),
            value: value,
            isExpanded: true,
            items: [
              for (final choice in NewPlaces.values)
                DropdownMenuItem(value: choice, child: Text(label(choice))),
            ],
            onChanged: enabled
                ? (choice) => onChanged(choice ?? NewPlaces.ask)
                : null,
          ),
        ],
      ),
    );
  }
}
