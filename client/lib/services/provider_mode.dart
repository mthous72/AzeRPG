/// Where campaigns are stored and where turns are generated.
///
/// Set at build time with `--dart-define=AZERPG_PROVIDER_MODE=<mode>`.
enum ProviderMode {
  /// Local storage and deterministic offline turns. No network.
  offline,

  /// Campaigns, characters and turns live on the AzeRPG backend.
  backend,

  /// Local storage; turns stream straight from OpenRouter with the stored key.
  direct;

  static ProviderMode parse(String value) =>
      switch (value.trim().toLowerCase()) {
        'backend' => ProviderMode.backend,
        'direct' => ProviderMode.direct,
        _ => ProviderMode.offline,
      };

  /// Whether campaigns, characters and turns are kept in the local database.
  bool get storesLocally => this != ProviderMode.backend;
}

const configuredProviderMode = String.fromEnvironment(
  'AZERPG_PROVIDER_MODE',
  defaultValue: 'offline',
);

const configuredApiUrl = String.fromEnvironment(
  'AZERPG_API_URL',
  defaultValue: 'http://localhost:8000',
);
