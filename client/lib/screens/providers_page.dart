import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/provider_catalog.dart';
import '../services/providers_controller.dart';
import '../theme/open_book.dart';
import '../theme/storybook_theme.dart';
import 'widgets/custom_provider_widgets.dart';
import 'widgets/messages.dart';

/// Opens [uri] outside the app; false when it could not.
typedef LinkOpener = Future<bool> Function(Uri uri);

/// Opens [uri] in the browser, or the app that handles it.
Future<bool> openLinkExternally(Uri uri) async {
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}

/// The free providers from the bundled catalog (#445, epic #449): what each
/// one gives for free, what sign-up needs, a link to get a key, and the key
/// itself, saved, tested or removed here. The only time a player leaves the
/// app is to sign up.
class ProvidersPage extends StatefulWidget {
  const ProvidersPage({
    super.key,
    required this.controller,
    this.openLink = openLinkExternally,
  });

  final ProvidersController controller;

  /// Opens sign-up pages. Tests pass a fake.
  final LinkOpener openLink;

  @override
  State<ProvidersPage> createState() => _ProvidersPageState();
}

/// The headings of the tiers, in the order the page shows them.
const tierHeadings = {
  ProviderTier.permanent: 'Always free',
  ProviderTier.renewable: 'Free allowance that refills',
  ProviderTier.trial: 'One-time trial',
};

class _ProvidersPageState extends State<ProvidersPage> {
  bool _loaded = false;
  bool _onlyWithKey = false;
  bool _onlyNoCard = false;
  bool _onlyAlwaysFree = false;

  ProvidersController get _controller => widget.controller;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onChanged);
    _load();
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

  Future<void> _open(String url) async {
    final uri = Uri.parse(url);
    if (await widget.openLink(uri)) return;
    // No browser could take it: the player can still paste it in one.
    await Clipboard.setData(ClipboardData(text: url));
    if (mounted) {
      context.showMessage(
          'The link could not be opened. It was copied: paste it in your '
          'browser.');
    }
  }

  bool _shown(CatalogProvider provider) =>
      (!_onlyWithKey || _controller.hasKey(provider.id)) &&
      (!_onlyNoCard || !provider.needsCard) &&
      (!_onlyAlwaysFree || provider.tier == ProviderTier.permanent);

  @override
  Widget build(BuildContext context) {
    const title = 'Providers';
    final catalog = _controller.catalog;
    if (!_loaded || catalog == null) {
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
    final shown = [
      for (final provider in catalog.providers)
        if (_shown(provider)) provider,
    ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    return OpenBook.pages(
      title: title,
      left: [
        const Text(
          'Free AI providers you can play with. Get a key from a provider, '
          'paste it here and test it. Keys stay on this device in secure '
          'storage, and each key is sent only to its own provider.',
        ),
        if (kIsWeb) ...[
          const SizedBox(height: StorybookSpacing.small),
          const Text('Browser storage provides weaker protection than '
              'Android Keystore or native credential vaults.'),
        ],
        const SizedBox(height: StorybookSpacing.small),
        const Text(
          'Choose which provider tells each story in Campaign settings, '
          "or with a campaign's Model button. A campaign can use one "
          'provider for its turns and another for its outline or '
          'character cards. Campaigns made before keep using OpenRouter.',
          key: Key('providers-play-note'),
        ),
        const SizedBox(height: StorybookSpacing.small),
        Text(
          'Free tiers change, and some providers may use your prompts to '
          'train their models. Read the provider\'s page before you sign up.',
          key: const Key('providers-change-note'),
          style: textTheme.bodyMedium?.copyWith(fontStyle: FontStyle.italic),
        ),
        if (_controller.loadError case final error?) ErrorText(error),
        const SizedBox(height: StorybookSpacing.medium),
        Text('Show only', style: textTheme.titleSmall),
        const SizedBox(height: StorybookSpacing.small),
        Wrap(
          spacing: StorybookSpacing.small,
          runSpacing: StorybookSpacing.small,
          children: [
            FilterChip(
              key: const Key('providers-filter-key'),
              label: const Text('Has a key'),
              selected: _onlyWithKey,
              onSelected: (on) => setState(() => _onlyWithKey = on),
            ),
            FilterChip(
              key: const Key('providers-filter-no-card'),
              label: const Text('No card needed'),
              selected: _onlyNoCard,
              onSelected: (on) => setState(() => _onlyNoCard = on),
            ),
            FilterChip(
              key: const Key('providers-filter-always-free'),
              label: const Text('Always free'),
              selected: _onlyAlwaysFree,
              onSelected: (on) => setState(() => _onlyAlwaysFree = on),
            ),
          ],
        ),
        const SizedBox(height: StorybookSpacing.page),
        _CatalogSource(catalog: catalog, open: _open),
        // Separates the intro from the list when they share one page.
        const SizedBox(height: StorybookSpacing.page),
      ],
      right: [
        if (_controller.supportsCustom)
          CustomProvidersSection(controller: _controller),
        if (shown.isEmpty)
          const Text('No provider matches.', key: Key('providers-none')),
        for (final tier in tierHeadings.keys)
          if (shown.where((p) => p.tier == tier).toList() case final providers
              when providers.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.only(
                  top: StorybookSpacing.medium, bottom: StorybookSpacing.small),
              child: Text(tierHeadings[tier]!,
                  key: Key('providers-tier-${tier.name}'),
                  style: textTheme.titleMedium),
            ),
            for (final provider in providers)
              _ProviderTile(
                key: ValueKey('provider-${provider.id}'),
                provider: provider,
                controller: _controller,
                open: _open,
              ),
          ],
      ],
    );
  }
}

/// The catalog's date and attribution, as CC BY 4.0 asks.
class _CatalogSource extends StatelessWidget {
  const _CatalogSource({required this.catalog, required this.open});

  final ProviderCatalog catalog;
  final Future<void> Function(String url) open;

  @override
  Widget build(BuildContext context) {
    final small = Theme.of(context).textTheme.bodySmall;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Provider list last checked ${longDate(catalog.verified)}.',
            key: const Key('providers-verified')),
        const SizedBox(height: StorybookSpacing.small),
        Text('From ${catalog.attribution}.',
            key: const Key('providers-attribution')),
        if (catalog.changes.isNotEmpty) Text(catalog.changes, style: small),
        Wrap(
          spacing: StorybookSpacing.small,
          children: [
            if (catalog.sourceUrl.isNotEmpty)
              TextButton.icon(
                key: const Key('providers-source'),
                onPressed: () => open(catalog.sourceUrl),
                icon: const Icon(Icons.open_in_new),
                label: const Text('Source'),
              ),
            if (catalog.licenseUrl.isNotEmpty)
              TextButton.icon(
                key: const Key('providers-license'),
                onPressed: () => open(catalog.licenseUrl),
                icon: const Icon(Icons.open_in_new),
                label: const Text('License'),
              ),
          ],
        ),
      ],
    );
  }
}

/// One provider: a summary line, and its details and key when opened.
class _ProviderTile extends StatefulWidget {
  const _ProviderTile({
    super.key,
    required this.provider,
    required this.controller,
    required this.open,
  });

  final CatalogProvider provider;
  final ProvidersController controller;
  final Future<void> Function(String url) open;

  @override
  State<_ProviderTile> createState() => _ProviderTileState();
}

class _ProviderTileState extends State<_ProviderTile> {
  final _keyField = TextEditingController();
  late final Map<String, TextEditingController> _setupFields = {
    for (final field in widget.provider.setupFields)
      field: TextEditingController(
          text: widget.controller.setup(widget.provider.id)[field] ?? ''),
  };
  bool _obscureKey = true;

  CatalogProvider get _provider => widget.provider;
  ProvidersController get _controller => widget.controller;
  String get _id => _provider.id;

  @override
  void dispose() {
    _keyField.dispose();
    for (final field in _setupFields.values) {
      field.dispose();
    }
    super.dispose();
  }

  void _show(String message) {
    if (mounted) context.showMessage(message);
  }

  Future<void> _saveKey() async {
    if (await _controller.saveKey(_provider, _keyField.text)) {
      _keyField.clear();
      _show('${_provider.name} key saved securely on this device');
    }
  }

  Future<void> _saveSetup() async {
    final saved = await _controller.saveSetup(_provider, {
      for (final MapEntry(:key, :value) in _setupFields.entries)
        key: value.text,
    });
    if (saved) _show('${_provider.name} setup saved');
  }

  Future<void> _test() async {
    if (await _controller.testKey(_provider)) {
      _show('${_provider.name} accepted the key');
    }
  }

  Future<void> _remove() async {
    final remove = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Remove the ${_provider.name} key?'),
        content: const Text('The key is deleted from this device. You can '
            'paste it again later.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Keep')),
          TextButton(
              key: const Key('provider-remove-confirm'),
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Remove')),
        ],
      ),
    );
    if (remove != true || !mounted) return;
    if (await _controller.removeKey(_provider)) {
      for (final field in _setupFields.values) {
        field.clear();
      }
      _show('${_provider.name} key removed from this device');
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final status = _controller.status(_id);
    final hasKey = _controller.hasKey(_id);
    final testing = status == ProviderKeyStatus.testing;
    final summary = _provider.freeOffer.isNotEmpty
        ? _provider.freeOffer
        : _provider.quota.isNotEmpty
            ? _provider.quota
            : _provider.rateLimit;

    return Card(
      child: ExpansionTile(
        key: Key('provider-tile-$_id'),
        title: Text(_provider.name),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (summary.isNotEmpty)
              Text(plainWording(summary),
                  maxLines: 2, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 4),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                _KeyStatusBadge(status: status, providerId: _id),
                for (final badge in signUpBadges(_provider)) _Badge(badge),
                if (_provider.flags.isNotEmpty)
                  _Badge(flagWarning(_provider.flags.first),
                      icon: Icons.warning_amber),
              ],
            ),
          ],
        ),
        childrenPadding: const EdgeInsets.fromLTRB(StorybookSpacing.medium, 0,
            StorybookSpacing.medium, StorybookSpacing.medium),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_provider.freeOffer.isNotEmpty)
            _Fact('Free offer', _provider.freeOffer),
          if (_provider.rateLimit.isNotEmpty)
            _Fact('Limits', _provider.rateLimit),
          if (_provider.quota.isNotEmpty) _Fact('Allowance', _provider.quota),
          if (_provider.signup.isNotEmpty) _Fact('Sign-up', _provider.signup),
          for (final flag in _provider.flags)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.warning_amber, size: 18),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(flagWarning(flag),
                        key: Key('provider-flag-$_id-$flag')),
                  ),
                ],
              ),
            ),
          if (_provider.notes.isNotEmpty) ...[
            const SizedBox(height: StorybookSpacing.small),
            Text(plainWording(_provider.notes), style: textTheme.bodySmall),
          ],
          const SizedBox(height: StorybookSpacing.small),
          Wrap(
            spacing: StorybookSpacing.small,
            children: [
              if (_provider.signUpUrl case final url?)
                FilledButton.tonalIcon(
                  key: Key('provider-get-key-$_id'),
                  onPressed: () => widget.open(url),
                  icon: const Icon(Icons.open_in_new),
                  label: const Text('Get a key'),
                ),
              if (_provider.website case final website?
                  when website != _provider.signUpUrl)
                TextButton.icon(
                  key: Key('provider-website-$_id'),
                  onPressed: () => widget.open(website),
                  icon: const Icon(Icons.open_in_new),
                  label: const Text('Website'),
                ),
            ],
          ),
          for (final MapEntry(key: field, value: controller)
              in _setupFields.entries) ...[
            const SizedBox(height: StorybookSpacing.medium),
            TextField(
              key: Key('provider-setup-$_id-$field'),
              controller: controller,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                labelText: _capitalized(setupLabel(field)),
                helperText:
                    _provider.extraSetup.isEmpty ? null : _provider.extraSetup,
                helperMaxLines: 3,
              ),
            ),
            const SizedBox(height: StorybookSpacing.small),
            OutlinedButton(
              key: Key('provider-setup-save-$_id'),
              onPressed: _saveSetup,
              child: Text('Save ${setupLabel(field)}'),
            ),
          ],
          const SizedBox(height: StorybookSpacing.medium),
          TextField(
            key: Key('provider-key-$_id'),
            controller: _keyField,
            obscureText: _obscureKey,
            autocorrect: false,
            enableSuggestions: false,
            decoration: InputDecoration(
              labelText: hasKey
                  ? 'Replace ${_provider.name} key'
                  : 'Paste your ${_provider.name} key',
              suffixIcon: IconButton(
                tooltip: _obscureKey ? 'Reveal key' : 'Hide key',
                icon:
                    Icon(_obscureKey ? Icons.visibility : Icons.visibility_off),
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
                  onPressed:
                      value.text.trim().isEmpty || testing ? null : _saveKey,
                  child: Text(hasKey ? 'Replace key' : 'Save key'),
                ),
              ),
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
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text.rich(TextSpan(children: [
          TextSpan(
              text: '$label: ',
              style: const TextStyle(fontWeight: FontWeight.w500)),
          TextSpan(text: plainWording(value)),
        ])),
      );
}

class _Badge extends StatelessWidget {
  const _Badge(this.label, {this.icon, this.emphasis = false});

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
              child: Text(label,
                  style: Theme.of(context)
                      .textTheme
                      .labelSmall
                      ?.copyWith(color: foreground)),
            ),
          ],
        ),
      ),
    );
  }
}

class _KeyStatusBadge extends StatelessWidget {
  const _KeyStatusBadge({required this.status, required this.providerId});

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
      child: _Badge(label,
          icon: icon,
          emphasis: status == ProviderKeyStatus.ready ||
              status == ProviderKeyStatus.saved),
    );
  }
}

/// What signing up for [provider] needs, as badges.
List<String> signUpBadges(CatalogProvider provider) => [
      if (!provider.needsCard) 'No card',
      if (provider.needsCard) 'Card needed',
      if (provider.needsPhone) 'Phone needed',
    ];

/// A catalog flag as a warning a player reads.
String flagWarning(String flag) => switch (flag) {
      'logs-prompts' => 'Logs your prompts',
      'limited-time' => 'Limited time offer',
      'models-unconfirmed' => 'Free models not confirmed',
      'amount-unpublished' => 'Free amount not published',
      'terms-unpublished' => 'Terms not published',
      _ => _capitalized(flag.replaceAll('-', ' ')),
    };

String _capitalized(String text) =>
    text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);

/// [text] with rate-limit shorthand in plain words: "30 RPM" becomes
/// "30 requests a minute", "1,000 requests/day" "1,000 requests a day".
String plainWording(String text) {
  var result = text;
  for (final (pattern, words) in _plainWords) {
    result = result.replaceAll(pattern, words);
  }
  return result;
}

final _plainWords = [
  (RegExp(r'\bRPM\b'), 'requests a minute'),
  (RegExp(r'\bRPD\b'), 'requests a day'),
  (RegExp(r'\bRPS\b'), 'requests a second'),
  (RegExp(r'\bTPM\b'), 'tokens a minute'),
  (RegExp(r'\bTPD\b'), 'tokens a day'),
  (RegExp(r'(?<=\w)\s?/\s?(?:minute|min)\b'), ' a minute'),
  (RegExp(r'(?<=\w)\s?/\s?(?:hour|hr)\b'), ' an hour'),
  (RegExp(r'(?<=\w)\s?/\s?(?:second|sec)\b'), ' a second'),
  (RegExp(r'(?<=\w)\s?/\s?day\b'), ' a day'),
  (RegExp(r'(?<=\w)\s?/\s?week\b'), ' a week'),
  (RegExp(r'(?<=\w)\s?/\s?month\b'), ' a month'),
];

const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// [date] as "10 December 2026".
String longDate(DateTime date) =>
    '${date.day} ${_months[date.month - 1]} ${date.year}';
