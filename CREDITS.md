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
