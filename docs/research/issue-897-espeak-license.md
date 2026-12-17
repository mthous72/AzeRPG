# espeak-ng licence review for on-device Kokoro (#897)

Date: 2026-12-17. Follows #888. This is a research note, not legal advice.

## Result

**Allowed with conditions.** The espeak-ng worry in #888 does not apply to current `sherpa_onnx`. The conditions are below. A lawyer is not needed for espeak-ng. The remaining items are attribution and a few data-provenance checks.

#888 said the package's native library "probably" had espeak-ng linked in. **That was wrong.** The "espeak" strings I counted in `libsherpa-onnx-c-api.so` were:

- `wespeaker`, the name of an unrelated speaker-recognition model (several hits)
- `has_espeak` and `use_espeak`, leftover field names
- a warning: "`--kokoro-lang` is deprecated and ignored in sherpa-onnx >= v2.0.0. espeak-ng is no longer used. Language is determined by the lexicon files you provide."

## What was checked

| Question | Answer | Source |
|---|---|---|
| Is espeak-ng compiled into the package? | **No, from v2.0.0.** The change "Remove espeak-ng and piper-phonemize from sherpa-onnx" (#4055) was merged 2026-10-20. Its description says they are no longer built in, and "sherpa-onnx is GPL-free after this PR". The changelog lists the same entry. | https://github.com/k2-fsa/sherpa-onnx/pull/4055 and `CHANGELOG.md` |
| Which version would we ship? | `sherpa_onnx` 2.0.4 (latest on pub.dev when checked), which is after the removal. The library text in the Android build confirms espeak-ng is "no longer used" | pub.dev, and strings in the x86_64 library from the #888 run |
| Is the `espeak-ng-data` folder needed? | **No.** English generated the same with `dataDir` empty in #888. The text front end is now the lexicon | #888 emulator run |
| What replaces it for English? | `lexicon-us-en.txt` and `lexicon-gb-en.txt`, built from the `us_gold`, `us_silver`, `gb_gold` and `gb_silver` word lists of the `misaki` project. `misaki` is Apache-2.0 | `scripts/kokoro/v1.0/run.sh` in sherpa-onnx, and the `misaki` repo licence |
| `sherpa_onnx` licence | Apache-2.0 | pub.dev, and the GitHub repo |
| Kokoro weights licence | Apache-2.0. The model archive's own `LICENSE` file is the Apache 2.0 text | Hugging Face model card, and the downloaded archive |
| Training data needing credit | Two CC BY datasets: Koniwa `tnc` (CC BY 3.0) and SIWIS (CC BY 4.0), added from Kokoro v0.19 on | Hugging Face model card, "Creative Commons Attribution" |

## Conditions

1. **Use `sherpa_onnx` 2.0.0 or later.** Pin it. Do not downgrade to a 1.x release, which did include espeak-ng.
2. **Do not ship `espeak-ng-data`.** Leave it out of the model download. It is 18 MB we don't need, and it keeps GPL data out of the app.
3. **Do not add `piper-phonemize` or any separate espeak-ng build.** The sherpa-onnx change names it as GPL.
4. **Credit the sources in `CREDITS.md`:** Kokoro-82M (Apache-2.0), Koniwa `tnc` (CC BY 3.0), SIWIS (CC BY 4.0), `misaki` word lists (Apache-2.0), and `sherpa-onnx` (Apache-2.0). Add the licence texts where `CREDITS.md` keeps others.
5. **Download only English files at first.** The Chinese files (`lexicon-zh.txt`, the `.fst` files, and the `dict` folder with jieba data) add about 17 MB. If Chinese is not offered, leave them out and skip their licence check.

## Not verified

- The origin of the word lists inside `misaki`'s `us_gold`, `us_silver`, `gb_gold` and `gb_silver` files. The repo is Apache-2.0, but a word list can include data from another source (for example CMUdict). Open the repo's data notes and credit what they name.
- The licence of the `dict` folder (jieba data and others), only if Chinese is included.
- The licence of each of the 103 voices. The model card says the weights are Apache-2.0 and the voice table gives quality grades, not licences. The Kokoro card says deployment is welcome, so this is low risk.
- Third-party code linked into the sherpa-onnx native libraries beyond espeak-ng (ONNX Runtime and others). These are normally MIT or Apache-2.0. Not audited here. Check the package's `LICENSE` and notices before release.
- Whether the Windows build of the package matches Android. The change removed it from the shared source, so it should.

## What changes for #898

- Its "licence review" blocker is cleared, with the conditions above.
- Drop `espeak-ng-data` from the download. It is now about 130 MB of model files instead of 150 MB, so the size shown to the player drops by about 18 MB. Measure the exact figure when building.
- The `CREDITS.md` list above becomes part of its scope.
