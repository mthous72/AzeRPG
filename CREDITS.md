# Credits

AzeRPG's own code is licensed under the GNU AGPL v3.0 (see [LICENSE](LICENSE)); this file covers the bundled third-party material and its licenses.

## Fonts

| Font | Files bundled | Copyright | License | Source | Changes |
| --- | --- | --- | --- | --- | --- |
| IM Fell English | `client/assets/fonts/im_fell_english/IMFeENrm28P.ttf` | © 2007 Igino Marini (www.iginomarini.com), with Reserved Font Name IM FELL English Roman | SIL Open Font License 1.1: [`client/assets/fonts/im_fell_english/OFL.txt`](client/assets/fonts/im_fell_english/OFL.txt) | [google/fonts `ofl/imfellenglish`](https://github.com/google/fonts/tree/1179807583d55291a13604e30b6affd988d08bb4/ofl/imfellenglish) | Unmodified |
| Spectral | `client/assets/fonts/spectral/Spectral-Regular.ttf`, `Spectral-Italic.ttf`, `Spectral-Medium.ttf` | Copyright 2017 The Spectral Project Authors (https://github.com/productiontype/Spectral). Designed by Production Type | SIL Open Font License 1.1: [`client/assets/fonts/spectral/OFL.txt`](client/assets/fonts/spectral/OFL.txt) | [google/fonts `ofl/spectral`](https://github.com/google/fonts/tree/1179807583d55291a13604e30b6affd988d08bb4/ofl/spectral) | Unmodified |

The fonts are bundled because the app plays offline ([ADR-010](docs/decisions/ADR-010-standalone-distributions.md)), and the app shows these licenses, with the art credits, under **Tools › Credits and licenses** on the main menu (#371). `client/lib/services/bundled_licenses.dart` registers them; add a new font or image folder there and to `client/assets/credits/art.txt`, or `client/test/bundled_licenses_test.dart` fails.

The bundled font files may total at most 1.5 MiB (1,572,864 bytes); they total 999,468 bytes today. `client/test/bundled_fonts_test.dart` enforces the budget.

## Art

See [Art credits](docs/art/README.md#art-credits).

## Game rules content

This work includes material from the System Reference Document 5.2.1 ("SRD 5.2.1") by Wizards of the Coast LLC, available at https://www.dndbeyond.com/srd. The SRD 5.2.1 is licensed under the Creative Commons Attribution 4.0 International License, available at https://creativecommons.org/licenses/by/4.0/legalcode.

The rules-campaign character sheet builder (#406, [ADR-012](docs/decisions/ADR-012-srd-character-sheets.md)) is compatible with fifth edition. It bundles:

| File | What it holds |
| --- | --- |
| `client/assets/srd/srd-5.2.1.json` | Names and numbers from the SRD 5.2.1: classes with their levels, subclasses, species, backgrounds, feats, equipment, and spell names, levels, schools and class lists |
| `client/assets/srd/LICENSE.txt` | The attribution above, the changes notice and the license's disclaimer, shown under **Tools › Credits and licenses** |

- **Source**: the Open5e API v2, document `srd-2024`, which the API lists as CC-BY-4.0 (`https://api.open5e.com/v2/documents/srd-2024/`).
- **Cross-check**: the conversion compares its numbers and spell lists with the 5e-bits 2024 data ([5e-bits/5e-srd-api](https://github.com/5e-bits/5e-srd-api), MIT-licensed code). That data is used only for the comparison; nothing from it is bundled.
- **No spell text**: no spell, feature, trait or item descriptions are bundled. Monsters and magic items are left out.
- **Regenerate**: `python tools/srd/convert_srd.py --out client/assets/srd/srd-5.2.1.json` (needs the network; `--cache DIR` keeps the downloads and `--offline` converts from them). The script prints the equipment names it could not match to an item, which stay in the data as names.
- **Size budget**: the JSON file may be at most 400 KiB (409,600 bytes); it is about 190 KB today. `client/test/srd_data_test.dart` enforces the budget and the data's integrity.

## Free inference provider catalog

Awesome Free AI APIs by @RitOnchain, CC BY 4.0: https://github.com/RitOnchain/awesome-free-ai-apis. The data (`data/providers.json` and `data/models.json`) is licensed under the Creative Commons Attribution 4.0 International License, available at https://creativecommons.org/licenses/by/4.0/legalcode.

The app bundles a modified copy, the list of free providers and their free chat models (#443, epic #449, [ADR-014](docs/decisions/ADR-014-multiple-inference-providers.md)). It is never downloaded at run time.

| File | What it holds |
| --- | --- |
| `client/assets/providers/free-providers.json` | OpenAI-compatible providers with an https base URL and at least one free chat model: name, tier, links, base URL, extra setup, free offer, limits, card and phone requirements, notes, verified date and flags, and each free chat model's ID, name, context length and vision. Also the attribution, the changes note and the source commit |
| `client/assets/providers/LICENSE.txt` | The attribution, the changes notice and the license's disclaimer, shown under **Tools › Credits and licenses** |

- **Left out**: providers flagged `not-chat` or `base-url-unconfirmed`, providers without a usable free chat model, non-chat models, the local runtimes (custom providers, #447) and Anthropic-API URLs.
- **Regenerate**: `python tools/providers/refresh_catalog.py --out client/assets/providers/free-providers.json` (needs the network; `--ref REF` picks the source commit, `--cache DIR` keeps the downloads and `--offline` rebuilds from them). The output is sorted, so a refresh shows only what changed.
- **Size budget**: the JSON file may be at most 300 KiB; it is about 116 KB today. `client/test/provider_catalog_test.dart` enforces the budget and the data's integrity.

## Android audio player

On Android, read-aloud clips (#813, [ADR-020](docs/decisions/ADR-020-audio-clip-player.md)) play through ExoPlayer from AndroidX Media3 (Apache-2.0, https://github.com/androidx/media), a Gradle dependency of the `just_audio` plugin. Flutter does not collect licenses for Gradle dependencies, so `client/assets/android_player/LICENSE.txt` carries the notice and the license text, shown under **Tools › Credits and licenses**. The Dart packages (`just_audio`, `just_audio_windows`) are MIT and are collected by Flutter as usual.
