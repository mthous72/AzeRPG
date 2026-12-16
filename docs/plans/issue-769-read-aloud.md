# Issue #769: read narration aloud with the device's voices

A play button on each finished narration reads it in a device voice (`flutter_tts`), and an
optional **Read new replies aloud** toggle reads each reply once it has finished streaming.
Android and Windows; hidden on Linux. Trial results are in the issue's comment of 2026-12-16.

## Decisions

- **Narration only.** The button is on narrations, not on the player's actions, checks or
  warnings. The streaming passage has none.
- **Cleanup:** `speechText` = `roleplayPlainText` (drops `*`/`**`) plus markdown stripping
  (heading `#`s, list bullets and numbers, `>` quotes, `[text](url)` → text, backticks, rules
  such as `---`, `_`/`__` emphasis). Parentheses in **narration** are kept: they are prose. The
  `(note)` convention (#745) is the player's, and player actions aren't read. Dialogue quotes are
  kept.
- **Chunking:** `speechChunks(text, max: 3500)` splits at sentence ends (`.`, `!`, `?`, `…`,
  optionally followed by closing quotes or brackets, then whitespace) and paragraph breaks. It
  skips common abbreviations (Mr., Mrs., Ms., Dr., St., vs., e.g., i.e., etc.) and packs sentences
  into chunks no longer than `max`. A single sentence over `max` is cut at the last space before
  `max`. Used on every platform, so Windows and Android behave the same.
- **State does not depend on `speak` completing** (the trial saw Windows complete late or never,
  and Android never completes after an error). `SpeechService` plays one chunk at a time and
  moves on when the first of these happens:
  - the engine's completion handler,
  - its error handler (which ends the passage),
  - a safety timeout of `estimatedDuration(chunk, speed) * 2 + 5 s`, where the estimate assumes
    150 words a minute × speed.
  A generation counter discards late callbacks from a stopped passage. Stop always resets state
  at once.
- **Speed** is shown as a multiplier with steps 0.75×, 1.0×, 1.25× and 1.5× (default 1.0×),
  the same on both platforms (Windows tops out at 1.5×). Mapping to `setSpeechRate`:
  - Android: `m / 2`
  - Windows: `m − 0.5`
  Both were verified in the trial: 0.5 is normal speed on each.
- **Voice:** "Device default" (null), or a voice from the engine's list. Voices are sorted with
  the app locale's language first, then by locale and name. The voice is saved as
  `{name, locale}`. If a saved voice is no longer offered, the device default is used.
- **Settings** live in one `ReadAloudSettingsStore` (a `ChangeNotifier`, like
  `ThemeChoiceStore`), under three keys: `read_aloud_voice`, `read_aloud_speed` and
  `read_aloud_auto`. Speed and the toggle go into full backups (`CampaignBundle.backupSettings`
  plus `readsSetting`). The voice does not: voice names are specific to each device.
- **Where the settings are:** a **Read aloud** play action (`Icons.record_voice_over_outlined`)
  in the More menu opens a dialog with:
  - a voice dropdown,
  - a speed segmented button,
  - the **Read new replies aloud** switch,
  - a **Try it** button that reads one sample line.
  The action is left out when read-aloud is unavailable.
- **Availability:** `SpeechService.available` is true only on Android or Windows, when the engine
  initialises and reports at least one voice. It is checked once, lazily, on first use of the
  play screen. When it is false, the button and the action are hidden. Errors are caught and
  logged, never thrown into the UI.
- **Passage identity:** messages have no ID, so a passage is keyed by its list index plus its
  text (`'$index:${text.hashCode}'`). Undo, Regenerate and Send stop playback anyway.
- **Stops:** `ConversationPage._send`, `_undo`, `_regenerate`, `dispose`, and any change of turn
  status to `connecting` (which also covers Retry) call `speech.stop()`. Starting another passage
  stops the current one. Turning the toggle off stops whatever is playing.
- **Auto-read** hooks into `_PlayMessageListState`'s existing `TurnStatus.completed` branch (the
  #538 announcement), which already requires a new narration and skips failed, timed-out and
  cancelled turns. It does nothing when `MediaQuery.accessibleNavigationOf(context)` is true.
- **Button placement:** a compact icon button (`Icons.volume_up_outlined`, or `Icons.stop` while
  playing) under each finished narration, inside `SelectionContainer.disabled`. Its tooltip is
  "Read aloud" or "Stop reading". Under the latest narration it shares the row with Regenerate
  and Undo.
- **Windows build:** `tools/check.ps1` fails early, with a clear message, when a Windows build is
  requested and `nuget` is not on PATH. `docs/platform-support.md` notes NuGet.

## Change

### 1. Text: `client/lib/services/speech/speech_text.dart`
- `String speechText(String narration)`: the cleanup above.
- `List<String> speechChunks(String text, {int max = 3500})`.

### 2. Engine: `client/lib/services/speech/speech_engine.dart`
- `abstract interface class SpeechEngine` with:
  - `Future<bool> init()`
  - `Future<List<SpeechVoice>> voices()`
  - `Future<void> setVoice(SpeechVoice?)`
  - `Future<void> setRate(double multiplier)` (mapped per platform inside)
  - `Future<void> speak(String chunk)` (returns once the request is queued)
  - `Future<void> stop()`
  - `set onDone(void Function()?)` and `set onError(void Function(String)?)`
- `typedef SpeechVoice = ({String name, String locale})`.
- `FlutterTtsEngine implements SpeechEngine` uses `awaitSpeakCompletion(false)` and wires the
  completion, cancel and error handlers.
- `bool get speechPlatformSupported` is true for `Platform.isAndroid || Platform.isWindows`, and
  false on the web.

### 3. Service: `client/lib/services/speech/speech_service.dart`
- `class SpeechService extends ChangeNotifier` with:
  - `bool available`, `String? playingKey`
  - `Future<void> ensureReady()`
  - `Future<void> play(String key, String narration)`
  - `Future<void> stop()`
  - `Future<void> preview(String sample)`
- Takes an engine, a settings store, a clock/timer factory for the timeout (fake-able), and the
  platform flag.
- Applies the voice and speed before each passage.

### 4. Settings: `client/lib/services/settings/read_aloud_settings_store.dart`
- Speed steps and the default, plus load/reload/set for the voice, speed and toggle. It never
  throws on a bad stored value.
- `CampaignBundle`: add the speed and toggle keys to `backupSettings` and `readsSetting`.
- `AppServices`: `readAloud` (the store) and `speech` (the service, `null` when the platform is
  unsupported). The store is loaded at startup like the theme, reloaded after a backup restore,
  and disposed.

### 5. Wiring
- `PlayServices` and `ConversationPage` gain `speech` and `readAloud`, documented and passed
  through as `textSize` is.
- `PlayMessageList` gains the same two.
- Stops are added in `ConversationPage` as listed under Decisions.

### 6. UI
- `client/lib/screens/widgets/play/read_aloud.dart`:
  - `ReadAloudButton(passageKey, text)`, a `ListenableBuilder` on the service.
  - `ReadAloudDialog`.
- In `message_list.dart`, finished narrations get the button. `TurnActions` takes an optional
  leading widget. Auto-read goes in the completed branch.
- In `conversation_page.dart`, add the **Read aloud** play action.

### 7. Platform
- `client/android/app/src/main/AndroidManifest.xml`: add the `TTS_SERVICE` intent to `<queries>`.
- `client/pubspec.yaml`: `flutter_tts: ^4.2.5`.
- `tools/check.ps1`: the `nuget` preflight for Windows builds.
- `docs/platform-support.md`: read-aloud per platform (Linux hidden), NuGet for Windows builds,
  voice notes, and that story text stays on the device.

## Tests (each acceptance criterion)

| Criterion | Test |
|-----------|------|
| Play button reads, becomes stop; none on streaming | Widget, `read_aloud_test.dart`: fake engine, tap, stop icon shown, tap stops; streaming partial has no button |
| Starting another passage stops the current one | Unit (service) and widget |
| No markdown, asterisks, brackets | Unit, `speech_text_test.dart`: markdown cases, `*action*`, `**bold**`, quotes kept |
| Long passage read in full, in order | Unit: `speechChunks` limits, abbreviations, ellipses, quotes, last fragment; service plays chunks in order on fake `onDone` |
| Completion missing or late doesn't stick | Unit: fake engine that never calls `onDone`; the timeout advances; late `onDone` after stop is ignored |
| Engine error ends the passage | Unit: `onError` resets `playingKey` |
| Auto-read once, never for failed, timed-out or cancelled turns; off by default | Widget: drive the controller through completed, failed and cancelled with the toggle on and off |
| Toggle off mid-read stops | Unit or widget |
| Screen reader on → no auto-read | Widget with `MediaQueryData(accessibleNavigation: true)` |
| Stops on leaving, Undo, Regenerate, Send | Widget, `conversation_page_test.dart` |
| Settings persist and apply to the next passage; speed mapping | Unit: store round-trip and bad values; engine rate mapping per platform; service applies voice and rate |
| No engine or voice → hidden, no crash | Unit: `init` false or no voices → `available` false; widget: no button or action |
| Button not in selected text | Widget: the button sits under `SelectionContainer.disabled` |
| Backup carries speed and toggle, not voice | `full_backup_test.dart` |
| Android manifest entry | `android_release_config_test.dart`: `TTS_SERVICE` query present |

Local gate: `pwsh tools/check.ps1` (format, analyze, tests).
Windows release build: `pwsh tools/check.ps1 -Release`, or `flutter build windows` at least.

## Manual verification (user)

- [ ] Android phone (Android 11 or later): play, stop, switch passages, a long passage, voice and
      speed changes, auto-read on and off, TalkBack on → no auto-read.
- [ ] Windows: the same, and the button never stays stuck on stop.

## Decisions Made Autonomously

1. **Research and plan written in the main session**, not by subagents. The issue review and the
   trial had just been done here, with the code read. Revisit: no effect on the result.
2. **Narration parentheses kept.** Revisit if models put stage directions in parentheses that
   sound wrong.
3. **Speed steps 0.75–1.5×, same on both platforms**, so a backup restores the same speed
   anywhere. Revisit to add 2× on Android.
4. **Voice not in backups** (device-specific). Speed and toggle are. Revisit if players restore
   to the same device and expect the voice back.
5. **Safety timeout of twice the estimated duration plus 5 s.** It's generous, so slow voices
   aren't cut off. Revisit if Windows passages end early.
6. **Settings under a Read aloud play action**, not under Tools on the home screen. Read-aloud is
   used while playing and needs a Try it button. Revisit to also add it under Tools.
7. **Turning the toggle off stops whatever is playing**, even a passage started by hand. Simpler,
   and the player can press play again.
8. **Passage keyed by index plus text hash** (messages have no ID). Revisit if messages get IDs.
9. **`check.ps1` preflight for nuget**, because the Windows build fails late and confusingly
   without it.
