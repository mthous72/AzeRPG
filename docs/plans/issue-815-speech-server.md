# Issue #815: read aloud through a player-configured speech server

The player can point read-aloud at their own OpenAI-style speech server (Kokoro-FastAPI,
Orpheus-FastAPI, or another that answers `POST /v1/audio/speech`) and hear a finished reply in its
voice. The server is set up apart from the story provider and its key. Device voices stay the
default.

This is the first feature that sends narration to an address the app cannot vouch for. It follows
the privacy rules of #770 and adds no paid provider.

Builds on, and does not change:

- #813 (`ClipSpeechEngine`, `ClipCache`, `AudioClipPlayer`, `validateClip`).
- #770 (the `SpeechService` provider path, the consent pattern, `Use device voice`).
- #812 research (`docs/research/issue-812-self-hosted-speech.md`, the eight code changes).

## Decisions (made without asking; change them in review)

1. **One profile per device**, not a list. The issue says "a speech-only profile". A list with
   several named servers is not needed to switch between Orpheus and Kokoro: editing URL, model and
   voice is the switch. Deferred: multiple saved profiles.
2. **The server is a fourth choice next to Device, Gemini and ElevenLabs**, not part of the
   `CloudVoiceProvider` enum, which holds fixed origins and prices. It is stored as
   `read_aloud_provider = server`, and the profile as `read_aloud_speech_server`
   (`{name, baseUrl, model, voice}`). Neither goes into backups or exports (the backup test lists
   both).
3. **The key is its own secure storage entry**, provider ID `speech-server`
   (`provider_api_key_speech-server`). It is read per request, sent only as
   `Authorization: Bearer`, and only to the profile's own address. The story provider's keys are
   never read by this code; a test shows the OpenRouter key is not read or sent. Redirects are not
   followed, so a key cannot be handed to another host.
4. **Consent is per resolved endpoint.** A destination is `server@<base>/audio/speech`. Another
   host, port, scheme or path asks again; a rename, or another model or voice, does not. It is
   stored with the cloud confirmations (`read_aloud_cloud_confirmed`) under a `server@` prefix, so
   a cloud confirmation can never confirm a server. The confirmation names the full address and
   says the app cannot tell who runs it or whether it keeps the text, also for `localhost`. Plain
   `http` to another machine gets an extra warning. **Previews count**: Try it sends only after
   confirmation, and an unconfirmed server is never asked.
5. **Discovery (`/audio/voices`, `/models`) is optional**, runs only for the saved, confirmed
   address (the key is sent there), only fills the text fields, and never marks a profile as
   tested. Model and voice are always typed by hand. Kokoro (objects with `id`) and Orpheus
   (strings) voice lists both parse.
6. **Auto-read guard.** `SpeechService` uses the server only when it is chosen, complete (valid
   address, model, voice) and confirmed (`SpeechServerAccess.canUse`). Otherwise the passage is
   read by the device voice, as an unconfirmed cloud provider already is, or not at all when no
   device voice exists. Nothing is sent. Decided: "device voice" rather than "off" for the
   unconfirmed case, to match #770.
7. **Sentence-sized requests.** For the server, a reply is cut with `speechSentences` (one
   sentence per piece, a sentence over 500 characters cut at a space) instead of `speechChunks`
   (3,500). Pieces are played in order by the existing `ClipSpeechEngine` and `SpeechService`
   loop, one request at a time. A gap between clips is expected (prefetch is #816). A repeated
   sentence in a reply hits the cache. The `ClipSpeechEngine` passage manifest is unchanged.
8. **Request shape.** `{model, input, voice, response_format: "wav"}`; `speed` is not sent
   (Orpheus ignores it). The player applies speed, so the clip does not depend on it
   (`playerSpeed: true`). The bytes are validated: empty, JSON-looking (HTTP 200 with an error
   body), header-only and not-WAV data are each a distinct failure, before `validateClip` in the
   engine and before the cache.
9. **Timeouts.** 4 minutes per HTTP request and 5 minutes for the preparation timer
   (`serverPrepareTimeout`), because Orpheus took 218 s for its first request (#812). The device
   and cloud timeouts are unchanged. Discovery has 20 seconds.
10. **No device voice needed.** `SpeechService.play` no longer returns early when the device has no
    voice if the server is usable. The play screen shows the Read-aloud settings whenever speech
    is supported (not only when a device voice exists), and shows play buttons when
    `SpeechService.canRead` (device voice or usable server). The dialog says so when no device
    voice is installed, and disables Try it when nothing can read. An unreachable server never
    hides the device voice: the voice list and `Use device voice` stay for a failed passage.
11. **Logging.** Failures log the problem name and HTTP status only. Never the address, the key,
    the response body, or the story text. User messages carry no address or body.
12. **Cancel.** Dropping the connection stops Kokoro but not Orpheus (#812). Nothing in the app can
    change that, so the plan makes no claim; #816 should avoid starting work it will drop.

## Steps

1. `speech_server_profile.dart`: `SpeechServerAddress.parse` (http/https, host, no userinfo, no
   query or fragment, trailing `/` and `/audio/speech` dropped), `speechUri`, `voicesUri`,
   `modelsUri`, loopback and plain-http-remote checks; `SpeechServerProfile` (JSON, destination).
2. `speech_server_errors.dart`: `SpeechServerProblem`, `SpeechServerException` (a `SpeechFailure`),
   status mapping, `sendSpeechServerRequest`.
3. `speech_server_clip_source.dart`: the `ClipSource` and discovery.
4. `speech_server_access.dart`: `canUse`, the key.
5. `ReadAloudSettingsStore`: `serverSelected`, `speechServer`, `isServerConfirmed`, `serverReady`,
   `selectServer`, `saveSpeechServer`, `confirmServer`.
6. `speech_text.dart`: `speechSentences`.
7. `SpeechService`: server engine choice, guard, sentences, longer timeout, `canRead`.
8. `AppServices`: build the source, the engine, the access; dispose the engine.
9. UI: **Speech server** segment, `SpeechServerForm`, `showSpeechServerConfirm`; the dialog and
   `ConversationPage` changes for no device voice.
10. Docs: `docs/platform-support.md` (Speech server section, Windows and Android).

## Error handling

| Case | Problem | Message (summary) | Cache |
|---|---|---|---|
| Bad or missing address, scheme, userinfo | `badUrl` (form refuses to save; the source refuses to send) | Address not valid | none |
| Not confirmed, no profile | `notConfirmed` | Confirm it first | none |
| No model or voice | `incomplete` | Enter address, model, voice | none |
| 401, 403 | `unauthorized` | Server refused the key, or needs one | none |
| 404, 405, other 3xx | `notFound` / `rejected` | No speech endpoint at this address; usually `/v1` | none |
| 400, 422 | `rejected` | Did not accept the request; check model and voice | none |
| 429 | `rateLimited` | Limit reached | none |
| 5xx | `unavailable` | Server unavailable | none |
| HTTP 200, JSON body | `errorBody` | Answered with an error instead of audio | none |
| HTTP 200, empty or header-only | `emptyAudio` | No audio; may be stopped or loading | none |
| HTTP 200, not WAV or cut short | `invalidAudio` | Audio the app cannot play; must send WAV | none |
| No connection | `unreachable` | Could not reach the server | none |
| No answer in time | `timedOut` | Took too long | none |

A failed sentence ends the passage; the next sentence is not sent and nothing is skipped
(unchanged `SpeechService` behaviour). With a device voice, the message offers **Use device voice**.

## Tests, by acceptance criterion

| Criterion | Evidence |
|---|---|
| Saved profile works with no key; a key profile reads only its own key; story key never sent | `speech_server_source_test` (no header with no key; bearer only in the header, not URL or body or log), `speech_server_service_test` "the key" group (separate entry; OpenRouter key never read or sent), `speech_server_ui_test` (key saved to its own entry; story key unchanged) |
| Failed discovery leaves manual entry usable | `speech_server_ui_test` "a failed request leaves manual entry usable" (types a voice and saves); `speech_server_source_test` discovery group |
| Successful preview plays audibly; story provider and model unchanged | `speech_server_ui_test` "sends the fixed phrase, and the clip plays" (request, decode, `play`), "leaves the story provider alone". Audible playback itself: manual |
| Reply plays in order, every sentence once | `speech_server_service_test` "plays each sentence once, in order, one request each", "never sent as one big request", cache replay; `speech_server_play_test` |
| Bad URL, 401/403, 404/405, 200 JSON, empty or invalid audio, unreachable: clear message, no cache entry, no secrets or text in logs | `speech_server_source_test` failures table (each case through a real `ClipSpeechEngine` and `ClipCache`; logs checked for key, story text, body, address); `speech_server_ui_test` messages on screen |
| Unconfirmed network profile: Read new replies aloud sends nothing | `speech_server_service_test` "the auto-read guard" (unconfirmed, changed address, incomplete profile, no device voice), `speech_server_play_test` (through the play screen) |
| Tested against Orpheus-FastAPI and Kokoro-FastAPI by changing only the profile | **Not done here.** Manual, see below |

Also: settings and play buttons with no device voice (`speech_server_ui_test`,
`speech_server_play_test`); backups exclude the new keys (`full_backup_test`); URL building with
and without `/v1` (`speech_server_source_test`).

## Outstanding manual verification

No server was run by the agent that wrote this. Orpheus-FastAPI and Kokoro-FastAPI are **not
claimed as tested.** To do, on a Windows release build:

- Kokoro-FastAPI at `http://127.0.0.1:8880/v1`, model `kokoro`, voice `af_heart`: Try it is heard;
  a reply plays sentence by sentence; a wrong voice shows the "did not accept" message.
- Orpheus-FastAPI at `http://127.0.0.1:5005/v1`, any model, voice `tara`: the cold first clip
  (about 218 s) does not hit a timeout; a stopped LM Studio shows "no audio"; a bad voice falls
  back silently on the server (the app cannot detect it).
- Switch between them by editing only address, model and voice. Then name each server with its
  version in the release notes.
- An Android phone: not tried. Plain `http` to a LAN address, and an authenticated private
  address, remain to be played on a real phone before any Android claim.

## Deferred

- Several saved profiles; a profile list.
- Prefetch of the next sentence, recovery, long-reply tuning (#816).
- Voices per character (#772); paid cloud providers are #770 (done).
- Checking a voice name against the server's list before asking (Orpheus falls back silently).
- Hiding the speed control for servers that ignore speed (the player applies speed, so it works).
