import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../services/campaign_prompt_settings.dart';
import '../../services/model_router.dart';
import '../../services/openrouter_model_catalog.dart';
import '../../services/settings/campaign_settings_form.dart';
import 'campaign_model_fields.dart';
import 'messages.dart';

/// What the New campaign screens need to offer a story model (#1024).
class NewCampaignModels {
  const NewCampaignModels({
    required this.defaults,
    required this.save,
    this.router,
    this.catalog,
  });

  /// The default models a new campaign starts with; null when none are
  /// saved.
  final Future<CampaignModelSettings?> Function() defaults;

  /// Stores a campaign's model settings.
  final Future<void> Function(String campaignId, CampaignModelSettings) save;

  /// Offers a provider and model. Without it only OpenRouter's model.
  final ModelRouter? router;
  final OpenRouterModelCatalog? catalog;
}

/// The story model being chosen for a campaign not yet made: the default
/// models until the player changes them.
class NewCampaignModelChoice {
  NewCampaignModelChoice(this.models) {
    unawaited(_load());
  }

  final NewCampaignModels models;
  final form = CampaignSettingsForm();
  bool _disposed = false;

  Future<void> _load() async {
    CampaignModelSettings? defaults;
    try {
      defaults = await models.defaults();
    } catch (_) {
      // As a new campaign does with unreadable defaults.
    }
    // Not over a change the player made meanwhile.
    if (_disposed || defaults == null || form.isDirty) return;
    form
      ..fill(CampaignPromptSettings(modelSettings: defaults))
      ..markSaved();
  }

  /// Whether the player chose something other than the defaults.
  bool get isChanged => form.isDirty;

  CampaignModelSettings get settings => form.settings.modelSettings;

  /// Why the choice cannot be stored, or null.
  String? validate() => isChanged ? form.validate() : null;

  /// Stores the choice for [campaignId]. Does nothing when the player left
  /// the defaults, which the campaign already has.
  Future<void> apply(String campaignId) async {
    if (isChanged) await models.save(campaignId, settings);
  }

  /// [choice]'s settings stored for [campaignId], if there is one. The
  /// campaign exists by now, so a failure is told and play goes on with the
  /// defaults.
  static Future<void> applyOrTell(
    BuildContext context,
    NewCampaignModelChoice? choice,
    String campaignId,
  ) async {
    try {
      await choice?.apply(campaignId);
    } catch (_) {
      if (context.mounted) {
        context.showMessage(
          'The story model could not be saved. Change it in campaign '
          'settings.',
        );
      }
    }
  }

  void dispose() {
    _disposed = true;
    form.dispose();
  }
}

/// The Story model section of a New campaign screen, closed at first so the
/// page stays short.
class NewCampaignModelSection extends StatelessWidget {
  const NewCampaignModelSection({
    required this.choice,
    this.enabled = true,
    super.key,
  });

  final NewCampaignModelChoice choice;
  final bool enabled;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: choice.form.edits,
    builder: (context, _) {
      final model = choice.form.model.text.trim();
      return ExpansionTile(
        key: const Key('new-campaign-model'),
        tilePadding: EdgeInsets.zero,
        title: const Text('Story model'),
        subtitle: Text(
          choice.isChanged
              ? (model.isEmpty ? "Changed: the provider's default" : model)
              : 'Your default',
        ),
        children: [
          IgnorePointer(
            ignoring: !enabled,
            child: CampaignModelFields(
              form: choice.form,
              router: choice.models.router,
              catalog: choice.models.catalog,
              advanced: false,
            ),
          ),
        ],
      );
    },
  );
}
