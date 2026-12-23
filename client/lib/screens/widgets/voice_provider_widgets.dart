// The page of a voice provider (#770, #1057): ElevenLabs, with the player's
// own key.
import 'package:material_ui/material_ui.dart';

import '../../services/providers_controller.dart';
import '../../services/speech/cloud_voice_provider.dart';
import '../../theme/storybook_theme.dart';
import 'provider_key_controls.dart';

/// A voice provider: its key. The Gemini voice uses the Google AI Studio
/// key instead.
class VoiceProviderDetail extends StatelessWidget {
  const VoiceProviderDetail({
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
  Widget build(BuildContext context) => ProviderCard(
    header: [
      const Text('Paid · voices for read-aloud'),
      const Text('You pay it for what you read aloud.'),
      const SizedBox(height: 4),
      KeyStatusBadge(status: controller.status(_id), providerId: _id),
    ],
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
  );
}
