// A catalog provider's page body (#445, #1057) and the catalog's credits.
import 'package:material_ui/material_ui.dart';

import '../../services/campaign_prompt_settings.dart';
import '../../services/provider_catalog.dart';
import '../../services/providers_controller.dart';
import '../../services/rate_limits.dart' show plainWording;
import '../../theme/storybook_theme.dart';
import 'messages.dart';
import 'provider_key_controls.dart';
import 'story_provider_widgets.dart';

/// Where a player creates an OpenRouter key: OpenRouter's card links here
/// rather than to the catalog's home page.
const openRouterKeysUrl = 'https://openrouter.ai/keys';

/// A catalog provider: its summary, details and key.
class CatalogProviderDetail extends StatefulWidget {
  const CatalogProviderDetail({
    super.key,
    required this.provider,
    required this.controller,
    required this.open,
  });

  final CatalogProvider provider;
  final ProvidersController controller;
  final Future<void> Function(String url) open;

  @override
  State<CatalogProviderDetail> createState() => _CatalogProviderDetailState();
}

class _CatalogProviderDetailState extends State<CatalogProviderDetail> {
  late final Map<String, TextEditingController> _setupFields = {
    for (final field in widget.provider.setupFields)
      field: TextEditingController(
        text: widget.controller.setup(widget.provider.id)[field] ?? '',
      ),
  };
  CatalogProvider get _provider => widget.provider;
  ProvidersController get _controller => widget.controller;
  String get _id => _provider.id;

  @override
  void dispose() {
    for (final field in _setupFields.values) {
      field.dispose();
    }
    super.dispose();
  }

  void _show(String message) {
    if (mounted) context.showMessage(message);
  }

  Future<void> _saveSetup() async {
    final saved = await _controller.saveSetup(_provider, {
      for (final MapEntry(:key, :value) in _setupFields.entries)
        key: value.text,
    });
    if (saved) _show('${_provider.name} setup saved');
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final status = _controller.status(_id);
    final summary = _provider.freeOffer.isNotEmpty
        ? _provider.freeOffer
        : _provider.quota.isNotEmpty
        ? _provider.quota
        : _provider.rateLimit;

    return ProviderCard(
      header: [
        if (summary.isNotEmpty) Text(plainWording(summary)),
        const SizedBox(height: 4),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            if (_controller.isStoryProvider(_id))
              UsedForStoriesBadge(providerId: _id),
            KeyStatusBadge(status: status, providerId: _id),
            for (final badge in signUpBadges(_provider)) ProviderBadge(badge),
            if (_provider.flags.isNotEmpty)
              ProviderBadge(
                flagWarning(_provider.flags.first),
                icon: Icons.warning_amber,
              ),
          ],
        ),
      ],
      children: [
        for (final flag in _provider.flags)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.warning_amber, size: 18),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    flagWarning(flag),
                    key: Key('provider-flag-$_id-$flag'),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: StorybookSpacing.small),
        Wrap(
          spacing: StorybookSpacing.small,
          children: [
            if ((_id == openRouterProviderId
                    ? openRouterKeysUrl
                    : _provider.signUpUrl)
                case final url?)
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
              helperText: _provider.extraSetup.isEmpty
                  ? null
                  : _provider.extraSetup,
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
        ProviderKeyControls(
          id: _id,
          name: _provider.name,
          controller: _controller,
          onSave: (key) => _controller.saveKey(_provider, key),
          onTest: () => _controller.testKey(_provider),
          onRemove: () => _controller.removeKey(_provider),
          onRemoved: () {
            for (final field in _setupFields.values) {
              field.clear();
            }
          },
        ),
        const SizedBox(height: StorybookSpacing.medium),
        if (_id == openRouterProviderId)
          const ProviderFact(
            'Default story model',
            '$defaultModelName, which is paid. You can choose a free model '
                'later, but they are often busy.',
          ),
        if (_provider.freeOffer.isNotEmpty)
          ProviderFact('Free offer', _provider.freeOffer),
        if (_provider.rateLimit.isNotEmpty)
          ProviderFact('Limits', _provider.rateLimit),
        if (_provider.quota.isNotEmpty)
          ProviderFact('Allowance', _provider.quota),
        if (_provider.signup.isNotEmpty)
          ProviderFact('Sign-up', _provider.signup),
        if (_provider.notes.isNotEmpty) ...[
          const SizedBox(height: StorybookSpacing.small),
          Text(plainWording(_provider.notes), style: textTheme.bodySmall),
        ],
      ],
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
