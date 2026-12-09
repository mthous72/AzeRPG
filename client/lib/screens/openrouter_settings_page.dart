import 'package:material_ui/material_ui.dart';

import '../services/openrouter_connection_controller.dart';

class OpenRouterSettingsPage extends StatefulWidget {
  const OpenRouterSettingsPage({
    super.key,
    required this.controller,
    this.sendsKeyToBackend = false,
  });

  final OpenRouterConnectionController controller;

  /// True in backend provider mode, where each turn sends the key to the
  /// AzeRPG backend, which forwards it to OpenRouter.
  final bool sendsKeyToBackend;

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

  void _showMessage(String message) {
    if (!mounted) return;
    // Replace any earlier message so the result of the latest action shows
    // immediately instead of queueing behind it.
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return Scaffold(
        appBar: AppBar(title: const Text('OpenRouter settings')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final isTesting = widget.controller.status == OpenRouterKeyStatus.testing;
    final isConfigured = widget.controller.hasKey;

    return Scaffold(
      appBar: AppBar(title: const Text('OpenRouter settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            widget.sendsKeyToBackend
                ? 'Your key is stored on this device using platform secure storage. '
                    'In backend mode it is sent with each turn to the AzeRPG backend, '
                    'which forwards it to OpenRouter.'
                : 'Your key is stored on this device using platform secure storage '
                    'and is sent only to OpenRouter.',
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _keyController,
            obscureText: _obscureKey,
            autocorrect: false,
            enableSuggestions: false,
            decoration: InputDecoration(
              labelText: isConfigured
                  ? 'Replace OpenRouter key'
                  : 'OpenRouter API key',
              suffixIcon: IconButton(
                tooltip: _obscureKey ? 'Reveal key' : 'Hide key',
                icon: Icon(
                  _obscureKey ? Icons.visibility : Icons.visibility_off,
                ),
                onPressed: () => setState(() => _obscureKey = !_obscureKey),
              ),
            ),
          ),
          const SizedBox(height: 12),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _keyController,
            builder: (context, value, _) => FilledButton(
              onPressed: value.text.trim().isEmpty ? null : _save,
              child: const Text('Save key'),
            ),
          ),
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
          if (widget.controller.errorMessage != null)
            Text(
              widget.controller.errorMessage!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          const SizedBox(height: 16),
          const Text(
            'Browser storage provides weaker protection than Android Keystore or native credential vaults.',
          ),
        ],
      ),
    );
  }
}
