/// Where campaigns are stored and where turns are generated.
///
/// Set at build time with `--dart-define=AZERPG_PROVIDER_MODE=<mode>`.
enum ProviderMode {
  /// Local storage and deterministic offline turns. No network.
  offline,

  /// Local storage; turns stream straight from OpenRouter with the stored key.
  direct;

  /// The mode named [value]; offline for any other value. Every build keeps
  /// its campaigns on the device (ADR-010).
  static ProviderMode parse(String value) =>
      switch (value.trim().toLowerCase()) {
        'direct' => ProviderMode.direct,
        _ => ProviderMode.offline,
      };
}

const configuredProviderMode = String.fromEnvironment(
  'AZERPG_PROVIDER_MODE',
  defaultValue: 'offline',
);
