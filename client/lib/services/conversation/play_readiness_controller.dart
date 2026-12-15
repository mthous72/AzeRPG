import 'dart:async';

import 'package:flutter/foundation.dart';

import '../campaigns/campaign_model_settings_service.dart';
import '../campaigns/default_models_service.dart';
import '../model_router.dart';
import '../secure_key_store.dart';

/// Whether a campaign can play on this device (#574), beside the
/// [ConversationController] that plays it: whether the campaign's provider
/// has its key (#323, #446), whether that provider is still on this device
/// (#447), and how the campaign's models differ from the default models
/// (#510). The play screen shows its banners and notice from this, and
/// starts the opening turn only when [canPlay].
///
/// Everything here is checked in direct mode only: offline there is no key
/// and no model to check.
class PlayReadinessController extends ChangeNotifier {
  PlayReadinessController({
    required this.campaignId,
    required this.direct,
    this.advancedFeatures = true,
    this.keyStore,
    this.providers,
    this.modelSettings,
    this.defaultModels,
  });

  final String campaignId;

  /// Whether turns are played directly with a provider. Offline, nothing
  /// is checked.
  final bool direct;

  /// Whether the default-models check compares the outline and character
  /// card models too, not only the story turns.
  final bool advancedFeatures;

  /// Where the keys are saved. Null skips the key check.
  final SecureKeyStore? keyStore;

  /// The campaign's provider choices (#446). Null: OpenRouter only.
  final ModelRouter? providers;

  /// Reads the campaign's provider. Null: OpenRouter.
  final CampaignModelSettingsService? modelSettings;

  /// Compares the campaign's models with the default models (#510). Null:
  /// no notice.
  final DefaultModelsService? defaultModels;

  bool _disposed = false;

  /// Whether the campaign's provider has a key, or needs none: null while
  /// it is checked or when there is nothing to check.
  bool? get connected => _connected;
  bool? _connected;

  /// The campaign's provider when it is not OpenRouter, for the banner
  /// that says its key is missing and the tokens-only usage line (#446);
  /// null for OpenRouter.
  String? get providerName => _providerName;
  String? _providerName;

  /// Whether the campaign's provider is not on this device, such as a
  /// custom provider that was removed (#447).
  bool get providerUnknown => _providerUnknown;
  bool _providerUnknown = false;

  /// How the campaign's models differ from the default models (#510), or
  /// null for no notice.
  DefaultModelsCheck? get defaultsCheck => _defaultsCheck;
  DefaultModelsCheck? _defaultsCheck;

  /// Whether the player chose Keep or Don't ask: no notice until the
  /// screen opens again.
  bool _defaultsKept = false;

  /// Whether the last turn ended in an error, so a new one rechecks the
  /// key once.
  bool _hadError = false;

  /// Whether a turn may be played: not while the key is known to be
  /// missing (#323). The [ConversationController] checks the rest.
  bool get canPlay => _connected != false;

  /// Reads whether the campaign's provider has a key. A key that cannot be
  /// read counts as missing: no turn could be played with it. A provider
  /// that needs no key is ready without one (#447).
  Future<void> checkConnection() async {
    final keyStore = this.keyStore;
    if (!direct || keyStore == null) return;
    final provider = await campaignProvider();
    final router = providers;
    bool connected;
    String? name;
    var unknown = false;
    if (provider == openRouterProviderId || router == null) {
      try {
        final key = await keyStore.readOpenRouterKey();
        connected = key != null && key.trim().isNotEmpty;
      } catch (_) {
        connected = false;
      }
    } else {
      final readiness = await router.readiness(provider);
      connected = readiness == ProviderReadiness.ready;
      unknown = readiness == ProviderReadiness.unknown;
      name = await router.providerName(provider);
    }
    if (_disposed) return;
    if (connected != _connected ||
        name != _providerName ||
        unknown != _providerUnknown) {
      _connected = connected;
      _providerName = name;
      _providerUnknown = unknown;
      notifyListeners();
    }
  }

  /// Checks the key again, and returns whether play just became possible:
  /// the key was missing and now is not. After a change of provider or
  /// key, the screen then plays the opening it held back.
  Future<bool> recheckConnection() async {
    final wasConnected = _connected;
    await checkConnection();
    return wasConnected == false && canPlay;
  }

  /// The provider the campaign's turns use: OpenRouter unless the campaign
  /// names another (#446), or when it cannot be read.
  Future<String> campaignProvider() async {
    final settings = modelSettings;
    if (providers == null || settings == null) return openRouterProviderId;
    try {
      return (await settings.load(campaignId)).provider;
    } catch (_) {
      return openRouterProviderId;
    }
  }

  /// Records whether the conversation shows an error. A new error rechecks
  /// the key: it may have been deleted since the screen opened.
  void turnErrorChanged({required bool hasError}) {
    if (hasError && !_hadError) unawaited(checkConnection());
    _hadError = hasError;
  }

  /// Checks whether the campaign's models differ from the default models
  /// (#510), unless the player chose Keep or Don't ask.
  Future<void> checkDefaults() async {
    final service = defaultModels;
    if (!direct || service == null || _defaultsKept) return;
    final check = await service.check(campaignId, advanced: advancedFeatures);
    if (_disposed || _defaultsKept) return;
    _defaultsCheck = check;
    notifyListeners();
  }

  /// Use my defaults: the campaign plays with the default models from its
  /// next turn (#510). Hides the notice and returns null, or returns what
  /// went wrong and keeps the notice. The provider may have changed: call
  /// [recheckConnection] after.
  Future<String?> useDefaults() async {
    final service = defaultModels;
    if (service == null) return 'The default models could not be used.';
    try {
      await service.useDefaults(campaignId);
    } on CampaignModelSettingsException catch (error) {
      return error.message;
    } catch (_) {
      return 'The default models could not be used.';
    }
    if (_disposed) return null;
    _defaultsCheck = null;
    notifyListeners();
    return null;
  }

  /// Keep: hides the notice until the screen opens again (#510).
  void keepModels() {
    _defaultsKept = true;
    _defaultsCheck = null;
    notifyListeners();
  }

  /// Don't ask for this campaign: hides the notice until the default
  /// models change from those [check] compared (#510). A failed write
  /// hides it for this visit only.
  Future<void> dontAskDefaults(DefaultModelsCheck check) async {
    keepModels();
    try {
      await defaultModels?.dontAsk(campaignId, check);
    } catch (_) {
      // Hidden for this visit; it may ask again next time.
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
