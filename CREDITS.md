# Credits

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
