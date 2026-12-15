import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../story_text_size.dart';

/// The action field and Send button, with the Text size button first when
/// there is one. Only the field is at the story text size (#418): the
/// buttons, and the panel the Text size button opens, are not. The field
/// is at most [maxInputHeight] tall and scrolls inside past it, and its
/// hint is one line, so the composer stays short on a phone (#424).
class Composer extends StatelessWidget {
  const Composer(
      {super.key,
      required this.input,
      required this.enabled,
      required this.onSend,
      required this.textPercent,
      this.maxInputHeight = double.infinity,
      this.textSizeButton});

  final TextEditingController input;
  final bool enabled;
  final VoidCallback onSend;
  final int textPercent;
  final double maxInputHeight;
  final Widget? textSizeButton;

  /// Enter and numpad Enter send; Shift+Enter falls through, so the
  /// platform adds a new line (#534). Enter on blank text, or while the
  /// field is disabled, does nothing, and adds no new line either. While an
  /// input method is composing, Enter falls through and confirms the text.
  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    final key = event.logicalKey;
    if (key != LogicalKeyboardKey.enter &&
        key != LogicalKeyboardKey.numpadEnter) {
      return KeyEventResult.ignored;
    }
    if (event is KeyUpEvent ||
        HardwareKeyboard.instance.isShiftPressed ||
        input.value.composing.isValid) {
      return KeyEventResult.ignored;
    }
    if (event is KeyDownEvent && enabled && input.text.trim().isNotEmpty) {
      onSend();
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) => SafeArea(
      child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            if (textSizeButton case final button?) ...[
              button,
              const SizedBox(width: 8),
            ],
            Expanded(
                child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxInputHeight),
              child: StoryTextScale(
                percent: textPercent,
                child: Focus(
                  canRequestFocus: false,
                  skipTraversal: true,
                  onKeyEvent: _onKey,
                  // The keyboard shows Send in place of a new line (#534).
                  child: TextField(
                      controller: input,
                      enabled: enabled,
                      minLines: 1,
                      maxLines: 4,
                      keyboardType: TextInputType.multiline,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => onSend(),
                      decoration: const InputDecoration(
                          hintText: 'Describe an action or dialogue',
                          hintMaxLines: 1,
                          border: OutlineInputBorder())),
                ),
              ),
            )),
            const SizedBox(width: 8),
            IconButton.filled(
                onPressed: enabled ? onSend : null,
                tooltip: 'Send',
                icon: const Icon(Icons.send)),
          ])));
}
