// The page of a paid provider (#508, #1057): Anthropic, OpenAI or xAI, with
// the player's own paid key.
import 'package:material_ui/material_ui.dart';

import '../../services/paid_providers.dart';
import '../../services/providers_controller.dart';
import '../../theme/storybook_theme.dart';
import 'provider_key_controls.dart';
import 'story_provider_widgets.dart';

/// A paid provider: its facts and key.
class PaidProviderDetail extends StatelessWidget {
  const PaidProviderDetail({
    super.key,
    required this.provider,
    required this.controller,
    required this.open,
  });

  final PaidProvider provider;
  final ProvidersController controller;
  final Future<void> Function(String url) open;

  String get _id => provider.id;

  @override
  Widget build(BuildContext context) {
    final defaultName = provider.suggested.first.name;
    return ProviderCard(
      header: [
        const Text('Paid · needs a card'),
        const SizedBox(height: 4),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            if (controller.isStoryProvider(_id))
              UsedForStoriesBadge(providerId: _id),
            KeyStatusBadge(status: controller.status(_id), providerId: _id),
          ],
        ),
      ],
      children: [
        ProviderFact('Story model', '$defaultName (${provider.defaultModel})'),
        if (!provider.provider.sendsTemperature)
          const ProviderFact('Temperature', 'not sent; the model uses its own'),
        const ProviderFact('Cost', 'tokens only; see your bill on its site'),
        const SizedBox(height: StorybookSpacing.small),
        Text(
          provider.notes,
          key: Key('provider-notes-$_id'),
          style: Theme.of(context).textTheme.bodySmall,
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
              onPressed: () => open(provider.website),
              icon: const Icon(Icons.open_in_new),
              label: const Text('Website'),
            ),
          ],
        ),
        ProviderKeyControls(
          id: _id,
          name: provider.name,
          controller: controller,
          onSave: (key) => controller.saveKeyFor(_id, key),
          onTest: () => controller.testPaid(provider),
          onRemove: () => controller.removeKeyFor(_id),
        ),
      ],
    );
  }
}
