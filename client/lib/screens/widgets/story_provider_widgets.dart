import 'package:material_ui/material_ui.dart';

import '../../services/providers_controller.dart';
import 'messages.dart';

/// The mark on the provider that tells new campaigns' stories (#449).
class UsedForStoriesBadge extends StatelessWidget {
  const UsedForStoriesBadge({super.key, required this.providerId});

  final String providerId;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Chip(
      key: Key('provider-story-$providerId'),
      avatar: Icon(Icons.auto_stories, size: 16, color: scheme.onPrimary),
      label: const Text('Used for stories'),
      labelStyle: TextStyle(color: scheme.onPrimary),
      backgroundColor: scheme.primary,
      visualDensity: VisualDensity.compact,
    );
  }
}

/// "Use for stories" on a provider's card: one provider at a time tells new
/// campaigns' stories (#449). Enabled once the provider can play; on the
/// provider already used, a short note instead.
class UseForStoriesButton extends StatelessWidget {
  const UseForStoriesButton({
    super.key,
    required this.controller,
    required this.providerId,
    required this.providerName,
  });

  final ProvidersController controller;
  final String providerId;
  final String providerName;

  Future<void> _use(BuildContext context) async {
    if (await controller.useForStories(providerId) && context.mounted) {
      context.showMessage(
        'New campaigns now tell their story with '
        '$providerName',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!controller.supportsStoryChoice) return const SizedBox.shrink();
    if (controller.isStoryProvider(providerId)) {
      return Text(
        'New campaigns tell their story with $providerName.',
        key: Key('provider-story-note-$providerId'),
      );
    }
    final ready = controller.canPlay(providerId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FilledButton.icon(
          key: Key('provider-use-$providerId'),
          onPressed: ready ? () => _use(context) : null,
          icon: const Icon(Icons.auto_stories_outlined),
          label: const Text('Use for stories'),
        ),
        if (!ready)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'Save a key first.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
      ],
    );
  }
}
