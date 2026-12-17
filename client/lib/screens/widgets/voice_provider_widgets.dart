// The Providers page's Voice providers group (#770): ElevenLabs, with the
// player's own key. The Gemini voice uses the Google AI Studio card's key.
import 'package:material_ui/material_ui.dart';

import '../../services/providers_controller.dart';
import '../../services/speech/cloud_voice_provider.dart';
import '../../theme/storybook_theme.dart';
import 'provider_key_controls.dart';

/// The Voice providers heading, its note and the ElevenLabs card. With
/// [onlyWithKey], only when its key is saved.
class VoiceProvidersSection extends StatelessWidget {
  const VoiceProvidersSection({
    super.key,
    required this.controller,
    required this.open,
    this.onlyWithKey = false,
  });

  final ProvidersController controller;
  final Future<void> Function(String url) open;
  final bool onlyWithKey;

  @override
  Widget build(BuildContext context) {
    const provider = CloudVoiceProvider.elevenlabs;
    if (onlyWithKey && !controller.hasKey(provider.keyProviderId)) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(
            top: StorybookSpacing.medium,
            bottom: StorybookSpacing.small,
          ),
          child: Text(
            'Voice providers',
            key: const Key('providers-voice'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        const Padding(
          padding: EdgeInsets.only(bottom: StorybookSpacing.small),
          child: Text(
            'Your own account; you pay it for what you read aloud. Gemini '
            'voices use your Google AI Studio key.',
            key: Key('providers-voice-note'),
          ),
        ),
        VoiceProviderTile(
          key: const ValueKey('provider-elevenlabs'),
          provider: provider,
          controller: controller,
          open: open,
        ),
      ],
    );
  }
}

/// One voice provider: a summary line, and its key when opened.
class VoiceProviderTile extends StatelessWidget {
  const VoiceProviderTile({
    super.key,
    required this.provider,
    required this.controller,
    required this.open,
  });

  final CloudVoiceProvider provider;
  final ProvidersController controller;
  final Future<void> Function(String url) open;

  String get _id => provider.keyProviderId;

  @override
  Widget build(BuildContext context) => Card(
    child: ExpansionTile(
      key: Key('provider-tile-$_id'),
      title: Text(provider.displayName),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Paid · voices for read-aloud'),
          const SizedBox(height: 4),
          KeyStatusBadge(status: controller.status(_id), providerId: _id),
        ],
      ),
      childrenPadding: const EdgeInsets.fromLTRB(
        StorybookSpacing.medium,
        0,
        StorybookSpacing.medium,
        StorybookSpacing.medium,
      ),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ProviderFact('Used for', 'reading narration aloud'),
        const ProviderFact(
          'Cost',
          'by the character; see your usage on its site',
        ),
        const SizedBox(height: StorybookSpacing.small),
        Wrap(
          spacing: StorybookSpacing.small,
          children: [
            FilledButton.tonalIcon(
              key: Key('provider-get-key-$_id'),
              onPressed: () => open(provider.keysUrl),
              icon: const Icon(Icons.open_in_new),
              label: const Text('Get a key'),
            ),
            TextButton.icon(
              key: Key('provider-website-$_id'),
              onPressed: () => open('https://elevenlabs.io'),
              icon: const Icon(Icons.open_in_new),
              label: const Text('Website'),
            ),
          ],
        ),
        ProviderKeyControls(
          id: _id,
          name: provider.displayName,
          controller: controller,
          onSave: (key) => controller.saveKeyFor(_id, key),
          onTest: null,
          showUseForStories: false,
          onRemove: () => controller.removeKeyFor(_id),
        ),
      ],
    ),
  );
}
