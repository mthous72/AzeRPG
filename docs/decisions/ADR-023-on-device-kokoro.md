# ADR-023: On-Device Kokoro Voice for Read-Aloud

## Status

Accepted (2026-12-17). Issue [#898](https://github.com/mthous72/AzeRPG/issues/898), plan
[issue-898-on-device-kokoro](../plans/issue-898-on-device-kokoro.md). Research: #888
(`docs/research/issue-888-kokoro-on-device.md`) and #897
(`docs/research/issue-897-espeak-license.md`). The device checks passed (see Consequences).

## Context

Read-aloud had device voices (#769), cloud voices with the player's own key (#770, ADR-026) and a
speech server the player runs (#815). None gave a good voice with no account, no key and nothing
to run. Kokoro, an 82M-parameter model, does, and `sherpa_onnx` runs it in Dart over FFI on
Android and Windows. A first idea, a tutorial for installing a server on Windows with WSL2 and
Docker, was dropped: the app can download and run the voice itself.

## Decision

**Opt-in, on this device.** **Kokoro (on this device)** is a choice in the Voice provider control,
second after Device. Device voices stay the default. Nothing is downloaded until the player taps
**Download**, after seeing the size (about 148 MB download and on disk) and, on Android on mobile
data, a warning. The story text never leaves the device.

**Model: `kokoro-int8-multi-lang-v1_0`, English files only.** `model.int8.onnx`, `voices.bin`,
`tokens.txt`, the two English lexicons and the licence, 6 files. Not the v1_1 build, which has
three English voices of 103. Not `espeak-ng-data` (18 MB, GPL data; #897 condition 2) and not the
Chinese files. The 28 English voices are offered, default `af_heart`.

**Engine: `sherpa_onnx` 2.0.4, pinned.** From 2.0.0 it has no espeak-ng or piper-phonemize (#897,
condition 1). The word lists replace it for English.

**Hosting: Hugging Face, pinned.** The files are in the sherpa-onnx maintainer's repository
`csukuangfj/kokoro-int8-multi-lang-v1_0`, fetched at commit `57adb37f…`, so the bytes cannot
change. Each file's size and sha256 are constants in `kokoro_voice_manifest.dart`; a file that does
not match is deleted and the install fails. Redirects (to the CDN) are followed from the manifest
URL only. `tools/check_kokoro_voice.ps1` downloads every file and compares it, and is run before
release. **Risk:** the repository belongs to one person. If it moves, new installs fail with the
"download failed" message and existing installs keep working. The fix is to upload the six files
to a release of this repository and change the base URL in one place.

**Text preparation (own code, pure Dart).** Without espeak-ng the engine drops words it does not
know, and drops words with punctuation attached. So `prepareKokoroText` rewrites numbers, dice,
times, money, ordinals, symbols and game abbreviations as words, removes the characters the engine
cannot take, and `kokoroEntriesFor` gives every unknown word (and possessives of known ones) a
pronunciation from letter-to-sound rules written for this project, added to `lexicon-app.txt` in
the voice folder. The rules are our own, not the NRL set, whose licence was unclear. Measured against
the 173,173-word dictionary they have a 27.0% phoneme error: understandable for names, not perfect.

**Work off the UI thread.** One long-lived worker isolate (`KokoroWorker`) loads the model on
first use (2 threads on Android, 4 on Windows), runs one request at a time, and frees the model
after 3 minutes idle, on leaving the play screen, or on removal. Cancel is a native flag the
engine checks between sentences and inside a sentence, so a tap stops within about a second.
`Isolate.kill` is not used: it cannot stop a native call.

**Prepare, then play, in 1,000-character pieces.** Measured speed is a real-time factor of about
0.9 to 1.1 on a laptop and 1.0 to 1.5 on a Pixel 7 Pro, so neither platform streams. A piece of up
to 1,000 characters is about 65 to 70 seconds of audio and takes 75 to 105 seconds to make, with
a determinate progress ring on the read-aloud button and a tap to stop. Each piece is cached on
its own through the ADR-020 clip cache, so a replay is instant. There is no fallback to the device
voice because of length. Prefetching the next piece is #816.

**Timeout: a stall watchdog.** The passage fails when no progress arrives for 90 seconds of
**foreground** time. On Android the work freezes in the background or with the screen off and
resumes with nothing lost, so the watchdog pauses while the app is not `resumed`. There is no
foreground service (it needs a permission and a permanent notification, and was not tried).

**Device checks.** The voice needs 4 GB of RAM (total) and the download plus 50 MB of free storage;
a device that cannot is told why and no download starts. Android answers over a small method channel
(`MainActivity.kt`); Windows uses `kernel32` through `dart:ffi`; no device-info package. A value
that cannot be read is not held against the device.

**Out-of-memory backstop.** The worker writes `loading.marker` in the voice folder before loading
and removes it after. If the next start finds it, the app tells the player once, goes back to
device voices and removes the marker. The voice stays installed.

**Not in backups or exports.** `read_aloud_provider = kokoro` and `read_aloud_kokoro_voice` are
settings of this device (like the other voices), and the installed state is read from disk, never
from settings. Android backup already includes only the campaign database.

**Licences (#897).** Kokoro-82M, the misaki word lists and sherpa-onnx are Apache-2.0, ONNX
Runtime is MIT, and two training datasets are CC BY (Koniwa `tnc` 3.0, SIWIS 4.0). They are credited
in `CREDITS.md` and in `client/assets/kokoro/NOTICE.txt`, which is registered with the licence page
because Flutter does not collect licences inside native libraries or downloaded files.

**Packaging cost.** The `sherpa_onnx` native libraries ship in every build, opted in or not.
Windows: `sherpa-onnx-c-api.dll` and `onnxruntime.dll` beside the exe. Android: one set per ABI,
limited to `arm64-v8a`, `armeabi-v7a` and `x86_64` (`abiFilters`). Native code cannot be downloaded
later on Android. Measured sizes are in the pull request.

## Rejected

- **A tutorial for WSL2, Docker and a Kokoro server on Windows.** The app can do it all itself.
- **espeak-ng or piper-phonemize.** GPL, and removed from sherpa-onnx 2.0 for that reason.
- **kokoro v1_1.** Chinese build, three English voices.
- **Our own mirror of the files.** They are already published with matching hashes; a mirror stays
  the fallback.
- **Streaming sentence by sentence.** Not faster than real time on a phone or an average PC.
- **A foreground service** to keep preparing with the screen off. A later issue if wanted.
- **The NRL letter-to-sound rules.** Licence unclear.

## Consequences

- A 148 MB download and 148 MB of storage for players who opt in, and the engine's native
  libraries in every build for everyone (see the pull request for sizes).
- Windows: `C:\Windows\System32\onnxruntime.dll` (Windows ML, an older version) stops the engine
  when it is the one loaded, so the packaged app must load its own copy beside the exe.
  `integration_test/kokoro_voice_test.dart` checks this against the real app.
- Pronunciation of invented names is understandable, not perfect.
- Device checks (plan, Phase 4): the owner confirmed on 2026-12-17 that all of them passed: the
  Windows installer on a clean PC, the phone flow, the listening check of the int8 build on a phone,
  cancel and network loss, tap to stop, and battery, heat and backgrounding. No figures were
  reported, so none are recorded here. The Phase 1 desktop samples (`af_heart`, `bm_george`) were
  also heard and can be followed.
- Not verified: where the `misaki` word-list entries came from (the repository states only its own
  Apache-2.0 licence), and the licence of each of the 103 voices (the model card says Apache-2.0
  for the weights).

## Note (2026-12-24)

Prefetching (#816) is built, but only the speech server's engine turns it on. The Kokoro engine does not prefetch the next piece.
