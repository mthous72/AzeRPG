import 'package:flutter/foundation.dart' show kDebugMode;

/// Where campaigns are stored and where turns are generated.
///
/// Set at build time with `--dart-define=AZERPG_PROVIDER_MODE=<mode>`. With
/// no define, release and profile builds are direct and debug builds, which
/// include `flutter test`, are offline (#438).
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

  /// The mode a build runs in: [defined] when it is given, otherwise offline
  /// for a [debugBuild] and direct for a release or profile build (#438).
  static ProviderMode resolve(String defined, {required bool debugBuild}) =>
      defined.trim().isEmpty
          ? (debugBuild ? ProviderMode.offline : ProviderMode.direct)
          : parse(defined);
}

/// `--dart-define=AZERPG_PROVIDER_MODE`, empty when the build did not set it.
const configuredProviderMode = String.fromEnvironment('AZERPG_PROVIDER_MODE');

/// The mode this build runs in.
final configuredMode =
    ProviderMode.resolve(configuredProviderMode, debugBuild: kDebugMode);
