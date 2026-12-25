// The bundled catalog of free inference providers and their free chat models
// (#443, epic #449), from Awesome Free AI APIs by @RitOnchain, CC BY 4.0.
// The asset is made by tools/providers/refresh_catalog.py and is never
// downloaded at run time. See client/assets/providers/LICENSE.txt and
// CREDITS.md.
import 'dart:convert';

import 'package:flutter/services.dart';

import 'inference_provider.dart';

/// How long a provider's free offer lasts, as the source sorts them.
enum ProviderTier {
  /// Free with no end date.
  permanent,

  /// A free allowance that refills, such as a daily request limit.
  renewable,

  /// A one-off trial credit.
  trial,
}

/// One free chat model of a catalog provider.
class CatalogModel {
  const CatalogModel({
    required this.id,
    required this.name,
    this.contextLength,
    this.vision = false,
  });

  factory CatalogModel.fromJson(Map<String, dynamic> json) {
    final id = _string(json, 'id');
    if (id.isEmpty || id.contains(RegExp(r'[^\x21-\x7e]'))) {
      throw FormatException('Bad model ID: "$id"');
    }
    final context = json['context'];
    if (context != null && (context is! int || context <= 0)) {
      throw FormatException('Bad context length for $id: $context');
    }
    final name = _string(json, 'name');
    return CatalogModel(
      id: id,
      name: name.isEmpty ? id : name,
      contextLength: context as int?,
      vision: _bool(json, 'vision'),
    );
  }

  /// The ID sent as a request's `model`.
  final String id;
  final String name;

  /// The context window in tokens, when the source gives it.
  final int? contextLength;

  /// Whether the model reads images.
  final bool vision;
}

/// A free provider from the catalog: the facts a player needs to sign up,
/// and where its OpenAI-compatible API is.
class CatalogProvider {
  const CatalogProvider({
    required this.id,
    required this.name,
    required this.tier,
    required this.baseUrl,
    required this.verified,
    required this.models,
    this.website,
    this.keyUrl,
    this.extraSetup = '',
    this.freeOffer = '',
    this.rateLimit = '',
    this.quota = '',
    this.signup = '',
    this.needsCard = false,
    this.needsPhone = false,
    this.notes = '',
    this.flags = const [],
  });

  factory CatalogProvider.fromJson(Map<String, dynamic> json) {
    final id = _string(json, 'id');
    // `custom-` IDs belong to the player's own providers (#447).
    if (!InferenceProvider.idPattern.hasMatch(id) ||
        id.startsWith(customIdPrefix)) {
      throw FormatException('Bad provider ID: "$id"');
    }
    final tierName = _string(json, 'tier');
    final tier = ProviderTier.values.asNameMap()[tierName];
    if (tier == null) throw FormatException('Unknown tier for $id: $tierName');
    final baseUrl = _string(json, 'base_url');
    _checkHttps(baseUrl.replaceAll(_placeholder, 'x'), id);
    final verified = DateTime.tryParse(_string(json, 'verified'));
    if (verified == null) throw FormatException('Bad verified date for $id');
    final models = [
      for (final model in _list(json, 'models'))
        CatalogModel.fromJson(model as Map<String, dynamic>),
    ];
    if (models.isEmpty) throw FormatException('No free chat model for $id');
    return CatalogProvider(
      id: id,
      name: _string(json, 'name'),
      tier: tier,
      website: _optionalUrl(json, 'website', id),
      keyUrl: _optionalUrl(json, 'key_url', id),
      baseUrl: baseUrl,
      extraSetup: _string(json, 'extra_setup'),
      freeOffer: _string(json, 'free_offer'),
      rateLimit: _string(json, 'rate_limit'),
      quota: _string(json, 'quota'),
      signup: _string(json, 'signup'),
      needsCard: _bool(json, 'card'),
      needsPhone: _bool(json, 'phone'),
      notes: _string(json, 'notes'),
      verified: verified,
      flags: [for (final flag in _list(json, 'flags')) flag as String],
      models: models,
    );
  }

  /// The source's stable ID, such as `groq`; the same as the
  /// [InferenceProvider.id] it becomes.
  final String id;
  final String name;
  final ProviderTier tier;
  final String? website;

  /// Where a player signs up for a key.
  final String? keyUrl;

  /// The OpenAI-compatible API root. It may hold placeholders such as
  /// `{account_id}` (Cloudflare), named by [setupFields].
  final String baseUrl;

  /// What the player must set up besides the key, in the source's words.
  final String extraSetup;
  final String freeOffer;
  final String rateLimit;
  final String quota;

  /// How to sign up, in the source's words.
  final String signup;
  final bool needsCard;
  final bool needsPhone;
  final String notes;

  /// The day the source last checked this provider.
  final DateTime verified;

  /// The source's warnings for players, such as `logs-prompts`,
  /// `limited-time` or `models-unconfirmed`.
  final List<String> flags;

  /// The free chat models, by ID.
  final List<CatalogModel> models;

  /// The link to send a player to for a key: the key page, else the website.
  String? get signUpUrl => keyUrl ?? website;

  /// The placeholders in [baseUrl] a player must fill in, such as
  /// `account_id`. Empty for most providers.
  List<String> get setupFields => [
    for (final match in _placeholder.allMatches(baseUrl)) match.group(1)!,
  ];

  /// The description the one chat client (ADR-014) uses for this provider.
  ///
  /// OpenRouter keeps its built-in [InferenceProvider.openRouter] (key check
  /// at `/key`, cost, `X-Title`); the catalog only adds facts such as its
  /// sign-up link and limits. Every other provider is a plain
  /// OpenAI-compatible one: its key is tested with an authenticated
  /// `GET /models`, usage is asked for with `stream_options` and no cost is
  /// read.
  ///
  /// [setup] gives a value for each of [setupFields]. A value may hold only
  /// letters, digits, `-` and `_`, so it cannot move the request to another
  /// host or path. Throws an [ArgumentError] when one is missing or bad.
  InferenceProvider toInferenceProvider({
    Map<String, String> setup = const {},
  }) {
    if (id == InferenceProvider.openRouter.id) {
      return InferenceProvider.openRouter;
    }
    final url = baseUrl.replaceAllMapped(_placeholder, (match) {
      final field = match.group(1)!;
      final value = setup[field]?.trim() ?? '';
      if (!setupValuePattern.hasMatch(value)) {
        throw ArgumentError.value(
          value,
          field,
          value.isEmpty ? 'Missing for $name' : 'Not valid',
        );
      }
      return value;
    });
    return InferenceProvider(
      id: id,
      name: name,
      baseUrl: url,
      // Its models think before they answer, unlike most of the catalog's,
      // and their thinking counts toward the output limit (#1164).
      reasoning: id == InferenceProvider.googleAiStudioId
          ? ReasoningControl.googleEffort
          : ReasoningControl.none,
    );
  }

  /// The start of every custom provider's ID (#447), which no catalog
  /// provider's ID may have, so the two can never collide.
  static const customIdPrefix = 'custom-';

  static final _placeholder = RegExp(r'\{([a-z][a-z0-9_]{0,31})\}');

  /// What a setup field's name may hold, as a placeholder in [baseUrl].
  static final setupFieldPattern = RegExp(r'^[a-z][a-z0-9_]{0,31}$');

  /// What a setup value may hold: letters, digits, `-` and `_`, so it cannot
  /// change the host or path a key is sent to.
  static final setupValuePattern = RegExp(r'^[A-Za-z0-9_-]{1,128}$');
}

/// The whole catalog, with its source and attribution.
class ProviderCatalog {
  const ProviderCatalog({
    required this.providers,
    required this.verified,
    required this.attribution,
    required this.sourceUrl,
    required this.licenseUrl,
    required this.changes,
    required this.sourceCommit,
  });

  factory ProviderCatalog.fromJson(Map<String, dynamic> json) {
    if (json['format'] != format) {
      throw FormatException('Unknown catalog format: ${json['format']}');
    }
    final source = json['source'] as Map<String, dynamic>;
    final verified = DateTime.tryParse(_string(json, 'verified'));
    if (verified == null) throw const FormatException('Bad verified date');
    final providers = [
      for (final provider in _list(json, 'providers'))
        CatalogProvider.fromJson(provider as Map<String, dynamic>),
    ];
    final ids = providers.map((provider) => provider.id).toSet();
    if (ids.length != providers.length) {
      throw const FormatException('Duplicate provider IDs');
    }
    return ProviderCatalog(
      providers: providers,
      verified: verified,
      attribution: _string(source, 'attribution'),
      sourceUrl: _string(source, 'url'),
      licenseUrl: _string(source, 'license_url'),
      changes: _string(source, 'changes'),
      sourceCommit: _string(source, 'commit'),
    );
  }

  /// The asset format this code reads.
  static const format = 1;

  /// The providers, by ID.
  final List<CatalogProvider> providers;

  /// The newest day the source verified a provider.
  final DateTime verified;

  /// "Awesome Free AI APIs by @RitOnchain, CC BY 4.0".
  final String attribution;
  final String sourceUrl;
  final String licenseUrl;

  /// How AzeRPG changed the data, as CC BY 4.0 asks.
  final String changes;

  /// The source commit the data was taken from.
  final String sourceCommit;

  /// The provider with [id], or null.
  CatalogProvider? provider(String id) {
    for (final provider in providers) {
      if (provider.id == id) return provider;
    }
    return null;
  }
}

/// Reads `assets/providers/free-providers.json` once and keeps the catalog.
class ProviderCatalogLoader {
  ProviderCatalogLoader({this._bundle});

  /// The app's loader: the asset is decoded at most once per run.
  static final shared = ProviderCatalogLoader();

  /// The bundled catalog.
  static const asset = 'assets/providers/free-providers.json';

  final AssetBundle? _bundle;
  Future<ProviderCatalog>? _catalog;

  /// The catalog. A failed load is not kept, so a later call tries again.
  Future<ProviderCatalog> load() => _catalog ??= _load().then(
    (catalog) => catalog,
    onError: (Object error, StackTrace stack) {
      _catalog = null;
      Error.throwWithStackTrace(error, stack);
    },
  );

  Future<ProviderCatalog> _load() async {
    final text = await (_bundle ?? rootBundle).loadString(asset);
    return ProviderCatalog.fromJson(jsonDecode(text) as Map<String, dynamic>);
  }
}

String _string(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null) return '';
  if (value is! String) throw FormatException('"$key" is not text');
  return value;
}

bool _bool(Map<String, dynamic> json, String key) {
  final value = json[key] ?? false;
  if (value is! bool) throw FormatException('"$key" is not true or false');
  return value;
}

List<dynamic> _list(Map<String, dynamic> json, String key) {
  final value = json[key] ?? const [];
  if (value is! List) throw FormatException('"$key" is not a list');
  return value;
}

String? _optionalUrl(Map<String, dynamic> json, String key, String id) {
  final value = _string(json, key);
  if (value.isEmpty) return null;
  _checkHttps(value, id);
  return value;
}

void _checkHttps(String url, String id) {
  final uri = Uri.tryParse(url);
  if (uri == null ||
      uri.scheme != 'https' ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty) {
    throw FormatException('Not an https URL for $id: $url');
  }
}
