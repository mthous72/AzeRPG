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

This work includes material taken from the System Reference Document 5.1 ("SRD 5.1") by Wizards of the Coast LLC and available at https://dnd.wizards.com/resources/systems-reference-document. The SRD 5.1 is licensed under the Creative Commons Attribution 4.0 International License available at https://creativecommons.org/licenses/by/4.0/legalcode.

This work includes material from the System Reference Document 5.2.1 ("SRD 5.2.1") by Wizards of the Coast LLC, available at https://www.dndbeyond.com/srd. The SRD 5.2.1 is licensed under the Creative Commons Attribution 4.0 International License, available at https://creativecommons.org/licenses/by/4.0/legalcode.

The rules-campaign character sheet builder (#406, [ADR-012](docs/decisions/ADR-012-srd-character-sheets.md)) is compatible with fifth edition. It bundles:

| File | What it holds |
| --- | --- |
| `client/assets/srd/srd-5.2.1.json` | Names and numbers from the SRD 5.2.1: classes with their levels, subclasses, species, backgrounds, feats, equipment, and spell names, levels, schools and class lists. Six species (Half-Elf, Half-Orc, High Elf, Hill Dwarf, Lightfoot Halfling, Rock Gnome) are from the SRD 5.1: names, size, speed, trait names and ability score increases |
| `client/assets/srd/monsters.json` | The name, size, type, challenge rating, armor class, hit points, saving throw bonuses, passive Perception and one attack of SRD 5.2.1 creatures, for random encounters and sneaking, with the terrains Open5e lists for the creature of the same name in its SRD 5.1 document. Made by `python tools/srd/convert_monsters.py --out client/assets/srd/monsters.json` |
| `client/assets/srd/spell_damage.json` | The level, damage dice, damage type and attack roll or saving throw of 50 SRD 5.2.1 spells that do damage at once, for the attacks the engine rolls in a fight. Made by `python tools/srd/convert_spell_damage.py --out client/assets/srd/spell_damage.json` |
| `client/assets/srd/LICENSE.txt` | The attribution above, the changes notice and the license's disclaimer, shown under **Tools › Credits and licenses** |

- **In the engine's code**: two of the SRD 5.2.1's tables, Experience Points by Challenge Rating and XP Budget per Character, for the XP of a fight and the size of an encounter.
- **Source**: the Open5e API v2, document `srd-2024`, which the API lists as CC-BY-4.0 (`https://api.open5e.com/v2/documents/srd-2024/`).
- **Terrains**: Open5e lists the `srd-2014` document as CC-BY-4.0. Its terrains appear to be Open5e's own additions, so the notice of Open5e's modified MIT license is kept in `client/assets/srd/LICENSE.txt` as well.
- **Cross-check**: the conversion compares its numbers and spell lists with the 5e-bits 2024 data ([5e-bits/5e-srd-api](https://github.com/5e-bits/5e-srd-api), MIT-licensed code). That data is used only for the comparison; nothing from it is bundled.
- **No spell text**: no spell, feature, trait or item descriptions are bundled. Magic items are left out, and monsters have only an armor class, hit points, saving throw bonuses and one attack, with no text.
- **Regenerate**: `python tools/srd/convert_srd.py --out client/assets/srd/srd-5.2.1.json` (needs the network; `--cache DIR` keeps the downloads and `--offline` converts from them). The script prints the equipment names it could not match to an item, which stay in the data as names.
- **Size budget**: the JSON file may be at most 400 KiB (409,600 bytes); it is about 214 KB today. `client/test/srd_data_test.dart` enforces the budget and the data's integrity.

## Starter quests

The two starter quests, *The Lantern Road* and *Harbour Lights*, with their four characters (Rurik Vance, Sister Odalys Thorne, Jonah Reyes and Elena Marsh), are original text written for AzeRPG and licensed with its code under the GNU AGPL v3.0. They are in `client/assets/starter_quests/starter_quests.json`. The fifth edition numbers on Rurik Vance's sheet come from the SRD 5.2.1 data above (CC BY 4.0). Nothing else is bundled with them.

## Starter characters

The fifteen starter characters (Brunna Ashkettle, Pip Underbough, Ozren Vask, Ilvaris Quill, Sable Marrowick, Hesper Gale, Amara Okafor, Mateo Quispe, Linh Dao, Callum Reid, Noor Haddad, Wren Yazzie, Dev Raghunathan, Tavita Leota and Ottilie Brandt-Mensah) are original text written for AzeRPG and licensed with its code under the GNU AGPL v3.0. They are Character Card V3 files in `client/assets/starter_characters/`. The fifth edition numbers on the six adventurers' sheets come from the SRD 5.2.1 data above (CC BY 4.0). Nothing else is bundled with them.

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

## On-device voice

Read-aloud can use an on-device voice, Kokoro (#898, [ADR-023](docs/decisions/ADR-023-on-device-kokoro.md)). It is opt-in: the voice files are downloaded only when the player chooses it. What it is made of:

- **Kokoro-82M** (Apache-2.0, https://huggingface.co/hexgrad/Kokoro-82M), the voice model, in the int8 `kokoro-multi-lang-v1_0` build with English files only. Its model card credits two Creative Commons Attribution datasets used in training: **Koniwa `tnc`** (CC BY 3.0) and **SIWIS** (CC BY 4.0).
- **sherpa-onnx** (Apache-2.0, https://github.com/k2-fsa/sherpa-onnx), the engine, through the `sherpa_onnx` Dart package, pinned to version 2.0.4. From 2.0.0 it has no espeak-ng or piper-phonemize code, so no GPL code is linked, and `espeak-ng-data` is not downloaded (#897).
- **ONNX Runtime** (MIT, https://github.com/microsoft/onnxruntime), the network runtime inside the native libraries.
- **misaki** word lists (Apache-2.0, https://github.com/hexgrad/misaki), the source of the English pronunciation dictionaries the sherpa-onnx maintainer built. The misaki repository does not say where its entries came from, so only its own license is credited.
- **Hosting**: the model files are served from the sherpa-onnx maintainer's Hugging Face repository (`csukuangfj/kokoro-int8-multi-lang-v1_0`) at a pinned commit, and each file is checked against a fixed size and SHA-256 before it is used.
- The pronunciation rules for names and invented words are this project's own.

Flutter does not collect licenses for native libraries or downloaded files, so `client/assets/kokoro/NOTICE.txt` carries the notices and the license texts, shown under **Tools › Credits and licenses**. The `sherpa_onnx` Dart package (Apache-2.0) is collected by Flutter as usual.

## Memory model

The optional on-device model that finds memories by meaning (#1088, [ADR-025](docs/decisions/ADR-025-on-device-memory-model.md)) is **bge-base-en-v1.5** by BAAI (MIT, https://huggingface.co/BAAI/bge-base-en-v1.5), in the int8 ONNX build from `Xenova/bge-base-en-v1.5` at a pinned commit. It is downloaded only when the player asks, and each file is checked against a fixed size and SHA-256. Its notice is `client/assets/memory/NOTICE.txt`.

## Portrait check

The Google Play build checks portraits on the device (#1372, [ADR-029](docs/decisions/ADR-029-portrait-check.md)) with **JoyTag** by fpgaminer (Apache-2.0, https://huggingface.co/fancyfeast/joytag), an image tagging model. Its weights are rounded to 8 bits and only the 22 tags the check needs are kept. The weights are fetched at a pinned commit when that build is made and checked against a fixed SHA-256; no other build holds them. Its notice is `client/assets/portrait_check/NOTICE.txt`.

## Android audio player

On Android, read-aloud clips (#813, [ADR-020](docs/decisions/ADR-020-audio-clip-player.md)) play through ExoPlayer from AndroidX Media3 (Apache-2.0, https://github.com/androidx/media), a Gradle dependency of the `just_audio` plugin. Flutter does not collect licenses for Gradle dependencies, so `client/assets/android_player/LICENSE.txt` carries the notice and the license text, shown under **Tools › Credits and licenses**. The Dart packages (`just_audio`, `just_audio_windows`) are MIT and are collected by Flutter as usual.
