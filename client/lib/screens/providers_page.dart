import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

import '../services/campaign_prompt_settings.dart';
import '../services/model_router.dart';
import '../services/openrouter_model_catalog.dart';
import '../services/providers_controller.dart';
import '../theme/open_book.dart';
import '../theme/storybook_theme.dart';
import 'default_models_page.dart';
import 'manage_providers_page.dart';
import 'provider_detail_page.dart';
import 'widgets/cost_notices.dart';
import 'widgets/link_opener.dart';
import 'widgets/messages.dart';
import 'widgets/provider_entries.dart';

export '../services/rate_limits.dart' show plainWording;
export '../services/settings/my_providers_store.dart'
    show recommendedProviderIds;
export 'widgets/catalog_provider_detail.dart'
    show flagWarning, openRouterKeysUrl, signUpBadges;
export 'widgets/link_opener.dart';

/// The one place for providers and keys, in simple and advanced mode
/// (#445, #449). It lists only **My providers** (#1057), a line each; a
/// provider's key, facts and sign-up link are on its own page, and every
/// other provider is added from **Add or remove providers**. The only time
/// a player leaves the app is to sign up.
class ProvidersPage extends StatefulWidget {
  const ProvidersPage({
    super.key,
    required this.controller,
    this.openLink = openLinkExternally,
    this.onContinue,
    this.advanced = false,
    this.router,
    this.openRouterModels,
  });

  final ProvidersController controller;

  /// Opens sign-up pages. Tests pass a fake.
  final LinkOpener openLink;

  /// Makes the page the step before the first campaign (#434, #449):
  /// titled "Connect a provider", with Continue, which is enabled once the
  /// provider used for stories can play.
  final VoidCallback? onContinue;

  /// Advanced features are on: the help says where a campaign's own
  /// provider is chosen (#446).
  final bool advanced;

  /// Offers the providers and models for Default models (#510). Null, as in
  /// an offline build, hides the Story model row.
  final ModelRouter? router;

  /// OpenRouter's model list, for Default models' OpenRouter model.
  final OpenRouterModelCatalog? openRouterModels;

  @override
  State<ProvidersPage> createState() => _ProvidersPageState();
}

class _ProvidersPageState extends State<ProvidersPage> {
  bool _loaded = false;

  ProvidersController get _controller => widget.controller;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onChanged);
    unawaited(_load());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(showProviderCostNotice(context));
    });
  }

  Future<void> _load() async {
    await _controller.load();
    if (mounted) setState(() => _loaded = true);
  }

  @override
  void dispose() {
    _controller.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  void _push(Widget page) => unawaited(
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page)),
  );

  void _openProvider(String id) => _push(
    ProviderDetailPage(
      controller: _controller,
      providerId: id,
      openLink: widget.openLink,
    ),
  );

  Future<void> _help() => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      key: const Key('providers-help-dialog'),
      title: const Text('About providers'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'AzeRPG tells your story with an AI model from a provider. A '
              'key is a password a provider gives you for its AI. Get one '
              'with Get a key, then paste it here. Keys stay on this device '
              'in secure storage, and each key is sent only to its own '
              'provider.',
            ),
            if (kIsWeb) ...[
              const SizedBox(height: StorybookSpacing.small),
              const Text(
                'Browser storage provides weaker protection than Android '
                'Keystore or native credential vaults.',
              ),
            ],
            if (widget.advanced) ...[
              const SizedBox(height: StorybookSpacing.small),
              const Text(
                'Use for stories sets the story-turns default model. Default '
                'models sets them all. A campaign keeps the models it was '
                'made with; its Model button changes them, and it says when '
                'they differ from your defaults.',
                key: Key('providers-play-note'),
              ),
            ],
            const SizedBox(height: StorybookSpacing.small),
            const Text(
              'Free tiers change, and some providers may use your prompts to '
              'train their models. Read the provider\'s page before you sign '
              'up.',
              key: Key('providers-change-note'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final keyStep = widget.onContinue != null;
    final title = keyStep ? 'Connect a provider' : 'Providers';
    if (!_loaded || _controller.catalog == null) {
      return OpenBook.pages(
        title: title,
        left: [
          if (_loaded)
            ErrorText(_controller.loadError ?? 'No providers')
          else
            const Center(child: CircularProgressIndicator()),
        ],
      );
    }
    final textTheme = Theme.of(context).textTheme;
    final entries = providerEntries(_controller);
    final mine = [
      for (final entry in entries)
        if (_controller.isListed(entry.id)) entry,
    ];
    final anyKey = entries.any((entry) => _controller.hasKey(entry.id));
    final router = widget.router;

    return OpenBook.pages(
      title: title,
      left: [
        if (!anyKey)
          Padding(
            padding: const EdgeInsets.only(bottom: StorybookSpacing.small),
            child: Text(
              keyStep
                  ? 'Pick a provider, get a key from its site, paste it '
                        'here. Google AI Studio has a free tier. If your '
                        'Google project has billing on, turns are charged.'
                  : 'Tap a provider to add its key.',
              key: const Key('providers-where-keys'),
            ),
          ),
        if (keyStep) ...[
          _ContinueButton(
            controller: _controller,
            onContinue: widget.onContinue!,
          ),
          const SizedBox(height: StorybookSpacing.medium),
        ],
        if (_controller.storyError case final error?) ErrorText(error),
        if (_controller.loadError case final error?) ErrorText(error),
        // Not in the key step, which stays one task.
        if (router != null && _controller.supportsStoryChoice && !keyStep)
          Card(
            child: ListTile(
              key: const Key('providers-story-model'),
              leading: const Icon(Icons.auto_stories_outlined),
              title: const Text('Story model'),
              subtitle: Text(
                _storyModel(_controller),
                key: const Key('providers-story-model-value'),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _push(
                DefaultModelsPage(
                  controller: _controller,
                  router: router,
                  openRouterModels: widget.openRouterModels,
                  advanced: widget.advanced,
                ),
              ),
            ),
          ),
      ],
      right: [
        Row(
          children: [
            Expanded(
              child: Text(
                'My providers',
                key: const Key('providers-mine'),
                style: textTheme.titleMedium,
              ),
            ),
            IconButton(
              key: const Key('providers-help'),
              tooltip: 'About providers and keys',
              icon: const Icon(Icons.help_outline),
              onPressed: _help,
            ),
          ],
        ),
        for (final entry in mine)
          ProviderRow(
            key: ValueKey('provider-${entry.id}'),
            entry: entry,
            controller: _controller,
            onTap: () => _openProvider(entry.id),
          ),
        const SizedBox(height: StorybookSpacing.small),
        FilledButton.tonalIcon(
          key: const Key('providers-manage'),
          onPressed: () => _push(
            ManageProvidersPage(
              controller: _controller,
              openLink: widget.openLink,
            ),
          ),
          icon: const Icon(Icons.playlist_add),
          label: Text(keyStep ? 'More providers' : 'Add or remove providers'),
        ),
      ],
    );
  }

  /// The provider and model new campaigns tell their story with.
  static String _storyModel(ProvidersController controller) {
    final name = controller.providerNameOf(controller.storyProvider);
    final CampaignModelSettings? models = controller.defaultModels;
    return '$name · ${models?.model ?? 'its default model'}';
  }
}

/// Continue on the step before the first campaign: enabled once the
/// provider used for stories can play (#449).
class _ContinueButton extends StatelessWidget {
  const _ContinueButton({required this.controller, required this.onContinue});

  final ProvidersController controller;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final ready = controller.storyProviderReady;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FilledButton.icon(
          key: const Key('providers-continue'),
          onPressed: ready ? onContinue : null,
          icon: const Icon(Icons.arrow_forward),
          label: const Text('Continue'),
        ),
        const SizedBox(height: 4),
        Text(
          ready
              ? 'Your story will use '
                    '${controller.providerNameOf(controller.storyProvider)}.'
              : 'Save a key for a provider to continue.',
          key: const Key('providers-continue-note'),
        ),
        if (ready)
          if (controller.storyCostNote case final cost?)
            Text(cost, key: const Key('providers-continue-cost')),
      ],
    );
  }
}
