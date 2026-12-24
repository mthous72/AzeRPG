# ADR-026: Cloud Voices for Read-Aloud Use the Player's Own Provider Keys

## Status

Accepted (2026-12-17). Issue [#770](https://github.com/mthous72/AzeRPG/issues/770). The real
provider behaviour (the error bodies of a bad key, the cost of a preview, the response shape and
the sound) is confirmed in a manual check with the player's own keys; see Consequences.

## Context

Read-aloud (#769) uses the device's voices. #813 ([ADR-020](ADR-020-audio-clip-player.md)) added a
player, a validated WAV cache and `ClipSpeechEngine` for voices that return audio, but nothing
used them. This issue lets the player read narration in a cloud voice, with a key they bring.
Self-hosted servers are #815 and per-character voices are #772.

## Decision

**Providers.** Gemini text-to-speech and ElevenLabs, one model each.

- Gemini: `POST https://generativelanguage.googleapis.com/v1beta/interactions`, model
  `gemini-3.8-flash-tts`, default voice Kore, 30 prebuilt voices. The `v1` endpoint returns 404
  for TTS models, so `v1beta` is sent. The audio is base64 in `steps[].content[]`, a WAV at 24 kHz.
  Headerless PCM would be wrapped (`wavFromPcm16`) and checked like any clip.
- ElevenLabs: `POST https://api.elevenlabs.io/v1/text-to-speech/{voice_id}?output_format=wav_24000`,
  model `eleven_flash_v2_5`. `wav_24000` is documented and not tier-gated, so no MP3 validator is
  needed. The player's voices come from `GET /v2/voices`.
- OpenAI is out. Its TTS models (`tts-1`, `tts-1-hd`, `gpt-4o-mini-tts`) shut down on 2027-01-06
  and the replacement is Realtime-only.

**Keys** (ADR-014). The Gemini voice reuses the saved Google AI Studio key
(`provider_api_key_google-ai-studio`), which the Providers page already collects. ElevenLabs has a
Voice providers card there and is stored as `provider_api_key_elevenlabs`, and can never become
the story provider. A key is read for each request, never held in a field, sent only in its own
header (`x-goog-api-key`, `xi-api-key`) and only to its own origin, and is never logged or
exported. The diagnostic redaction masks both headers, and the ElevenLabs `sk_` prefix.

**What is sent.** The passage text only, in pieces of at most 3,500 characters. Never character
names, campaign IDs, settings or the key. The player's account is billed.

**Privacy.** Nothing is sent until the player chose the provider and confirmed, per provider and
destination (`id@origin`). The confirmation says what is sent, where, who is billed, and for
Gemini that a key on the free tier may have its content used to improve Google's products and read
by people, and for ElevenLabs that each generation is kept in the account history; it links the
provider's terms. It is asked again if the destination changes. The provider choice, the voices
and the confirmations are settings of this device and stay out of backups and exports: a restore
must not start sending text to a provider on a device with no key or no confirmation. Without a
key or a confirmation a saved cloud choice reads with the device voice, so **Read new replies
aloud** stays device-only until confirmed. **Try it** is covered because the choice itself needs
the confirmation, and the sources refuse to send without one.

**Cost.** Gemini Flash TTS is $0.50 per million input tokens and $9.00 per million audio tokens;
both double on 2027-01-01. ElevenLabs Flash is $40 per million characters, and a free plan has a
small allowance. Nothing is sent unless the player chose the provider. There is no usage metering
and one request per piece, with a 60 second limit and no retry, so a retry cannot bill twice.

**Caching and speed.** Clips go through the ADR-020 cache, keyed with the provider, model, voice,
destination and format. Neither provider has a speed control that fits, so the speed is applied
by the player (`AudioClipPlayer.setSpeed`) and left out of the cache key
(`ClipProfile.playerSpeed`): a speed change plays the same clip with no new request, and a replay
makes none either.

**Failure.** A failed request ends the passage (no piece is skipped), is shown in plain words
without the response body, URL or key, and offers **Use device voice**, which reads that passage
once and leaves the provider setting alone. Nothing is cached for a failure.

## Rejected

- OpenAI TTS: shuts down 2027-01-06.
- MP3 from ElevenLabs: it would need a second validator; WAV is available.
- Streaming audio: the cache and the validator want whole clips.
- A proxy server holding the keys: the app keeps the player's keys on the device (ADR-014).
- A separate Gemini key entry: the AI Studio key is the same key.

## Consequences

- Both providers need the player's own paid or free-tier account, and the cost is theirs.
- The 2027-01-01 Gemini price rise may favour `gemini-3.8-flash-lite-tts`; the model is one
  constant.
- Still manual, with the player's keys: the real status and body of a bad key on each provider,
  a short preview from each to confirm the response shape, WAV validity and cost, listening on
  Windows and Android release builds, a 3,500-character piece on Gemini (lower the piece size if
  it is cut off), and the dashboards matching what was read.
