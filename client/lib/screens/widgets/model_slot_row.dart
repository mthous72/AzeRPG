import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../explicit_feature.dart';
import '../../services/campaign_prompt_settings.dart';
import '../../services/model_profiles.dart';
import '../../services/model_router.dart';
import '../../services/openrouter_model_catalog.dart';
import '../../services/openrouter_models.dart';
import '../model_selection_page.dart';
import 'messages.dart';

/// One model slot as a row (#1058): its name, the model and provider chosen,
/// and any warning about them. A tap opens [ModelSelectionPage].
///
/// [provider] holds the provider's ID; with [noneLabel], null is that choice.
/// [model] holds the model ID; blank is the provider's default.
class ModelSlotRow extends StatefulWidget {
  const ModelSlotRow({
    required this.router,
    required this.provider,
    required this.model,
    required this.maxOutputTokens,
    required this.label,
    required this.fieldKey,
    this.openRouterModels,
    this.noneLabel,
    super.key,
  });

  final ModelRouter router;
  final ValueNotifier<String?> provider;
  final TextEditingController model;
  final TextEditingController maxOutputTokens;
  final String label;

  /// Names this row's parts for tests: `<fieldKey>-slot` and so on.
  final String fieldKey;
  final OpenRouterModelCatalog? openRouterModels;
  final String? noneLabel;

  @override
  State<ModelSlotRow> createState() => _ModelSlotRowState();
}

class _ModelSlotRowState extends State<ModelSlotRow> {
  /// The provider [_name] and the rest were read for.
  String? _read;
  String? _name;

  /// Whether the provider can be used; null while it is read.
  ProviderReadiness? _readiness;
  ProviderModelList? _list;
  OpenRouterModelList? _openRouter;

  @override
  void initState() {
    super.initState();
    widget.provider.addListener(_changed);
    widget.model.addListener(_changed);
    widget.maxOutputTokens.addListener(_changed);
    unawaited(_load());
  }

  @override
  void dispose() {
    widget.provider.removeListener(_changed);
    widget.model.removeListener(_changed);
    widget.maxOutputTokens.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (!mounted) return;
    setState(() {});
    if (widget.provider.value != _read) unawaited(_load());
  }

  /// Reads what the row says of the chosen provider and its models.
  Future<void> _load() async {
    final id = widget.provider.value;
    if (id != _read) {
      _name = null;
      _readiness = null;
      _list = null;
    }
    _read = id;
    if (id == null) return;
    String? name;
    ProviderReadiness? readiness;
    ProviderModelList? list;
    OpenRouterModelList? openRouter;
    try {
      name = await widget.router.providerName(id);
      readiness = await widget.router.readiness(id);
      if (id == openRouterProviderId) {
        openRouter = await widget.openRouterModels?.load();
      } else if (readiness == ProviderReadiness.ready) {
        list = await widget.router.modelsFor(id);
      }
    } catch (error) {
      // The row then names the IDs, which is what is stored.
      debugPrint('model slot failed to load: ${error.runtimeType}');
    }
    if (!mounted || widget.provider.value != id) return;
    setState(() {
      _name = name;
      _readiness = readiness;
      _list = list;
      _openRouter = openRouter;
    });
  }

  int get _outputTokens {
    final tokens = int.tryParse(widget.maxOutputTokens.text.trim());
    return tokens == null ||
            tokens < minOutputTokens ||
            tokens > maxOutputTokensLimit
        ? defaultOutputTokensFor(widget.provider.value, widget.model.text)
        : tokens;
  }

  Future<void> _open() async {
    final chosen = await Navigator.of(context).push<ModelSelection>(
      MaterialPageRoute(
        builder: (_) => ModelSelectionPage(
          router: widget.router,
          title: widget.label,
          provider: widget.provider.value,
          model: widget.model.text.trim(),
          outputTokens: _outputTokens,
          openRouterModels: widget.openRouterModels,
          noneLabel: widget.noneLabel,
        ),
      ),
    );
    if (!mounted) return;
    if (chosen != null) {
      widget.provider.value = chosen.provider;
      widget.model.text = chosen.model;
    }
    // A key may have been saved, or the list refreshed, meanwhile.
    unawaited(_load());
  }

  @override
  Widget build(BuildContext context) {
    final provider = widget.provider.value;
    final chosen = widget.model.text.trim();
    final isOpenRouter = provider == openRouterProviderId;
    final priced = isOpenRouter
        ? _openRouter?.find(chosen.isEmpty ? defaultModel : chosen)
        : null;
    final listed = isOpenRouter
        ? null
        : chosen.isEmpty
        ? _list?.models.firstOrNull
        : _list?.find(chosen);
    final modelName =
        priced?.name ??
        listed?.name ??
        (chosen.isNotEmpty
            ? chosen
            : isOpenRouter
            ? defaultModel
            : null);
    final value = provider == null
        ? widget.noneLabel ?? 'Not chosen'
        : [
            chosen.isEmpty
                ? 'Default${modelName == null ? '' : ': $modelName'}'
                : modelName,
            _name ?? provider,
          ].join(' · ');
    final missing =
        chosen.isNotEmpty &&
        (isOpenRouter
            ? _openRouter != null && priced == null
            : _list != null && listed == null);
    final modelId = isOpenRouter
        ? (chosen.isEmpty ? defaultModel : chosen)
        : listed?.id ?? (chosen.isEmpty ? null : chosen);
    final store = widget.router.refusalFlags;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        ListTile(
          key: Key('${widget.fieldKey}-slot'),
          contentPadding: EdgeInsets.zero,
          title: Text(widget.label),
          subtitle: Text(value, key: Key('${widget.fieldKey}-slot-value')),
          trailing: const Icon(Icons.chevron_right),
          onTap: _open,
        ),
        if (provider != null &&
            _readiness != null &&
            _readiness != ProviderReadiness.ready)
          ErrorText(
            _readiness == ProviderReadiness.unknown
                ? 'This provider is not on this device. Choose another.'
                : 'No ${_name ?? provider} key is saved. Save one on the '
                      'Providers page, or choose another provider.',
            key: Key('${widget.fieldKey}-no-key'),
          ),
        if (missing)
          ErrorText(
            "Not in ${_name ?? provider}'s current list. Turns may fail "
            'until another model is chosen.',
            key: Key('${widget.fieldKey}-not-listed'),
          ),
        if (priced != null &&
            !priced.isFree &&
            priced.isExpensive(outputTokens: _outputTokens))
          ErrorText(
            'Expensive: a long campaign can cost a lot.',
            key: Key('${widget.fieldKey}-expensive'),
          ),
        if (store != null && provider != null && modelId != null)
          ?explicitFeature?.refusalNotice(
            key: ValueKey('${widget.fieldKey}-flag-$provider-$modelId'),
            store: store,
            provider: provider,
            model: modelId,
          ),
      ],
    );
  }
}
