import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../services/provider_catalog.dart';
import '../services/providers_controller.dart';
import '../theme/open_book.dart';
import '../theme/storybook_theme.dart';
import 'provider_detail_page.dart';
import 'widgets/catalog_provider_detail.dart' show longDate;
import 'widgets/confirm_dialog.dart';
import 'widgets/custom_provider_widgets.dart';
import 'widgets/link_opener.dart';
import 'widgets/update_dialog.dart' show openOrCopy;
import 'widgets/messages.dart';
import 'widgets/provider_entries.dart';

/// **Add or remove providers** (#1057): a search, three filters and a tick
/// box for every provider. What is ticked shows under My providers.
class ManageProvidersPage extends StatefulWidget {
  const ManageProvidersPage({
    super.key,
    required this.controller,
    required this.openLink,
  });

  final ProvidersController controller;
  final LinkOpener openLink;

  @override
  State<ManageProvidersPage> createState() => _ManageProvidersPageState();
}

class _ManageProvidersPageState extends State<ManageProvidersPage> {
  String _search = '';
  bool _onlyNoCard = false;
  bool _onlyAlwaysFree = false;
  bool _onlyPaid = false;

  ProvidersController get _controller => widget.controller;

  bool _shown(ProviderEntry entry) {
    final provider = _controller.catalog?.provider(entry.id);
    return entry.name.toLowerCase().contains(_search.trim().toLowerCase()) &&
        (!_onlyNoCard || !entry.needsCard) &&
        (!_onlyAlwaysFree || provider?.tier.name == 'permanent') &&
        (!_onlyPaid || entry.paid);
  }

  Future<void> _set(ProviderEntry entry, bool added) async {
    if (added) return _controller.setAdded(entry.id, true);
    if (_controller.hasKey(entry.id)) {
      final remove = await confirm(
        context,
        dialogKey: const ValueKey('remove-listed-provider'),
        title: 'Remove ${entry.name}?',
        message:
            'Its key is deleted from this device. You can add the provider '
            'and paste a key again later.',
        confirmLabel: 'Remove',
        cancelLabel: 'Keep',
        confirmKey: const Key('providers-unlist-confirm'),
      );
      if (remove != true || !mounted) return;
    }
    if (!await _controller.removeFromList(entry.id) && mounted) {
      context.showMessage(
        _controller.message(entry.id) ?? '${entry.name} could not be removed',
      );
    }
  }

  Future<void> _addCustom() async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => CustomProviderDialog(controller: _controller),
    );
    if (saved == true && mounted) {
      context.showMessage('Custom provider saved');
    }
  }

  void _open(String id) => unawaited(
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProviderDetailPage(
          controller: _controller,
          providerId: id,
          openLink: widget.openLink,
        ),
      ),
    ),
  );

  Widget _row(ProviderEntry entry) {
    final id = entry.id;
    final story = _controller.isStoryProvider(id);
    // A story provider and the player's own stay listed.
    final fixed = story || entry.group == ProviderGroup.custom;
    return CheckboxListTile(
      key: Key('provider-check-$id'),
      controlAffinity: ListTileControlAffinity.leading,
      contentPadding: EdgeInsets.zero,
      value: _controller.isListed(id),
      onChanged: fixed ? null : (on) => unawaited(_set(entry, on!)),
      title: Text(entry.name),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            story ? '${entry.summary} · used for stories' : entry.summary,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          for (final warning in entry.warnings)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.warning_amber, size: 16),
                const SizedBox(width: 4),
                Flexible(child: Text(warning)),
              ],
            ),
        ],
      ),
      secondary: IconButton(
        key: Key('provider-info-$id'),
        tooltip: 'About ${entry.name}',
        icon: const Icon(Icons.info_outline),
        onPressed: () => _open(id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) {
      final textTheme = Theme.of(context).textTheme;
      final shown = providerEntries(_controller).where(_shown).toList();
      FilterChip chip(
        String key,
        String label,
        bool selected,
        ValueChanged<bool> onSelected,
      ) => FilterChip(
        key: Key(key),
        label: Text(label),
        selected: selected,
        onSelected: (on) => setState(() => onSelected(on)),
      );
      return OpenBook.pages(
        title: 'All providers',
        left: [
          TextField(
            key: const Key('providers-search'),
            decoration: const InputDecoration(
              labelText: 'Search',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (text) => setState(() => _search = text),
          ),
          const SizedBox(height: StorybookSpacing.small),
          Wrap(
            spacing: StorybookSpacing.small,
            runSpacing: StorybookSpacing.small,
            children: [
              chip(
                'providers-filter-no-card',
                'No card needed',
                _onlyNoCard,
                (on) => _onlyNoCard = on,
              ),
              chip(
                'providers-filter-always-free',
                'Always free',
                _onlyAlwaysFree,
                (on) => _onlyAlwaysFree = on,
              ),
              chip(
                'providers-filter-paid',
                'Paid',
                _onlyPaid,
                (on) => _onlyPaid = on,
              ),
            ],
          ),
          const SizedBox(height: StorybookSpacing.medium),
        ],
        right: [
          if (shown.isEmpty)
            const Text('No provider matches.', key: Key('providers-none')),
          for (final group in ProviderGroup.values) ...[
            if (shown.any((entry) => entry.group == group) ||
                (group == ProviderGroup.custom &&
                    _controller.supportsCustom &&
                    _search.trim().isEmpty)) ...[
              Padding(
                padding: const EdgeInsets.only(
                  top: StorybookSpacing.medium,
                  bottom: StorybookSpacing.small,
                ),
                child: Text(
                  group.heading,
                  key: Key('providers-group-${group.name}'),
                  style: textTheme.titleMedium,
                ),
              ),
              for (final entry in shown)
                if (entry.group == group) _row(entry),
              if (group == ProviderGroup.custom) ...[
                const Text(
                  'A server that speaks the OpenAI chat API, such as Ollama '
                  'or LM Studio on this computer, or a provider not in the '
                  'list yet.',
                ),
                const SizedBox(height: StorybookSpacing.small),
                FilledButton.tonalIcon(
                  key: const Key('providers-add-custom'),
                  onPressed: _addCustom,
                  icon: const Icon(Icons.add),
                  label: const Text('Add a custom server'),
                ),
              ],
            ],
          ],
          const SizedBox(height: StorybookSpacing.page),
          if (_controller.catalog case final catalog?)
            CatalogSource(catalog: catalog, openLink: widget.openLink),
        ],
      );
    },
  );
}

/// The catalog's date and attribution, as CC BY 4.0 asks.
class CatalogSource extends StatelessWidget {
  const CatalogSource({
    super.key,
    required this.catalog,
    required this.openLink,
  });

  final ProviderCatalog catalog;
  final LinkOpener openLink;

  @override
  Widget build(BuildContext context) {
    final small = Theme.of(context).textTheme.bodySmall;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Provider list last checked ${longDate(catalog.verified)}.',
          key: const Key('providers-verified'),
        ),
        const SizedBox(height: StorybookSpacing.small),
        Text(
          'From ${catalog.attribution}.',
          key: const Key('providers-attribution'),
        ),
        if (catalog.changes.isNotEmpty) Text(catalog.changes, style: small),
        Wrap(
          spacing: StorybookSpacing.small,
          children: [
            if (catalog.sourceUrl.isNotEmpty)
              TextButton.icon(
                key: const Key('providers-source'),
                onPressed: () =>
                    openOrCopy(context, openLink, catalog.sourceUrl),
                icon: const Icon(Icons.open_in_new),
                label: const Text('Source'),
              ),
            if (catalog.licenseUrl.isNotEmpty)
              TextButton.icon(
                key: const Key('providers-license'),
                onPressed: () =>
                    openOrCopy(context, openLink, catalog.licenseUrl),
                icon: const Icon(Icons.open_in_new),
                label: const Text('License'),
              ),
          ],
        ),
      ],
    );
  }
}
