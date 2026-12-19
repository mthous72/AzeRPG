import 'package:material_ui/material_ui.dart';

import 'confirm_dialog.dart';

/// Asks before a page with unsaved changes closes (#537), as the card
/// editor, the sheet builder, Campaign settings and campaign creation do.
/// [what] names what was edited: "Your edits to [what] have not been
/// saved." Returns true for Discard; Keep editing, Esc and tapping outside
/// return false.
Future<bool> confirmDiscardChanges(BuildContext context, String what) =>
    confirm(
      context,
      dialogKey: const ValueKey('discard-changes'),
      title: 'Discard unsaved changes?',
      message: 'Your edits to $what have not been saved.',
      confirmLabel: 'Discard',
      cancelLabel: 'Keep editing',
    );
