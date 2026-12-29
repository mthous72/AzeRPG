import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../story_text_size.dart';

/// The action field and Send button, with the Text size button first when
/// there is one. Only the field is at the story text size (#418): the
/// buttons, and the panel the Text size button opens, are not. The field
/// is at most [maxInputHeight] tall and scrolls inside past it, and its
/// hint is one line, so the composer stays short on a phone (#424).
///
/// It is a line written on the page (#749): an underline in place of the
/// app's boxed fields, and a quill for Send. Only this field: inputs on
/// other screens keep the theme's border.
class Composer extends StatelessWidget {
  const Composer({
    super.key,
    required this.input,
    required this.enabled,
    required this.onSend,
    required this.textPercent,
    this.maxInputHeight = double.infinity,
    this.textSizeButton,
    this.useButton,
    this.useTag,
    this.shopButton,
    this.gameMaster = false,
  });

  final TextEditingController input;
  final bool enabled;
  final VoidCallback onSend;
  final int textPercent;
  final double maxInputHeight;
  final Widget? textSizeButton;

  /// The button for what the player can use, and what they picked (#1317).
  final Widget? useButton;
  final Widget? useTag;

  /// The button that opens the shop (#1344).
  final Widget? shopButton;

  /// A game master story (#782): the field takes a direction, or nothing,
  /// and the button is Continue, enabled with the field empty.
  final bool gameMaster;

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
    if (event is KeyDownEvent &&
        enabled &&
        (gameMaster || input.text.trim().isNotEmpty)) {
      onSend();
    }
    return KeyEventResult.handled;
  }

  /// The ink line under the field: faint at rest, the primary colour while
  /// writing.
  static InputDecoration _line(ColorScheme colors, {bool gameMaster = false}) =>
      InputDecoration(
        hintText: gameMaster
            ? 'Direct the story, or leave empty to continue'
            : 'Describe an action or dialogue',
        hintMaxLines: 1,
        filled: false,
        border: UnderlineInputBorder(
          borderSide: BorderSide(color: colors.outlineVariant),
        ),
        enabledBorder: UnderlineInputBorder(
          borderSide: BorderSide(color: colors.outline),
        ),
        focusedBorder: UnderlineInputBorder(
          borderSide: BorderSide(color: colors.primary, width: 2),
        ),
        disabledBorder: UnderlineInputBorder(
          borderSide: BorderSide(color: colors.outlineVariant),
        ),
      );

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (useTag case final tag?) ...[tag, const SizedBox(height: 4)],
          _row(context),
        ],
      ),
    ),
  );

  Widget _row(BuildContext context) => Row(
    children: [
      if (textSizeButton case final button?) ...[
        button,
        const SizedBox(width: 8),
      ],
      if (useButton case final button?) ...[button, const SizedBox(width: 8)],
      if (shopButton case final button?) ...[button, const SizedBox(width: 8)],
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
                key: const Key('composer-input'),
                controller: input,
                enabled: enabled,
                minLines: 1,
                maxLines: 4,
                keyboardType: TextInputType.multiline,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => onSend(),
                decoration: _line(
                  Theme.of(context).colorScheme,
                  gameMaster: gameMaster,
                ),
              ),
            ),
          ),
        ),
      ),
      const SizedBox(width: 8),
      if (gameMaster)
        FilledButton.icon(
          key: const Key('continue-story'),
          onPressed: enabled ? onSend : null,
          icon: const Icon(Icons.history_edu),
          label: const Text('Continue'),
        )
      else
        IconButton.filled(
          onPressed: enabled ? onSend : null,
          tooltip: 'Send',
          // A quill: the action is written into the story.
          icon: const Icon(Icons.history_edu),
        ),
    ],
  );
}
