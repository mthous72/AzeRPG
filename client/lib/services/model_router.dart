/// Which provider, key and model each task uses (#446, epic #449).
///
/// A campaign stores a provider and a model for its story turns, and may
/// store another for its outline and its character cards
/// (`CampaignModelSettings.tasks`). [ModelRouter] turns a stored choice
/// into a chat client bound to that provider's key, built by
/// `AppServices.clientFor` / `clientForCatalog` (ADR-014), and the model to
/// ask. Services take a [TaskModels]; a test that gives one client gets a
/// [SingleClientModels], which plays everything as before #446.
///
/// A campaign may also name a backup for its story turns (#448), which
/// [TaskModels.backupFor] resolves only when the turns' provider reports a
/// free limit.
library;

import 'campaign_prompt_settings.dart';
import 'custom_providers.dart';
import 'inference_client.dart';
import 'openrouter_models.dart';
import 'paid_providers.dart';
import 'provider_catalog.dart';
import 'secure_key_store.dart';

export 'campaign_prompt_settings.dart'
    show ModelChoice, ModelTask, openRouterProviderId;

/// A model's name and the context it reads, as the device knows them
/// (#531).
class ModelContext {
  const ModelContext({required this.name, this.contextLength});

  /// The name shown for the model: its listed name, or its ID.
  final String name;

  /// The most tokens the model reads and writes in one request, or null
  /// when the device does not know it.
  final int? contextLength;
}

/// The client and model one task uses.
class TaskModel {
  const TaskModel({
    required this.client,
    required this.defaultModel,
    this.model,
    Future<ProviderLimits> Function()? limits,
    Future<ModelContext?> Function(String model)? context,
  }) : _limits = limits,
       _context = context;

  /// A client that reads and sends only its provider's key.
  final ChatClient client;

  /// The task's own model, when the task does not use the campaign's
  /// choice. Null: the campaign's model, as the engine reads it, or
  /// [defaultModel] when the campaign names none.
  final String? model;

  /// The provider's default model: OpenRouter's client default, or another
  /// provider's first free model in the catalog.
  final String defaultModel;

  /// The model to ask when the campaign's own choice is not read, as for
  /// character cards.
  String get modelOrDefault => model ?? defaultModel;

  /// Reads the provider's free limits as the catalog states them, for the
  /// message when one is reached (#448). Read only then, so a turn that
  /// works never loads the catalog for it.
  final Future<ProviderLimits> Function()? _limits;

  /// Finds a model's name and context on the device (#531): never asks the
  /// network.
  final Future<ModelContext?> Function(String model)? _context;

  /// [model]'s name and context, as the device knows them, or null when it
  /// knows neither (#531). Never asks the network, and never throws.
  Future<ModelContext?> contextOf(String model) async {
    final context = _context;
    if (context == null) return null;
    try {
      return await context(model);
    } catch (_) {
      return null;
    }
  }

  /// [error] with the provider's free limits in its message when it is a
  /// free limit, or with [model]'s name and context when the prompt was
  /// too long for it (#531); otherwise [error].
  Future<InferenceException> explain(
    InferenceException error, {
    String? model,
  }) async {
    if (error.isContextExceeded && model != null) {
      final known = await contextOf(model);
      return InferenceException.contextTooLong(
        model: known?.name ?? model,
        contextLength: known?.contextLength,
        httpStatus: error.httpStatus,
      );
    }
    final limits = _limits;
    if (!error.isLimit || limits == null) return error;
    try {
      return error.withLimits(await limits());
    } catch (_) {
      return error;
    }
  }
}

/// Whether a campaign's backup for story turns can be used (#448).
enum BackupState {
  /// The campaign names no backup.
  none,

  /// The backup is the provider and model that reported the limit.
  same,

  /// The backup cannot play now: no key, not on this device, or a missing
  /// setup value.
  notReady,

  /// The backup can play.
  ready;

  /// The word turn events record.
  String get word => switch (this) {
    none => 'none',
    same => 'same_as_turns',
    notReady => 'not_ready',
    ready => 'ready',
  };
}

/// A campaign's backup for story turns, resolved when the turns' provider
/// reports a free limit (#448).
class TurnBackup {
  const TurnBackup(this.state, {this.providerId, this.providerName, this.task});

  /// No backup is named.
  static const none = TurnBackup(BackupState.none);

  final BackupState state;

  /// The backup's provider ID, when one is named. Never a key.
  final String? providerId;

  /// The backup provider's name, for the player's message.
  final String? providerName;

  /// The client and model to play with, when [state] is
  /// [BackupState.ready].
  final TaskModel? task;
}

/// Finds the client and model for a task.
abstract interface class TaskModels {
  /// [task] of [campaignId]. Throws an [InferenceException] before anything
  /// is sent when the provider cannot be used, such as an unknown provider
  /// or a missing setup value.
  Future<TaskModel> forCampaign(String campaignId, ModelTask task);

  /// [task] outside a campaign, such as a character written before the
  /// campaign exists: the default campaign settings' choice.
  Future<TaskModel> forDefaults(ModelTask task);

  /// The backup for [campaignId]'s story turns (#448): whether one is named
  /// and can play now. Asked only after the turns' provider reports a free
  /// limit, so a turn that needs no backup reads no backup key.
  Future<TurnBackup> backupFor(String campaignId);

  /// The fallback for [campaignId]'s story turns that a model refused
  /// (#699): whether one is named and can play now. Asked only after a
  /// refusal.
  Future<TurnBackup> nsfwFallbackFor(String campaignId);
}

/// One client for every task and campaign, with the campaign's own model:
/// what services did before #446.
class SingleClientModels implements TaskModels {
  const SingleClientModels(this.client);

  final ChatClient client;

  TaskModel get _model => TaskModel(client: client, defaultModel: client.model);

  @override
  Future<TaskModel> forCampaign(String campaignId, ModelTask task) async =>
      _model;

  @override
  Future<TaskModel> forDefaults(ModelTask task) async => _model;

  @override
  Future<TurnBackup> backupFor(String campaignId) async => TurnBackup.none;

  @override
  Future<TurnBackup> nsfwFallbackFor(String campaignId) async =>
      TurnBackup.none;
}

/// A provider the model picker offers.
class ProviderOption {
  const ProviderOption({
    required this.id,
    required this.name,
    required this.hasKey,
  });

  final String id;
  final String name;
  final bool hasKey;
}

/// A model the model picker offers for a provider other than OpenRouter.
class ModelOption {
  const ModelOption({
    required this.id,
    required this.name,
    this.contextLength,
    this.vision = false,
    this.free = false,
    this.custom = false,
    this.paid = false,
  });

  final String id;
  final String name;

  /// The context length in tokens, when known.
  final int? contextLength;

  /// Whether it reads images, as the catalog says.
  final bool vision;

  /// Whether the catalog lists it as a free model. A model only the
  /// provider's live list names may not be free.
  final bool free;

  /// Whether it belongs to a custom provider (#447), where "free" means
  /// nothing: the player's own server or account.
  final bool custom;

  /// Whether it belongs to a built-in paid provider (#508): the player's
  /// own paid account.
  final bool paid;
}

/// A provider's models for the picker, with the reason its live list could
/// not be read, if it could not.
class ProviderModelList {
  const ProviderModelList({
    required this.models,
    this.liveError,
    this.custom = false,
    this.paid = false,
  });

  final List<ModelOption> models;
  final String? liveError;

  /// Whether these are a custom provider's models (#447): the ones the
  /// player saved, then its live list.
  final bool custom;

  /// Whether these are a built-in paid provider's models (#508): the ones
  /// AzeRPG suggests, then its live list.
  final bool paid;

  ModelOption? find(String id) {
    for (final model in models) {
      if (model.id == id) return model;
    }
    return null;
  }
}

/// Whether a provider can play now, as the play screen checks before a turn.
enum ProviderReadiness {
  /// Known, and its key is saved or it needs none.
  ready,

  /// Known, and no key is saved.
  noKey,

  /// Not a provider this device knows, such as a custom provider that was
  /// removed (#447).
  unknown,
}

/// Resolves stored choices to clients, and lists what the picker offers.
class ModelRouter implements TaskModels {
  ModelRouter({
    required SecureKeyStore keyStore,
    required Future<ProviderCatalog> Function() loadCatalog,
    required ChatClient openRouter,
    required Future<ChatClient> Function(CatalogProvider provider)
    clientForCatalog,
    required Future<CampaignModelSettings?> Function(String campaignId)
    campaignSettings,
    required Future<CampaignModelSettings?> Function() defaultSettings,
    Future<List<CustomProvider>> Function()? customProviders,
    ChatClient Function(CustomProvider provider)? clientForCustom,
    ChatClient Function(PaidProvider provider)? clientForPaid,
    Future<OpenRouterModelList?> Function()? openRouterModels,
  }) : _keyStore = keyStore,
       _openRouterModels = openRouterModels,
       _clientForPaid = clientForPaid,
       _customProviders = customProviders ?? (() async => const []),
       _clientForCustom = clientForCustom,
       _loadCatalog = loadCatalog,
       _openRouter = openRouter,
       _clientForCatalog = clientForCatalog,
       _campaignSettings = campaignSettings,
       _defaultSettings = defaultSettings;

  final SecureKeyStore _keyStore;
  final Future<ProviderCatalog> Function() _loadCatalog;
  final ChatClient _openRouter;
  final Future<ChatClient> Function(CatalogProvider provider) _clientForCatalog;
  final Future<CampaignModelSettings?> Function(String campaignId)
  _campaignSettings;
  final Future<CampaignModelSettings?> Function() _defaultSettings;
  final Future<List<CustomProvider>> Function() _customProviders;
  final ChatClient Function(CustomProvider provider)? _clientForCustom;

  /// Builds a built-in paid provider's client (#508). Null: paid providers
  /// are unknown here, as in a router built before them.
  final ChatClient Function(PaidProvider provider)? _clientForPaid;

  /// OpenRouter's model list as kept on the device, for its models'
  /// context (#531); null, or a null list, when none is kept. Never
  /// fetched here.
  final Future<OpenRouterModelList?> Function()? _openRouterModels;

  /// The built-in paid provider with [providerId] (#508), when this router
  /// can build its client.
  PaidProvider? _paid(String providerId) =>
      _clientForPaid == null ? null : paidProvider(providerId);

  /// The custom provider with [providerId] (#447), or null. Only `custom-`
  /// IDs are looked up; the catalog never has one.
  Future<CustomProvider?> _custom(String providerId) async {
    if (!CustomProvider.isCustomId(providerId)) return null;
    for (final provider in await _customProviders()) {
      if (provider.id == providerId) return provider;
    }
    return null;
  }

  ChatClient _customClient(CustomProvider provider) {
    final build = _clientForCustom;
    if (build == null) {
      throw InferenceException(
        '${provider.name} cannot be used here. Choose another provider.',
        code: InferenceException.unknownProvider,
      );
    }
    return build(provider);
  }

  @override
  Future<TaskModel> forCampaign(String campaignId, ModelTask task) async =>
      resolve(
        await _campaignSettings(campaignId) ?? const CampaignModelSettings(),
        task,
      );

  @override
  Future<TaskModel> forDefaults(ModelTask task) async =>
      resolve(await _readDefaults(), task);

  Future<CampaignModelSettings> _readDefaults() async {
    CampaignModelSettings? settings;
    try {
      settings = await _defaultSettings();
    } catch (_) {
      // Unreadable defaults: a new campaign would use the engine's too.
    }
    return settings ?? const CampaignModelSettings();
  }

  /// The client and model [task] uses with [settings].
  ///
  /// Story turns use the campaign's own choice, with its model read by the
  /// engine. A task with its own choice uses it. The outline otherwise
  /// uses the campaign's choice too; character cards use the campaign's
  /// provider with that provider's default model, as they used OpenRouter's
  /// default model before #446.
  Future<TaskModel> resolve(
    CampaignModelSettings settings,
    ModelTask task,
  ) async {
    final own = task == ModelTask.turns ? null : settings.tasks[task];
    final choice =
        own ??
        (task == ModelTask.characters
            ? ModelChoice(provider: settings.provider)
            : settings.turns);
    final separate = own != null || task == ModelTask.characters;
    return _resolveChoice(choice, separate);
  }

  /// For generation outside the turn engine, include the selected story model.
  Future<TaskModel> storyGenerator(String? campaignId) async {
    final settings = campaignId == null
        ? await _readDefaults()
        : await _campaignSettings(campaignId);
    return _resolveChoice(
      (settings ?? const CampaignModelSettings()).turns,
      true,
    );
  }

  Future<TaskModel> _resolveChoice(ModelChoice choice, bool separate) async {
    final (client, fallback) = await _client(choice.provider);
    return TaskModel(
      client: client,
      defaultModel: fallback,
      model: separate ? choice.model ?? fallback : null,
      limits: () => limitsFor(choice.provider),
      context: (model) => modelContextOf(choice.provider, model),
    );
  }

  @override
  Future<TurnBackup> backupFor(String campaignId) async => backupOf(
    await _campaignSettings(campaignId) ?? const CampaignModelSettings(),
  );

  /// The backup [settings] name for story turns, and whether it can play:
  /// never the turns' own provider and model, and only when it is ready
  /// ([readiness]) and resolves to a client.
  Future<TurnBackup> backupOf(CampaignModelSettings settings) =>
      _fallbackOf(settings, settings.backup);

  @override
  Future<TurnBackup> nsfwFallbackFor(String campaignId) async => _fallbackOf(
    await _campaignSettings(campaignId) ?? const CampaignModelSettings(),
    (await _campaignSettings(campaignId))?.nsfwFallback,
  );

  /// [backup], a backup or fallback [settings] name for story turns, and
  /// whether it can play (see [backupOf]).
  Future<TurnBackup> _fallbackOf(
    CampaignModelSettings settings,
    ModelChoice? backup,
  ) async {
    if (backup == null) return TurnBackup.none;
    final id = backup.provider;
    final name = await providerName(id);
    TurnBackup state(BackupState state, [TaskModel? task]) =>
        TurnBackup(state, providerId: id, providerName: name, task: task);
    if (id == settings.provider && backup.model == settings.model) {
      return state(BackupState.same);
    }
    if (await readiness(id) != ProviderReadiness.ready) {
      return state(BackupState.notReady);
    }
    final ChatClient client;
    final String fallback;
    try {
      (client, fallback) = await _client(id);
    } on InferenceException {
      return state(BackupState.notReady);
    }
    final model = backup.model ?? fallback;
    // Both left to the same provider's default is the same model too.
    if (id == settings.provider && model == (settings.model ?? fallback)) {
      return state(BackupState.same);
    }
    return state(
      BackupState.ready,
      TaskModel(
        client: client,
        defaultModel: fallback,
        model: model,
        limits: () => limitsFor(id),
        context: (model) => modelContextOf(id, model),
      ),
    );
  }

  /// [providerId]'s free limits as the bundled catalog states them; none
  /// for a custom provider, or when the catalog cannot be read.
  Future<ProviderLimits> limitsFor(String providerId) async {
    if (CustomProvider.isCustomId(providerId)) return ProviderLimits.none;
    if (_paid(providerId) != null) return ProviderLimits.none;
    try {
      final provider = (await _loadCatalog()).provider(providerId);
      return provider == null
          ? ProviderLimits.none
          : ProviderLimits(rate: provider.rateLimit, quota: provider.quota);
    } catch (_) {
      return ProviderLimits.none;
    }
  }

  /// [providerId]'s default model, without building a client or asking the
  /// network (#510): OpenRouter's client default, a paid provider's first
  /// suggested model, a custom provider's first saved model, or the
  /// catalog's first free model. Null when the provider is unknown here,
  /// has no model, or cannot be read.
  Future<String?> defaultModelOf(String providerId) async {
    try {
      if (providerId == openRouterProviderId) return _openRouter.model;
      if (_paid(providerId) case final paid?) return paid.defaultModel;
      if (CustomProvider.isCustomId(providerId)) {
        final custom = await _custom(providerId);
        return custom == null || custom.models.isEmpty
            ? null
            : custom.defaultModelId;
      }
      return (await _loadCatalog())
          .provider(providerId)
          ?.models
          .firstOrNull
          ?.id;
    } catch (_) {
      return null;
    }
  }

  /// The name shown for [providerId]'s model [modelId] (#510): a paid
  /// provider's suggested name or the catalog's; otherwise [modelId]
  /// itself. No live list is read.
  Future<String> modelNameOf(String providerId, String modelId) async {
    if (_paid(providerId) case final paid?) {
      for (final model in paid.suggested) {
        if (model.id == modelId) return model.name;
      }
      return modelId;
    }
    if (providerId == openRouterProviderId ||
        CustomProvider.isCustomId(providerId)) {
      return modelId;
    }
    try {
      for (final model
          in (await _loadCatalog()).provider(providerId)?.models ??
              const <CatalogModel>[]) {
        if (model.id == modelId) return model.name;
      }
    } catch (_) {
      // The ID is name enough.
    }
    return modelId;
  }

  /// [providerId]'s model [modelId]: its name and context as the device
  /// knows them (#531), without asking the network. The context is
  /// OpenRouter's kept model list's, a paid provider's suggested model's or
  /// the catalog's; a custom provider's, or a model only a live list
  /// names, is unknown (null).
  Future<ModelContext> modelContextOf(String providerId, String modelId) async {
    if (providerId == openRouterProviderId) {
      OpenRouterModel? listed;
      try {
        listed = (await _openRouterModels?.call())?.find(modelId);
      } catch (_) {
        // Unknown: the turn is sent as before.
      }
      return ModelContext(
        name: listed?.name ?? modelId,
        contextLength: listed?.contextLength,
      );
    }
    if (_paid(providerId) case final paid?) {
      for (final model in paid.suggested) {
        if (model.id == modelId) {
          return ModelContext(
            name: model.name,
            contextLength: model.contextLength,
          );
        }
      }
      return ModelContext(name: modelId);
    }
    if (CustomProvider.isCustomId(providerId)) {
      return ModelContext(name: modelId);
    }
    try {
      for (final model
          in (await _loadCatalog()).provider(providerId)?.models ??
              const <CatalogModel>[]) {
        if (model.id == modelId) {
          return ModelContext(
            name: model.name,
            contextLength: model.contextLength,
          );
        }
      }
    } catch (_) {
      // Unknown.
    }
    return ModelContext(name: modelId);
  }

  /// The story turns' model [settings] choose (its default when they name
  /// none), with its name and context as [modelContextOf] finds them
  /// (#531); null when the provider has no default model here.
  Future<ModelContext?> turnsModelContext(
    CampaignModelSettings settings,
  ) async {
    final model = settings.model ?? await defaultModelOf(settings.provider);
    if (model == null) return null;
    return modelContextOf(settings.provider, model);
  }

  /// A client for [providerId] and that provider's default model.
  Future<(ChatClient, String)> _client(String providerId) async {
    if (providerId == openRouterProviderId) {
      return (_openRouter, (await defaultModelOf(providerId))!);
    }
    if (_paid(providerId) case final paid?) {
      return (_clientForPaid!(paid), (await defaultModelOf(providerId))!);
    }
    if (CustomProvider.isCustomId(providerId)) {
      final custom = await _custom(providerId);
      if (custom == null) {
        // Removed from this device, or never imported (#447).
        throw InferenceException(
          'This campaign uses a custom provider that is not on this '
          'device ($providerId). Add it again on the Providers page, or '
          'choose another provider.',
          code: InferenceException.unknownProvider,
        );
      }
      if (custom.models.isEmpty) {
        throw InferenceException(
          '${custom.name} has no model saved. Add a model ID on the '
          'Providers page, or choose another provider.',
          code: InferenceException.setupMissing,
        );
      }
      return (_customClient(custom), custom.defaultModelId);
    }
    final provider = (await _loadCatalog()).provider(providerId);
    if (provider == null) {
      throw InferenceException(
        'This choice names a provider AzeRPG does not know '
        '($providerId). Choose another provider.',
        code: InferenceException.unknownProvider,
      );
    }
    try {
      return (await _clientForCatalog(provider), provider.models.first.id);
    } on ArgumentError {
      throw InferenceException(
        '${provider.name} needs its account details. Save them on the '
        'Providers page, or choose another provider.',
        code: InferenceException.setupMissing,
      );
    }
  }

  /// Whether a key is saved for [providerId]. A key that cannot be read
  /// counts as missing: nothing could be played with it.
  Future<bool> hasKey(String providerId) async {
    try {
      if (providerId == openRouterProviderId) {
        final key = await _keyStore.readOpenRouterKey();
        return key != null && key.trim().isNotEmpty;
      }
      return (await _keyStore.providersWithKeys([providerId]))
          .contains(providerId);
    } catch (_) {
      return false;
    }
  }

  /// Whether [providerId] can play now: known, with a key saved or none
  /// needed. Checked before a turn, so a campaign whose provider was
  /// removed or has no key never fails part-way through one.
  Future<ProviderReadiness> readiness(String providerId) async {
    try {
      if (_paid(providerId) != null) {
        // Known: only its key decides.
      } else if (CustomProvider.isCustomId(providerId)) {
        final custom = await _custom(providerId);
        if (custom == null) return ProviderReadiness.unknown;
        if (!custom.needsKey) return ProviderReadiness.ready;
      } else if (providerId != openRouterProviderId &&
          (await _loadCatalog()).provider(providerId) == null) {
        return ProviderReadiness.unknown;
      }
    } catch (_) {
      return ProviderReadiness.noKey;
    }
    return await hasKey(providerId)
        ? ProviderReadiness.ready
        : ProviderReadiness.noKey;
  }

  /// The name shown for [providerId]: the catalog's or the custom
  /// provider's, or the ID itself for a provider this device does not know.
  Future<String> providerName(String providerId) async {
    if (providerId == openRouterProviderId) {
      return InferenceProvider.openRouter.name;
    }
    if (_paid(providerId) case final paid?) return paid.name;
    try {
      if (await _custom(providerId) case final custom?) return custom.name;
    } catch (_) {
      return providerId;
    }
    try {
      return (await _loadCatalog()).provider(providerId)?.name ?? providerId;
    } catch (_) {
      return providerId;
    }
  }

  /// The providers that can play: those with a key, and custom providers
  /// that need none (#447). OpenRouter first and the rest by name.
  Future<List<ProviderOption>> providerOptions() async {
    final catalog = await _loadCatalog();
    final customs = await _customProviders();
    final names = {
      openRouterProviderId: InferenceProvider.openRouter.name,
      if (_clientForPaid != null)
        for (final provider in paidProviders) provider.id: provider.name,
      for (final provider in catalog.providers)
        if (provider.id != openRouterProviderId) provider.id: provider.name,
      for (final provider in customs) provider.id: provider.name,
    };
    final keyless = {
      for (final provider in customs)
        if (!provider.needsKey) provider.id,
    };
    final withKeys = await _keyStore.providersWithKeys(names.keys);
    final options = [
      for (final MapEntry(key: id, value: name) in names.entries)
        if (withKeys.contains(id) || keyless.contains(id))
          ProviderOption(id: id, name: name, hasKey: withKeys.contains(id)),
    ];
    return options..sort((a, b) {
      if (a.id == openRouterProviderId) return -1;
      if (b.id == openRouterProviderId) return 1;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
  }

  /// [providerId]'s models: the catalog's free models, then those only its
  /// live `/models` list names, when it has one and a key is saved.
  /// OpenRouter's priced list is `OpenRouterModelCatalog`'s.
  Future<ProviderModelList> modelsFor(String providerId) async {
    if (_paid(providerId) case final paid?) return _paidModels(paid);
    if (CustomProvider.isCustomId(providerId)) {
      return _customModels(providerId);
    }
    final provider = (await _loadCatalog()).provider(providerId);
    if (provider == null) return const ProviderModelList(models: []);
    final models = [
      for (final model in provider.models)
        ModelOption(
          id: model.id,
          name: model.name,
          contextLength: model.contextLength,
          vision: model.vision,
          free: true,
        ),
    ];
    String? liveError;
    if (await hasKey(providerId)) {
      try {
        final client = await _clientForCatalog(provider);
        if (client.provider.listsModels) {
          final known = {for (final model in models) model.id};
          for (final live in await client.listModels()) {
            if (known.add(live.id)) {
              models.add(
                ModelOption(
                  id: live.id,
                  name: live.name,
                  contextLength: live.contextLength,
                ),
              );
            }
          }
        }
      } on InferenceException catch (error) {
        liveError = error.message;
      } on ArgumentError {
        liveError = '${provider.name} needs its account details first.';
      } catch (_) {
        liveError = "Could not load ${provider.name}'s model list.";
      }
    }
    return ProviderModelList(models: models, liveError: liveError);
  }

  /// A paid provider's models (#508): those AzeRPG suggests, then the chat
  /// models only its live `/models` list names, when a key is saved.
  Future<ProviderModelList> _paidModels(PaidProvider provider) async {
    final models = [
      for (final model in provider.suggested)
        ModelOption(
          id: model.id,
          name: model.name,
          contextLength: model.contextLength,
          paid: true,
        ),
    ];
    String? liveError;
    if (await hasKey(provider.id)) {
      final client = _clientForPaid!(provider);
      try {
        final known = {for (final model in models) model.id};
        for (final live in await client.listModels()) {
          if (provider.offers(live.id) && known.add(live.id)) {
            models.add(
              ModelOption(
                id: live.id,
                name: live.name,
                contextLength: live.contextLength,
                paid: true,
              ),
            );
          }
        }
      } on InferenceException catch (error) {
        liveError = error.message;
      } catch (_) {
        liveError = "Could not load ${provider.name}'s model list.";
      }
    }
    return ProviderModelList(models: models, liveError: liveError, paid: true);
  }

  /// A custom provider's models: those the player saved, then those only
  /// its live `/models` list names, when it can be asked.
  Future<ProviderModelList> _customModels(String providerId) async {
    final provider = await _custom(providerId);
    if (provider == null) return const ProviderModelList(models: []);
    final models = [
      for (final id in provider.models)
        ModelOption(id: id, name: id, custom: true),
    ];
    String? liveError;
    if (await readiness(providerId) == ProviderReadiness.ready) {
      try {
        final known = {...provider.models};
        for (final live in await _customClient(provider).listModels()) {
          if (known.add(live.id)) {
            models.add(
              ModelOption(
                id: live.id,
                name: live.name,
                contextLength: live.contextLength,
                custom: true,
              ),
            );
          }
        }
      } on InferenceException catch (error) {
        liveError = error.message;
      } catch (_) {
        liveError = "Could not load ${provider.name}'s model list.";
      }
    }
    return ProviderModelList(
      models: models,
      liveError: liveError,
      custom: true,
    );
  }
}
