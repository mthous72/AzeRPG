# Issue #770: cloud voices for read-aloud (Gemini TTS and ElevenLabs)

The player can read narration in a cloud voice, with a key they bring, instead of the device's
voices. The play button and the Read-aloud settings stay where they are. The hold is lifted
(2026-12-17): the user has a little credit on both Gemini and ElevenLabs, so **both** are in
scope. OpenAI is out: its TTS models (`tts-1`, `tts-1-hd`, `gpt-4o-mini-tts`) shut down
2027-01-06 and the replacement is Realtime-only. Self-hosted servers are #815, per-character
voices #772.

This plan replaces an older draft written before #813. #813 (merged: ADR-020) already gives the
player (`AudioClipPlayer`, `JustAudioClipPlayer`), the validated-WAV cache (`ClipCache`,
`ClipKey`), `ClipSpeechEngine` (a `PreparingSpeechEngine` that takes a `ClipSource`), and the
purge of a deleted campaign's clips (`CampaignDeleter`). **Nothing is wired to the play screen
yet**: `AppServices.speech` still builds `SpeechService(engine: FlutterTtsEngine(), ...)`, and
`PlayMessageList` calls `speech.play(passageKey, text)` with no `campaignId`. This issue adds
two `ClipSource`s, the key and provider settings, the privacy confirmation, and the wiring.

## API facts (re-checked 2026-12-17 against the official docs)

**Gemini TTS** (aistudio.google.com/docs/speech-generation; the old `ai.google.dev` URLs now
redirect 301):
- `POST https://generativelanguage.googleapis.com/v1beta/interactions`. Headers
  `x-goog-api-key: <key>` and `Content-Type: application/json`. The SDKs default to `v1`, which
  returns 404 for TTS models: send `v1beta` ourselves.
- Body: `{"model": "gemini-3.8-flash-tts", "input": [{"type": "user_input", "content":
  [{"type": "text", "text": "<piece>"}]}], "response_format": {"type": "audio"},
  "generation_config": {"speech_config": [{"voice": "Kore"}]}}`.
- Response: JSON with `steps`; the audio is the item with `"type": "audio"` in
  `steps[].content[]`, base64 in `data` (take the last such item). The unary default is
  `audio/wav`, RIFF header, 24 kHz mono 16-bit PCM. (Streaming gives headerless `audio/l16`; we
  do not stream.)
- Models: `gemini-3.8-flash-tts` (chosen) and `gemini-3.8-flash-lite-tts`. 30 prebuilt voices
  (Zephyr, Puck, Charon, Kore, Fenrir, Leda, Orus, Aoede, Callirrhoe, Autonoe, Enceladus,
  Iapetus, Umbriel, Algieba, Despina, Erinome, Algenib, Rasalgethi, Laomedeia, Achernar,
  Alnilam, Schedar, Gacrux, Pulcherrima, Achird, Zubenelgenubi, Vindemiatrix, Sadachbia,
  Sadaltager, Sulafat). No speed parameter. The docs state no input limit.
- Price per 1M tokens (paid): Flash TTS $0.50 text in, $9.00 audio out; Flash-Lite $0.50 /
  $6.00. **Both double on 2027-01-01** ($1.00 / $18.00 and $1.00 / $12.00). A free tier exists
  for these models.
- Data use (aistudio.google.com/docs/terms): for unpaid services "Google uses the content you
  submit to the Services and any generated responses to provide, improve, and develop" its
  products, "human reviewers may read, annotate, and process your API input and output", and "Do
  not submit sensitive, confidential, or personal information to the Unpaid Services". Paid
  services: not used to improve products (logged briefly for abuse and legal reasons). The key
  alone does not say which tier a request is billed under, so the note says "if your key is on
  the free tier".
- Not documented, so checked in the manual step: the exact error body for a bad key (Google
  usually answers 400 `API key not valid`, not 401) and for exhausted quota (429
  `RESOURCE_EXHAUSTED`).

**ElevenLabs** (elevenlabs.io/docs):
- `POST https://api.elevenlabs.io/v1/text-to-speech/{voice_id}?output_format=wav_24000`. Headers
  `xi-api-key: <key>` and `Content-Type: application/json`. Body `{"text": "<piece>",
  "model_id": "eleven_flash_v2_5"}` (optional `voice_settings`: `stability` 0.5,
  `similarity_boost` 0.75, `speed` 1). The response body is the audio file. The default
  `enable_logging=true` keeps the generation in the account's history (zero retention is
  Enterprise only).
- `wav_24000` is a documented `output_format`; only `wav_44100`, `pcm_44100` and
  `mp3_44100_192` are tier-gated. Using it means **no MP3 validator is needed**: the existing
  WAV validator and cache serve both providers.
- Models: `eleven_flash_v2_5` 40,000 characters per request, 32 languages (chosen);
  `eleven_multilingual_v2` 10,000; `eleven_v3` 5,000. The 3,500-character pieces from
  `speechChunks` fit all of them.
- Price: $40 per 1M characters (Flash/Turbo), $80 (Multilingual v2, v3). Free plan: 20,000
  characters of Turbo-class models (10,000 for v3 and Multilingual v2).
- Voices: `GET https://api.elevenlabs.io/v2/voices?page_size=100` (pages by `next_page_token`
  and `has_more`; each voice has `voice_id`, `name`, `category`, `labels`). The docs now show
  v2; use it. A restricted key may lack the Voices (read) permission.
- Errors (elevenlabs.io/docs/eleven-api/resources/errors): 401 `invalid_api_key` and related;
  402 `insufficient_credits`; 429 `rate_limit_exceeded`, `concurrent_limit_exceeded`,
  `system_busy`, `daily_generation_limit_reached`; 404 `voice_not_found`; 422 validation.
- Not found in the docs: a data-use statement for the free plan. The note links to
  ElevenLabs' privacy policy instead of claiming anything.

## Scope

Included:
- `CloudVoiceProvider` (Gemini, ElevenLabs): constants for key ID, name, origin, model, note.
- Key entry: the Gemini voice reuses the saved `google-ai-studio` key (that card is already on
  the Providers page). ElevenLabs gets a "Voice providers" card on the Providers page, with the
  key stored under ID `elevenlabs` in `SecureKeyStore`.
- Settings: **Voice provider** (Device, Gemini, ElevenLabs), a cloud voice per provider, and
  the privacy confirmation per provider and destination.
- `GeminiClipSource` and `ElevenLabsClipSource` (`ClipSource`s) using `package:http`.
- `SpeechService` choosing the device engine or a cloud `ClipSpeechEngine` per passage, a
  loading state, a failure record, and **Use device voice** for the failed passage.
- Wiring: `campaignId` from the play screen, `AppServices`, ADR-021, docs.

Excluded: per-character voices (#772), self-hosted servers (#815), OpenAI, streaming audio,
SSML or style controls, prefetching the next piece, MP3, usage or cost metering.

## Phases (build in this order; each ends with `pwsh tools/check.ps1`)

### Phase 1: key entry (can be built and shipped to a Windows build before any synthesis)

No call to a voice provider and no change to speech. The user can then enter both keys in a
Windows build, and the orchestrator reads them from secure storage for the real-key tests.

- `client/lib/services/speech/cloud_voice_provider.dart` (new): `enum CloudVoiceProvider
  { gemini, elevenlabs }` with `id` (`gemini`, `elevenlabs`; stored in settings),
  `displayName`, `keyProviderId` (`google-ai-studio`, `elevenlabs`; both pass
  `SecureKeyStore.checkProviderId`), `origin` (`https://generativelanguage.googleapis.com`,
  `https://api.elevenlabs.io`), `model`, `keysUrl` (aistudio.google.com/apikey,
  elevenlabs.io/app/settings/api-keys), `maxChars` and the privacy text. `destination` =
  `'$id@$origin'`, the unit a confirmation is stored against.
- `client/lib/services/providers_controller.dart`: add `voiceProviderIds = ['elevenlabs']` to
  the `providersWithKeys` list in `load()`; `providerNameOf('elevenlabs')` returns
  "ElevenLabs"; `saveKeyFor` skips `_chooseIfNoneReady` for a voice provider ID, so an
  ElevenLabs key can never become the story provider.
- `client/lib/screens/widgets/voice_provider_widgets.dart` (new): `VoiceProvidersSection`
  ("Voice providers" heading, a note "Your own account; you pay it for what you read aloud"),
  and one ElevenLabs tile with **Get a key** and **Website**, built like `PaidProviderTile` on
  `ProviderKeyControls`. `ProvidersPage` shows it after the paid group (hidden by **No card
  needed** and **Always free**, filtered by **Has a key** like the paid group).
- `provider_key_controls.dart`: `onTest` becomes nullable (hides **Test key**) and a
  `showUseForStories` flag (default true) hides **Use for stories** for ElevenLabs. There is no
  Test key for ElevenLabs (Decision 3); **Try it** is the real test.
- `client/lib/services/diagnostic_logger.dart`: add `sk_[A-Za-z0-9]{20,}` (the ElevenLabs key
  prefix) to the key patterns. The `x-goog-api-key` and `xi-api-key` headers are already masked
  by the named-credential pattern (`api-key` followed by `:`); tests prove both.
- Gemini key: the existing Google AI Studio card, unchanged.
- `docs/decisions/ADR-021-cloud-text-to-speech.md` (new; see "ADR" below).

### Phase 2: Voice provider settings and privacy confirmation (no network)

- `read_aloud_settings_store.dart`: new global keys `providerKey = 'read_aloud_provider'`
  (`device`/`gemini`/`elevenlabs`; anything else reads as device), `cloudVoicesKey =
  'read_aloud_cloud_voices'` (`{providerId: voiceId}`) and `cloudConfirmedKey =
  'read_aloud_cloud_confirmed'` (list of destination strings). Getters `provider`,
  `cloudVoice(p)`, `isConfirmed(p)`; setters `setProvider`, `setCloudVoice`, `confirm(p)`. The
  same `_setByPlayer` and `reload()` handling as the existing three keys. **None of the three is
  added to `CampaignBundle.backupSettings`**: keys are not backed up, and a restore must not
  start sending text to a provider on a device with no key or no confirmation.
- `client/lib/services/speech/cloud_voice_access.dart` (new): `CloudVoiceAccess(SecureKeyStore,
  ReadAloudSettingsStore)` with `Future<bool> hasKey(p)` (non-blank, through
  `providersWithKeys([p.keyProviderId])`; the key is not read into a field) and
  `Future<bool> canUse(p)` = key present and destination confirmed. This is the single check
  the dialog, the service and the sources use.
- `read_aloud.dart` (`ReadAloudDialog`): a **Voice provider** control (`SegmentedButton`, key
  `read-aloud-provider`: Device / Gemini / ElevenLabs). Rules:
  - Device is the default and always selectable.
  - Choosing a cloud provider without a key does not change the setting. An inline note "Add
    your Gemini key on the Providers page" with a **Providers** button
    (`read-aloud-open-providers`) appears. The dialog takes `onOpenProviders` (the play screen
    passes its existing `_openProviders`, `Navigator.pushNamed('/providers')`) and re-checks keys
    when it returns.
  - With a key but no confirmation for this destination: `showCloudVoiceConfirm` (keys
    `cloud-privacy-use` and `cloud-privacy-cancel`) states what is sent, where, who is billed,
    the Gemini free-tier sentence (Gemini only), the history sentence (ElevenLabs only), and a
    link to the provider's terms. Only **Use <provider>** calls `confirm(p)` then
    `setProvider(p)`. Cancel changes nothing. Previews are covered because **Try it** is
    available only for a confirmed provider, and the sources re-check (Phase 3).
  - A saved cloud choice that has lost its key or confirmation (key removed, restored database,
    changed `origin`) shows "Not ready: add the key / choose it again to confirm", and the
    service reads with the device voice (Phase 4).
  - The static line "Narration is read by your device's voices. The story text stays on this
    device." becomes provider-aware, and says "sent to <provider>" for a cloud provider.
  - The voice dropdown shows device voices for Device; the 30 prebuilt names for Gemini
    (default Kore); the account's voices for ElevenLabs (Phase 3 provides the list).

### Phase 3: request building (two `ClipSource`s, fake HTTP in tests)

- `client/lib/services/speech/cloud_voice_errors.dart` (new): `enum CloudVoiceProblem
  { badKey, noCredit, rateLimited, offline, timedOut, notConfirmed, noVoice, rejected }` and
  `class CloudVoiceException implements Exception, SpeechFailure` with a `userMessage`.
  `SpeechFailure` is a new one-getter interface in `speech_engine.dart`. Messages never contain
  the response body, the URL or the key.
- `client/lib/services/speech/gemini_clip_source.dart`: `GeminiClipSource(http.Client client,
  Future<String?> Function() readKey, Future<bool> Function() canUse)`. `profile =
  ClipProfile(id: 'gemini', revision: 1, model: 'gemini-3.8-flash-tts', voice: 'Kore',
  settings: {'destination': origin}, playerSpeed: true)`. `synthesize` builds the request
  above. It reads the key with `readKey()` at call time and sends it only in `x-goog-api-key`,
  only to `origin`. It decodes the `steps[].content[]` audio `data` from base64. If the bytes do
  not start with `RIFF`, they are wrapped in a 44-byte 24 kHz mono 16-bit header (a new
  `wavFromPcm16` in `wav_clip.dart`); `validateClip` then rewrites and checks them like any
  clip. No audio item is `CloudVoiceProblem.rejected`.
- `client/lib/services/speech/elevenlabs_clip_source.dart`: the same shape. `profile =
  ClipProfile(id: 'elevenlabs', revision: 1, model: 'eleven_flash_v2_5', voice: '',
  settings: {'destination': origin, 'output': 'wav_24000'}, playerSpeed: true)`. An empty voice
  throws `noVoice` ("Choose a voice in Read-aloud settings") before any request. `voices()`
  returns the account's voices (v2, at most 3 pages of 100) as `SpeechVoice(name: voice_id,
  locale: name)`; it sends no story text but still requires `canUse()`, because the key goes to
  the destination.
- Error mapping (one function, provider name filled in): 401 and 403 -> `badKey`; Gemini 400
  whose message says the key is not valid -> `badKey`; 402 -> `noCredit`; 429 ->
  `rateLimited` (both providers; this covers ElevenLabs `daily_generation_limit_reached` and
  Gemini quota); an `http.ClientException` -> `offline`; a 60 s `sendWithTimeout`
  (`json_http.dart`, existing) -> `timedOut`; 5xx -> "<Provider> is unavailable";
  any other status -> `rejected`. `canUse()` false before sending -> `notConfirmed`. No retry.
- Speed moves to the player: `AudioClipPlayer.setSpeed(double)` (`JustAudioClipPlayer` calls
  `AudioPlayer.setSpeed` after loading; `FakeClipPlayer` records it). `ClipProfile` gains
  `bool playerSpeed = false`. When true, `ClipSpeechEngine._keyFor` leaves `'speed'` out of the
  key settings and the engine calls `_player.setSpeed(_speed)` before `play()`. The default
  `false` keeps #813 behaviour and tests.
- `ClipSpeechEngine._prepare`: its `catch` passes `error is SpeechFailure ? error.userMessage :
  'The voice returned audio that could not be played.'` to `_onError`, and logs only the
  exception type.

### Phase 4: service, loading state and device-voice fallback

- `speech_service.dart`:
  - The constructor adds `CloudVoiceAccess? cloud` and `PreparingSpeechEngine Function(
    CloudVoiceProvider)? cloudEngineFor`. The device `_engine` stays. A private `_active`
    engine is chosen at the start of each `_play`, after `_halt()`:
    `provider = _settings.provider; useCloud = cloudEngineFor != null && provider is cloud &&
    await cloud.canUse(provider)`. **No key or no confirmation means the device engine**, for
    manual and automatic reads alike, so Read new replies aloud stays device-only until the
    destination is confirmed. `_preparing` becomes `_active is PreparingSpeechEngine`.
  - Each engine's callbacks are wired once, with closures that ignore events when that engine
    is not `_active` (a stopped device engine's late `onDone` cannot advance a cloud passage).
    `stop()`, `_halt()` and `dispose()` stop and clear both engines.
  - Voice: for cloud, `setVoice(SpeechVoice(name: voiceId, locale: ''))` from
    `settings.cloudVoice(p)` (Kore by default for Gemini; none for ElevenLabs, which fails as
    `noVoice`).
  - `String? get loadingKey`: `playingKey` while a preparing engine has not reported
    `onStarted` (the existing `_started` flag).
  - `SpeechProblem? get problem`: set by `_pieceFailed` when the active engine is a cloud
    engine: `(int id, String message, String passageKey, String narration, String?
    campaignId, bool auto)`. `clearProblem()`. `Future<void> useDeviceVoice()` clears the
    problem and plays that narration once with the device engine (`_play(...,
    forceDevice: true)`); it never changes the provider setting. Device-engine failures keep
    today's silent behaviour.
  - The 2-minute prepare timeout and clip watchdog from #813 stay; the HTTP request has its own
    60 s limit, so a stuck request fails as `timedOut` first.
- `read_aloud.dart` `ReadAloudButton`: when `speech.loadingKey == passageKey` it shows a small
  `CircularProgressIndicator` with the tooltip "Loading voice, tap to stop" (a tap still
  stops). Otherwise unchanged: same icons, tooltips and keys.
- `conversation_page.dart`: a listener on the speech service shows a snackbar for a new
  `problem.id` (message plus **Use device voice**, key `read-aloud-use-device`), then calls
  `clearProblem()`. The dialog shows `problem.message` under **Try it** when `passageKey ==
  'preview'`, with the same action.
- `message_list.dart`: `PlayMessageList` gets `campaignId` (from `ConversationPage`'s
  `widget.campaignId`) and passes it to `speech.play` (through `ReadAloudButton`) and
  `speech.playAuto`, so clips are scoped to the campaign and purged with it.

### Phase 5: wiring, docs, manual check

- `app_services.dart`: `speech` builds `SpeechService(engine: FlutterTtsEngine(), settings:
  readAloud, cloud: CloudVoiceAccess(keyStore, readAloud), cloudEngineFor: _cloudEngine)`.
  `_cloudEngine(p)` lazily makes and keeps one `ClipSpeechEngine(source: <p>ClipSource(
  httpClient, keyStore.keyReaderFor(p.keyProviderId), canUse), cache: clipCache, player:
  JustAudioClipPlayer())` per provider, disposed with the service. It uses the existing shared
  `httpClient`. `main.dart` passes `onOpenProviders` through `ConversationPage` to the dialog.
- `docs/platform-support.md`: cloud voices, the cache location (unchanged from #813), and that
  clips and the three new settings stay out of exports and backups.
- `docs/decisions/ADR-021-cloud-text-to-speech.md`: finalised.

## Cache key inputs

All of #813's `ClipKey` inputs are used unchanged: key version, campaign ID, normalized spoken
text, `profile.id` (`gemini` / `elevenlabs`), `profile.revision`, `profile.model`, the effective
voice (voice name, or the ElevenLabs voice ID), the settings and the format (`wav`). The
settings carry the **destination origin** (so a changed destination is a miss) and, for
ElevenLabs, `output: wav_24000`. **Speed is not in the key** for cloud profiles
(`playerSpeed: true`), so a speed change replays the same clip. No key, account or volume is in
the key, by type. A model or voice change is a miss; bump `revision` for any request change that
alters the sound. Replaying a passage uses `ClipCache.manifest` and `lookupDigest`, so a hit
makes no request (asserted by counting fake-HTTP requests).

## Error handling

| Situation | Message (shown with **Use device voice**) | Source |
|---|---|---|
| No key saved, or not confirmed | No request: the service reads with the device voice; the settings say why and link to Providers | `CloudVoiceAccess.canUse` |
| Bad key (401, 403, Gemini 400 key-invalid) | "<Provider> rejected your key. Check it on the Providers page." | `badKey` |
| Out of credit (402) | "Your <Provider> account is out of credit." | `noCredit` |
| Limit reached (429) | "<Provider> says the limit is reached. Try again later." | `rateLimited` |
| Offline or unreachable | "Could not reach <Provider>. Check your connection." | `offline` |
| No answer in 60 s | "<Provider> took too long to answer." | `timedOut` |
| Bad audio (not WAV, truncated, no audio item) | "The voice returned audio that could not be played." | `validateClip` / `rejected` |
| Other 4xx, 5xx | "<Provider> could not read this passage." | `rejected` |

A failure ends the passage (no piece is skipped, as in #813) and sets `SpeechService.problem`.
Nothing is cached for it, so the next play retries. **Use device voice** reads that passage once
with the device engine and leaves the provider setting alone. Messages never include the
response body, URL, key or story text. Logging: `debugPrint` only a problem kind and a status
code. The key is read per request, never held in a field, and never put in an exception or log
line.

## ADR

`docs/decisions/ADR-021-cloud-text-to-speech.md` (next free number after ADR-020): "Cloud Voices
for Read-Aloud Use the Player's Own Provider Keys". It records:
- the providers and why (OpenAI out, with its shutdown date), one model each, the endpoints;
- keys: Gemini reuses the AI Studio key, ElevenLabs is stored as `provider_api_key_elevenlabs`,
  read per request, sent only to its own origin, never logged or exported, the redaction
  patterns;
- what is sent: the passage text only, in pieces of at most 3,500 characters; never character
  names, campaign IDs, settings or the key; the player's account is billed;
- privacy: confirmation per provider and destination, previews included, repeated if the
  destination changes, Read new replies aloud device-only until confirmed, Gemini free-tier data
  use, ElevenLabs history;
- cost: the prices above, the 2027-01-01 Gemini increase, nothing sent unless the player chose
  the provider, no usage metering;
- caching (ADR-020 cache, speed applied by the player, WAV only) and the fallback (device voice
  for a failed passage);
- rejected: OpenAI, MP3, streaming, a proxy server.

## Tests (every acceptance criterion)

All HTTP uses a fake `http.Client` (`MockClient` from `package:http/testing.dart`); no test makes
a network call. Fixture WAVs come from `test/support/wav_fixtures.dart`; `FakeClipPlayer`,
`MemoryClipFiles` and `FixtureClipSource` from `test/support/fake_clips.dart`.

| Criterion | Test |
|---|---|
| Request building per provider | `gemini_clip_source_test.dart`: URL is `v1beta/interactions`; the key is in `x-goog-api-key` only (not in the URL or body); the body has `model`, one `user_input` text item, `response_format.type == audio` and the `speech_config` voice; base64 `data` in `steps[].content[]` decodes to a valid WAV; headerless PCM is wrapped by `wavFromPcm16`; no audio item is `rejected`. `elevenlabs_clip_source_test.dart`: URL `/v1/text-to-speech/<voice>?output_format=wav_24000`; `xi-api-key` header only; body has `text` and `model_id`; an empty voice throws `noVoice` with no request; `voices()` follows `next_page_token` up to 3 pages and maps the voices |
| Error mapping, no secret in messages | the same files: 401, 403, 400 key-invalid, 402, 429, 500, a `ClientException` and a timeout give the right `CloudVoiceProblem` and message; no message, `toString` or captured `debugPrint` contains the key, body or URL; `canUse()` false sends nothing (`notConfirmed`) |
| Keys in secure storage, never in logs | `diagnostic_logger_test.dart`: `x-goog-api-key: AIza...`, `xi-api-key: sk_...` and a bare `sk_<hex>` are redacted. `providers_page_test.dart`: saving the ElevenLabs key calls `writeProviderKey('elevenlabs', ...)` on a fake `SecureKeyStore`, and no database setting holds it. `full_backup_test.dart`: `portableSettings` and `backupSettings` contain none of `read_aloud_provider`, `read_aloud_cloud_voices`, `read_aloud_cloud_confirmed` |
| Device is the default; a cloud choice needs a key; link to Providers | `read_aloud_settings_store_test.dart`: unset or invalid reads `device`; round trip; `reload()`. `read_aloud_test.dart` (widget): choosing Gemini with no key leaves the setting unchanged and shows `read-aloud-open-providers`, which calls `onOpenProviders`; with a key the choice proceeds. `providers_page_test.dart`: the Voice providers section shows the ElevenLabs tile; saving its key leaves the story provider unchanged |
| Privacy note before the first cloud request, once, again on a changed destination | widget: the first choice shows `cloud-privacy-use`; Cancel leaves Device and records nothing; Use saves the provider and the confirmation and makes **no HTTP request** (fake counts 0); choosing it again does not ask; a confirmation stored for another origin asks again; the free-tier sentence appears for Gemini and not for ElevenLabs. Service: with a cloud provider saved but unconfirmed, `play` and `playAuto` use the device engine and make no request |
| The play button works the same, with a loading state | `speech_service_test.dart` with a fake cloud engine: `loadingKey == playingKey` until `onStarted`, then null; stop mid-load resets. `read_aloud_test.dart` (widget): the button shows the progress indicator while loading and the usual icon otherwise, with the same keys and tooltips; a tap while loading stops |
| Replay uses cached audio, no new request | `cloud_voice_flow_test.dart` (new): a real `ClipSpeechEngine` over `GeminiClipSource` (fake HTTP) and `ClipCache(MemoryClipFiles)`: play, finish, play again gives one HTTP request and two prepares from the same file; a speed change is still a hit; a voice change is a miss; another campaign is a miss |
| Cache hits, misses, cleanup on campaign delete | `clip_cache_test.dart` and `campaign_deleter_test.dart`: clips keyed with the Gemini and ElevenLabs profiles are purged by `purgeCampaign` and by `delete` / `deleteAll`, and another campaign's clips remain |
| A failed request shows a message and offers the device voice | `speech_service_test.dart`: a source that throws each `CloudVoiceProblem` ends the passage, sets `problem` with that message and skips nothing; `useDeviceVoice()` speaks that narration once with the fake device engine, clears the problem and leaves `settings.provider` unchanged. `conversation_page` widget test: the snackbar shows the message and **Use device voice**; tapping it reads with the device engine; the same problem id is not shown twice |
| Device voices and #813 unchanged | `speech_service_test.dart`, `read_aloud_test.dart` and `clip_speech_engine_test.dart` pass as they are (cases are only added); `playerSpeed: false` keeps the old key |
| Player speed | `clip_speech_engine_test.dart`: with `playerSpeed` the key has no `speed` and the fake player gets `setSpeed`; `integration_test/audio_clip_player_test.dart` gains a speed case on Windows |

## Manual verification (user, after Phase 1 and again after Phase 5)

- [ ] Phase 1 Windows build: paste the Gemini key on the Google AI Studio card and the
      ElevenLabs key on the new card. Test key works for Gemini. Restart: both keys remain.
- [ ] Orchestrator, with the stored keys and never printing them: one request each with a
      deliberately wrong key (free) to confirm the real status and body of a bad key; then one
      short preview each (the **Try it** sentence, about 70 characters) to confirm the response
      shape, WAV validity and cost.
- [ ] Windows release build: choose Gemini (the privacy dialog appears once), **Try it**, play a
      narration, replay it (instant, no second charge in the provider dashboard), change speed
      (no new request), then repeat for ElevenLabs. Remove the key: reading falls back to the
      device voice and the settings say why.
- [ ] Android release build on a phone: the same, listening for stutter, speed and Stop.
- [ ] Airplane mode: the message and **Use device voice** appear and work.
- [ ] A 3,500-character piece on Gemini: confirm it is accepted and not cut off. If not, lower
      the Gemini piece size (Decision 12).
- [ ] The Gemini and ElevenLabs dashboards: usage matches the passages read, with nothing extra
      from the voice list or from replays.

## Decisions Made Autonomously

1. **Question:** a separate key store entry for Gemini, or reuse? **Choice:** reuse the saved
   `google-ai-studio` key; ElevenLabs gets `elevenlabs`. **Rationale:** it is the same Google AI
   Studio key the Providers page already collects, so the player pastes it once. **Revisit:** if
   players want a voice-only Gemini key that stories do not use.
2. **Question:** where do players enter the ElevenLabs key? **Choice:** a "Voice providers" card
   on the Providers page (reusing `ProviderKeyControls`), not in the Read-aloud dialog.
   **Rationale:** one place for keys (ADR-014), and the criterion says the setting links to
   Providers when there is no key. **Revisit:** if it feels hidden from the dialog.
3. **Question:** a Test key button for ElevenLabs? **Choice:** none. **Rationale:** I could not
   confirm from the docs which endpoint a restricted key may call without spending credit;
   **Try it** is the real test. **Revisit:** add `GET /v1/models` as a key check if the manual
   test shows it works with restricted keys.
4. **Question:** which models? **Choice:** `gemini-3.8-flash-tts` and `eleven_flash_v2_5`, one
   constant each. **Rationale:** quality and price fit short story passages; Flash v2.5 is the
   cheapest ElevenLabs model and takes 40,000 characters. **Revisit:** `gemini-3.8-flash-lite-tts`
   if cost matters after the 2027-01-01 doubling; `eleven_v3` for expressiveness.
5. **Question:** MP3 or WAV from ElevenLabs? **Choice:** `output_format=wav_24000`.
   **Rationale:** it is documented and not tier-gated, so the existing WAV validator, cache and
   player cover both providers and no MP3 validator is needed. **Revisit:** if the free plan
   rejects it in the manual test, use `pcm_24000` wrapped with `wavFromPcm16`.
6. **Question:** where is speed applied? **Choice:** in the player (`setSpeed`), with
   `playerSpeed` leaving it out of the cache key. **Rationale:** Gemini has no speed control and
   a speed change must not cost a new request. **Revisit:** if `just_audio_windows` `setSpeed`
   misbehaves in the integration test; then key on speed and send ElevenLabs
   `voice_settings.speed`.
7. **Question:** how does `SpeechService` switch engines? **Choice:** it keeps the device
   engine and picks a cloud `ClipSpeechEngine` per passage, with callbacks guarded by the active
   engine. **Rationale:** the smallest change; the device path and its tests stay as they are.
   **Revisit:** when #815 adds a third engine, a small engine registry may be cleaner.
8. **Question:** what if the chosen cloud provider has no key or no confirmation (restored
   settings, key removed)? **Choice:** read with the device voice and say why in the settings;
   the sources also refuse to send. **Rationale:** Device stays the default, nothing is sent
   unconfirmed, and Read new replies aloud stays device-only until confirmed. **Revisit:** if a
   one-time banner on the play screen is wanted.
9. **Question:** the confirmation's scope? **Choice:** per provider and destination
   (`id@origin`), stored in `read_aloud_cloud_confirmed`, kept out of backups. **Rationale:** as
   the issue asks; a restore must confirm again. **Revisit:** when #815 makes the destination a
   server URL.
10. **Question:** the default ElevenLabs voice? **Choice:** none assumed; the dialog lists the
    account's voices after the key and confirmation, and an unset voice fails with "Choose a
    voice". **Rationale:** a hard-coded voice ID may not exist for a given account.
    **Revisit:** default to the first `premade` voice once the manual test shows what a free
    account lists.
11. **Question:** retries and prefetch? **Choice:** one request per piece, 60 s timeout, no retry
    and no prefetch of the next piece. **Rationale:** credit is small and a retry could bill
    twice; the failure path offers the device voice. **Revisit:** prefetch if the gap between
    pieces of a long passage annoys in the listening test.
12. **Question:** the Gemini piece size? **Choice:** the shared 3,500-character pieces.
    **Rationale:** the docs state no limit, and about 3,500 characters is a few minutes of audio.
    **Revisit:** a per-provider `maxChars` if the manual long-piece check fails.
13. **Question:** how are errors shown? **Choice:** a snackbar with **Use device voice** on the
    play screen and an inline message under **Try it**. **Rationale:** matches the issue and the
    existing `showMessage` pattern. **Revisit:** if automatic reading repeats the snackbar too
    often on a bad key.
14. **Question:** one ADR or two? **Choice:** one, ADR-021, for both providers. **Rationale:**
    the same decisions (privacy, keys, cost). **Revisit:** none.
15. **Question:** how was the plan written? **Choice:** in this session, without background
    sub-agents, no commit. **Rationale:** the instructions. **Revisit:** none.

## Implementation notes

Small adjustments made while building (2026-12-17); none changes the plan's intent.

- Tests are flat under `client/test/` as in the repo: `gemini_clip_source_test.dart`,
  `elevenlabs_clip_source_test.dart`, `cloud_voice_service_test.dart` (settings, service engine
  choice, loading state, failure and the real-engine flow with fake HTTP, replacing the planned
  `cloud_voice_flow_test.dart`), `cloud_voice_ui_test.dart` (dialog, privacy confirmation, play
  button, snackbar), plus added cases in `providers_page_test.dart`, `client_diagnostics_test.dart`
  (replacing `diagnostic_logger_test.dart`), `full_backup_test.dart`, `clip_cache_test.dart`,
  `campaign_deleter_test.dart` and `clip_speech_engine_test.dart`. `FakeCloudEngine` is in
  `test/support/fake_speech.dart`; `FakeClipPlayer` records `setSpeed`.
- `SpeechService.cloud` is public and the dialog reads it, so no new field is threaded through
  `PlayServices` or `ConversationPage`. A dialog without `speech.cloud` (older tests) shows no
  Voice provider control.
- `CloudVoiceProblem` gains `unavailable` (5xx, "<Provider> is unavailable.") as the error table
  asks; the table's last row ("could not read this passage") is `rejected`.
- `ClipSpeechEngine._clipFailed` (a playback failure) now reports the same generic message as a
  failed prepare ("The voice returned audio that could not be played.") and logs the raw text, so
  a player error never reaches the snackbar.
- `SpeechService.useDeviceVoice([problem])` takes the problem it was shown for, because the play
  screen dismisses the problem (`clearProblem`) when it shows the snackbar.
- A prepare timeout and a thrown `speak` fail with plain wording ("The voice took too long to
  start.") for a cloud engine.
- `SpeechService._halt` stops only the engine that was active (the others are already stopped);
  `_active` is cleared at the start of each passage so a stopped engine's late events never reach
  the new passage.
- The Voice providers section is shown wherever the paid group is (`supportsPaid`).
- Not run here: the Windows `integration_test/audio_clip_player_test.dart` speed case (added;
  needs the Windows device and sound). No real network call was made and no key was used.
