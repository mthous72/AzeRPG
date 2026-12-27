/// The one way from shared code to Explicit mode's own code in
/// `lib/explicit/` (#251).
///
/// A build made with `--dart-define=AZERPG_EXPLICIT_MODE=false` (a store
/// build) has a null [explicitFeature]. The value is a compile-time
/// constant, so a release build then leaves everything in `lib/explicit/`
/// out of the app. Nothing else may import that folder, or its code would be
/// compiled in again: `test/explicit_boundary_test.dart` checks it.
library;

import 'package:material_ui/material_ui.dart';

import 'engine/engine.dart' show SceneMember;
import 'explicit/full_explicit_feature.dart';
import 'services/model_router.dart';
import 'services/openrouter_model_catalog.dart';
import 'services/settings/campaign_settings_form.dart';
import 'services/settings/explicit_mode_store.dart';
import 'services/settings/refusal_flag_store.dart';

/// Explicit mode's text and widgets, or null in a build without it.
const ExplicitFeature? explicitFeature = explicitModeBuild
    ? FullExplicitFeature()
    : null;

/// What shared code may ask of Explicit mode.
abstract interface class ExplicitFeature {
  /// The writing instructions for [heat]; a null [style] is the build's.
  String heatText(String heat, {String? style});

  /// The age field's help text.
  String get ageHelper;

  /// Why nothing can be turned on while the player character is a minor.
  String get playerIsMinorNote;

  /// Says an import turned Explicit mode off for the campaigns [titles].
  String importedOffMessage(List<String> titles);

  /// The switch and heat level, for a campaign's content limits.
  Widget modeSection({
    required ExplicitModeStore store,
    required bool value,
    required ValueChanged<bool> onChanged,
    required String heat,
    required ValueChanged<String> onHeatChanged,
    required bool enabled,
  });

  /// Shown in place of the limits it replaces, while it is on.
  Widget modeOnNotice({
    required List<SceneMember> missingAges,
    required ValueChanged<SceneMember>? onAddAge,
    required bool offersAddAge,
  });

  /// The warning that [model] refused a turn, under a model picker or, with
  /// [inCampaign], in a campaign's content limits.
  Widget refusalNotice({
    required RefusalFlagStore store,
    required String provider,
    required String model,
    bool inCampaign = false,
    Key? key,
  });

  /// The model to use when the story's model refuses.
  Widget refusalFallbackPicker({
    required CampaignSettingsForm form,
    required ModelRouter router,
    OpenRouterModelCatalog? catalog,
  });
}
