# Issue #813: play and cache returned audio clips behind the read-aloud controls

A shared clip player and disk cache that a custom speech provider (#815) and cloud voices (#770)
build on. Nothing in the app makes clips yet: this issue adds no network call and no provider
setting. Tests use WAV fixtures that the tests build in code. Device voices (`FlutterTtsEngine`,
#769) keep their current code path.

The package comparison and the choice are recorded in
[ADR-020](../decisions/ADR-020-audio-clip-player.md).

## Decisions

- **Player: `just_audio` with `just_audio_windows`.** `just_audio` uses ExoPlayer (media3) on
  Android. On Windows, `just_audio_windows` uses the WinRT `MediaPlayer`, which uses the codecs
  Windows already has. Both packages are MIT and bundle no native libraries. Nothing is
  registered on Linux, so the WSL Linux build needs no new system packages, and read-aloud stays
  hidden there (#769). `just_audio_media_kit` would add libmpv on Windows and need `libmpv-dev`
  for the Linux build. `audioplayers` would need GStreamer development packages for the Linux
  build. The comparison and the reasons are in ADR-020. The choice is provisional until the
  listening trial on installed builds.
- **The player sits behind an interface.** `AudioClipPlayer` lives in
  `client/lib/services/speech/clip_player.dart`. `JustAudioClipPlayer` implements it, and tests
  use `FakeClipPlayer`. Preparing a clip (`prepareFile` / `prepareBytes`) returns
  `({int clip, Duration? duration})`. Playback reports `onCompleted(clip)` and
  `onError(clip, message)`. Every callback carries the ID of the clip it belongs to, so a late
  event from an earlier clip can be told apart.
- **Always play from a file.** `prepareBytes` writes a scratch file in the system temp folder and
  plays that. `just_audio`'s byte sources go through a local HTTP proxy, which Android blocks
  without cleartext configuration. A file needs no manifest change. The scratch file is deleted
  on the next prepare and on dispose.
- **Validation happens before anything is cached.** `validateClip(bytes, ClipFormat.wav)`, in
  `client/lib/services/speech/wav_clip.dart`, rejects the following:
  - empty data, data that isn't RIFF/WAVE, and a missing `fmt ` or `data` chunk;
  - a chunk that runs past the end of the data, and a declared data length larger than the bytes
    received (truncated);
  - an unsupported encoding: PCM, IEEE float and WAVE_FORMAT_EXTENSIBLE are accepted;
  - inconsistent block alignment, and no whole sample frames.

  The RIFF size and a data size of `0xFFFFFFFF` or `0` count as placeholders: the data runs to
  the end of the bytes received. Kokoro-FastAPI sends these. The duration comes from the byte
  count, as frames ÷ sample rate, and never from `byteRate`. The clip is then rewritten with
  correct lengths: RIFF header, `fmt `, `data`, and nothing else. No decoder ever sees a
  placeholder header.
- **Only WAV for now.** `ClipFormat` is an enum with one value, `wav`. A second format, such as
  MP3 for #770, needs its own validator and an entry in the key.
- **Cache key:** `ClipKey.digest` is the SHA-256 of canonical JSON (sorted keys) with these
  fields:
  - `v`: the key version, 1;
  - the campaign ID (`''` for none, such as **Try it**);
  - the spoken text: `speechText` output with runs of whitespace collapsed and the ends trimmed;
  - the profile ID and its revision;
  - the model;
  - the effective voice;
  - the synthesis settings (JSON values: speed and so on);
  - the format.

  No secret and no player volume enters the key. The type has no field for either.
- **Cache layout:** under `<application cache dir>/speech_clips/` (see
  `ClipCache.forDevice`):
  - `clips/<campaign folder>/<digest>.wav`, where the campaign folder is the first 32 hex
    characters of the SHA-256 of the campaign ID;
  - `tmp/*.part`, for writes in progress;
  - `index.json`, holding each entry's campaign folder, size, last use, duration, and the
    passage manifests.

  On Windows the application cache directory is `%LOCALAPPDATA%\<company>\<product>`. That is
  outside the roaming app-support folder that holds the database. On Android it is the app's
  `cacheDir`, which auto backup never includes (`backup_rules.xml` lists the database only).
- **Atomic write and promotion:** `ClipCache.put` works in four steps:
  1. It writes the bytes to `tmp/<n>.part` outside the cache lock.
  2. It takes the lock and compares the campaign and key epochs it captured at the start. A purge
     or remove during the write bumps them. On a mismatch, it deletes the temp file, adds
     nothing and returns null.
  3. It renames the temp file over the final path.
  4. It updates and saves the index. The index is also written to a temp file and renamed.

  On open, the cache deletes leftover `.part` files. It also drops index entries whose file is
  missing or has the wrong size, and deletes clip files that no entry lists. An unreadable index
  empties the cache.
- **Size bound and LRU:** the cache holds at most 200 MB (`ClipCache.maxBytes`). Before a clip
  is promoted, the least recently used entries are evicted. Entries the engine has pinned for the
  clip being played are skipped. A clip that still does not fit is not cached and plays from its
  bytes instead. `lookup` updates the last-use time. Time comes from an injected clock.
- **A broken or full cache never blocks speech.** Every cache failure is caught and logged.
  `lookup` and `put` then return null, and the engine plays from the bytes. A cache whose folder
  cannot be opened turns itself off for the session. Device voices never touch the cache.
- **Purge on delete:** `CampaignDeleter` takes an optional `ClipCache`. After the delete
  transaction commits, it purges each deleted campaign's folder, index entries and manifests.
  This applies to `delete` and `deleteAll` (#810). A failed purge is logged, and the delete still
  succeeds. The purge bumps the campaign's epoch first, so a write in progress cannot bring an
  entry back.
- **Kept out of exports:** cache files are on disk outside the database. Campaign exports and
  full backups (`CampaignBundle`, `CampaignPorter`) read only the database, through allowlisted
  settings, so no clip, index or manifest can reach them. A test checks that the bundle setting
  lists contain no clip key, and that the cache's settings never go to the database.
- **Passage manifest:** `ClipCache.putManifest(campaignId, passageDigest, clipDigests)` and
  `manifest(...)` keep each passage's clip digests in order. `ClipSpeechEngine.beginPassage`
  records the manifest. On a replay, the engine takes the clip for each piece from the manifest,
  so replay does not depend on finding the boundaries again (#815 will split by model limits). A
  manifest is purged with its campaign. Manifests whose clips are all gone are dropped on open.
- **Engine:** `ClipSpeechEngine` is in `client/lib/services/speech/clip_speech_engine.dart`. It
  implements a new, additive `PreparingSpeechEngine` interface in `speech_engine.dart`.
  `SpeechEngine` itself is unchanged, so `FakeSpeechEngine` and `FlutterTtsEngine` do not
  change. `PreparingSpeechEngine` adds:
  - `beginPassage({campaignId, pieces})`;
  - `onStarted(Duration? length)`: the preparation signal, raised when the audio actually
    starts.

  `onDone` stays the playback signal. `speak(piece)` returns at once and prepares the clip in
  the background, in this order:
  1. a cache lookup;
  2. otherwise `ClipSource.synthesize`, then `validateClip`, then `put`;
  3. `prepareFile`;
  4. `play`;
  5. `onStarted`.

  Each `speak` and each `stop` bumps a session serial. Preparation steps and player callbacks
  from an older serial, or for an older clip ID, are dropped.
- **Failures end the passage.** These all call `onError`, and `SpeechService` then ends the
  passage:
  - a failed synthesis;
  - a failed validation;
  - a failed decode, after which the cache entry is removed so the next attempt fetches again;
  - a player error.

  Nothing is marked complete and no piece is skipped.
- **`SpeechService` handles preparing engines separately.** With a `PreparingSpeechEngine`, the
  service works as follows:
  - It does not start the safety timer before `speak`. It starts a preparation timer instead:
    `prepareTimeout`, 2 minutes by default. When it runs out, the passage fails and the piece is
    not skipped.
  - At `onStarted` it starts the playback watchdog. With a known length, the watchdog is
    length × 1.5 + 5 s. Without one, it is the existing `safetyTimeout`. When the watchdog runs
    out, the next piece plays, as for device voices: audio did start.
  - An `onDone` before `onStarted` is ignored. The `staleDone` workaround for device voices does
    not apply.

  `play` and `playAuto` gain an optional `campaignId` that the service passes to
  `beginPassage`. Device-voice behaviour is the same code path as before.
- **Nothing is wired into the play screen.** `AppServices` builds `clipCache` (lazily opened)
  and passes it to `CampaignDeleter`. `speech` still uses `FlutterTtsEngine`. #815 will build a
  `ClipSpeechEngine` with its `ClipSource` and pass `campaignId` from the play screen.
- **Device check:** an integration test, `integration_test/audio_clip_player_test.dart`, plays a
  fixture WAV built in code through the real `JustAudioClipPlayer`. It checks the decoder's
  duration, completion, stop, replay and a failed decode. `tools/check.ps1 -Release` runs it on
  Windows with the other integration tests. It does not prove that the audio was heard.

## Change

### 1. Validation: `client/lib/services/speech/wav_clip.dart`
- `enum ClipFormat { wav }` with `extension` and `mimeType`.
- `class ValidClip { Uint8List bytes; Duration duration; ClipFormat format; }`.
- `class ClipValidationException implements Exception`.
- `ValidClip validateClip(Uint8List bytes, ClipFormat format)`.

### 2. Cache: `client/lib/services/speech/clip_cache.dart`
- `String normalizeSpokenText(String)`.
- `class ClipKey`, with `digest`, `campaignFolder` and `version = 1`.
- `abstract interface class ClipFiles`, with `IoClipFiles` on `dart:io`.
- `class ClipCache`:
  - `lookup`, `put`, `remove` and `purgeCampaign`;
  - `putManifest` and `manifest`;
  - `pin` and `unpin`;
  - `totalBytes`.

  It takes `root` (an async resolver), `files`, `maxBytes` and `now`.
  `ClipCache.forDevice()` uses `getApplicationCacheDirectory()/speech_clips`, guarded by
  `LegacyDataMigrator.checkTestFolder`, so a test never opens a real folder.

### 3. Player: `client/lib/services/speech/clip_player.dart`
- `AudioClipPlayer`, `ClipPlaybackException` and `JustAudioClipPlayer`. The `AudioPlayer` is
  created on first use. Completion is forwarded only while the clip is active and the player's
  current state is `completed`.

### 4. Engine: `client/lib/services/speech/clip_speech_engine.dart` and `speech_engine.dart`
- `PreparingSpeechEngine`, in `speech_engine.dart`.
- `ClipProfile` (id, revision, model, voice, settings), `ClipRequest`, `ClipSource` and
  `ClipSpeechEngine`.

### 5. Service: `client/lib/services/speech/speech_service.dart`
- The preparing-engine branch described under Decisions, `prepareTimeout`, and `clipTimeout`.

### 6. Wiring
- `CampaignDeleter(…, clipCache:)`, which purges after `delete` and `deleteAll`.
- `AppServices.clipCache`, passed to `campaignDeleter`.
- `pubspec.yaml`: `just_audio: ^0.10.6` and `just_audio_windows: ^0.2.4`. No Android manifest
  change, because playback is from files. The generated Windows runner registers the plugin.
- `client/tool/configure_windows_runner.ps1` builds `just_audio_windows_plugin` as C++17 when
  `MSVC_VERSION < 1930`; see ADR-020. `desktop_identity_config_test.dart` checks the rule is
  there.

### 7. Docs
- `docs/decisions/ADR-020-audio-clip-player.md`.
- `docs/platform-support.md`: the clip player, the cache location and bound, and that clips are
  kept out of exports and backups.

## Tests (each acceptance criterion)

| Criterion | Test |
|-----------|------|
| A fixture WAV plays once, stops at once, and plays again without re-fetching | `clip_speech_engine_test.dart`: the fake source counts requests. Play, complete, play again: one request, two prepares from the same cached file. Stop during playback resets `playingKey` at once and stops the player. Device: `integration_test/audio_clip_player_test.dart` |
| A placeholder-length WAV plays and gets the right duration | `wav_clip_test.dart`: RIFF and data sizes `0xFFFFFFFF` (and `0`) give the duration from the byte count and a normalized header. Engine test: `onStarted` gets that length, and the watchdog uses it |
| A failed decode never completes a clip and never skips text | Engine test: `prepareFile` throws, so the passage ends, the next piece is never spoken, the cache entry is removed and the next play fetches again. Invalid bytes (empty, truncated, JSON) are rejected before caching. The prepare timeout fails the passage without moving on |
| A late completion from a stopped clip cannot advance the next session | Engine test with a fake player: rapid Play, Stop, Play while preparation is pending (the first source request finishes late and never plays); a late `onCompleted(oldClip)` after switching to another campaign is ignored; the other campaign's clip is fetched under its own key |
| Replace or delete during a write leaves no partial file and no restored entry; a full or broken cache cannot block speech | `clip_cache_test.dart` (fake files and clock): a write paused, then `purgeCampaign` or `remove` leaves no clip, no `.part` and no index entry; a failing rename leaves no file; a full disk makes `put` return null; an unreadable index empties the cache; leftover `.part` files are swept on open. Engine test: a cache that throws still plays from bytes. `campaign_deleter_test.dart`: deleting purges that campaign's clips only |
| Keys, hits, misses, eviction, purge | `clip_cache_test.dart`: each key field changes the digest, the digest excludes volume and secrets by type, whitespace is normalized; LRU eviction with a fake clock skips pinned clips; a clip larger than the cache is not cached; manifest round trip and purge; a real `dart:io` round trip in a temp folder |
| Device voices and their tests unchanged | `speech_service_test.dart` and `read_aloud_test.dart` untouched and passing |
| Cache files stay out of exports | `clip_cache_test.dart`: `CampaignBundle.portableSettings`/`backupSettings` hold no clip key; the cache writes nothing to the database |
| Package comparison recorded | ADR-020 |

Local gate: `pwsh tools/check.ps1`. Windows release build: `flutter build windows --release`
from `client/`.

## Manual verification (user)

- [ ] Windows, installed release build: run `flutter test integration_test/audio_clip_player_test.dart -d windows`
      and listen. The tone plays once, Stop cuts it off at once, and replay plays it again.
- [ ] Android, release build on a phone: the same integration test (`-d <device>`), listening.
- [ ] Confirm the package choice in ADR-020 after the listening trial, or switch to
      `just_audio_media_kit` if WinRT playback misbehaves.
- [ ] Once #815 wires a source: rapid Play/Stop/Play and switching campaigns on both platforms.

## Decisions Made Autonomously

1. **`just_audio` + `just_audio_windows` chosen from the documentation and the build**, not from
   a listening trial. Revisit after the manual trial on installed builds.
2. **Clips are always played from a file.** This avoids `just_audio`'s localhost proxy and its
   Android cleartext configuration.
3. **WAV only, with the header rewritten to true lengths before caching**, so neither ExoPlayer
   nor WinRT ever parses a placeholder length. Revisit when #770 needs MP3 or Opus.
4. **The cache bound is 200 MB, in the OS cache folder.** Android may clear that folder, which
   only costs a new request. Revisit if players want a setting.
5. **The index is a JSON file, not the database.** That keeps the cache out of backups by
   construction and lets a broken cache be deleted on its own.
6. **The prepare timeout is 2 minutes, and the playback watchdog is length × 1.5 + 5 s.** #815
   will add its own network timeout inside the source.
7. **A clip that fails to decode is removed from the cache**, so the next try fetches it again
   and does not replay a bad file.
8. **The engine is not wired into the play screen.** There is no source until #815. The
   `campaignId` parameter on `SpeechService.play` is in place for it.
9. **The fixture WAVs are built in code** (`test/support/wav_fixtures.dart`), not committed as
   binary files, so each test shows exactly which header fields it uses.
10. **Plan written in the main session, without subagents**, as asked.
11. **Found during implementation: C++17 for `just_audio_windows` on old compilers.** Flutter on
    the build machine uses Visual Studio 2019 Build Tools. 0.2.4's C++20 build crashes that
    compiler (C1001). `just_audio_media_kit` was tried next and dropped: it forced about 20
    unrelated dependency upgrades. Pinning 0.2.3 would lose its stop and replay fixes. Instead,
    `configure_windows_runner.ps1` adds a CMake rule for compilers older than VS 2022. Revisit
    when the build machine moves to VS 2022 or later.
12. **Found during implementation: a load timeout in `JustAudioClipPlayer`** (15 s). On Windows,
    loading a file that is not audio never completed or failed. Found by the integration test;
    the load now fails with `ClipPlaybackException`, which ends the passage.
