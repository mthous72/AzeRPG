import 'package:material_ui/material_ui.dart';

import '../../services/campaigns/campaign_store.dart';

/// What to do with a new character whose name a saved one has (#974).
enum SameNameChoice { overwrite, duplicate }

/// Asks whether a new character named [name] overwrites the saved one in
/// [saved] (the oldest, when there are several) or is saved as a duplicate.
/// Names the campaigns that overwriting changes too. Returns null for
/// Cancel, Esc or a tap outside.
Future<SameNameChoice?> askSameName(
  BuildContext context, {
  required String name,
  required List<SameNamedCharacter> saved,
}) {
  final target = saved.first;
  final readBy = target.readBy;
  final which = saved.length == 1
      ? 'the saved $name'
      : 'the oldest of the ${saved.length} saved characters named $name';
  final message = [
    'A character named $name is already saved.',
    'Overwrite replaces $which with this one. Save a duplicate keeps both.',
    if (readBy.isNotEmpty)
      'Overwriting also changes ${readBy.join(', ')}, which '
          '${readBy.length == 1 ? 'uses' : 'use'} the saved character.',
  ].join('\n\n');
  return showDialog<SameNameChoice>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Character already saved'),
      content: Text(message, key: const Key('same-name-message')),
      actions: [
        TextButton(
          key: const Key('same-name-cancel'),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          key: const Key('same-name-duplicate'),
          onPressed: () => Navigator.of(context).pop(SameNameChoice.duplicate),
          child: const Text('Save a duplicate'),
        ),
        FilledButton(
          key: const Key('same-name-overwrite'),
          onPressed: () => Navigator.of(context).pop(SameNameChoice.overwrite),
          child: const Text('Overwrite'),
        ),
      ],
    ),
  );
}
