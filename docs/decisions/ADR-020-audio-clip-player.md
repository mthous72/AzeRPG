# ADR-020: Returned Audio Clips Play Through just_audio

## Status

Accepted, provisionally (2026-12-17). Issue [#813](https://github.com/mthous72/AzeRPG/issues/813).
This will be confirmed or revised after the listening trial on installed Windows and Android
release builds (see Consequences).

## Context

Read-aloud (#769) uses the device's voices through `flutter_tts`. A custom speech provider (#815)
and cloud voices (#770) return audio clips instead, and those clips need a player. The player has
to meet these needs:

- play a WAV on Android and on Windows release builds;
- stop at once;
- report a clip's end and errors;
- release its decoder.

AzeRPG also builds for Linux in WSL (`tools/check.ps1 -Release`). Read-aloud is hidden there, so
a player must not add Linux build requirements.

The candidates were compared from their pub.dev pages, their licences, their native build files
in the pub cache, and Windows release builds of this repository. Nothing has been listened to
yet.

| | `just_audio` + `just_audio_windows` | `just_audio` + `just_audio_media_kit` | `audioplayers` |
|---|---|---|---|
| Version checked | 0.10.6 + 0.2.4 | 0.10.6 + 2.1.0 (last published about 20 months ago) | 6.8.1 |
| Licence | MIT (both) | MIT + Unlicense; libmpv is LGPL/GPL, depending on the build | MIT |
| Android backend | ExoPlayer (`androidx.media3` 1.4.1) | ExoPlayer | Android `MediaPlayer` |
| Windows backend | WinRT `Windows.Media.Playback.MediaPlayer`, built with C++/WinRT; bundles no DLLs | libmpv, through `media_kit_libs_windows_audio`, which bundles the mpv DLLs (tens of MB) | Media Foundation |
| Linux | Nothing registered: no build requirement | `media_kit_libs_linux`, which needs `libmpv-dev` to build | GStreamer, which needs the GStreamer development packages to build |
| Codecs on Windows | What Windows has: WAV/PCM, MP3, AAC, FLAC | What mpv/ffmpeg has: nearly everything | What Media Foundation has |
| Stop and cleanup | `stop()` frees the decoder; `dispose()` | Same API; several players at once are untested | `stop`, `release` and `dispose`; `onPlayerComplete` does not fire on stop |
| Bytes | `StreamAudioSource`, through a localhost proxy (needs cleartext settings on Android) | The same proxy | `BytesSource` on some platforms only |
| Size added | `just_audio_windows_plugin.dll`, 187 KB in the release build; media3 on Android | libmpv on Windows, adding tens of MB | Small |
| Windows build here | Builds once its plugin is compiled as C++17 on MSVC 14.29 (see below) | Not built: adding it forced about 20 unrelated upgrades (sqflite, path_provider_android with jni and native-asset hooks), and its build downloads a 2023 libmpv archive from GitHub | Not tried |

## Decision

- Use **`just_audio` with `just_audio_windows`**. It adds no native libraries to the Windows
  release, and none to the Linux build. It uses codecs Windows already has, and both packages
  are MIT. 0.2.4 is used, not 0.2.3, for fixes that matter to stop and replay: no crash on
  closing after playback, no `completed` before the duration is known, and a source swap no
  longer aborts the load.
- **Build it as C++17 on older compilers.** 0.2.4 builds as C++20 so that it compiles under
  Visual Studio 2026. On this build machine, Flutter uses Visual Studio 2019 Build Tools
  (MSVC 14.29). There, C++20 crashes the compiler in the Windows SDK 10.0.26100 C++/WinRT headers
  (`base.h`, fatal error C1001), twice in a row, in Debug and in Release.
  `client/tool/configure_windows_runner.ps1`, which `tools/check.ps1 -Release` already runs,
  appends a rule to the generated `windows/CMakeLists.txt`. When `MSVC_VERSION` is below 1930
  (before Visual Studio 2022), it sets `CXX_STANDARD 17` on `just_audio_windows_plugin`. With
  that rule, `flutter build windows --release` succeeds. Newer compilers keep C++20.
- Always play from a **file**. A clip is played from the cache, or from a scratch file when the
  cache cannot keep it. That avoids `just_audio`'s localhost proxy and any Android cleartext
  setting.
- Keep the player behind `AudioClipPlayer` (`client/lib/services/speech/clip_player.dart`). Tests
  use a fake, and `just_audio_media_kit` or `audioplayers` can replace it without touching
  `SpeechService`, `ClipSpeechEngine` or the cache.
- Do not let any decoder see a placeholder WAV header. `validateClip` rewrites the header with
  the true lengths before a clip is cached or played. The duration comes from the byte count,
  not from the header or the decoder.

## Consequences

- No Android manifest change is needed for file playback. `audio_session` comes in with
  `just_audio`.
- Linux has no clip player. That is fine while read-aloud is hidden there (#769). Adding one
  later means adding `just_audio_media_kit` for Linux only.
- Moving the build machine to Visual Studio 2022 or later makes the C++17 rule inert. It can be
  removed once no supported toolchain needs it.
- On Windows, `setFilePath` on a file that is not audio neither completes nor fails. This was
  found by `integration_test/audio_clip_player_test.dart`. `JustAudioClipPlayer` therefore gives
  up loading after `prepareTimeout` (15 s) with a `ClipPlaybackException`. Validated clips never
  reach the player in that state, but a damaged cache file could.
- On this machine, the integration test passes on Windows (debug build): decode, completion,
  stop with no late completion, replay from the cache, playback from bytes, and failure on a file
  that is not audio. This shows the signals work, not that the audio was heard.
- If the WinRT player misbehaves in the trial (late or missing completion, stop delay, or
  failure to release a file), switch the Windows implementation to `just_audio_media_kit` and
  accept the libmpv size.
- Still manual: run `integration_test/audio_clip_player_test.dart` on an installed Windows
  release build and on an Android release build with the sound on. Listen for one full play, an
  immediate stop, and a replay. Record the result on #813.
