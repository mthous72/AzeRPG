/// Where campaigns are stored and where turns are generated.
///
/// Set at build time with `--dart-define=AZERPG_PROVIDER_MODE=<mode>`.
enum ProviderMode {
  /// Local storage and deterministic offline turns. No network.
  offline,

  /// Campaigns, characters and turns live on the AzeRPG backend. For the
  /// web build only (ADR-009): see [supportedOn].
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

  /// Whether a build for the web ([web]) or for Android or desktop may run
  /// in this mode. The Android and desktop apps run the engine themselves
  /// and have no backend mode (ADR-009); only the web build, which has no
  /// local database, uses the backend.
  ///
  /// The web build in a local mode is not refused here: it starts and
  /// says what it needs (see `AppServices.storageUnavailable`).
  bool supportedOn({required bool web}) => this != ProviderMode.backend || web;
}

const configuredProviderMode = String.fromEnvironment(
  'AZERPG_PROVIDER_MODE',
  defaultValue: 'offline',
);

const configuredApiUrl = String.fromEnvironment(
  'AZERPG_API_URL',
  defaultValue: 'http://localhost:8000',
);
