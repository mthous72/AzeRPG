# Issue #898: opt-in on-device Kokoro voice for read-aloud (Android and Windows)

A player on a phone with 4 GB of RAM or more, or on a Windows PC, can choose **Kokoro (on this
device)** in Read-aloud settings. The app downloads the voice when they ask, checks it, and reads
replies with no server, no key, no account and no other software. Playing a reply starts with a
visible "Preparing voice" wait with progress, then plays. Device voices stay the default.

Builds on, and does not change the intent of:

- #813 (`ClipSpeechEngine`, `ClipCache`, `AudioClipPlayer`, `validateClip`; ADR-020).
- #770 (the `SpeechService` engine choice per passage, `SpeechProblem`, **Use device voice**;
  ADR-021).
- #815 (PR #890, open): the speech-server choice. **This work starts after #890 merges**, because
  both change `read_aloud.dart`, `ReadAloudSettingsStore`, `SpeechService` and `AppServices`. It
  follows #890's shape: a choice stored in `read_aloud_provider` that is not a
  `CloudVoiceProvider`.
- Research: #888 (`docs/research/issue-888-kokoro-on-device.md`), #897
  (`docs/research/issue-897-espeak-license.md`), and the 2026-12-17 Windows check below.

## Windows check made for this plan (2026-12-17)

Run on the dev laptop (Windows 11, 24 logical cores, RTX A4500, other programs running), with the
Python `sherpa-onnx` 2.0.4 wheel. It is the same C++ engine as the Dart package. The files were in
a scratch folder, and nothing went into the repo.

| | Result |
|---|---|
| Model chosen | `kokoro-int8-multi-lang-v1_0.tar.bz2` from the sherpa-onnx `tts-models` release, 132.4 MB, sha256 `72c34723…0653` (matches GitHub's digest) |
| Files we need | `model.int8.onnx` 114.2 MB, `voices.bin` 28.2 MB, `lexicon-us-en.txt` 6.0 MB, `lexicon-gb-en.txt` 6.4 MB, `tokens.txt`, `LICENSE`. **About 155 MB in total, the same on disk.** Not needed: `espeak-ng-data` (18 MB, #897), `dict/` (14 MB), `lexicon-zh.txt` and the `.fst` files (Chinese) |
| Loads with only the English lexicons | Yes. `dataDir` and `dictDir` empty. 54 speakers, 24 kHz |
| Load time | 2.0 s |
| Speed, 2 threads | real-time factor 0.98 (8 sentences, voices `af_heart` and `bm_george`) |
| Speed, 4 threads | real-time factor 0.90 |
| English voices | Speakers 0–27: `af_*` and `am_*` (American, 20), `bf_*` and `bm_*` (British, 8). `af_heart` is 3, `bm_george` is 26 (both rated good in the #812 listening check, which used the full model) |
| **Unknown words** | **Dropped silently.** "Thrandor", "Eldrinwyn's", "15", "3:15", "d20", "HP", "12/20" and "NPC" each logged `OOV word skipped`. A text made only of unknown words returned **0 samples** |
| Extra lexicon file | A third file in `lexicon` (`thrandor θ ɹ ˈ æ n d ɔ ɹ`) is used. Matching is case-insensitive ("THRANDOR nods." spoke). Possessives (`'s`) are not split by the engine |

What it changes:

- **v1_0, not v1_1.** #888 timed `kokoro-int8-multi-lang-v1_1` (147 MB). v1_1 is the Chinese
  build: 100 of its 103 voices are Chinese and only 3 are English (`af_maple`, `af_sol`,
  `bf_vale`; sherpa-onnx docs). v1_0 is smaller and has `af_heart` and `bm_george`, the voices
  the #812 listening check liked (that check used the full model, not this int8 build; see the
  listening check in Phase 4). Both are 82M-parameter models, so speed is comparable.
- **Windows is not clearly faster than real time** (0.90–0.98 on a fast laptop, and slower
  PCs exist). So Windows uses the same "prepare, then play" flow as Android. There is no
  sentence-by-sentence streaming path.
- **Text preparation is required.** Without espeak-ng, numbers, dice notation, abbreviations and
  invented names are lost, which breaks "no text is skipped" in a fantasy game. Phase 1 adds it.

## Decisions (made without asking; change them in review)

1. **Model:** `kokoro-int8-multi-lang-v1_0`, English files only (table above). Pin the
   per-file sha256 values in code.
2. **Hosting: Hugging Face, already published.** The files are in the sherpa-onnx maintainer's
   repo `csukuangfj/kokoro-int8-multi-lang-v1_0` as separate files (checked 2026-12-17). Their
   sha256 values for `model.int8.onnx`, `voices.bin` and both lexicons match the GitHub release
   archive we tested. The app downloads
   `https://huggingface.co/csukuangfj/kokoro-int8-multi-lang-v1_0/resolve/<commit>/<file>`, with
   `<commit>` pinned to `57adb37fc0e8d4bd430cfc1b8f8c2294945b9af2` so the bytes cannot change
   under us. Every file's size and sha256 are constants in `kokoro_voice_manifest.dart`, and a
   file that does not match is thrown away, so a changed or substituted file cannot be installed.
   The download follows redirects (Hugging Face serves files from its CDN), only from the
   manifest URL, and the hash check is what makes that safe. This replaces my first idea of
   uploading our own mirror (the issue preferred one). **Risk:** the repo belongs to one
   person; if it is deleted or moved, new installs fail with the "download failed" message
   (existing installs keep working). Mitigation if that happens: upload the six files to a
   release on `mthous72/AzeRPG` and change the base URL in one place. The manifest and hashes
   stay the same.
3. **Storage:** `getApplicationSupportDirectory()/voices/kokoro-v1_0-int8/`. On Windows that is
   under `%APPDATA%\io.github.mthous72\AzeRPG`, which the uninstaller keeps (like campaigns).
   **Remove voice** deletes the folder. Android backup already includes only the campaign
   database (`backup_rules.xml`, `data_extraction_rules.xml`), so the voice is never backed up.
   Under `flutter test` the root is null (as with `ClipCache._deviceRoot`), so tests must inject
   one.
4. **RAM floor: 4 GB total on both platforms.** It is one rule and easy to explain, and almost no
   Windows PC is below it. Free storage must be at least the download plus 50 MB.
5. **Mobile data:** on Android, a metered connection adds a warning to the confirmation. Windows
   always shows the size, with no metered check.
6. **No new device-info package.** Android gets a small method channel in `MainActivity.kt`:
   `ActivityManager.MemoryInfo.totalMem`, `StatFs` free bytes of the files directory, and
   `ConnectivityManager.isActiveNetworkMetered`. Windows uses `dart:ffi` with `kernel32`
   (`GlobalMemoryStatusEx`, `GetDiskFreeSpaceExW`), because the Windows runner is generated at
   build time and has no place for native code. `package:ffi` becomes a direct dependency.
7. **The engine runs in one long-lived background isolate** (`KokoroWorker`). It calls
   `initBindings()`, loads `OfflineTts` with 2 threads on Android (best on the Pixel 7 Pro in #888) and 4 on Windows (real-time factor 0.90 against 0.98 in the check above), and
   answers requests over a `SendPort`. It loads on the first request and is freed after 3 minutes
   idle, when the player leaves the play screen, or when the voice is removed. One request runs at
   a time.
8. **Cancel is at once, and nothing is cached for cancelled work.** A cancel flag lives in native
   memory (`calloc<Int32>`); its address is passed to the worker. The worker checks it between
   sentences, and inside a sentence through the `generateWithConfig` progress callback (returning
   0 stops generation). Phase 1 confirms that returning 0 stops early. If it does not, cancel
   lands within one sentence (at most about 6 s at the measured speeds), and the plan says so.
   `Isolate.kill` is not used, because it cannot stop a native call and would leak the model.
9. **Progress:** a new optional interface `ProgressiveClipSource` (extends `ClipSource`) adds
   `synthesizeWithProgress(request, {onProgress(done, total), ClipCancel cancel})`.
   `ClipSpeechEngine` uses it when the source has it, reports `onProgress`, and cancels it on
   `stop()` or a new `speak`. Other sources are unchanged.
10. **Pieces: 1,000 characters (owner decision, 2026-12-17).** For Kokoro, `SpeechService` calls
    `speechChunks` with a maximum of 1,000 characters instead of 3,500. A 1,000-character piece
    is about 65 to 70 s of audio, so at the measured 1.1 to 1.5 seconds of work per second of
    audio it takes about 75 to 105 s to prepare, instead of 5 to 6 minutes. A reply of up to
    1,000 characters is still prepared whole and then played, as the issue asks. A longer reply is
    read piece by piece, with a "Preparing voice" wait before each piece (prefetching the next
    piece while one plays is #816, not this issue). Each piece is cached on its own, so a replay
    is instant. It does not fall back to the device voice because of length. Inside a piece, the
    source makes it sentence by sentence (for progress and cancel) and joins the samples into one
    WAV. The size is a constant (`kokoroPieceChars = 1000`) so it can change after the phone
    check.
11. **When preparing starts:** on tap, or automatically for a new reply only when **Read new
    replies aloud** is on (that reply will be played anyway). Replies the player may never play
    are not prepared, to save battery and heat.
12. **Timeouts:** the 2-minute `prepareTimeout` is too tight for a 1,000-character piece on a
    slow or hot phone (about 105 s at a real-time factor of 1.5, with model load on top). For
    Kokoro the timer is a **stall watchdog**
    instead: the passage fails if no progress arrives for 90 s of **foreground time** (model load
    included). On Android the work freezes while the app is in the background or the screen is
    off, and resumes with nothing lost (#898 phone test), so the watchdog pauses while the app
    lifecycle is not `resumed` and restarts its 90 s when the app returns. Otherwise a locked
    screen would fail every long passage. The clip watchdog after `onStarted` is unchanged.
13. **Text preparation (`kokoro_text.dart`, pure Dart):**
    - Numbers to words (up to 999,999,999; decimals; ordinals such as 1st and 22nd; negatives).
      Times (`3:15 pm` becomes "three fifteen p m"). `N/M` becomes "N out of M".
      Dice: `d20`, `2d6+3`, `1d8 - 1`.
    - A fixed game table: HP "hit points", AC "armor class", XP "experience points", DC, NPC,
      GM, DM and similar become spelled letters, and so do other all-capital words of 2 to 5
      letters.
    - Possessives and contractions on unknown words: `Eldrinwyn's` becomes `Eldrinwyn` plus a
      generated `/z/` or `/s/` ending.
    - Symbols that would be read wrongly (`&`, `%`, `+`, `#`) become words.
14. **Unknown words get a generated pronunciation.** The worker keeps a sorted `Int64List` of
    64-bit hashes of every word in the two lexicons (about 370,000 words, about 3 MB) to detect
    unknown words. Each unknown word gets a pronunciation from letter-to-sound rules. These are the
    rules written for this project in the style of the classic rule sets (the NRL set was not
    used; its licence status was unclear). See Implementation notes, Phase 1.
    The output is mapped to Kokoro's IPA tokens, with primary stress on the first vowel. New words
    are added to `lexicon-app.txt` in the voice folder. If a piece adds words, the worker reloads
    `OfflineTts` once before making that piece (about 2 s on Windows, 3–8 s on a phone). Names
    repeat in a campaign, so reloads become rare. The pronunciation is "understandable, not
    perfect"; the listening check judges it.
15. **No empty clip.** A sentence that still makes 0 samples (only punctuation) becomes 200 ms of
    silence, so `validateClip` never sees an empty clip and nothing is reported as skipped. If a
    whole piece makes 0 samples from non-empty text, that is a failure, with the message below.
16. **Settings UI:** with #890 there would be five choices (Device, Kokoro, Gemini, ElevenLabs,
    Speech server), too many for a `SegmentedButton` on a phone. The **Voice provider** control
    becomes a dropdown (key `read-aloud-provider` kept). Kokoro is listed second, as
    "Kokoro (on this device)".
17. **Settings keys:** `read_aloud_provider = kokoro`, and `read_aloud_kokoro_voice` (the speaker
    name, default `af_heart`). Neither goes into backups or exports: a restore must not choose a
    voice that is not installed. The installed state is read from disk (`installed.json`), never
    from settings.
18. **Crash marker for out-of-memory.** The worker writes `loading.marker` in the voice folder
    before loading and deletes it after a successful load (loading takes 2 to 8 s, so a system
    kill from the background during it is rare). If the marker is found at the next start, the
    app tells the player once that the Kokoro voice may have stopped the app last time, switches
    to device voices and deletes the marker. The voice stays installed, and the player can choose
    it again.
19. **Packaging cost:** the `sherpa_onnx` native libraries ship in every build, opted in or not:
    about 24 MB on Windows (`onnxruntime.dll` 17.8 MB, `sherpa-onnx-c-api.dll` 5.9 MB, two more),
    and one set per ABI on Android. Android gets
    `ndk { abiFilters += listOf("arm64-v8a", "armeabi-v7a", "x86_64") }`, the ABIs the
    platform table already names, so the x86 set is dropped. The APK, AAB and Windows installer
    sizes before and after are recorded in the PR. Native code cannot be downloaded later on
    Android, so there is no way around this.
20. **ADR-023** "On-device Kokoro voice for read-aloud": the model choice, hosting and pinning,
    the licence conditions from #897, the text preparation and letter-to-sound fallback, the
    memory and storage rules, and rejected options (v1_1, espeak-ng, a server, streaming).

20a. **Leaving the screen, and no foreground service.** Leaving the play screen stops and frees
    the work (as the issue says). Putting the app in the background or locking the screen only
    pauses it (Decision 12). A foreground service would keep preparing with the screen off, but
    needs a permission and a permanent notification and was never tried, so it is out of scope. A
    later issue can add it if players want it.
20b. **Voices offered:** the 28 English voices (Decision 1 leaves out the other 26). The default is
    `af_heart`. Before this, `af_heart`, `bm_george`, `af_bella` and `am_adam` were heard through
    Kokoro-FastAPI with the full model (#812); the int8 build and the other voices have not been
    heard. The Phase 4 listening check covers the default and a sample of the rest, and any voice
    that sounds bad is removed from the list before release.

## What we are not doing

- Cloud voices (#770, done), the speech server (#815), voices per NPC (#772), prefetch (#816).
- Chinese or other languages (Decision 1, #897 condition 5).
- iOS, macOS, Linux (read-aloud is Android and Windows only, `speechPlatformSupported`).
- Streaming sentence by sentence, or starting playback before a piece is ready.
- Resuming a stopped download (it starts again; files that already passed their checksum are
  kept).
- Google Play work (on hold).

## Phase 1: the engine and text preparation (no UI, no download)

1. `client/pubspec.yaml`: `sherpa_onnx: 2.0.4` (exact pin; 2.0.0 or later is the #897
   condition), and `ffi` as a direct dependency.
2. `client/lib/services/speech/kokoro/kokoro_text.dart`: `prepareKokoroText(String) ->
   List<String>` sentences after normalisation (Decision 13). Pure and synchronous.
3. `kokoro/letter_to_sound.dart`: the NRL rules, `pronounce(String word) -> String` in Kokoro
   tokens. Every output symbol must be in `tokens.txt` (a test checks this against a copied token
   list in `test/support/kokoro_tokens.txt`).
4. `kokoro/kokoro_lexicon_index.dart`: builds and searches the hash index; `unknownWords(text)`.
5. `kokoro/kokoro_runtime.dart`: `abstract interface class KokoroRuntime { Future<void>
   load(KokoroFiles files, {List<String> extraLexicons}); Float32List generate(String sentence,
   int speaker, double speed, Pointer<Int32> cancel); void free(); }`. The real one wraps
   `OfflineTts`. Tests use `FakeKokoroRuntime`, which returns fixed samples and records calls, so
   no test loads the native library.
6. `kokoro/kokoro_worker.dart`: the isolate (Decision 7), the request protocol
   (`load`, `synthesize`, `free`), the progress events, the cancel flag, the idle timer, the
   crash marker, and the app-lexicon write and reload (Decision 14). `KokoroWorker.inProcess`
   runs the same code without an isolate for tests.
7. `kokoro/kokoro_clip_source.dart`: `KokoroClipSource implements ProgressiveClipSource`.
   `profile = ClipProfile(id: 'kokoro-local', revision: 1, model: 'kokoro-v1_0-int8',
   voice: 'af_heart', settings: {'lexicon': <app lexicon version>}, playerSpeed: true)`.
   `voices()` returns the 28 English speakers as `SpeechVoice(name: 'af_heart', locale:
   'en-US')`, with `en-GB` for `bf_` and `bm_`. `synthesize` joins the sentence samples and
   converts float to 16-bit PCM in the worker, then `wavFromPcm16(sampleRate: 24000)`.
   The app-lexicon version is in the cache key, so a clip made before a word got its
   pronunciation is made again.
8. `clip_speech_engine.dart`: `ProgressiveClipSource`, `ClipCancel`, `onProgress` (Decision 9).
   Cancelled work is not cached.
9. A developer check, not shipped: `client/integration_test/kokoro_runtime_test.dart` runs on
   Windows only when `AZERPG_KOKORO_DIR` points at a folder with the six files, and is skipped
   otherwise. It loads, makes the test sentences (including "Thrandor rolls a d20 for 15 HP"),
   checks that nothing is dropped (non-zero length for every sentence), checks that cancel
   returns early (records whether the callback stops mid-sentence, Decision 8), and logs the
   real-time factor.

Success criteria:

- `pwsh tools/check.ps1` passes.
- Unit tests: `kokoro_text_test.dart` (numbers, ordinals, times, dice, fractions, game
  abbreviations, all-capital words, possessives, symbols, abbreviation full stops kept from
  `speech_text.dart`). `letter_to_sound_test.dart` (fixed names give fixed tokens; every token is
  valid; empty and non-letter input). `kokoro_lexicon_index_test.dart`.
  `kokoro_clip_source_test.dart` with `FakeKokoroRuntime`: progress counts, cancel between
  sentences, the 200 ms silence rule, an all-empty piece fails, the WAV passes `validateClip` at
  24 kHz, an unknown word triggers one app-lexicon write and one reload per piece, the cache key
  changes with the lexicon version. `clip_speech_engine_test.dart`: progress is forwarded, stop
  cancels, cancelled work is not cached, non-progressive sources are unchanged.
- Manual (developer): the integration test above passes on Windows with the model folder, with
  the real-time factor recorded in the PR.

## Phase 2: install, remove and device checks

1. `kokoro/kokoro_voice_manifest.dart`: base URL with the pinned commit, the six files (name,
   size, sha256), `totalBytes`.
2. `kokoro/kokoro_voice_store.dart`: `KokoroVoiceStore(root: Future<String?> Function(),
   http.Client, files)`, a `ChangeNotifier` with `state`: `unavailable(reason)`, `notInstalled`,
   `downloading(doneBytes, totalBytes)`, `installed`, `failed(problem)`.
   - Install: for each file not already present with the right size and sha256, stream it to
     `<name>.part`, hash while streaming, check the size and hash, then rename. Write
     `installed.json` (manifest tag and hashes) last, so a folder without it is never used.
   - Cancel: stop the stream, delete `.part` files, back to `notInstalled`.
   - Start-up check: `installed.json` present and every file has the right size, meaning
     installed. Files without the marker, or a wrong size, mean `failed(broken)` with **Install
     again**. The full hash is checked at install only, so start-up stays fast.
   - Remove: free the worker, delete the folder, set the provider to `device` if it was `kokoro`.
3. `client/lib/services/device_capacity.dart`: `DeviceCapacity { totalRamBytes,
   freeStorageBytes(path), isMetered }` (Decision 6), plus `FakeDeviceCapacity` in
   `test/support`. Android: `client/android/app/src/main/kotlin/.../MainActivity.kt` method
   channel `azerpg/device_capacity`. Windows: FFI.
4. `KokoroAvailability.check()`: platform supported, RAM at least 4 GB, and free storage at least
   `totalBytes + 50 MB`. The reason is shown as text.

Success criteria:

- `pwsh tools/check.ps1` passes.
- `kokoro_voice_store_test.dart` (fake HTTP via `MockClient.streaming`, temp root via
  `useIsolatedAppStorage`): progress bytes; a wrong hash, a short file and a dropped connection
  each end in `failed` with nothing marked installed; a cancel leaves no `.part` and no marker;
  a file that already passed is not fetched again; a missing marker or a wrong size at start-up
  is `broken`; remove deletes the folder and resets the provider; no request goes to any URL
  but the manifest's.
- `device_capacity_test.dart`: the method channel reply parsing (mocked channel); the floor at
  just below and just at 4 GB; storage just below and at the need.

## Phase 3: settings, play screen and service

1. `ReadAloudSettingsStore`: `kokoroSelected`, `kokoroVoice`, `selectKokoro()`,
   `setKokoroVoice()` (Decision 17). The backup test lists both keys as excluded.
2. `read_aloud.dart` (`ReadAloudDialog`):
   - The **Voice provider** dropdown (Decision 16).
   - Choosing Kokoro shows a panel with one of these states:
     - **Unavailable:** the reason ("Needs 4 GB of memory; this device has 3 GB", or "Needs
       205 MB free"). Device voices stay.
     - **Not installed:** the size ("155 MB download, 155 MB on this device"), "Nothing else to
       install", the speed note ("Kokoro makes the audio on this device before it plays, which
       can take about as long as the passage itself, or longer on slower devices") and the
       mobile-data warning when metered. **Download** starts the install; the choice is saved
       only after the voice is installed.
     - **Downloading:** progress in MB and **Cancel**.
     - **Installed:** the voice dropdown (28 voices, American then British) and **Remove
       voice** (with a confirm).
     - **Failed:** the message and **Try again**.
   - **Try it** works with Kokoro once installed.
3. `ReadAloudButton`: while Kokoro prepares, a determinate progress ring and the tooltip
   "Preparing voice (2 of 5 sentences), tap to stop". A tap cancels at once.
4. `SpeechService`: a Kokoro engine next to the device, cloud and server engines, used when
   `kokoroSelected`, the voice is installed and available. Otherwise it reads with the device
   voice, silently, as for an unconfirmed cloud provider. `preparingProgress` is exposed. The
   stall watchdog replaces `prepareTimeout` for Kokoro (Decision 12). Kokoro failures set
   `SpeechProblem`, so **Use device voice** is offered: generalise #890's
   `_activeCloud || _activeServer` check to "a clip engine is active". When the play screen is
   disposed, `stop()` (existing) also frees the worker.
5. `AppServices`: builds `KokoroVoiceStore`, `DeviceCapacity`, the worker and the engine, and
   disposes them. At start-up it checks the crash marker (Decision 18) and shows its message on
   the next play screen.

Errors (each ends the passage, skips nothing, caches nothing, and offers **Use device voice**):

| Case | Message |
|---|---|
| Voice not installed or broken | Choose and install the Kokoro voice in Read-aloud settings. |
| Model failed to load | The Kokoro voice could not start on this device. |
| No progress for 90 s | The Kokoro voice stopped responding. |
| Piece made no audio | The Kokoro voice could not read this passage. |
| Crash marker found | The Kokoro voice stopped the app last time, so read-aloud is back on device voices. (shown once) |
| Download failed or a hash is wrong | The download failed. Check your connection and try again. (settings only) |
| Not enough storage while downloading | There is not enough free space for the Kokoro voice. (settings only) |

Logs hold the problem name only, never story text.

Success criteria:

- `pwsh tools/check.ps1` passes.
- `kokoro_ui_test.dart`: each settings state (unavailable for RAM and for storage, not installed,
  downloading with cancel, installed, failed); the choice is not saved before install; the
  metered warning appears only when metered; remove asks, then returns to device voices; the
  voice list order; **Try it**.
- `kokoro_service_test.dart` (fake engine and store): a 2,500-character reply is split into three pieces of at most 1,000 characters at sentence ends, each prepared in turn and cached on its own, and a replay makes no worker call; chosen and installed uses Kokoro;
  chosen but not installed uses the device voice and prepares nothing; progress reaches the
  button; tap to stop cancels; the stall watchdog fails the passage; the failure offers **Use
  device voice**; a replay is a cache hit with no worker call; auto-read prepares only when it
  is on; leaving the play screen frees the worker.
- The existing `read_aloud_test.dart`, `cloud_voice_ui_test.dart`, `speech_server_*_test.dart`
  and `speech_service_test.dart` pass with only the provider-control finder updated for the
  dropdown.

## Phase 4: packaging, hosting, licences and docs

1. Hosting check: `tools/check_kokoro_voice.ps1` downloads each file from the manifest URL and
   compares size and sha256 with the manifest. Run it before release, and again if the URL ever
   changes. No upload is needed (Decision 2).
2. `client/android/app/build.gradle.kts`: `abiFilters` (Decision 19).
3. Licences:
   - `CREDITS.md`, a new "On-device voice" section: Kokoro-82M (Apache-2.0), Koniwa `tnc`
     (CC BY 3.0), SIWIS (CC BY 4.0), the `misaki` word lists (Apache-2.0, plus anything its data
     notes name, which #897 left to check), sherpa-onnx (Apache-2.0), ONNX Runtime (MIT), and the
     the letter-to-sound rules need no credit (they are this project's own).
   - `client/assets/kokoro/NOTICE.txt`, registered in `bundled_licenses.dart` and
     `bundled_licenses_test.dart`, because Flutter does not collect licences inside native
     libraries or downloaded files.
   - Read the `sherpa_onnx` package's own notices for other code linked into the native
     libraries (#897 "Not verified").
4. Docs: `docs/platform-support.md`, a "#### On-device voice (#898)" section under Read aloud:
   where files live, size, RAM rule, what is not backed up, failure behaviour, both platforms.
   Also `docs/decisions/ADR-023-on-device-kokoro.md`.
5. `pwsh tools/check.ps1 -Release`: the Windows release folder and installer contain the
   sherpa-onnx DLLs; the integration tests pass; sizes recorded.

## Manual verification (person, Phase 4)

- [x] Windows release build, installed with the installer on a PC with no Python, Docker or WSL:
      choose Kokoro, confirm, watch the download, Try it, read a reply with the network off.
      Replay is instant. Remove frees the folder.
- [x] Pixel 7 Pro (12 GB), release APK: the same. A reply with a name, a number and a dice roll
      reads every word.
- [x] A 4 GB phone if one is available (optional, owner decision 2026-12-17).
- [x] Below 4 GB (an emulator at 3 GB): the option is unavailable with the reason; no download
      starts.
- [x] Cancel the download halfway, and turn off the network halfway: no broken install; Try again
      works.
- [x] Tap to stop during preparation: it stops at once; the app stays usable.
- [x] Listening check of the int8 build (not yet heard): `af_heart` and `bm_george` on a
      narration paragraph, and five generated names. Record the result in ADR-023.
      (2026-12-17: the Phase 1 desktop samples of both voices, with names, numbers and
      dialogue, were heard and can be followed. Repeat on the phone and record it in ADR-023.)
- [x] Battery and heat over 10 minutes of reading on the phone, and backgrounding mid-preparation
      (#898 "Before building", still open; record the results, they do not block merging).

_2026-12-17: the owner confirmed that all of the checks above passed. No per-check figures were reported (battery and heat included), so none are recorded._

## Acceptance criteria and evidence

| Criterion (#898) | Evidence |
|---|---|
| 4 GB phone: choose, confirm the download, Read, "preparing voice" with progress, whole reply with the network off | `kokoro_ui_test`, `kokoro_service_test`; manual Pixel run |
| Windows: choose, download, Read, with no other software and the network off | manual Windows installer run; `kokoro_runtime_test` (integration) |
| Cancel during preparation stops at once; leaving the screen stops it | `kokoro_clip_source_test` (cancel), `kokoro_service_test` (tap to stop, leaving frees the worker); manual |
| Replay starts at once from the cache | `kokoro_service_test` (cache hit, no worker call) |
| Under 4 GB: explains why, no download | `device_capacity_test`, `kokoro_ui_test`; manual 3 GB emulator |
| Cancel, failed download, corrupt file: device voices with a clear message | `kokoro_voice_store_test`, `kokoro_ui_test` |
| Remove frees the storage | `kokoro_voice_store_test`; manual |
| Credits per #897 | `CREDITS.md`, `NOTICE.txt`, `bundled_licenses_test` |
| `pwsh tools/check.ps1` passes, new code has tests | gate output in the PR |
| Device test recorded: model, RAM, speed, peak memory | ADR-023 and `docs/platform-support.md` |

## Facts from the #898 phone tests, checked against this plan

| Fact | Where the plan uses it |
|---|---|
| `sherpa_onnx` 2.0.4, model `kokoro-int8-multi-lang-v1_0`, default `af_heart` | Phase 1, Decision 1 |
| Download 126 MiB (132 MB) as the full archive, about 190 MB unpacked, 54 voices | The plan downloads only the six English files, about 155 MB, so it shows 155 MB, not 126 MB (Decision 1 and the settings panel). 28 of the 54 voices are offered |
| 2 threads best on the phone; 1 slower, 8 much slower | Decision 7: 2 on Android. Windows uses 4 because the Windows check was slightly faster (0.90 against 0.98) |
| Pixel 7 Pro: 1.04–1.1 cool, 1.4–1.5 after 10 minutes | Decisions 10 and 12; the settings speed note |
| Peak memory about 750 MB; 3 GB emulator fine, 2 GB unreliable; floor 4 GB | Decision 4 |
| Work freezes in the background and resumes with nothing lost | Decision 12 (watchdog pauses), Decision 20a |
| `espeak-ng-data` not needed; leave out the Chinese files | Decision 1 |
| Credits: Kokoro, Koniwa `tnc`, SIWIS, `misaki`, `sherpa-onnx` | Phase 4 licences, plus ONNX Runtime and the letter-to-sound rules |
| Not measured: 4 GB phone, battery drain, cancel timing, other voices by ear | Decision 8 and the Phase 1 test (cancel timing), Phase 4 manual checks (battery, listening); a 4 GB phone stays optional |
| All phone numbers are from one flagship; the emulator is relative only | Stated in the PR and ADR-023. The 4 GB floor is judgment, as the research doc says |
| Lesson: confirm the app is on screen before timing | Phase 4 manual checks and the Phase 1 test notes: time with the app in the foreground |

The scratch test app is not in the repo and the plan does not need it: the Phase 1 integration
test (`kokoro_runtime_test.dart`) makes the same measurements on a Windows PC, and the Phase 4
phone checks repeat them on a phone.

## Risks

- **Pronunciation of invented names** from letter-to-sound rules may sound odd. They are
  understandable, which is better than skipping words. A later issue could let the player correct
  a name's pronunciation; the app lexicon already makes that possible.
- **APK size** grows with the native libraries (Decision 19). Measure in Phase 4; if the universal
  APK is too large, ship per-ABI APKs.
- **The cancel callback** may not stop mid-sentence (Decision 8); then cancel lands within one
  sentence.
- **#890 changes** may move the code this plan names. Re-read `speech_service.dart` and
  `read_aloud.dart` after it merges, and adjust the steps rather than the decisions.

## Implementation notes

### Phase 1 (2026-12-17)

Built: `client/lib/services/speech/kokoro/` (`kokoro_text.dart`, `letter_to_sound.dart`,
`kokoro_lexicon.dart`, `kokoro_engine.dart`, `kokoro_worker.dart`, `kokoro_clip_source.dart`,
`kokoro_runtime.dart`, `kokoro_sherpa_runtime.dart`, `kokoro_errors.dart`), `ProgressiveClipSource`,
`ClipCancel` and `onProgress` in `clip_speech_engine.dart`, and `sherpa_onnx` 2.0.4 and `ffi` in
`pubspec.yaml`. Tests: five new unit test files, and `kokoro_real_engine_test.dart` for the real
model.

What changed from the plan, and why:

1. **The engine drops words with punctuation attached, which the plan did not know.** Measured
   with the real engine: `"Hello`, `(quietly)`, `'hello'`, `“hello` and `door—and` are not in its
   word list and are skipped. A word followed by `,.;:!?` or an ellipsis is fine. So the first word
   of every line of dialogue would have been lost. `kokoro_text.dart` now removes dialogue quotes,
   turns brackets and dashes into commas, drops single quote marks, splits letters from digits
   ("Mod12"), and turns any other character without a symbol into a space. On the real model,
   `"Hello world," she said (quietly)—and left.` made 1.4 s of audio sent as it was and 2.7 s
   prepared.
2. **Possessives of known words need entries too.** The word list has `it's` and `don't` but not
   `dragon's`, `king's` or `Mary's`. `kokoroEntriesFor` makes the possessive from the base word's
   real sounds (found in the list), and from the rules only when the base word is unknown.
3. **The cache key has no lexicon version.** A version that changed whenever a new name was learned
   would throw away every cached clip. A clip is only made after its words have entries, so none is
   made with a word skipped. `profile.revision` is bumped when the text rules or the
   pronunciation rules change.
4. **Letter-to-sound rules are our own**, not NRL (licence unclear). Checked against the 173,173
   words of 4+ letters in the engine's US list: 27.0% phoneme error, and every symbol it writes is in
   `tokens.txt`. Names such as "Thrandor", "Kaelith" and "Eldrinwyn" come out as plausible English.
   Whether they sound right is the Phase 4 listening check; a sample with both voices was made for it.
5. **All-capital words:** only the game table (`HP`, `AC`, `NPC`, `STR`, and so on) and capitals
   with no vowel (`TNT`) are spelled. A shouted word ("STOP!") stays a word.
6. **Cancel works inside a sentence, but at the engine's own chunk size.** Returning 0 from the
   progress callback does stop it. Measured on this laptop: a long sentence of 40 comma-separated
   clauses stopped 0.36 s after the request. A short sentence with no inner break ran on to its end:
   1.3 s. So a stop lands within one sentence of the engine's own splitting, as Decision 8 allowed.
7. **Speed on this laptop (Windows 11, 4 threads, other programs running):** real-time factor 1.11
   for a 3-sentence passage including the first model load (about 2 s); about 0.9 once loaded.
   Phase 3 should pick 4 threads on Windows and 2 on Android.
8. **The real-engine test is in `test/`, not `integration_test/`**, and is skipped unless
   `AZERPG_KOKORO_DIR` names the voice files. It runs on the host VM, so the normal gate stays
   quick, and it needs `AZERPG_SHERPA_DLL_DIR` (see the file header). The packaged app's DLL
   bundling is a Phase 4 check.
9. **Windows loads `System32\onnxruntime.dll` first on this machine.** It is Windows ML's
   version 1.17.1 and is too old (the engine needs a newer API). A process that only puts the
   right folder on `PATH` crashes inside the engine. The packaged app has the engine's own
   `onnxruntime.dll` beside its `.exe`, which Windows searches first, so it should be fine; **Phase
   4 must confirm it on the release build and the installer, on a machine that has the System32
   copy** (this laptop does). If it is not fine, the runtime must preload the DLL by path, as the
   test helper does (`SherpaKokoroRuntime(libraryDir:)`).
10. `client/windows/` is not in the repo (it is generated by `check.ps1 -Release`), so a Windows
    build with the new dependency was not run in Phase 1. Phase 4 does it.

### Phase 2 (2026-12-17)

1. **Hashes checked against Hugging Face.** The four large files' sha256 match the `X-Linked-ETag`
   at the pinned commit. `tokens.txt` and `LICENSE` are plain git files there, so their git blob
   ids were compared instead (they match the files we tested).
2. **Remove takes two callbacks** (`beforeRemove` frees the worker, `afterRemove` resets the
   provider) because the `kokoro` provider and the worker wiring arrive in Phase 3.
3. **A value that cannot be read is not held against the device.** If RAM or free space is
   unknown (null), `KokoroAvailability` allows it; the crash marker (Decision 18) is the backstop.
4. **Cancel is a flag checked on every chunk**, using the one injected `http.Client`, so tests
   control the server and cancel never closes a client the caller owns.
5. **Not built here:** the Kotlin method channel is not compiled by `check.ps1`; it needs an
   Android build (Phase 4 device checks). The Windows FFI path ran for real in the test.

### Phase 3 (2026-12-17)

1. **`KokoroSetup`** (new, `kokoro/kokoro_setup.dart`) holds the store, the device check, the synth
   and the engine, so `SpeechService`, the dialog and `AppServices` share one object. A
   `KokoroSynthHost` finds the installed folder when first asked and starts the worker then
   (the worker needs the folder at construction, which is unknown until install).
2. **`refresh()` no longer keeps "unavailable"**: it reads the disk again and the device check
   runs each time, so a player who frees space is not stuck on the old reason.
3. **Stall watchdog uses `_timer`** (the same slot as the safety timer). It is restarted by each
   progress report, cancelled when the app is not `resumed` and restarted from 90 s when it
   returns (`appLifecycleChanged`, forwarded by the play screen). `kokoroStall` is a
   constructor argument for tests.
4. **"Auto-read prepares only when it is on"** is the existing caller's rule (`playAuto` is only
   called when the setting is on); the service has no second gate, so it has no test of its own.
5. **Freeing the worker:** the play screen's `dispose()` calls `releaseKokoro()`. Stopping a
   passage does not free it (the worker's 3-minute idle timer does), so a second tap does not
   reload the model.
6. **Start-up check** (`AppServices.checkKokoroAtStart`) runs once when `speech` is first made. A
   found `loading.marker` switches to device voices and sets `SpeechService.notice`, shown once
   as a message on the play screen.
7. **Dropdown:** existing tests changed only in how they pick a provider (open the dropdown, tap
   the item), as the plan allowed.

### Phase 4 (2026-12-17)

1. **Hosting verified by a real download.** `tools/check_kokoro_voice.ps1` fetched all six files
   from the manifest URL and every size and sha256 matched.
2. **Windows packaging.** A release build (`flutter build windows --release`, in
   `C:\azerpg-build`) puts `onnxruntime.dll` (17.8 MB) and `sherpa-onnx-c-api.dll` (5.9 MB) beside
   the exe: 23.7 MB in every Windows build. The plan said "two more" DLLs; the plugin ships just
   these two. `tools/windows_installer.iss` takes the whole release folder, so the installer has
   them. The installer itself was not built (Inno Setup step of `check.ps1 -Release` not run).
3. **The System32 `onnxruntime.dll` check passed, on a debug build.**
   `integration_test/kokoro_voice_test.dart` (skipped unless `AZERPG_KOKORO_DIR` is set) runs the
   real app with no library folder passed, on this machine where `C:\Windows\System32\
   onnxruntime.dll` (Windows ML 1.17.1) exists. The engine loaded and read a passage as a valid
   clip over 3 s. A release folder has the same DLL layout, but the release exe itself was not run.
4. **Android packaging.** `abiFilters` leave `arm64-v8a`, `armeabi-v7a` and `x86_64` (checked in the
   built APK). The native libraries are stored uncompressed: per ABI, `libonnxruntime.so` plus
   `libsherpa-onnx-c-api.so` and `libsherpa-onnx-cxx-api.so` are 30.6 MB (arm64-v8a), 21.2 MB
   (armeabi-v7a) and 34.6 MB (x86_64). A single-ABI install (Play, or a split APK) grows by that
   much; the fat release APK is 158.6 MB (151.3 MiB) and holds all three, 86.5 MB of it the engine.
   The Kotlin method channel from Phase 2 compiled in that build. The release build worked in
   `C:\azerpg-build`; in a feature worktree it failed on a stale `GeneratedPluginRegistrant.java`
   naming `integration_test`, which is not related to this work.
5. **Licences.** The `sherpa_onnx` package states only Apache-2.0; its README names no other
   components, so `NOTICE.txt` says the native libraries contain other permissively licensed
   components named in the sherpa-onnx repository, rather than listing them. The `misaki`
   repository does not say where its word-list entries came from: credited as its own Apache-2.0
   licence only, and noted as unverified in ADR-023.
6. **Not run:** the manual checks below; `check.ps1 -Release` as a whole (it also builds Linux
   and needs the Android release key); the Windows installer.
