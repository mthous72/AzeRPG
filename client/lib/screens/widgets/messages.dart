import 'package:material_ui/material_ui.dart';

/// Shows short results of the player's actions.
extension ShowMessage on BuildContext {
  /// Shows [message] in a snack bar, replacing any earlier one so the result
  /// of the latest action shows at once instead of queueing behind it.
  ///
  /// [trailing], such as a button, is shown after the message.
  void showMessage(
    String message, {
    SnackBarAction? action,
    Widget? trailing,
  }) => ScaffoldMessenger.of(this)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: trailing == null
            ? Text(message)
            : Row(
                children: [
                  Expanded(child: Text(message)),
                  trailing,
                ],
              ),
        action: action,
      ),
    );
}

/// An error shown in the page, in the theme's error colour and announced
/// by screen readers when it appears.
class ErrorText extends StatelessWidget {
  const ErrorText(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Text(
      message,
      style: TextStyle(color: Theme.of(context).colorScheme.error),
    ),
  );
}
