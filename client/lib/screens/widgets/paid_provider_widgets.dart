// The Providers page's Paid providers group (#508): Anthropic, OpenAI and
// xAI, each with the player's own paid key.
import 'package:material_ui/material_ui.dart';

import '../../services/paid_providers.dart';
import '../../services/providers_controller.dart';
import '../../theme/storybook_theme.dart';
import 'provider_key_controls.dart';
import 'story_provider_widgets.dart';

/// The Paid providers heading, its note and one card per paid provider.
/// With [onlyWithKey], only the cards with a saved key.
class PaidProvidersSection extends StatelessWidget {
  const PaidProvidersSection({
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
    final shown = [
      for (final provider in controller.paidProviders)
        if (!onlyWithKey || controller.hasKey(provider.id)) provider,
    ];
    if (shown.isEmpty) return const SizedBox.shrink();
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(
            top: StorybookSpacing.medium,
            bottom: StorybookSpacing.small,
          ),
          child: Text(
            'Paid providers',
            key: const Key('providers-paid'),
            style: textTheme.titleMedium,
          ),
        ),
        const Padding(
          padding: EdgeInsets.only(bottom: StorybookSpacing.small),
          child: Text(
            'Your own account with the provider. You pay it for what you '
            'use; AzeRPG shows the tokens each session used.',
            key: Key('providers-paid-note'),
          ),
        ),
        for (final provider in shown)
          PaidProviderTile(
            key: ValueKey('provider-${provider.id}'),
            provider: provider,
            controller: controller,
            open: open,
          ),
      ],
    );
  }
}

/// One paid provider: a summary line, and its facts and key when opened.
class PaidProviderTile extends StatelessWidget {
  const PaidProviderTile({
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
    return Card(
      child: ExpansionTile(
        key: Key('provider-tile-$_id'),
        title: Text(provider.name),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
        ),
        childrenPadding: const EdgeInsets.fromLTRB(
          StorybookSpacing.medium,
          0,
          StorybookSpacing.medium,
          StorybookSpacing.medium,
        ),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProviderFact(
            'Story model',
            '$defaultName (${provider.defaultModel})',
          ),
          if (!provider.provider.sendsTemperature)
            const ProviderFact(
              'Temperature',
              'not sent; the model uses its own',
            ),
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
      ),
    );
  }
}
