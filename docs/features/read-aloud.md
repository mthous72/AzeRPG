# Read aloud

Reading narration with device, cloud, self-hosted and on-device voices. Build targets, provider modes and data locations are in [platform support](../platform-support.md).

Narration can be read aloud in one of the device's own voices (#769), through `flutter_tts`.
It needs no key and costs nothing. It works offline, and the story text never leaves the device.

- **Play button.** Each finished narration has a speaker button, labelled **Read aloud**. It turns
  into a stop button, **Stop reading**, while the passage is read. Under the latest narration
  it sits beside Regenerate and Undo. The reply being streamed has none. Only one passage is
  read at a time: starting another stops the first. The button is not part of the selectable
  story text.
- **What is read.** The narration without its markup: the roleplay asterisks (#745), heading
  marks, list bullets, quote marks, links (their text is kept) and backticks
  (`client/lib/services/speech/speech_text.dart`). Dialogue quotes and parentheses are kept. The
  text is read in pieces of at most 3,500 characters, cut between sentences, because Android
  rejects a request over 4,000.
- **Stops.** Reading stops on sending a turn, Retry, Regenerate, Undo and leaving the play screen.
- **Read-aloud settings** (under **More** on the play screen) has:
  - the voice: **Device default**, or one of the device's voices in the app's language;
  - the speed: 0.75×, 1.0×, 1.25× or 1.5×;
  - **Read new replies aloud** (off by default), which reads each reply once it has finished.
    It never reads a failed, timed-out or cancelled turn, and reads nothing while a screen
    reader is on, which announces the reply itself. Turning it off stops reading;
  - **Try it**.
- **Story voices (#772).** Opened from a play screen whose story has NPCs, the settings add a
  **Story voices** section: a row for the narrator and one for each NPC, each **Automatic** or a
  voice of the provider in use, with **Try it** per row and **All automatic**. A reply is read in
  more than one voice: narration by the narrator, each NPC's quoted lines by that NPC, using the
  hidden speaker tags the story model writes (ADR-022). A line that cannot be attributed, and the
  player's own lines, are read by the narrator, and a model that does not write the tags (some
  smaller ones) gives a reply read mostly by the narrator. Voices are picked automatically, spread
  apart, and repeat when there are fewer voices than speakers; then a warning says so and points
  to the cloud voices. The player's choices (not the automatic picks) are kept per story and per
  provider in the campaign (`read_aloud_voices`), so they travel with an export or a copy
  (bundle format 13). With one voice everything is read in it. The existing **Voice** control stays
  the narrator's voice unless the Narrator row chooses another.
- **Where the settings are kept.** They are settings of this device, used by every campaign, in
  the local database's settings: `read_aloud_voice`, `read_aloud_speed` (a percent) and
  `read_aloud_auto`. A full backup (#560) carries the speed and the toggle, not the voice, since
  voices differ from one device to another.
- **Platforms:**
  - **Android:** the installed speech engine (Google's, Samsung's, ...). The manifest declares the
    `TTS_SERVICE` query, so Android 11 and later let the app find it.
  - **Windows:** the Windows speech voices. On a Windows 11 PC these are Microsoft David, Zira and
    Mark; the Narrator "Natural" voices are not offered to apps. Choosing **Device default** after
    another voice takes effect at the next start, as `flutter_tts` cannot reset the voice on
    Windows.
  - **Linux:** `flutter_tts` has no Linux support, so read-aloud is hidden.
  - On any device with no engine or no voice it is hidden too.
- **When the engine doesn't report the end.** The play screen does not wait on the engine
  alone: on Windows the end of speech is sometimes reported late or not at all. Each piece also
  ends at a safety timeout (twice its expected length at 150 words a minute, plus 5 seconds),
  and an engine error ends the passage. So the button never stays on Stop.

## Cloud voices (#770)

Narration can be read in a cloud voice from Gemini or ElevenLabs, with a key the player brings
([ADR-026](../decisions/ADR-026-cloud-text-to-speech.md)). Device voices stay the default.

- **Keys.** The Gemini voice uses the Google AI Studio key from the Providers page. ElevenLabs has
  its own line and page there (key stored as `elevenlabs`; no Test key, since **Try it** is
  the test, and no Use for stories). Keys are in secure storage, are never in exports or backups,
  and are sent only to their own provider.
- **Read-aloud settings** gain **Voice provider** (Device, Gemini, ElevenLabs) and a voice list:
  Gemini's 30 voices (default Kore) or the account's ElevenLabs voices. Choosing a provider
  without a key shows a link to the Providers page and changes nothing. The first choice shows what
  is sent and to whom (the passage text; the player's account is billed) and needs a confirmation,
  asked again if the destination changes. A saved choice that has lost its key or confirmation
  shows "Not ready" and reads with the device voice, so **Read new replies aloud** sends nothing
  until confirmed.
- **Play button.** The same button; a small spinner and "Loading voice, tap to stop" show until
  the audio begins. A failed request ends the passage, shows a message with **Use device voice**
  (in a snackbar, or under **Try it**), and reads that passage once in the device voice.
- **Cache.** Cloud clips use the cache described below (unchanged location). A replay makes no new
  request. The speed is applied by the player, so a speed change makes none either. Deleting a
  campaign deletes its clips.
- **Not in exports or backups:** the clips, the keys and the three new settings
  (`read_aloud_provider`, `read_aloud_cloud_voices`, `read_aloud_cloud_confirmed`).
- **Cost.** One request per piece (at most 3,500 characters), no retry, a 60 second limit. Gemini
  Flash TTS prices double on 2027-01-01.

## Your own speech server (#815)

Narration can be read by a speech server you run, such as Kokoro-FastAPI or Orpheus-FastAPI, or
any server that answers the OpenAI-style `POST <address>/audio/speech`. The profile is kept apart
from the story provider: its own address, key, model and voice. Plan:
[issue-815](../plans/issue-815-speech-server.md).

- **Set up.** In Read-aloud settings, choose **Speech server** and fill in:
  - **Server address**, the base address, usually ending in `/v1`. The app adds `/audio/speech`
    once. The form shows the exact address the text is sent to.
  - **Key (optional)**, saved in secure storage as its own entry (`speech-server`), sent only as
    `Authorization: Bearer` to that address. Leave it empty if the server needs none. The story
    provider's key is never sent here.
  - **Model** and **Voice**, typed by hand. **Find voices** and **Find models** can fill them in,
    but only after you save and confirm the address. They never mark the profile as working; if
    they fail, typing still works.
- **Consent.** Saving asks once which address gets the text. It asks again for another host, port,
  scheme or path. **Try it** counts as sending. The app cannot know who runs an address or whether
  it keeps the text, so it says so, also for `localhost`. Until you confirm, **Read new replies
  aloud** and **Try it** send nothing and read with the device voice (or not at all if there is
  none).
- **What is sent.** One request per sentence, in order, with `model`, `input`, `voice` and
  `response_format: "wav"`. The reply must be WAV; the bytes are checked before they are kept or
  played. Speed is applied by the player. Clips are cached like cloud clips, so a replay makes no
  request. The first request is short (a long first sentence is cut at a comma or space within 160
  characters), so audio starts sooner.
- **Buffering (#816).** While a sentence plays, the next one is requested, one clip ahead and no
  more. A sentence is never requested twice: if its clip is late, the play button shows
  **Buffering** and waits for the request already made. **Stop** cancels the request on the server
  where the server allows it (the connection is closed; a server may finish a request it already
  accepted) and drops any clip that arrives afterwards. If the next clip fails, the current one
  finishes first and nothing is retried automatically.
- **Failures.** Each of these shows a message, leaves nothing in the cache and ends the passage at
  that sentence: a bad address, HTTP 401 or 403, 404 or 405, 400, 429 or 5xx, HTTP 200 with a JSON
  error, empty or invalid audio, no connection, no answer in time. Nothing logs the key, the
  response or the story text. The message offers **Retry** (reads on from that sentence; earlier
  sentences are not read again), **Use device voice** (reads only what was left, with a device
  voice) and, by dismissing it, **Stop**.
- **Benchmark.** `flutter test test/read_aloud_benchmark_test.dart` checks a numbered fixture of
  8,000 to 10,000 tokens (estimated as characters / 4) through the service. With
  `AZERPG_BENCH_URL`, `AZERPG_BENCH_MODEL` and `AZERPG_BENCH_VOICE` set it also runs the fixture
  against a real server and prints the startup delay, longest audible gap, real-time factor,
  memory and cache growth. If the real-time factor is above 1, one clip ahead is not enough.
- **No device voice.** The settings show anyway, and the speech server can read by itself. An
  unreachable server never hides an installed device voice.
- **Not in exports or backups:** the profile (`read_aloud_speech_server`), the choice
  (`read_aloud_provider = server`), its confirmation and the key.

Addresses, by platform:

- **Windows.** The server on the same PC is `http://127.0.0.1:<port>/v1`, for example Kokoro-FastAPI
  `http://127.0.0.1:8880/v1` and Orpheus-FastAPI `http://127.0.0.1:5005/v1` (the ports and voices
  of the #812 trial: Kokoro voice `af_heart`, Orpheus voice `tara`). Bind the server to
  `127.0.0.1`, not `0.0.0.0`: neither server has a key by default. Orpheus can take over three
  minutes for its first clip and ignores `model`, `speed` and a bad voice name.
- **Android.** **Not supported yet.** `localhost` and `127.0.0.1` on a phone are the phone, not
  your PC. A server on your computer needs its LAN address, for example `http://192.168.1.20:8880/v1`,
  and the server has to listen on it. Android may refuse plain `http`; the app does not change the
  manifest, and ADR-014 found that Dart's HTTP client does not follow Android's cleartext rule, but
  that is untested with a speech server on a phone. Use `https`, and a key, for anything beyond your
  own machine. Android support is claimed only after a phone has played from a reachable,
  authenticated private address.
- **Which servers work.** Only servers that have been tried are named in the release notes, with
  their version. Others may work; none is claimed.

## On-device voice (#898)

Narration can be read by **Kokoro**, a voice that runs on the device itself, on Android and
Windows ([ADR-023](../decisions/ADR-023-on-device-kokoro.md), plan:
[issue-898](../plans/issue-898-on-device-kokoro.md)). It needs no server, key or account, and the
story text never leaves the device. Device voices stay the default.

- **Set up.** In Read-aloud settings, choose **Kokoro (on this device)** in the **Voice provider**
  list. The panel shows the size (about 148 MB to download and to keep), says that nothing else
  has to be installed, and on Android on mobile data warns that the download uses data. **Download**
  fetches the files. The choice is saved only once they are installed. **Cancel** stops a download
  and removes what it wrote. **Remove voice** (after a confirm) deletes the files and goes back to
  the device voices.
- **Voices.** 28 English voices, American then British, default `af_heart`. The voice list shows
  once the voice is installed.
- **Who can use it.** A device with at least 4 GB of memory and free space for the download plus 50
  MB. Otherwise the panel says why, and nothing is downloaded.
- **Where the files are.** `voices/kokoro-v1_0-int8/` under the app's support folder
  (`%APPDATA%\io.github.mthous72\AzeRPG` on Windows, which the uninstaller keeps; the app's files
  folder on Android). `installed.json` is written last, so a folder without it is never used, and
  every file is checked against a fixed size and SHA-256 at install. At start-up only the marker
  and the sizes are checked; a damaged install says **Install again**.
- **What is downloaded.** Six files from the sherpa-onnx maintainer's Hugging Face repository at a
  pinned commit. Only those addresses are asked for, nothing else is sent, and a file that does not
  match is deleted.
- **How it reads.** Kokoro makes the audio on this device first, then plays it, so a passage
  starts after a wait that can be about as long as the passage itself, or longer on a slower
  device. The read-aloud button shows a progress ring and "Preparing voice (2 of 5 sentences), tap
  to stop"; a tap stops at once. A reply longer than 1,000 characters is read piece by piece, each
  with its own wait. Each piece is cached, so a replay is instant. Numbers, dice (`2d6+3`), times
  and game abbreviations are spoken as words, and names the dictionary lacks get a generated
  pronunciation.
- **Leaving.** Leaving the play screen stops reading and frees the model's memory. Putting the app
  in the background pauses the work, and the 90 second stall limit does not count that time.
- **Failure.** A failed or stalled passage ends, skips nothing, caches nothing, and offers **Use
  device voice**. If the last model load never finished (the system may have ended the app for
  memory), the app says so once and goes back to the device voices; the voice stays installed.
- **Not in exports or backups:** the files, the provider choice (`kokoro`) and the voice
  (`read_aloud_kokoro_voice`).
- **Cost to everyone.** The engine's native libraries are in every build, opted in or not:
  `sherpa-onnx-c-api.dll` and `onnxruntime.dll` on Windows, and one set per ABI on Android
  (`arm64-v8a`, `armeabi-v7a`, `x86_64`).
- **Check before release.** `pwsh tools/check_kokoro_voice.ps1` downloads each file and compares its
  size and SHA-256 with the manifest.

## Returned audio clips (groundwork)

A clip player and a disk cache are in place for voices that return audio rather than speaking
on the device (#813, [ADR-020](../decisions/ADR-020-audio-clip-player.md)). Cloud voices (#770,
above) and the speech server (#815, above) make clips. Device voices are unchanged.

- **Player:** `just_audio`, using ExoPlayer on Android and the Windows media player through
  `just_audio_windows` (`client/lib/services/speech/clip_player.dart`). Clips are always played
  from a file. Linux has no clip player.
- **Checks:** a returned WAV is checked before it is kept or played. Empty data, data cut short,
  data that is not audio, and encodings other than PCM or float are rejected. A WAV with
  placeholder lengths in its header, as Kokoro-FastAPI streams it, is accepted. Its header is
  rewritten with the true lengths, and its duration comes from the byte count. A clip that fails
  ends the passage; no text is skipped.
- **Cache:** `speech_clips` in the app's cache folder. That is `%LOCALAPPDATA%\<company>\<app>`
  on Windows and the app's cache directory on Android, which Android may clear.
  - Each clip is kept by an opaque key built from the campaign, the spoken text, the speech
    profile and its revision, the model, the voice, the synthesis settings and the format. The
    key holds no API key and no volume.
  - The cache holds at most 200 MB. The least recently used clips go first.
  - A clip is written to a temporary file and moved into place only if nothing removed it
    meanwhile.
  - Deleting a campaign deletes its clips.
- **Not in exports or backups:** the cache is not in the database, so campaign exports, full
  backups and Android auto backup never include it.
- **Timing:** while a clip is being prepared it has its own limit (2 minutes), and running out
  fails the passage. The safety timeout starts only when the audio does: one and a half times the
  clip's length, plus 5 seconds.

## On Get started (#1166)

**Hear your story better** is an optional item on the Get started page. It offers **This device's voice**
(no download) and **A more natural voice** (the on-device Kokoro voice, with the same download,
progress, Cancel and Remove as the read-aloud settings), a **Try it** that reads a bundled line
only when pressed, the **Read new replies aloud** switch, and **More voices**, which opens the
read-aloud settings. The choices are the same settings as on the play screen. A download goes on
after the page is left, and the natural voice is chosen when it finishes unless the player chose
another voice meanwhile. A device that cannot run the natural voice is not offered it; with no
voice at all the item is not shown.

