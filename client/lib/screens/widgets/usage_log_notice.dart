// The home-screen notice that the usage log is on (#967). It shows at every
// launch while the log is on, with the way to turn it off right there.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/usage/usage_log.dart';
import '../../theme/storybook_theme.dart';

/// Says that AzeRPG records which screens and controls are used, never what
/// is typed or read, on this device only, to make the app simpler. **Turn
/// off** stops it at once; **Keep on** hides the notice until the next
/// launch.
class UsageLogNotice extends StatelessWidget {
  const UsageLogNotice({required this.log, this.onTurnOffFailed, super.key});

  final UsageLogStore log;

  /// Called when the choice could not be saved; it still applies until the
  /// app closes.
  final VoidCallback? onTurnOffFailed;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: log,
    builder: (context, _) {
      if (!log.noticeShown) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.all(StorybookSpacing.small),
        // Floats over the home, so its text stops growing past 1.3 times: at
        // the largest text size it would cover the menu until answered.
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.3,
          child: Semantics(
            container: true,
            liveRegion: true,
            child: Card(
              key: const Key('usage-log-notice'),
              elevation: 6,
              child: Padding(
                padding: const EdgeInsets.all(StorybookSpacing.small),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Usage tracking is on. It records which screens and '
                      'buttons you use, never what you type or read, and stays '
                      'on this device.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: StorybookSpacing.small),
                    Wrap(
                      spacing: StorybookSpacing.small,
                      children: [
                        FilledButton(
                          key: const Key('usage-log-off'),
                          onPressed: () => unawaited(
                            log.setEnabled(false).catchError((Object _) {
                              onTurnOffFailed?.call();
                            }),
                          ),
                          child: const Text('Turn off'),
                        ),
                        TextButton(
                          key: const Key('usage-log-keep'),
                          onPressed: log.dismissNotice,
                          child: const Text('Keep on'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

/// The settings section for the usage log: the switch, the common paths and
/// delete.
class UsageLogSettings extends StatelessWidget {
  const UsageLogSettings({
    required this.log,
    required this.onOpenPaths,
    required this.onDelete,
    required this.onChanged,
    super.key,
  });

  final UsageLogStore log;
  final VoidCallback onOpenPaths;
  final VoidCallback onDelete;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Usage log', style: Theme.of(context).textTheme.titleMedium),
      SwitchListTile(
        key: const Key('usage-log-switch'),
        value: log.enabled,
        onChanged: onChanged,
        title: const Text('Record which screens and buttons I use'),
        subtitle: const Text(
          'Never what you type or read. Stays on this device and is not in '
          'backups.',
        ),
      ),
      Wrap(
        spacing: StorybookSpacing.small,
        children: [
          OutlinedButton(
            key: const Key('usage-log-paths'),
            onPressed: onOpenPaths,
            child: const Text('Show most common paths'),
          ),
          OutlinedButton(
            key: const Key('usage-log-delete'),
            onPressed: onDelete,
            child: const Text('Delete the log'),
          ),
        ],
      ),
    ],
  );
}

/// Copies [text] to the clipboard.
Future<void> copyUsageText(String text) =>
    Clipboard.setData(ClipboardData(text: text));
