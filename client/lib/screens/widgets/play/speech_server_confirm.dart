import 'package:material_ui/material_ui.dart';

import '../../../services/speech/speech_server_profile.dart';
import '../../../theme/storybook_theme.dart';

/// What the speech server confirmation says about where text goes (#815).
/// The app cannot know who runs an address or whether it keeps the text, so
/// it never says the text stays local, not even for `localhost`.
String speechServerPrivacyText(SpeechServerProfile profile) {
  final address = profile.address;
  final buffer = StringBuffer(
    'The text of each passage you read aloud, and the Try it sentence, is '
    'sent to ${address.speechUri} to be turned into speech. This app cannot '
    'tell who runs that server or whether it keeps what it is sent.',
  );
  if (address.isPlainHttpRemote) {
    buffer.write(
      ' The address uses plain http, so the text and any key cross the '
      'network unencrypted.',
    );
  }
  buffer.write(' Your story provider key is never sent there.');
  return buffer.toString();
}

/// Tells the player which address receives the narration, before the first
/// request (#815). True only when the player chose **Use this server**.
/// Asked once for each address: another address asks again.
Future<bool> showSpeechServerConfirm(
  BuildContext context,
  SpeechServerProfile profile,
) async {
  final chosen = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      key: const ValueKey('speech-server-confirm'),
      title: const Text('Send narration to this speech server?'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SelectableText(
              '${profile.address.speechUri}',
              key: const Key('speech-server-confirm-address'),
            ),
            const SizedBox(height: StorybookSpacing.small),
            Text(
              speechServerPrivacyText(profile),
              key: const Key('speech-server-confirm-text'),
            ),
            const SizedBox(height: StorybookSpacing.small),
            const Text(
              'Nothing is sent until you read a passage aloud or press Try '
              'it. Choose Device again at any time to stop.',
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          key: const Key('speech-server-confirm-cancel'),
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('speech-server-confirm-use'),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Use this server'),
        ),
      ],
    ),
  );
  return chosen ?? false;
}
