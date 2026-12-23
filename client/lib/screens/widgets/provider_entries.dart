// The providers of every kind as one list (#1057): what My providers and
// Add or remove providers show a line for.
import 'package:material_ui/material_ui.dart';

import '../../services/custom_providers.dart';
import '../../services/provider_catalog.dart';
import '../../services/providers_controller.dart';
import '../../services/settings/my_providers_store.dart';
import '../../services/speech/cloud_voice_provider.dart';
import 'provider_key_controls.dart';

/// The groups of Add or remove providers, in the order it shows them.
enum ProviderGroup {
  suggested('Suggested (free, no card)'),
  custom('Your own servers'),
  free('Free, no card'),
  paid('Paid and voice'),
  freeWithCard('Free, card needed'),
  trial('One-time trials');

  const ProviderGroup(this.heading);

  final String heading;
}

/// A catalog flag a player should see before adding the provider.
const _warnings = {
  'logs-prompts': 'Logs your prompts',
  'models-unconfirmed': 'Free models not confirmed',
};

/// One provider as a list shows it.
class ProviderEntry {
  const ProviderEntry({
    required this.id,
    required this.name,
    required this.group,
    required this.summary,
    this.needsCard = false,
    this.paid = false,
    this.warnings = const [],
  });

  final String id;
  final String name;
  final ProviderGroup group;
  final String summary;
  final bool needsCard;
  final bool paid;
  final List<String> warnings;
}

/// Every provider the app offers: the suggested ones first, in their own
/// order, then the rest by name.
List<ProviderEntry> providerEntries(ProvidersController controller) {
  ProviderEntry free(CatalogProvider provider) => ProviderEntry(
    id: provider.id,
    name: provider.name,
    group: recommendedProviderIds.contains(provider.id)
        ? ProviderGroup.suggested
        : provider.tier == ProviderTier.trial
        ? ProviderGroup.trial
        : provider.needsCard
        ? ProviderGroup.freeWithCard
        : ProviderGroup.free,
    summary: [
      provider.tier == ProviderTier.trial ? 'One-time trial' : 'Free',
      provider.needsCard ? 'card needed' : 'no card',
      if (provider.needsPhone) 'phone needed',
    ].join(' · '),
    needsCard: provider.needsCard,
    warnings: [for (final flag in provider.flags) ?_warnings[flag]],
  );

  final entries = [
    for (final provider in controller.catalog?.providers ?? const [])
      free(provider),
    for (final provider in controller.paidProviders)
      ProviderEntry(
        id: provider.id,
        name: provider.name,
        group: ProviderGroup.paid,
        summary: 'Paid · needs a card',
        needsCard: true,
        paid: true,
      ),
    if (controller.supportsPaid)
      ProviderEntry(
        id: CloudVoiceProvider.elevenlabs.keyProviderId,
        name: CloudVoiceProvider.elevenlabs.displayName,
        group: ProviderGroup.paid,
        summary: 'Paid · voices for read-aloud',
        needsCard: true,
        paid: true,
      ),
    if (controller.supportsCustom)
      for (final CustomProvider provider in controller.customProviders)
        ProviderEntry(
          id: provider.id,
          name: provider.name,
          group: ProviderGroup.custom,
          summary: provider.baseUrl,
          warnings: [
            if (CustomProviderUrl.check(provider.baseUrl).warning != null)
              'Unencrypted http',
          ],
        ),
  ];
  int rank(ProviderEntry entry) {
    final index = recommendedProviderIds.indexOf(entry.id);
    return index < 0 ? recommendedProviderIds.length : index;
  }

  return entries..sort((a, b) {
    final byRank = rank(a).compareTo(rank(b));
    return byRank != 0
        ? byRank
        : a.name.toLowerCase().compareTo(b.name.toLowerCase());
  });
}

/// A line of My providers: the name, where its key stands, and a mark on
/// the one used for stories.
class ProviderRow extends StatelessWidget {
  const ProviderRow({
    super.key,
    required this.entry,
    required this.controller,
    required this.onTap,
  });

  final ProviderEntry entry;
  final ProvidersController controller;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final id = entry.id;
    final noKeyNeeded = controller.customProviders.any(
      (provider) => provider.id == id && !provider.needsKey,
    );
    return Card(
      child: ListTile(
        key: Key('provider-tile-$id'),
        title: Row(
          children: [
            if (controller.isStoryProvider(id)) ...[
              Icon(
                Icons.auto_stories,
                key: Key('provider-story-$id'),
                size: 18,
                semanticLabel: 'Used for stories',
              ),
              const SizedBox(width: 6),
            ],
            Expanded(child: Text(entry.name)),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (noKeyNeeded && !controller.hasKey(id))
              const ProviderBadge('No key needed')
            else
              KeyStatusBadge(status: controller.status(id), providerId: id),
            const Icon(Icons.chevron_right),
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}
