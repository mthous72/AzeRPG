// The licenses of what the app bundles (#371): AzeRPG's own license, the
// GNU AGPL-3.0 (#662), first, then each font's SIL Open Font
// License, which must travel with the font, the art credits, and the game
// rules content's attribution (the SRD 5.2.1, CC-BY-4.0, #406) and the free
// provider catalog's (Awesome Free AI APIs, CC BY 4.0, #443), and the
// Android audio player's (AndroidX Media3, Apache-2.0, #813) and the
// on-device voice's (Kokoro, sherpa-onnx, ONNX Runtime, #898) and the memory
// model's (bge-base-en-v1.5, #1088) and the portrait check's (JoyTag, #1372).
// Flutter's license page lists them beside the packages it collects itself. See
// CREDITS.md.
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// One bundled license: the names it is listed under and its text asset.
typedef BundledLicense = ({List<String> packages, String asset});

/// Every bundled license. test/bundled_licenses_test.dart checks that each
/// font folder and each image folder is covered and each asset is declared.
const bundledLicenses = <BundledLicense>[
  // A copy of the root LICENSE: Flutter bundles only files under client/.
  (packages: [appLicensePackage], asset: 'assets/license/LICENSE.txt'),
  (
    packages: ['IM Fell English'],
    asset: 'assets/fonts/im_fell_english/OFL.txt',
  ),
  (packages: ['Spectral'], asset: 'assets/fonts/spectral/OFL.txt'),
  (packages: ['AzeRPG artwork'], asset: 'assets/credits/art.txt'),
  (
    packages: ['System Reference Document 5.2.1'],
    asset: 'assets/srd/LICENSE.txt',
  ),
  (
    packages: [providerCatalogAttribution],
    asset: 'assets/providers/LICENSE.txt',
  ),
  // ExoPlayer, which the Android audio player uses (#813): a Gradle
  // dependency, so Flutter does not collect its license.
  (
    packages: ['AndroidX Media3 (ExoPlayer)'],
    asset: 'assets/android_player/LICENSE.txt',
  ),
  // The on-device Kokoro voice (#898): native libraries and downloaded
  // model files, which Flutter does not collect either.
  (
    packages: ['On-device voice (Kokoro, sherpa-onnx, ONNX Runtime)'],
    asset: 'assets/kokoro/NOTICE.txt',
  ),
  // The memory model (#1088), downloaded when the player asks.
  (
    packages: ['Memory enhancement (bge-base-en-v1.5)'],
    asset: 'assets/memory/NOTICE.txt',
  ),
  // The portrait check's model (#1372), in the Google Play build only.
  (
    packages: ['Portrait check (JoyTag)'],
    asset: 'assets/portrait_check/NOTICE.txt',
  ),
];

/// The name AzeRPG's own license (AGPL-3.0, #662) is listed under.
const appLicensePackage = 'AzeRPG';

/// Where AzeRPG's source can be had, as the AGPL-3.0 offers it.
const appSourceUrl = 'https://github.com/mthous72/AzeRPG';

/// The free provider catalog's attribution (#443), as CC BY 4.0 asks. The
/// license entry's text links the source and says how the data was changed.
const providerCatalogAttribution =
    'Awesome Free AI APIs by @RitOnchain, CC BY 4.0';

/// Adds [bundledLicenses] to [LicenseRegistry]. The texts are read only when
/// the license page asks for them. Call once, at start-up.
void registerBundledLicenses({AssetBundle? bundle}) {
  LicenseRegistry.addLicense(() async* {
    final assets = bundle ?? rootBundle;
    for (final license in bundledLicenses) {
      yield LicenseEntryWithLineBreaks(
        license.packages,
        await assets.loadString(license.asset),
      );
    }
  });
}
