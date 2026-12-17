# Kokoro on the device for read-aloud (#888)

> **Correction, 2026-12-17 (#897):** the espeak-ng concerns in this page are wrong for `sherpa_onnx` 2.0.0 and later. sherpa-onnx removed espeak-ng in v2.0.0, and the "espeak" strings found in the native library were `wespeaker` (an unrelated speaker model) and a message saying espeak-ng is no longer used. See [issue-897-espeak-license.md](issue-897-espeak-license.md). The `espeak-ng-data` folder in the model archive is not needed. Speed, memory and the 4 GB RAM floor stand.

Spike for issue #888. It changes no AzeRPG code. Date: 2026-12-17.

**Status: desk research plus one emulator run. No measurement on a real phone has been made.** The emulator numbers are a floor on what to expect, not a phone result. See [Emulator results](#emulator-results). The desk-research parts come from web pages read on 2026-12-17 and from this repo. Items marked UNVERIFIED were not confirmed.

## Short answer

- Kokoro on the device looks feasible on paper. The `sherpa_onnx` Flutter package is Apache-2.0, supports Android (arm64, arm32, x64, x86) and Windows, and documents Kokoro.
- The size is the open risk. The published Kokoro `model.onnx` files are 310 MB (v1_0) and 330 MB (v0_19). Loading a model that size on a low-RAM phone is a real risk. An int8 build is listed but its size was not found.
- The licensing is the bigger risk. espeak-ng is GPL-3 or later, and the Kokoro model archives ship an `espeak-ng-data/` directory. This must be settled before any code is written.
- The only speed figure found is slower than real time on a Raspberry Pi 4. There is no Android figure. Speed and RAM need a device.

## What was found

| Question | Finding | Source |
|---|---|---|
| Package and license | `sherpa_onnx` 2.0.4 on pub.dev, Apache-2.0 | https://pub.dev/packages/sherpa_onnx |
| Platforms | Android (x64, x86, arm64, arm32), Windows, iOS (arm64), macOS, Linux, Web | same |
| Kokoro support | Documented for sherpa-onnx | https://k2-fsa.github.io/sherpa/onnx/tts/pretrained_models/kokoro.html |
| `kokoro-multi-lang-v1_0` files | `model.onnx` 310 MB, `voices.bin` 26 MB, three lexicons (5.6, 6.0 and 2.3 MB), three small `.fst` files, `dict/` and `espeak-ng-data/` (sizes not given) | same |
| `kokoro-en-v0_19` files | `model.onnx` 330 MB, `voices.bin` 5.5 MB, `espeak-ng-data/` | same |
| v1_1 and int8 | `kokoro-multi-lang-v1_1` and `kokoro-int8-multi-lang-v1_1` are listed. No sizes given. UNVERIFIED | same |
| Speed | Raspberry Pi 4, v1_0: real-time factor 7.6 on one thread, 3.19 on four. v0_19: 6.6 and 2.77. Slower than real time. No Android figure | same |
| Kokoro license | Weights are Apache-2.0. v1.0 training data includes two CC BY datasets (Koniwa tnc, SIWIS), so attribution may be needed. Per-voice terms not read (UNVERIFIED) | https://huggingface.co/hexgrad/Kokoro-82M |
| espeak-ng license | GPL-3 or later. The repo also has Apache, BSD-2 and UCD license files. Which one covers `espeak-ng-data` was not stated | https://github.com/espeak-ng/espeak-ng |
| Android crashes | None found for Kokoro in sherpa-onnx. A third-party wrapper's page lists out-of-memory with large models | https://www.mintlify.com/xdcobra/react-native-sherpa-onnx/advanced/troubleshooting (not official) |

## Not confirmed

- The API class names for Kokoro in the Dart package, and whether synthesis can run in a Dart isolate. The package uses FFI, so an isolate is plausible, but it was not read in the source.
- Whether the sherpa-onnx native libraries compile espeak-ng in, and under what terms they distribute it.
- Whether the lexicon-based path in the multi-lang models avoids espeak-ng entirely.
- File sizes of the v1_1 and int8 models (check the GitHub release assets).
- Per-voice licenses (`VOICES.md` on the Hugging Face card).

## The GPL question

The app is not open source today, and the espeak-ng license is GPL-3 or later. Shipping that code or its data in the app could bring copyleft obligations. This is a reading of the license, not legal advice. Options to check, in order of preference:

1. Use a Kokoro front end that does not need espeak-ng (the lexicon path), and confirm no GPL code or data ships.
2. Run the phonemizer as a separate program, if the platform allows it. Android does not make that easy.
3. Get the license reviewed before shipping.

If none of these is acceptable, on-device Kokoro is a no-go regardless of speed.

## Fit with the app

Verified in the repo:

- `ClipSource` in `client/lib/services/speech/clip_speech_engine.dart` is the seam: `profile`, `format`, `voices()` and `synthesize(ClipRequest)` returning bytes.
- `ClipFormat` only knows WAV (`client/lib/services/speech/wav_clip.dart`), and `validateClip` checks it. A local source would wrap the float samples in a WAV header.
- `flutter_tts` is the existing device-voice engine and the natural fallback below a RAM floor.
- `pubspec.yaml` already has `just_audio` for playback.
- Cloud voices (`cloud_voice_provider.dart`) and #815 are the other `ClipSource`s.

## Emulator results

Run on 2026-12-17. A scratch Flutter app (not in the repo) with `sherpa_onnx` 2.0.4 loaded `kokoro-int8-multi-lang-v1_1` and generated four English sentences in a Dart isolate, voice 0, speed 1.0. Debug build, which matters little because inference is native.

| | |
|---|---|
| Emulator | AVD `tasks_api36`, Android 16 (API 36), x86_64, started with 3 GB RAM and 4 cores, on an RTX laptop that was also running other programs |
| Model files | `model.int8.onnx` 109 MB, `voices.bin` 52 MB, `espeak-ng-data` 18 MB, `dict` 14 MB, lexicons about 14 MB. Download archive 147 MB. 103 speakers, 24 kHz |
| Native libraries in the APK (x86_64) | `libsherpa-onnx-c-api.so` and `libonnxruntime.so`. The first contains "espeak" strings; the others do not |
| Load time | 4.8 to 7.8 s |
| App memory before load | about 240 MB |
| App memory after load | 545 to 556 MB |
| Peak app memory (VmHWM) | 708 to 722 MB. After freeing the model, 391 to 405 MB stayed in use |
| Generation, 2 threads | 5.7 s for 3.28 s of audio (real-time factor 1.72), then 2.14, 2.21 and 2.46 |
| Generation, 4 threads | real-time factor 2.09 to 2.92. No faster than 2 threads |
| Output | A valid 24 kHz WAV (157,658 bytes for 3.28 s). Nobody has listened to it |

What this shows:

- **Speed:** every sentence took longer to make than to play (real-time factor above 1). Reading aloud sentence by sentence would pause between sentences on this emulator. A real phone differs: its ARM cores, thermals and memory are not the host's. This is the number to repeat on a phone.
- **Memory:** about 480 MB above the app's own use at peak, so a total near 720 MB. That fits a 3 or 4 GB phone. It is tight on a 2 GB phone, which was not tested.
- **Without `espeak-ng-data`:** with `dataDir` left empty, the model still loaded and made English audio at the same speed. So English may work from the lexicon alone. Whether that holds for names, invented words or odd spellings was not tested. Audio quality without it was not heard.
- **But the library still mentions espeak.** `libsherpa-onnx-c-api.so` contains "espeak" strings, so espeak-ng code is probably linked into the package's own binary. Dropping the data directory does not remove the GPL question. This needs a license review.

Limits of this run: one emulator, one host, one machine load, four sentences, English only, no listening, no 2 GB run, no battery or heat, no background test, no cancel test.

### 2 GB run

The same app and model, on the same AVD started with 2 GB (`-memory 2048`; the system reported 1.97 GB, about 0.88 GB available before the first run). Two runs, one after the other:

| | Run 1 (just after boot) | Run 2 (right after run 1) |
|---|---|---|
| Load | 21.6 s | 6.5 s |
| Memory after load / peak | 314 MB / 389 MB | 533 MB / 617 MB |
| Generation | Sentence 1: 39.7 s for 3.28 s of audio (real-time factor 12.1). Then 3.7 and 2.8 | 2.7 to 3.2 on all four sentences |
| Finished | **No.** The log stops after the third sentence, with no "done" line | Yes |

What this shows:

- **It can run in 2 GB, but not reliably.** In run 1 the app's memory fell from 314 MB to 187 MB during the first sentence, so the system was taking the model's pages back. That is why the load took three times longer and the first sentence took 40 s. Run 1 then stopped before it finished. I did not capture why, so a kill by the system is likely but not confirmed.
- **Run 2 completed** once the system had settled, at a real-time factor near 3 and a peak of 617 MB.
- **Speed at 2 GB is worse than at 3 GB** (2.7 to 3.2, against 1.7 to 2.9), and slower than real time throughout.
- **Rule for the app (decided 2026-12-17):** a phone must have 4 GB of RAM or more to use on-device Kokoro. Below that, use the device voices. The app and its settings must say so where the player turns the voice on. The 3 GB emulator run passed, but 3 GB leaves too little room once other apps are open, so the floor is 4 GB.

The limits above still apply: this is an emulator on a busy host.

## Real-phone results (Pixel 7 Pro)

Run on 2026-12-17 for the speed check listed on #898. Same scratch app and the same `kokoro-int8-multi-lang-v1_1` model as the emulator run, same four English sentences, voice 0, in a Dart isolate. Debug build for arm64 (inference is native, so this matters little). The app was uninstalled afterward.

| | |
|---|---|
| Phone | Google Pixel 7 Pro, 12 GB RAM (11.7 GB reported), Android 17, arm64, 8 cores. A fast flagship: a best case for phones |
| Load time | 2.4 to 2.7 s |
| Memory | About 230 MB before load, 580 to 600 MB after load, peak 745 to 751 MB |
| Speed by thread count (real-time factor, four sentences) | 1 thread 1.34, **2 threads 1.09**, 4 threads 1.11, 8 threads 1.54 |
| Speed over 10 minutes at 2 threads | 122 sentences made. In the last 34 the factor averaged 1.47 (range 1.36 to 1.73), against 1.04 to 1.15 in the first few runs |
| Battery temperature | 27.3 °C at the start, 32.1 °C after 10 minutes (the battery sensor, not the chip) |
| Battery level | Rose from 85 to 87 percent, because the USB cable was charging it. Drain was not measured |

What this shows:

- **Even a flagship phone is slower than real time.** Making a second of audio takes about 1.1 s when the phone is cool, and about 1.4 to 1.5 s after a few minutes of continuous work. The slowdown came with rising temperature, so it is probably the phone slowing itself down to stay cool. That cause was not confirmed.
- **Reading a reply aloud would pause.** A 60 s passage would take about 65 s to make at best and 85 to 90 s after sustained use. Making sentences ahead of playback does not fix this, because the voice cannot keep up with itself over a long passage. A phone slower than a Pixel 7 Pro will be slower still.
- **More threads do not help.** Two threads is best. Eight threads is slower, probably because work lands on the phone's small cores.
- **Memory is fine on a big phone.** The peak is about 750 MB, which fits the 4 GB floor.
- **Not measured:** a 4 GB or mid-range phone (the case that matters), battery drain, backgrounding, cancel, and the sound of the audio (nobody has listened).

## Updated go or no-go

**The real-phone result argues against on-device Kokoro as a default.** It can only work as "make the whole reply, then play it", with a wait up front, or for short replies. Before any build work (#898), choose one:

1. Accept the wait: show "preparing voice" while the reply is made, then play. Use only on phones with 4 GB or more.
2. Try a smaller, faster on-device voice and repeat this test.
3. Drop on-device voices and rely on device voices, cloud voices (#770) and the speech-server profile (#815).

The espeak-ng blocker is cleared (see [issue-897-espeak-license.md](issue-897-espeak-license.md)).

## Listening, backgrounding and model choice (Pixel 7 Pro, 2026-12-17)

**Backgrounding.** A long run was started, then the app was sent to the home screen, then the screen was locked, then the app was brought back. One sentence that normally takes 3.4 s took 142 s: the work was frozen while the app was in the background with the screen off. The app was not killed. When it came back, the work resumed at normal speed and the finished sentence was valid, with no text lost. So preparing a reply only makes progress while the app is on screen. A foreground service with a notification might change that. It was not tried.

**Voices in the model that was measured.** `kokoro-int8-multi-lang-v1_1` has 103 voices, but only three are English: `af_maple` (0), `af_sol` (1) and `bf_vale` (2). The rest are Chinese. Every speed figure above used voice 0, `af_maple`. The English voices from the #812 listening (`af_heart`, `af_bella`, `bm_george` and others) belong to v1_0, which runs at the same speed (see the correction below).

**Correction: the v1_0 int8 model is not slower.** An earlier test showed `kokoro-int8-multi-lang-v1_0` (126 MB, 54 voices including `af_heart`) taking 88 s to make 6.4 s of audio, with an 18 s load. That was wrong. Rerun back to back with the app confirmed on screen, both models ran at the same speed on the same phone:

| Model | Load | Real-time factor, four sentences |
|---|---|---|
| v1_1 int8 (103 voices, 3 English) | 2.3 s | 1.07 |
| v1_0 int8 (54 voices, many English) | 2.4 s | 1.04 |

Across the 16 listening clips with eight v1_0 voices the factor was 1.09 to 1.51, depending on the voice and the line. Both models were also slow (load 23 to 26 s, no sentence finished in 60 s) in an in-between run, with the same files, when the phone was in a poor state: its swap space was full and I had not confirmed the app was on screen. Right after, with the app confirmed on screen, both were fast again. The exact cause of the slow runs was not proven. The likely one is that the app was not actually in the foreground, given the backgrounding result above. **Lesson for any device test: confirm the app is the resumed foreground app before timing it.** The models themselves are not the cause.

So use **v1_0 int8**: it has the English voices heard in the #812 listening, at the same speed.

**Listening.** Clips were made on the phone and placed in its Download folder under `kokoro-listening`: six clips from v1_1 (`af_maple`, `af_sol`, `bf_vale`) and 16 from v1_0 in `kokoro-listening/v1_0` (`af_bella`, `af_heart`, `af_nicole`, `am_adam`, `am_michael`, `am_puck`, `bf_emma`, `bm_george`), two lines each. The result of the listening is recorded on #898.

**Battery drain** is not measured and is left to players.

## What a device run must measure (still to do)

On the lowest-end phone the project targets, and one mid-range phone:

- [ ] Time to the first sentence, cold and warm
- [ ] Generation time per second of audio
- [ ] Peak RAM, with the int8 model if it exists, and with the 310 MB model
- [ ] Battery and heat over about 10 minutes of reading
- [ ] Behavior when the app is backgrounded or the system trims memory
- [ ] Whether cancel frees the work at once
- [ ] The APK and download size

A Windows run on this machine would be only a CPU proxy and does not answer the Android questions.

## Go or no-go

**Not a go yet, and not a no-go.** Two things block a decision:

1. The espeak-ng license question. It stands even if the data directory can be dropped, because the package's native library mentions espeak.
2. Speed on a real phone. The emulator was slower than real time. If a phone is too, on-device Kokoro would need a queue that works ahead, and even then long replies would pause.

Until both are settled, do not plan feature work on it. A go also needs:

- the RAM floor, 4 GB (decided 2026-12-17), below which the app uses device voices and says why
- a download-on-demand design (the model must not go in the base APK)
- additions to `CREDITS.md` for Kokoro, the voices and any phonemizer data

## Related

#769 (read aloud), #770 (cloud voices), #812 (self-hosted speech research), #815 (player-configured speech server).
