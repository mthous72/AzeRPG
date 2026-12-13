import 'package:material_ui/material_ui.dart';

/// Asks before a page with unsaved changes closes (#537), as the card
/// editor, the sheet builder, Campaign settings and campaign creation do.
/// [what] names what was edited: "Your edits to [what] have not been
/// saved." Returns true for Discard; Keep editing, Esc and tapping outside
/// return false.
Future<bool> confirmDiscardChanges(BuildContext context, String what) async {
  final discard = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Discard unsaved changes?'),
      content: Text('Your edits to $what have not been saved.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Keep editing'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Discard'),
        ),
      ],
    ),
  );
  return discard ?? false;
}
