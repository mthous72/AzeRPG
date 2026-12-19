import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../services/speech/cloud_voice_provider.dart';
import '../../../theme/storybook_theme.dart';
import '../link_opener.dart';

/// Tells the player what a cloud voice sends and who is billed, before the
/// first request (#770). True only when the player chose **Use the provider**;
/// Cancel, Esc and a tap outside return false. The text is sent nowhere
/// until then.
Future<bool> showCloudVoiceConfirm(
  BuildContext context,
  CloudVoiceProvider provider, {
  LinkOpener openLink = openLinkExternally,
}) async {
  final chosen = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      key: const ValueKey('cloud-voice-confirm'),
      title: Text('Send narration to ${provider.displayName}?'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(provider.privacyText, key: const Key('cloud-privacy-text')),
            const SizedBox(height: StorybookSpacing.small),
            const Text(
              'Nothing is sent until you read a passage aloud. Choose '
              'Device again at any time to stop.',
            ),
            const SizedBox(height: StorybookSpacing.small),
            TextButton.icon(
              key: const Key('cloud-privacy-terms'),
              onPressed: () =>
                  unawaited(openLink(Uri.parse(provider.termsUrl))),
              icon: const Icon(Icons.open_in_new),
              label: Text('${provider.displayName} terms'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          key: const Key('cloud-privacy-cancel'),
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('cloud-privacy-use'),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text('Use ${provider.displayName}'),
        ),
      ],
    ),
  );
  return chosen ?? false;
}
