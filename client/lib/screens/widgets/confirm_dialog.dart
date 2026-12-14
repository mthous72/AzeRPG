import 'package:material_ui/material_ui.dart';

/// The two-button confirm dialog every page uses (#581). Returns true only
/// for the confirm button; the cancel button, Esc and a tap outside return
/// false.
///
/// Both buttons are text buttons unless [filledConfirm] or [filledCancel]
/// says otherwise. [confirmKey] and [cancelKey] name the buttons for tests.
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Cancel',
  Key? confirmKey,
  Key? cancelKey,
  bool filledConfirm = false,
  bool filledCancel = false,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        _button(
          key: cancelKey,
          filled: filledCancel,
          onPressed: () => Navigator.of(context).pop(false),
          label: cancelLabel,
        ),
        _button(
          key: confirmKey,
          filled: filledConfirm,
          onPressed: () => Navigator.of(context).pop(true),
          label: confirmLabel,
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

Widget _button({
  required Key? key,
  required bool filled,
  required VoidCallback onPressed,
  required String label,
}) =>
    filled
        ? FilledButton(key: key, onPressed: onPressed, child: Text(label))
        : TextButton(key: key, onPressed: onPressed, child: Text(label));
