import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:material_ui/material_ui.dart';

import '../../services/custom_providers.dart';
import '../../services/providers_controller.dart';
import '../../theme/storybook_theme.dart';
import 'messages.dart';
import 'server_models_dialog.dart';
import 'story_provider_widgets.dart';
import 'confirm_dialog.dart';

/// The custom providers on the Providers page (#447): a heading, the "Add a
/// custom provider" button and one tile per provider.
class CustomProvidersSection extends StatelessWidget {
  const CustomProvidersSection({super.key, required this.controller});

  final ProvidersController controller;

  Future<void> _add(BuildContext context) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => CustomProviderDialog(controller: controller),
    );
    if (saved == true && context.mounted) {
      context.showMessage('Custom provider saved');
    }
  }

  @override
  Widget build(BuildContext context) {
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
            'Your own providers',
            key: const Key('providers-custom-heading'),
            style: textTheme.titleMedium,
          ),
        ),
        const Text(
          'Add a server that speaks the OpenAI chat API, such as Ollama or '
          'LM Studio on this computer, or a provider not in the list yet.',
        ),
        const SizedBox(height: StorybookSpacing.small),
        FilledButton.tonalIcon(
          key: const Key('providers-add-custom'),
          onPressed: () => _add(context),
          icon: const Icon(Icons.add),
          label: const Text('Add a custom provider'),
        ),
        const SizedBox(height: StorybookSpacing.small),
        for (final provider in controller.customProviders)
          CustomProviderTile(
            key: ValueKey('custom-${provider.id}'),
            provider: provider,
            controller: controller,
          ),
      ],
    );
  }
}

/// One custom provider: its address, models and key, with Test, Edit and
/// Remove.
class CustomProviderTile extends StatelessWidget {
  const CustomProviderTile({
    super.key,
    required this.provider,
    required this.controller,
  });

  final CustomProvider provider;
  final ProvidersController controller;

  String get _id => provider.id;

  Future<void> _edit(BuildContext context) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) =>
          CustomProviderDialog(controller: controller, existing: provider),
    );
    if (saved == true && context.mounted) {
      context.showMessage('${provider.name} saved');
    }
  }

  Future<void> _test(BuildContext context) async {
    if (await controller.testCustom(provider) && context.mounted) {
      context.showMessage(
        provider.needsKey
            ? '${provider.name} accepted the key'
            : '${provider.name} answered',
      );
    }
  }

  Future<void> _remove(BuildContext context) async {
    final remove = await confirm(
      context,
      dialogKey: const ValueKey('remove-custom-provider'),
      title: 'Remove ${provider.name}?',
      message:
          'Its address, models and key are deleted from '
          'this device. Campaigns that use it will ask you to choose '
          'another provider before their next turn.',
      confirmLabel: 'Remove',
      cancelLabel: 'Keep',
      confirmKey: const Key('custom-remove-confirm'),
    );
    if (remove != true || !context.mounted) return;
    if (await controller.removeCustom(provider) && context.mounted) {
      context.showMessage('${provider.name} removed from this device');
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = controller.status(_id);
    final testing = status == ProviderKeyStatus.testing;
    final warning = CustomProviderUrl.check(provider.baseUrl).warning;
    final (statusLabel, statusIcon) = switch (status) {
      ProviderKeyStatus.none when !provider.needsKey => (
        'No key needed',
        Icons.lock_open_outlined,
      ),
      ProviderKeyStatus.none => ('No key', Icons.key_off_outlined),
      ProviderKeyStatus.saved => ('Key saved', Icons.key_outlined),
      ProviderKeyStatus.testing => ('Testing', Icons.hourglass_top),
      ProviderKeyStatus.ready => (
        provider.needsKey ? 'Key tested OK' : 'Server answered',
        Icons.check_circle_outline,
      ),
      ProviderKeyStatus.rejected => ('Key rejected', Icons.error_outline),
      ProviderKeyStatus.untested => ('Not tested', Icons.help_outline),
    };
    return Card(
      child: ExpansionTile(
        key: Key('custom-tile-$_id'),
        title: Text(provider.name),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              provider.baseUrl,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                if (controller.isStoryProvider(_id))
                  UsedForStoriesBadge(providerId: _id),
                Chip(
                  key: Key('custom-status-$_id'),
                  avatar: Icon(statusIcon, size: 16),
                  label: Text(statusLabel),
                  visualDensity: VisualDensity.compact,
                ),
                if (warning != null)
                  const Chip(
                    avatar: Icon(Icons.warning_amber, size: 16),
                    label: Text('Unencrypted http'),
                    visualDensity: VisualDensity.compact,
                  ),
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
          Text(
            'Models: ${provider.models.join(', ')}',
            key: Key('custom-models-$_id'),
          ),
          if (warning != null) ...[
            const SizedBox(height: StorybookSpacing.small),
            Text(warning, key: Key('custom-warning-$_id')),
          ],
          const SizedBox(height: StorybookSpacing.small),
          Wrap(
            spacing: StorybookSpacing.small,
            runSpacing: StorybookSpacing.small,
            children: [
              OutlinedButton(
                key: Key('custom-test-$_id'),
                onPressed: testing ? null : () => _test(context),
                child: testing
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(provider.needsKey ? 'Test key' : 'Test connection'),
              ),
              OutlinedButton(
                key: Key('custom-edit-$_id'),
                onPressed: testing ? null : () => _edit(context),
                child: const Text('Edit'),
              ),
              TextButton(
                key: Key('custom-remove-$_id'),
                onPressed: testing ? null : () => _remove(context),
                child: const Text('Remove'),
              ),
            ],
          ),
          if (controller.message(_id) case final error?)
            Padding(
              padding: const EdgeInsets.only(top: StorybookSpacing.small),
              child: ErrorText(error),
            ),
          const SizedBox(height: StorybookSpacing.small),
          UseForStoriesButton(
            controller: controller,
            providerId: _id,
            providerName: provider.name,
          ),
        ],
      ),
    );
  }
}

/// Adds a custom provider, or edits [existing]. Pops true when saved.
class CustomProviderDialog extends StatefulWidget {
  const CustomProviderDialog({
    super.key,
    required this.controller,
    this.existing,
  });

  final ProvidersController controller;
  final CustomProvider? existing;

  @override
  State<CustomProviderDialog> createState() => _CustomProviderDialogState();
}

class _CustomProviderDialogState extends State<CustomProviderDialog> {
  late final _name = TextEditingController(text: widget.existing?.name);
  late final _url = TextEditingController(text: widget.existing?.baseUrl);
  final _key = TextEditingController();
  late final _models = TextEditingController(
    text: widget.existing?.models.join('\n'),
  );
  late bool _needsKey = widget.existing?.needsKey ?? false;
  bool _obscureKey = true;
  bool _busy = false;
  String? _error;
  String? _fetched;

  bool get _editing => widget.existing != null;

  bool get _hasSavedKey =>
      _editing && widget.controller.hasKey(widget.existing!.id);

  @override
  void initState() {
    super.initState();
    _url.addListener(_changed);
  }

  @override
  void dispose() {
    _url.removeListener(_changed);
    _name.dispose();
    _url.dispose();
    _key.dispose();
    _models.dispose();
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  Future<void> _fetchModels() async {
    setState(() {
      _busy = true;
      _fetched = null;
      _error = null;
    });
    final result = await widget.controller.fetchCustomModels(
      id: widget.existing?.id,
      name: _name.text,
      baseUrl: _url.text,
      needsKey: _needsKey,
      key: _key.text,
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = result.error;
    });
    // An empty list comes back as an error, so models is never empty here.
    if (result.error != null) return;
    final chosen = await showDialog<List<String>>(
      context: context,
      builder: (_) => ServerModelsDialog(
        serverModels: result.models,
        current: parseModelIds(_models.text),
      ),
    );
    if (!mounted || chosen == null) return;
    setState(() {
      _models.text = chosen.join('\n');
      _fetched =
          'Chose ${chosen.length} of ${result.models.length} '
          '${result.models.length == 1 ? 'model' : 'models'} from the '
          'server. The first is the default.';
    });
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final error = await widget.controller.saveCustom(
      id: widget.existing?.id,
      name: _name.text,
      baseUrl: _url.text,
      needsKey: _needsKey,
      key: _key.text,
      models: _models.text,
    );
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _busy = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final url = CustomProviderUrl.check(_url.text);
    final host = Uri.tryParse(_url.text.trim())?.host ?? '';
    final androidLocalhost =
        !kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android &&
        url.error == null &&
        CustomProviderUrl.isThisDevice(host);
    return AlertDialog(
      title: Text(
        _editing ? 'Edit ${widget.existing!.name}' : 'Add a custom provider',
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                key: const Key('custom-name'),
                controller: _name,
                maxLength: CustomProvider.maxNameLength,
                decoration: const InputDecoration(
                  labelText: 'Name',
                  hintText: 'Ollama on this PC',
                ),
              ),
              TextField(
                key: const Key('custom-url'),
                controller: _url,
                autocorrect: false,
                enableSuggestions: false,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'Base URL',
                  hintText: 'http://localhost:11434/v1',
                  helperText:
                      'Ollama: http://localhost:11434/v1. '
                      'LM Studio: http://localhost:1234/v1.',
                  helperMaxLines: 2,
                ),
              ),
              if (url.warning case final warning?)
                Padding(
                  padding: const EdgeInsets.only(top: StorybookSpacing.small),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.warning_amber, size: 18),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          warning,
                          key: const Key('custom-url-warning'),
                        ),
                      ),
                    ],
                  ),
                ),
              if (androidLocalhost)
                const Padding(
                  padding: EdgeInsets.only(top: StorybookSpacing.small),
                  child: Text(
                    'On a phone, localhost is the phone itself. For a '
                    'server on your computer, enter the computer\'s network '
                    'address, such as http://192.168.1.20:11434/v1, and let '
                    'the server accept connections from the network.',
                    key: Key('custom-android-note'),
                  ),
                ),
              const SizedBox(height: StorybookSpacing.small),
              SwitchListTile(
                key: const Key('custom-needs-key'),
                contentPadding: EdgeInsets.zero,
                title: const Text('Needs a key'),
                subtitle: const Text(
                  'Local servers such as Ollama need none. '
                  'Without a key, none is sent.',
                ),
                value: _needsKey,
                onChanged: _busy
                    ? null
                    : (value) => setState(() => _needsKey = value),
              ),
              if (_needsKey)
                TextField(
                  key: const Key('custom-key'),
                  controller: _key,
                  obscureText: _obscureKey,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: InputDecoration(
                    labelText: _hasSavedKey
                        ? 'Replace the key (leave blank to keep it)'
                        : 'Key',
                    suffixIcon: IconButton(
                      tooltip: _obscureKey ? 'Reveal key' : 'Hide key',
                      icon: Icon(
                        _obscureKey ? Icons.visibility : Icons.visibility_off,
                      ),
                      onPressed: () =>
                          setState(() => _obscureKey = !_obscureKey),
                    ),
                  ),
                ),
              const SizedBox(height: StorybookSpacing.small),
              TextField(
                key: const Key('custom-models'),
                controller: _models,
                autocorrect: false,
                enableSuggestions: false,
                minLines: 2,
                maxLines: 6,
                decoration: const InputDecoration(
                  labelText: 'Model IDs, one per line',
                  hintText: 'llama3.2',
                  helperText: 'The first is the default.',
                ),
              ),
              const SizedBox(height: StorybookSpacing.small),
              OutlinedButton.icon(
                key: const Key('custom-fetch-models'),
                onPressed: _busy || url.error != null ? null : _fetchModels,
                icon: const Icon(Icons.download),
                label: const Text('Choose models from the server'),
              ),
              if (_fetched case final fetched?)
                Padding(
                  padding: const EdgeInsets.only(top: StorybookSpacing.small),
                  child: Text(fetched, key: const Key('custom-fetched')),
                ),
              if (_error case final error?)
                Padding(
                  padding: const EdgeInsets.only(top: StorybookSpacing.small),
                  child: ErrorText(error, key: const Key('custom-error')),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('custom-save'),
          onPressed: _busy ? null : _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
