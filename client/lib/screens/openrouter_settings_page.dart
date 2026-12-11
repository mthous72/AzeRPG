import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../services/openrouter_connection_controller.dart';
import '../theme/open_book.dart';
import '../theme/storybook_theme.dart';
import 'widgets/messages.dart';

/// Where a player creates an OpenRouter key.
const openRouterKeysUrl = 'https://openrouter.ai/keys';

class OpenRouterSettingsPage extends StatefulWidget {
  const OpenRouterSettingsPage({
    super.key,
    required this.controller,
    this.onSaved,
  });

  final OpenRouterConnectionController controller;

  /// Called once a key is saved. When set, the page is the key step before
  /// the first campaign (#434): titled "Connect OpenRouter", with a short
  /// explanation and "Save and continue", and without Test connection or
  /// Delete key, as no key is saved yet.
  final VoidCallback? onSaved;

  @override
  State<OpenRouterSettingsPage> createState() => _OpenRouterSettingsPageState();
}

class _OpenRouterSettingsPageState extends State<OpenRouterSettingsPage> {
  final _keyController = TextEditingController();
  bool _obscureKey = true;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onControllerChanged);
    _load();
  }

  Future<void> _load() async {
    await widget.controller.load();
    if (mounted) {
      setState(() => _loaded = true);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    _keyController.dispose();
    super.dispose();
  }

  void _onControllerChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _save() async {
    if (await widget.controller.saveKey(_keyController.text)) {
      // The key step: the next page is the feedback.
      if (widget.onSaved case final onSaved?) {
        if (mounted) onSaved();
        return;
      }
      _keyController.clear();
      _showMessage('OpenRouter key saved securely on this device');
    } else {
      _showMessage(widget.controller.errorMessage ?? 'Could not save the key');
    }
  }

  Future<void> _test() async {
    final connected = await widget.controller.testConnection();
    _showMessage(
      connected
          ? 'OpenRouter accepted the key'
          : widget.controller.errorMessage ?? 'OpenRouter connection failed',
    );
  }

  Future<void> _delete() async {
    if (await widget.controller.deleteKey()) {
      _showMessage('OpenRouter key deleted from this device');
    } else {
      _showMessage(
        widget.controller.errorMessage ?? 'Could not delete the key',
      );
    }
  }

  Future<void> _copyKeysLink() async {
    await Clipboard.setData(const ClipboardData(text: openRouterKeysUrl));
    _showMessage('Link copied. Open it in your browser.');
  }

  void _showMessage(String message) {
    if (mounted) context.showMessage(message);
  }

  @override
  Widget build(BuildContext context) {
    final keyStep = widget.onSaved != null;
    final title = keyStep ? 'Connect OpenRouter' : 'OpenRouter settings';
    if (!_loaded) {
      return OpenBook.pages(
        title: title,
        left: const [Center(child: CircularProgressIndicator())],
      );
    }

    final isTesting = widget.controller.status == OpenRouterKeyStatus.testing;
    final isConfigured = widget.controller.hasKey;
    // Where to get a key. The key step shows it before the key field, for a
    // player who has none yet; settings show it under the form, which keeps
    // its place.
    final getKey = Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: StorybookSpacing.small,
      children: [
        const Text('No key yet? Create one at openrouter.ai/keys.'),
        TextButton.icon(
          key: const Key('openrouter-copy-keys-link'),
          onPressed: _copyKeysLink,
          icon: const Icon(Icons.copy),
          label: const Text('Copy link'),
        ),
      ],
    );

    return OpenBook.pages(
      title: title,
      left: [
        if (keyStep) ...[
          const Text(
            'AzeRPG tells your story with an AI model on OpenRouter. Save your '
            'OpenRouter key once, then build your campaign.',
          ),
          const SizedBox(height: StorybookSpacing.medium),
        ],
        const Text(
          'Your key is stored on this device using platform secure storage '
          'and is sent only to OpenRouter.',
        ),
        if (keyStep) ...[
          const SizedBox(height: StorybookSpacing.small),
          getKey,
        ],
        const SizedBox(height: StorybookSpacing.page),
        TextField(
          controller: _keyController,
          obscureText: _obscureKey,
          autocorrect: false,
          enableSuggestions: false,
          decoration: InputDecoration(
            labelText:
                isConfigured ? 'Replace OpenRouter key' : 'OpenRouter API key',
            suffixIcon: IconButton(
              tooltip: _obscureKey ? 'Reveal key' : 'Hide key',
              icon: Icon(
                _obscureKey ? Icons.visibility : Icons.visibility_off,
              ),
              onPressed: () => setState(() => _obscureKey = !_obscureKey),
            ),
          ),
        ),
        const SizedBox(height: StorybookSpacing.medium),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: _keyController,
          builder: (context, value, _) => FilledButton(
            key: keyStep ? const Key('openrouter-key-step-save') : null,
            onPressed: value.text.trim().isEmpty ? null : _save,
            child: Text(keyStep ? 'Save and continue' : 'Save key'),
          ),
        ),
        // The key step has no key to test or delete yet.
        if (!keyStep) ...[
          OutlinedButton(
            onPressed: !isConfigured || isTesting ? null : _test,
            child: isTesting
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Test connection'),
          ),
          TextButton(
            onPressed: !isConfigured || isTesting ? null : _delete,
            child: const Text('Delete key'),
          ),
        ],
        if (widget.controller.errorMessage case final error?) ErrorText(error),
        if (!keyStep) ...[
          const SizedBox(height: StorybookSpacing.small),
          getKey,
        ],
        // Separates the form from the storage note when they share one page.
        const SizedBox(height: StorybookSpacing.page),
      ],
      right: const [
        Text(
          'Browser storage provides weaker protection than Android Keystore or native credential vaults.',
        ),
      ],
    );
  }
}
