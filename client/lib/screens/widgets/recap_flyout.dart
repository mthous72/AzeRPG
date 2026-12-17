import 'package:material_ui/material_ui.dart';

import '../../services/conversation/conversation_controller.dart';
import '../../theme/storybook_theme.dart';

/// Opens the campaign recap and any recap notice in a fly-out (#419).
/// Disabled while there is neither. A dot marks a notice. Self-contained,
/// so the play screen can put it in any action row (#339).
class RecapButton extends StatelessWidget {
  const RecapButton({required this.controller, super.key});

  final ConversationController controller;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final notice = controller.recapNotice != null;
      final available = controller.recap.isNotEmpty || notice;
      // Reading the recap changes nothing, so it stays enabled while a
      // turn is played.
      return IconButton(
        key: const Key('open-recap'),
        tooltip: 'Recap',
        onPressed: available ? () => showRecap(context, controller) : null,
        icon: Badge(
          key: const Key('recap-notice-dot'),
          isLabelVisible: notice,
          child: const Icon(Icons.history_edu_outlined),
        ),
      );
    },
  );
}

/// Shows the recap in a bottom sheet that follows [controller].
Future<void> showRecap(
  BuildContext context,
  ConversationController controller,
) => showModalBottomSheet<void>(
  context: context,
  useSafeArea: true,
  builder: (context) => _RecapSheet(controller: controller),
);

/// The recap and its notice, under a heading with a close button. The body
/// scrolls; the sheet's look comes from the theme's `bottomSheetTheme`.
class _RecapSheet extends StatelessWidget {
  const _RecapSheet({required this.controller});

  final ConversationController controller;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final textTheme = Theme.of(context).textTheme;
      final notice = controller.recapNotice;
      final recap = controller.recap;
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              StorybookSpacing.page,
              StorybookSpacing.small,
              StorybookSpacing.small,
              StorybookSpacing.small,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text('The story so far', style: textTheme.titleLarge),
                ),
                IconButton(
                  key: const Key('close-recap'),
                  tooltip: 'Close',
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              key: const Key('recap-scroll'),
              padding: const EdgeInsets.fromLTRB(
                StorybookSpacing.page,
                0,
                StorybookSpacing.page,
                StorybookSpacing.page,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (notice != null) ...[
                    Row(
                      children: [
                        const Icon(Icons.info_outline, size: 18),
                        const SizedBox(width: StorybookSpacing.small),
                        Expanded(
                          child: Text(
                            notice,
                            key: const Key('recap-notice'),
                            style: textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: StorybookSpacing.medium),
                  ],
                  if (recap.isNotEmpty)
                    // The recap starts with its own label, such as
                    // "Offline recap" (#387).
                    Text(recap, key: const Key('recap'))
                  else if (notice == null)
                    // The button prevents this on open; it shows only
                    // if the recap is cleared while the sheet is open.
                    const Text('No recap yet.', key: Key('recap-empty')),
                ],
              ),
            ),
          ),
        ],
      );
    },
  );
}
