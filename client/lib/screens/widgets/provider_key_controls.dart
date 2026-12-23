// The key part of a provider's card on the Providers page (#445, #508): the
// key field, Save / Replace, Test, Remove, the last error and Use for
// stories, shared by the free catalog's cards and the paid providers' cards.
import 'package:material_ui/material_ui.dart';

import '../../services/providers_controller.dart';
import '../../services/rate_limits.dart' show plainWording;
import '../../theme/storybook_theme.dart';
import 'messages.dart';
import 'story_provider_widgets.dart';
import 'confirm_dialog.dart';

/// A provider's key field and its buttons. [onSave], [onTest] and
/// [onRemove] act on [controller] for the provider with [id]; [onRemoved]
/// runs after the key was removed, such as to clear setup fields.
class ProviderKeyControls extends StatefulWidget {
  const ProviderKeyControls({
    super.key,
    required this.id,
    required this.name,
    required this.controller,
    required this.onSave,
    required this.onTest,
    required this.onRemove,
    this.onRemoved,
    this.showUseForStories = true,
  });

  final String id;
  final String name;
  final ProvidersController controller;
  final Future<bool> Function(String key) onSave;

  /// Tests the key; null hides **Test key** (a voice provider has none,
  /// #770).
  final Future<bool> Function()? onTest;
  final Future<bool> Function() onRemove;
  final VoidCallback? onRemoved;

  /// Whether to offer **Use for stories** (not for a voice-only provider).
  final bool showUseForStories;

  @override
  State<ProviderKeyControls> createState() => _ProviderKeyControlsState();
}

class _ProviderKeyControlsState extends State<ProviderKeyControls> {
  final _keyField = TextEditingController();
  bool _obscureKey = true;

  ProvidersController get _controller => widget.controller;
  String get _id => widget.id;
  String get _name => widget.name;

  @override
  void dispose() {
    _keyField.dispose();
    super.dispose();
  }

  void _show(String message) {
    if (mounted) context.showMessage(message);
  }

  Future<void> _saveKey() async {
    final wasUsed = _controller.isStoryProvider(_id);
    if (await widget.onSave(_keyField.text)) {
      _keyField.clear();
      _show(
        !wasUsed && _controller.isStoryProvider(_id)
            ? '$_name key saved. New campaigns tell their story with $_name.'
            : '$_name key saved securely on this device',
      );
    }
  }

  Future<void> _test() async {
    final test = widget.onTest;
    if (test != null && await test()) _show('$_name accepted the key');
  }

  Future<void> _remove() async {
    final remove = await confirm(
      context,
      dialogKey: const ValueKey('remove-provider-key'),
      title: 'Remove the $_name key?',
      message:
          'The key is deleted from this device. You can '
          'paste it again later.',
      confirmLabel: 'Remove',
      cancelLabel: 'Keep',
      confirmKey: const Key('provider-remove-confirm'),
    );
    if (remove != true || !mounted) return;
    if (await widget.onRemove()) {
      widget.onRemoved?.call();
      _show('$_name key removed from this device');
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasKey = _controller.hasKey(_id);
    final testing = _controller.status(_id) == ProviderKeyStatus.testing;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: StorybookSpacing.medium),
        TextField(
          key: Key('provider-key-$_id'),
          controller: _keyField,
          obscureText: _obscureKey,
          autocorrect: false,
          enableSuggestions: false,
          decoration: InputDecoration(
            labelText: hasKey ? 'Replace $_name key' : 'Paste your $_name key',
            suffixIcon: IconButton(
              tooltip: _obscureKey ? 'Reveal key' : 'Hide key',
              icon: Icon(_obscureKey ? Icons.visibility : Icons.visibility_off),
              onPressed: () => setState(() => _obscureKey = !_obscureKey),
            ),
          ),
        ),
        const SizedBox(height: StorybookSpacing.small),
        Wrap(
          spacing: StorybookSpacing.small,
          runSpacing: StorybookSpacing.small,
          children: [
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _keyField,
              builder: (context, value, _) => FilledButton(
                key: Key('provider-save-$_id'),
                onPressed: value.text.trim().isEmpty || testing
                    ? null
                    : _saveKey,
                child: Text(hasKey ? 'Replace key' : 'Save key'),
              ),
            ),
            if (widget.onTest != null)
              OutlinedButton(
                key: Key('provider-test-$_id'),
                onPressed: !hasKey || testing ? null : _test,
                child: testing
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Test key'),
              ),
            TextButton(
              key: Key('provider-remove-$_id'),
              onPressed: !hasKey || testing ? null : _remove,
              child: const Text('Remove key'),
            ),
          ],
        ),
        if (_controller.message(_id) case final error?)
          Padding(
            padding: const EdgeInsets.only(top: StorybookSpacing.small),
            child: ErrorText(error),
          ),
        if (widget.showUseForStories) ...[
          const SizedBox(height: StorybookSpacing.small),
          UseForStoriesButton(
            controller: _controller,
            providerId: _id,
            providerName: _name,
          ),
        ],
      ],
    );
  }
}

/// One fact on a provider's card: a label and its value in plain words.
class ProviderFact extends StatelessWidget {
  const ProviderFact(this.label, this.value, {super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$label: ',
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
          TextSpan(text: plainWording(value)),
        ],
      ),
    ),
  );
}

/// A small outlined label on a provider's card.
class ProviderBadge extends StatelessWidget {
  const ProviderBadge(
    this.label, {
    super.key,
    this.icon,
    this.emphasis = false,
  });

  final String label;
  final IconData? icon;
  final bool emphasis;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final foreground = emphasis ? scheme.onPrimaryContainer : scheme.onSurface;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: emphasis ? scheme.primaryContainer : null,
        border: Border.all(color: scheme.outline),
        borderRadius: const BorderRadius.all(StorybookRadii.small),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 14, color: foreground),
              const SizedBox(width: 4),
            ],
            Flexible(
              child: Text(
                label,
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: foreground),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Where a provider's key stands, as a badge.
class KeyStatusBadge extends StatelessWidget {
  const KeyStatusBadge({
    super.key,
    required this.status,
    required this.providerId,
  });

  final ProviderKeyStatus status;
  final String providerId;

  @override
  Widget build(BuildContext context) {
    final (label, icon) = switch (status) {
      ProviderKeyStatus.none => ('No key', Icons.key_off_outlined),
      ProviderKeyStatus.saved => ('Key saved', Icons.key_outlined),
      ProviderKeyStatus.testing => ('Testing the key', Icons.hourglass_top),
      ProviderKeyStatus.ready => ('Key tested OK', Icons.check_circle_outline),
      ProviderKeyStatus.rejected => ('Key rejected', Icons.error_outline),
      ProviderKeyStatus.untested => ('Key not tested', Icons.help_outline),
    };
    return KeyedSubtree(
      key: Key('provider-status-$providerId'),
      child: ProviderBadge(
        label,
        icon: icon,
        emphasis:
            status == ProviderKeyStatus.ready ||
            status == ProviderKeyStatus.saved,
      ),
    );
  }
}

/// The card of a provider's page: its summary and badges, then the rest.
class ProviderCard extends StatelessWidget {
  const ProviderCard({super.key, required this.header, required this.children});

  final List<Widget> header;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(StorybookSpacing.medium),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ...header,
          const SizedBox(height: StorybookSpacing.small),
          ...children,
        ],
      ),
    ),
  );
}
