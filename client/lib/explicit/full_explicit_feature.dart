import 'package:material_ui/material_ui.dart';

import '../engine/engine.dart' show SceneMember;
import '../explicit_feature.dart';
import '../services/model_router.dart';
import '../services/openrouter_model_catalog.dart';
import '../services/settings/campaign_settings_form.dart';
import '../services/settings/explicit_mode_store.dart';
import '../services/settings/refusal_flag_store.dart';
import 'explicit_mode_on_notice.dart';
import 'explicit_mode_section.dart';
import 'heat_text.dart' as heat_text;
import 'refusal_fallback_picker.dart';
import 'refusal_flag_notice.dart';

/// Explicit mode, in a build that offers it.
class FullExplicitFeature implements ExplicitFeature {
  const FullExplicitFeature();

  @override
  String heatText(String heat, {String? style}) => heat_text.heatText(
    heat,
    style: heat_text.HeatStyle.parse(style ?? heat_text.heatStyleBuild),
  );

  @override
  String get ageHelper =>
      'Explicit mode needs every character 18 or over. Under 18 turns romance '
      'off.';

  @override
  String get playerIsMinorNote =>
      'Your character is under 18, so romance and Explicit mode stay '
      'off, whatever is chosen here.';

  @override
  String importedOffMessage(List<String> titles) =>
      'Explicit mode was turned off for '
      '${titles.map((title) => '"$title"').join(', ')}: this '
      'device has not confirmed that you are 18 or older.';

  @override
  Widget modeSection({
    required ExplicitModeStore store,
    required bool value,
    required ValueChanged<bool> onChanged,
    required String heat,
    required ValueChanged<String> onHeatChanged,
    required bool enabled,
  }) => ExplicitModeSection(
    store: store,
    value: value,
    onChanged: onChanged,
    heat: heat,
    onHeatChanged: onHeatChanged,
    enabled: enabled,
  );

  @override
  Widget modeOnNotice({
    required List<SceneMember> missingAges,
    required ValueChanged<SceneMember>? onAddAge,
    required bool offersAddAge,
  }) => ExplicitModeOnNotice(
    missingAges: missingAges,
    onAddAge: onAddAge,
    offersAddAge: offersAddAge,
  );

  @override
  Widget refusalNotice({
    required RefusalFlagStore store,
    required String provider,
    required String model,
    bool inCampaign = false,
    Key? key,
  }) => RefusalFlagNotice(
    key: key,
    store: store,
    provider: provider,
    model: model,
    message: inCampaign
        ? RefusalFlagNotice.campaignMessage
        : RefusalFlagNotice.pickerMessage,
  );

  @override
  Widget refusalFallbackPicker({
    required CampaignSettingsForm form,
    required ModelRouter router,
    OpenRouterModelCatalog? catalog,
  }) => RefusalFallbackPicker(form: form, router: router, catalog: catalog);
}
