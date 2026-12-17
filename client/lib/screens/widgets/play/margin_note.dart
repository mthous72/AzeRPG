import 'package:material_ui/material_ui.dart';

import '../../../theme/storybook_theme.dart';
import 'message_list.dart' show Spoken, StoryPassage;

/// A small note written in the margin of the story (#750): a roll's result,
/// a character's hit points or condition, how a relationship stands, or what
/// a turn changed. A parchment tag with a thin border and an icon, in the
/// body font; no art, only typography and theme colours.
///
/// It wraps at any text size, and is read by a screen reader as
/// "[speaker]: [text]" (#538). Without a [speaker] the text reads as it is.
class MarginNote extends StatelessWidget {
  const MarginNote(
    this.text, {
    super.key,
    required this.icon,
    this.speaker,
    this.indent = 0,
    this.italic = false,
  });

  final String text;
  final IconData icon;

  /// What a screen reader calls the note, such as "Check". The icon is left
  /// out of what it reads.
  final String? speaker;

  /// Space before the note, to sit it under an indented passage.
  final double indent;

  /// The text in italics, for a direction (#782).
  final bool italic;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final note = Container(
      padding: const EdgeInsets.symmetric(
        horizontal: StorybookSpacing.small,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHigh,
        borderRadius: const BorderRadius.all(StorybookRadii.small),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(child: Icon(icon, size: 16, color: colors.primary)),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              style: italic
                  ? theme.textTheme.bodySmall?.copyWith(
                      fontStyle: FontStyle.italic,
                    )
                  : theme.textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
    final placed = Padding(
      padding: EdgeInsets.only(left: indent, top: 4, bottom: 4),
      child: Align(
        alignment: Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: StoryPassage.maxWidth),
          child: note,
        ),
      ),
    );
    return switch (speaker) {
      final speaker? => Spoken(speaker, text, child: placed),
      null => placed,
    };
  }
}
