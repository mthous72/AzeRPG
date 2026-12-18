# Plan: separate read-aloud voices for the narrator and each NPC (#772)

Written against `main` at `9b1d1e4`. Depends on merged work: #769 (device voices), #770 (cloud voices, ADR-021), #813 (clip player, ADR-020), #815 (speech server), #898 (on-device Kokoro, ADR-023), #814/#895 (speaker attribution, ADR-022). Plan only: no code is changed by this document.

## Outcome

A passage is read in more than one voice: narration in a **narrator voice**, each NPC's quoted lines in that NPC's voice. Voices are chosen automatically (spread apart, a voice per NPC, repeating when there are fewer voices than speakers) and each can be overridden. The choice is saved with the campaign and travels in export and import. With one available voice everything reads in it, with no error. A line that cannot be attributed is read by the narrator.

## Today (evidence)

**Attribution is built and unused by speech.**
- `attributeSpeech(stored, cast)` (`client/lib/engine/src/speaker_tags.dart:235`) returns `AttributedText(text, spans, tagged)`: spans over the tag-free text, in order, no gap, no overlap; `Speaker` is `NarratorSpeaker | CharacterSpeaker(characterId) | PlayerSpeaker(characterId)` (`:129-170`); dialogue span = one quoted line with its marks (`:175`). Unknown, malformed, missing or `?` tags give the narrator (`:261-269`). The player handle `p` parses to `PlayerSpeaker` but the prompt never produces it.
- `attributeSpeech` has **no caller outside its own file** (grep of `client/lib`). `speechText` (`client/lib/services/speech/speech_text.dart:23`) only calls `stripSpeakerTags`, so speech today is one voice.
- The cast comes from `TurnContext.speakerCast` (`client/lib/services/turns/turn_context.dart:63`): primary NPC then the other NPCs as `c1`, `c2`, ... by position, plus the player. Handles are positional and per turn (`SpeakerCast.of`, `speaker_tags.dart:60-86`); the stored text keeps only `{{c2}}`, not which character that was.

**The speech pipeline is one voice per passage.**
- `SpeechService._play` (`client/lib/services/speech/speech_service.dart:~285-390`) builds `text = speechText(narration)`, then `pieces` with `speechChunks` (3,500 chars), `speechSentences` (speech server, 500) or `speechChunks(max: kokoroPieceChars)`; it picks one engine, calls `engine.setVoice(...)` **once** (`:~368`), then `beginPassage(campaignId, pieces)` and `_speakNext` walks `_pieces` (a `List<String>`).
- Voice choice per provider: device `_voiceToUse()` from `_settings.voice` (`:~395`); cloud `_cloudVoiceToUse` from `_settings.cloudVoice(provider)` with `CloudVoiceProvider.geminiVoices.first` as Gemini default; Kokoro `_settings.kokoroVoice` (default `af_heart`); speech server passes `null` (voice lives in its profile).
- `ClipSpeechEngine` (`clip_speech_engine.dart:117-375`) keeps one `_voice`; `_keyFor` (`:187`) puts `_voice?.name ?? profile.voice` in the `ClipKey`; `beginPassage` (`:205`) computes every piece's digest **with the current voice** and stores a passage manifest; `speak` (`:230`) finds the piece by matching text (`_pieces[i] == spoken`). So the engine assumes one voice per passage and would mis-key a passage whose voice changes between pieces; two pieces with the same text in different voices would also collide.
- `FlutterTtsEngine.setVoice` (`speech_engine.dart:~100`) takes `{name, locale}`; it can be called between pieces.
- Callers: `ReadAloudButton` -> `speech.play(passageKey, text, campaignId:)` (`screens/widgets/play/read_aloud.dart:63`); auto-read -> `speech.playAuto(...)` (`message_list.dart:232`). Neither passes a cast. `ConversationPage` already receives `campaignId` and the `SpeechService` (`conversation_page.dart:106,180`).

**Voice settings are device-global.** `ReadAloudSettingsStore` (`services/settings/read_aloud_settings_store.dart`): `voiceKey`, `providerKey` (`device | gemini | elevenlabs | server | kokoro`), `kokoroVoiceKey`, `cloudVoicesKey` (`{providerId: voiceId}`). They are deliberately **not** in backups (voices differ per device; `campaign_bundle.dart:~92-112` exports only speed and auto-read). The dialog `ReadAloudDialog` (`read_aloud.dart:108`) has no campaign context and `ReadAloudDialog.offered` (`:131`) filters device voices to the app language.

**Campaign storage is a JSON payload, not columns.** `campaigns(id, payload, updated_at)` (`local_database_migrations.dart:26-30`); schema version 15 is the last step (`:68-83`, steps 9-15 are `_noRowChanges`). `Campaign.schema` (`engine/src/models_campaign.dart:~22-52`) is the frozen-parity model; device-only optional fields are listed in `_deviceOptional` in `client/test/engine/schema_parity_test.dart` (precedent: `primary_npc_id` #432, `story_kind` #779 with `omittedWhenNull`). Bundles carry a `format_version` (`campaign_bundle.dart:64`, now 12) and a campaign written with newer content gets a higher version so an older app refuses it (`gameMasterFormatVersion`, `:69`). The Python backend is gone (ADR-010), so parity fixtures (`fixtures/engine`) only need the `_deviceOptional` entry, not new cases.

**Markup never shows (acceptance item, verify only).** `stripSpeakerTags` is applied by every reader (ADR-022 update #895). Existing `client/test/speaker_tags_play_test.dart`, `speaker_tags_test.dart` and `speech_text_test.dart` cover it; this plan adds a regression test that the per-span pipeline never passes a tag token to an engine, and re-runs the display/copy/Markdown-export assertions (Phase 5).

## Scope

In:
1. A voice assignment model: narrator voice plus a voice per cast NPC (primary NPC and `additional_npc_ids`), per voice provider, stored on the campaign, with per-NPC override.
2. Automatic assignment (spread apart, repeat when too few) as a pure function.
3. Per-span speech: split an attributed passage into narrator and per-speaker pieces and read each in its voice on all four engines: device (`flutter_tts`), cloud (Gemini, ElevenLabs), speech server (#815, Kokoro server), on-device Kokoro (#898).
4. Settings UI in the play screen's Read-aloud dialog: narrator and NPC voice rows, Try it per voice, the warning when voices are fewer than speakers.
5. Export/import of the voices with the campaign (and branch/duplicate, snapshot restore, safety copy behave per the rules in Phase 1).
6. Tests per acceptance criterion; docs (ADR-022 downstream note, `docs/architecture/data-model.md`, `portable-bundle.md`, user help text).

Out (as in the issue, plus decisions below):
- The player's own character voice (the `PlayerSpeaker` span is read in the narrator voice; the format already has room).
- Voice cloning; custom voice uploads.
- A second model call or the local matcher for untagged turns (ADR-022: untagged turns are narrator).
- Prefetching the next clip (#816).
- Repairing handle drift for old turns after the cast changes (see Risks; separate follow-up).
- Per-NPC speed or pitch.

## Decomposition (Workflow step 2)

**Yes, decompose #772 into three child issues** before coding. It combines a data model and migration/export (separately testable), a runtime change across four engines (platform-sensitive, needs listening), and UX. Draft children (to be created by the shipper; this run cannot write to GitHub):

| Child | In scope | Out of scope | Depends on | Completion test |
|---|---|---|---|---|
| **A. Voice assignment: model, storage, auto pick, export/import** | `CampaignVoices` value type, `Campaign.read_aloud_voices` field, bundle version 13 when set, branch/restore/safety-copy rules, `assignVoices` pure function, `voiceWarning` function | Any speech or UI change | #895 (merged) | Unit tests: auto assignment, one-voice fallback, round trip through export/import, old payload reads unchanged; `pwsh tools/check.ps1` |
| **B. Per-span speech pipeline** | `speechPieces` (spans to voiced pieces), `SpeechService.play(... voices:)`, per-piece `setVoice`, `ClipSpeechEngine` per-piece voice keys, four engines | Settings UI, the warning, storage | A | With fake engines the exact voice sequence for a fixture passage; clip cache keys differ per voice; one-voice passage identical to today's pieces |
| **C. Voice settings UI and warning** | "Story voices" section in the Read-aloud dialog, per-row dropdown + Try it, warning banner, wiring `voices` from the campaign into `ReadAloudButton`/auto-read | Pipeline internals | A, B | Widget tests for rows, override save, warning text and link; manual multi-NPC listening on Android and Windows |

Order A, then B and C in either order (C can use a stub pipeline), then the parent #772 stays open until the manual listening check on a campaign with a narrator and at least three NPCs passes (acceptance item "manual multi-NPC listening"). Revise #772's body to "umbrella: closes when A, B, C are merged and the manual check is recorded". If the shipper prefers one PR, the phases below are still the commit order; the decision is recorded under Decisions.

## Design

### Data model (child A)

New value type `CampaignVoices` in `client/lib/services/speech/campaign_voices.dart` (pure Dart):

```
CampaignVoices {
  // speakerKey: 'narrator' or a campaign character id
  // providerId: 'device' | 'gemini' | 'elevenlabs' | 'server' | 'kokoro'
  // voice: name + locale ('' for non-device), the SpeechVoice record
  Map<String, Map<String, SpeechVoice>> chosen;
}
```

Stored in the campaign payload as `read_aloud_voices`:
`{"narrator": {"gemini": {"name": "Kore", "locale": ""}}, "<characterId>": {"device": {...}}}`. Absent speaker or provider means **Automatic**. Only overrides are stored; automatic picks are recomputed (deterministic), so a campaign opened on another device or provider gets a sensible pick instead of a voice that device lacks.

- `Campaign.schema` gets `_nullable('read_aloud_voices', _any-map)` with `omittedWhenNull`, and a `Campaign.readAloudVoices` getter plus `copyWith`. `schema_parity_test.dart`'s `_deviceOptional` lists the field. **No `LocalDatabaseSchema` migration**: the payload is JSON and the field is optional, so schema version stays 15 and old rows read unchanged (the migration test proves it, as `game_master_migration_test.dart` does for `story_kind`).
- Validation on read: unknown shapes drop that speaker's entry rather than failing the campaign (a bad voice setting must never make a campaign unreadable). Ids of characters no longer in the campaign are ignored when used and pruned on the next save.
- Export/import: the field is part of the campaign payload so `BundledCampaign` carries it for free. A campaign **with** `read_aloud_voices` is written as `CampaignBundle.readAloudVoicesFormatVersion = 13` (new constant, like `gameMasterFormatVersion`); one without keeps its current version so older apps still import it. The reader accepts 13, refuses newer, and `campaign_bundle.dart` doc comment and `docs/architecture/portable-bundle.md` gain a version 13 line.
- Branch/duplicate (#563, `campaign_branch_test.dart`): the copy keeps the voices, remapping character ids if copies get new ids. Snapshot restore: voices are a preference, **kept** (not rolled back), so they are not in the snapshot diff. Safety copy: the campaign row is carried whole, so they are carried.

### Assignment logic (child A)

Pure function in `client/lib/services/speech/voice_assignment.dart`:

```
VoiceAssignment assignVoices({
  required List<SpeechVoice> available,   // for the active provider, already language-filtered
  required SpeechVoice? narratorDefault,  // the player's existing single voice setting
  required List<String> castIds,          // NPCs in campaign order: primary first
  required Map<String, SpeechVoice> overrides,
})  // -> narrator + Map<characterId, SpeechVoice>, plus `shared`: count of speakers that repeat a voice
```

Algorithm:
1. `available` empty: every speaker gets `null` (engine default); no error.
2. Narrator = override, else the existing per-provider single-voice setting (today's choice, so nothing changes for a player who never opens the new rows), else `available.first`.
3. Order `available` into a **spread order**: sort by (locale, name) as `ReadAloudDialog.offered` does, then interleave groups so consecutive picks differ: for Kokoro the group is the name prefix (`af_`, `am_`, `bf_`, `bm_`, i.e. accent and gender, from `kokoroEnglishVoices`); for others the group is the locale (device voices) and there is none for Gemini/ElevenLabs, which then take plain strides.
4. Voices in use are the narrator's and every override's. For each NPC without an override, in campaign order, choose the unused voice that is farthest from the used ones in the spread order (maximin on circular index distance; ties go to the lower index). When no unused voice remains, **repeat**: choose the least-used voice, farthest from the narrator, ties lower index. This is the "repeat when fewer voices than speakers" rule and covers the one-voice case (everyone gets that voice).
5. Deterministic for the same inputs, and **stable when an NPC is added**: existing NPCs keep their voice because picks go in campaign order and only look at earlier picks. (Removing an NPC may shift later ones; accepted, overrides pin them.)

`VoiceWarning? voiceWarning({availableCount, speakerCount, providerId})` returns a message when `availableCount < speakerCount` (speakers = narrator plus NPCs): "This device has N voices for M speakers, so some will share a voice. Cloud voices (Gemini, ElevenLabs) have many more." with `showCloudLink` true when the provider is `device` or `server`; for a cloud or Kokoro provider with fewer voices than speakers (not expected with 28/30 voices) it omits the cloud pointer.

### Per-span speech pipeline (child B)

New `client/lib/services/speech/speech_pieces.dart`:

```
typedef VoicedPiece = ({String text, Speaker speaker});
List<VoicedPiece> speechPieces(String stored, SpeakerCast cast, {int max, bool sentences})
```

1. `attributeSpeech(stored, cast)` on the **tag-free source text, before** `speechText` (ADR-022 point 5: markup removal changes offsets).
2. For each span, `speechText(span.textIn(text))` (strips markdown and asterisks per span; `speechText`'s own `stripSpeakerTags` is a no-op on tag-free text). A span that becomes empty is dropped.
3. Voice key per span: `CharacterSpeaker(id)` -> that NPC; `NarratorSpeaker`, `PlayerSpeaker` (player voice is out of scope) and any `CharacterSpeaker` whose id is not in the campaign cast -> narrator.
4. **Merge adjacent spans with the same voice** into one run, joined by a space/newline as the source had (take the source gap text, or `\n` when the span boundary was a paragraph break), then cut the run with `speechChunks` / `speechSentences` / Kokoro `max`. So an untagged or one-voice passage yields exactly today's pieces (acceptance: one voice reads everything, byte-identical behaviour). A chunk never crosses a voice boundary.
5. A passage with `tagged == false` or an empty cast is one narrator run, i.e. today's code path, unchanged.

Service changes in `speech_service.dart`:
- `play`/`playAuto`/`_play` gain `SpeechVoices? voices` (a small record: `SpeakerCast cast`, `CampaignVoices overrides`, `String? narratorKey`; resolved once per passage into `Map<Speaker, SpeechVoice?>` by `assignVoices` for the **provider actually used**). When `voices` is null, behaviour is exactly today's.
- `_pieces` becomes `List<VoicedPiece>`-aware: keep `List<String> _pieces` for timers and `beginPassage`, add parallel `List<SpeechVoice?> _pieceVoices`. `_speakNext` calls `await _active.setVoice(_pieceVoices[i])` **only when it differs from the previous piece's**, then `speak`. `setVoice` failure is caught and logged like the existing `read aloud settings not applied` path and the piece is read in the engine's current voice (no error to the player).
- The resolved provider is known only after the access checks in `_play` (cloud key/confirmation, server `canUse`, Kokoro installed, `forceDevice`), so the voice map is built **after** the engine is chosen, from that provider's voice list: device `_voices`, Gemini `CloudVoiceProvider.geminiVoices`, ElevenLabs `cloudVoicesFor` (cached per provider for the life of the service; a failure means "use the saved single voice for everyone", no error), speech server `serverVoices()` (cached; failure -> same fallback), Kokoro `kokoroEnglishVoices`. No story text is sent anywhere to list voices.
- `useDeviceVoice` retry (cloud failure) re-plays with `forceDevice`, and re-resolves the map for the device provider; `SpeechProblem` gains the `voices` field so the retry keeps the cast.
- Privacy: nothing new leaves the device. Cloud providers receive the same text split into more requests, each with its own voice id; the existing per-provider confirmation text (ADR-021) already says the text is sent. The confirmation copy is unchanged.

`ClipSpeechEngine` (`clip_speech_engine.dart`):
- `beginPassage` takes `pieces` plus optional parallel `voices` (`List<SpeechVoice?>?`, null = all in `_voice`, today's call). `_keyFor(text, voice)` uses the piece's voice; the passage manifest digest includes every piece's voice name so a changed voice choice never replays an old manifest.
- `speak(text)` currently locates the piece by text; with voices it matches the next piece by `(text, voice)` using the voice set by the last `setVoice`. Pieces are read strictly in order (`_nextPiece`), so identical text in different voices resolves correctly.
- `PreparingSpeechEngine.beginPassage` signature gains the optional `voices` named parameter (interface and all implementers: `ClipSpeechEngine`, `KokoroEngine`, test fakes). `KokoroEngine` (`kokoro_engine.dart`) maps voice name to speaker id per `speak`; check it reads the voice at `speak` time, not at construction, and adjust if not.
- The speech server's `setVoice(null)` convention becomes: null for narrator-by-profile voice (unchanged when no per-speaker voices), a name when per-speaker; `speech_server_clip_source.dart` already passes `request.voice`.

### UI (child C)

In the existing Read-aloud dialog (opened from the play screen app bar, `conversation_page.dart:1272`), below the current Voice control, add a **Story voices** section, shown only when the dialog is opened from a campaign (new optional `campaignId`, `cast` and `voices` parameters; the Providers-page entry keeps today's dialog) and the campaign has at least one NPC:
- Row "Narrator" and one row per NPC (name, primary first). Each has a dropdown "Automatic" + the voices of the **current provider** (device list uses `ReadAloudDialog.offered`; Gemini and Kokoro constants; ElevenLabs and server as already loaded by the dialog's `_loadCloudVoices`), showing the voice the automatic pick resolved to as subtitle ("Automatic: Kore"). A Try it icon per row reads the sample sentence in that row's resolved voice (`speech.preview` extended with a voice, still `campaignId: null`).
- A reset action "All automatic".
- The **warning** banner (Material `Card` with warning styling per UI-Standards of the app's theme, `Semantics` live region) at the top of the section, text from `voiceWarning`, with a "Use a cloud voice" button that scrolls to or focuses the existing Voice provider control. Hidden when voices suffice or a campaign has no NPCs.
- Saving writes `read_aloud_voices` through a `CampaignVoicesService` (campaign row repository, same pattern as `PlayStyleService`), then notifies; the play screen reads the campaign's voices on open and after the dialog closes. The existing voice control keeps meaning "the narrator's voice when no per-story override" (decision below), so a player who never opens the new section sees no change.
- Accessibility: rows are labelled "Narrator voice" / "<Name> voice"; dropdowns are `DropdownMenu`/`DropdownButton` with the same semantics as the existing control; the warning is announced; minimum 48 dp touch targets; no new colour-only signals. Android layout: the section scrolls inside the dialog's existing `SingleChildScrollView`; up to 7 rows.
- Loading and error states: while a cloud voice list loads, the dropdown shows "Loading voices"; a failed list shows the existing inline error and offers only Automatic and the saved voice.

## Phased implementation

### Phase 1. Data model, migration, export/import (child A, part 1)
1. `campaign_voices.dart` value type with JSON round trip and tolerant parsing.
2. `Campaign.schema` field `read_aloud_voices` (nullable, omitted when null), getter, `copyWith`; add to `_deviceOptional` in `schema_parity_test.dart`; confirm `fixtures/engine` needs no change (field is device-only).
3. `CampaignBundle`: `readAloudVoicesFormatVersion = 13`, choose the version in the writer when any campaign has voices, accept 13 in the reader, comments updated; `portable-bundle.md` and `data-model.md` updated.
4. Branch/duplicate keeps and remaps voices; restore keeps; safety copy carries (verify each against existing tests and fix if a path rebuilds the campaign from a whitelist).
5. `CampaignVoicesService` (read/save/clear, prune removed characters).
6. `LocalDatabase.schemaVersion` unchanged (15); document why in the plan's PR body.

### Phase 2. Assignment logic (child A, part 2)
1. `assignVoices` and `voiceWarning` as pure functions with the algorithm above.
2. Spread order helper with the Kokoro group interleave.
3. ADR-022's "Voice-count policy" note gets a short "Built in #772" line (no new ADR: it implements the recorded decision).

### Phase 3. Per-span speech pipeline across providers (child B)
1. `speech_pieces.dart` and the merge rule; unit tests first.
2. `SpeechService` voices parameter, post-engine voice resolution, per-piece `setVoice`, retry path, provider voice-list caching.
3. `ClipSpeechEngine.beginPassage(voices:)`, `(text, voice)` matching, manifest digest including voices; `KokoroEngine` per-speak voice; interface and fakes updated.
4. Call sites: `ReadAloudButton` and `PlayMessageList._readNew` pass `SpeechVoices` built from the campaign's `TurnContext`-equivalent cast (current primary NPC, other NPCs, player) and `CampaignVoices`. A small `campaignSpeakerCast(campaign, characters)` helper reuses `SpeakerCast.of` with the same ordering as `TurnContext.speakerCast` (one function, imported by both, so the order can never diverge).

### Phase 4. UI (child C)
1. `Story voices` section and rows, Try it per voice, warning banner and cloud link.
2. Wire the dialog's new parameters from `ConversationPage` and refresh the play screen's voices after changes.
3. Help text: one paragraph in the user-facing read-aloud help (`docs/product`), and the dialog's subtitle strings.

### Phase 5. Tests and verification (all children; the gate is `pwsh tools/check.ps1`)
Each acceptance criterion has at least one test (table below), then the manual listening check and the full gate.

## Tests per acceptance criterion

| Criterion | Test (file) | What it proves |
|---|---|---|
| Narration uses the narrator voice, each NPC's lines use that NPC's voice | `client/test/speech_pieces_test.dart` | Fixture passage with narration, two NPCs, a repeat speaker: the pieces' `(text, voice key)` sequence is exact; merged adjacent same-voice spans; chunks never cross a voice boundary; markdown and asterisks removed per span |
| Unattributable lines use the narrator voice | same file | `{{?}}`, unknown handle (`{{c9}}`), malformed (`{{id:mara}}`), no tag, a quote bound by two tags, a thought in quotes, a `PlayerSpeaker` span, a `CharacterSpeaker` not in the campaign: all narrator |
| Span splitting incl. unattributed quotes | `speech_pieces_test.dart` plus existing `speaker_tags_test.dart` | The spans cover the text exactly (property: concatenated pieces' source equals the tag-free text apart from removed markup) |
| Automatic assignment: spread apart, repeat, per-NPC override | `client/test/voice_assignment_test.dart` | 28 Kokoro voices and 6 NPCs: all distinct, consecutive picks differ in group; 3 device voices and 5 speakers: repeats, narrator not duplicated until forced; override honoured and others avoid it; stable when an NPC is added; deterministic |
| One-voice fallback, no errors | `voice_assignment_test.dart`; `speech_service_test.dart` | One available voice: all speakers share it; zero voices: nulls; service reads a multi-NPC passage in one voice with no `setVoice` churn and no problem; today's piece list for an untagged passage is identical |
| Warning when device has fewer voices than cast | `voice_assignment_test.dart`; `client/test/read_aloud_voices_ui_test.dart` | `voiceWarning` thresholds (equal is no warning, one fewer warns); banner text and the cloud link shown on device provider and hidden on cloud/Kokoro |
| Works with device, cloud, local audio | `speech_service_test.dart`, `clip_speech_engine_test.dart`, `speech_server_play_test.dart`, Kokoro engine test | For each engine fake: `setVoice` called per voice change in order; clip keys differ per voice; manifest changes when voices change; same text in two voices does not collide; voice-list failure falls back to the single saved voice without a problem |
| Voices saved with the campaign | `client/test/campaign_voices_test.dart` | Save, reload, clear; unknown or malformed entries dropped; removed character pruned |
| Migration | extend `game_master_migration_test.dart` style: `campaign_voices_migration_test.dart` | A version 15 database with campaigns lacking the field opens, reads unchanged, writes back without the key; schema version stays 15 |
| Export/import round trip | `campaign_voices_bundle_test.dart` | A campaign with voices exports as format 13 and imports equal; without voices still exports at its old version and an older-version fixture imports; a version 14 file is refused with the newer-file message; branch copy and safety copy keep voices; snapshot restore keeps them |
| Parity | `schema_parity_test.dart` | `read_aloud_voices` in `_deviceOptional`, no `fixtures/engine` change |
| Speaker markup never shows (verify #895) | existing `speaker_tags_play_test.dart`, `speech_text_test.dart` plus new assertion in `speech_pieces_test.dart` | No `{{` token on screen, in copy, in the Markdown export (`story_exporter`), in the screen-reader text, or in any text an engine receives |
| Manual multi-NPC listening | Manual (recorded in the PR) | Android device and Windows: a campaign with narrator plus 4 NPCs on device voices (and the warning if the device has fewer), then Gemini or ElevenLabs with the player's key, Kokoro installed, and the speech server if available; check voice per speaker, no gap beyond one piece's preparation, stop and resume, Try it per row |

Existing tests that call `beginPassage`, `speech.play` or implement `PreparingSpeechEngine` are updated mechanically for the added optional parameters.

## Error handling

- Missing or malformed `read_aloud_voices`: ignored per entry, never fails a campaign read or import.
- A chosen voice no longer offered (device changed, cloud voice removed): that speaker falls back to Automatic for this reading; the row shows "Automatic (saved voice unavailable)". Not an error toast.
- `setVoice` throws: logged, piece read in the engine's current voice.
- Cloud or server voice list fails: assignment uses the saved single voice for all speakers; the dialog shows the existing inline voice-list error; reading is unaffected.
- A piece fails mid-passage: existing behaviour (passage ends, `SpeechProblem` with Use device voice); the retry re-resolves voices for the device provider.
- No voices at all or read-aloud unavailable: unchanged (button hidden or no-op).
- Untagged turns, empty cast, or unknown speaker: narrator, never a guess (ADR-022 decision 2).
- No new network destinations, no keys in the voices field, nothing story-related logged (`debugPrint` of voice names only, never text).

## Risks

1. **Handle drift (real, not fixed here).** `cN` is positional per turn. If an NPC is removed or the order changes after a turn was written, old turns' tags map to the wrong person (attribution uses the cast at play time). Mitigation now: build the cast with the same ordering function as the prompt and accept drift for edited casts; recommended follow-up issue: store the handle map with each turn (or use character ids in tags). Not decomposed into this work because it changes the prompt contract and needs an ADR-022 revisit.
2. **Voice-switch latency and artefacts** on `flutter_tts` (Android engines may re-init on `setVoice`, Windows may drop the first word). Manual test; mitigation: only call `setVoice` on a change and merge same-voice spans.
3. **More cloud requests per passage** (a passage with 6 speakers makes up to ~2x the requests and a pause between pieces). Cost for ElevenLabs is per character, unchanged; request count rises; first-audio wait is the first piece's only. Prefetch is #816.
4. **Gemini and ElevenLabs voice quality for dialogue** differs from narration; Gemini has no speed parameter (existing). Voices are not gendered by the API, so "spread" for these relies on index spacing, not a guarantee of audible contrast.
5. **Clip cache growth** (one clip per voice per piece). Existing size cap and eviction (ADR-020) apply; manifest digest includes voices so no stale replay.
6. **Bundle version 13 refuses on older apps.** Intended and consistent with #779; campaigns without voices are unaffected.
7. **`Campaign` is a frozen-parity model.** Mitigated by the `_deviceOptional` precedent (#432, #779).
8. **Qwen4 35B A3B misses tags** (ADR-022 update): that model's turns read mostly in the narrator voice. Not a speech bug; the player can see it as "NPCs sound like the narrator". Note in help text.
9. **Kokoro and the speech server are English-first**; non-English campaigns use device or cloud voices, as today.

## Decisions Made Autonomously

1. **Question:** Where are the voices stored?
   **Choice:** A nullable `read_aloud_voices` field in the campaign JSON payload (`Campaign.schema`, omitted when null), keyed `narrator | characterId` then provider id, holding overrides only.
   **Rationale:** The campaign payload already travels in export, import, branch, safety copy and snapshot flows, so the acceptance "saved with it, included in export/import" needs no new plumbing; the cast characters' own `extensions` cannot hold the narrator; a per-campaign settings key (`CampaignSettingKeys`) is not exported (only `portableSettings` are).
   **Revisit if:** the frozen-parity `Campaign` model becomes hard to extend, or voices should survive a Replace import without overwriting.

2. **Question:** Does this need a SQL migration and Python parity fixtures?
   **Choice:** No SQL migration (schema stays 15), no new `fixtures/engine` cases; one `_deviceOptional` entry and a migration test proving old rows read unchanged.
   **Rationale:** Rows are JSON payloads and the backend was removed (ADR-010); the field is optional and device-only, as `story_kind` and `primary_npc_id` were.
   **Revisit if:** the campaign payload gains a SQL column or the backend returns.

3. **Question:** Store the automatic picks, or recompute?
   **Choice:** Store only overrides; recompute the automatic assignment from the provider's voice list and campaign order each time.
   **Rationale:** Voices differ by device and provider, so a stored automatic pick would be wrong after a device change or a restore on another phone; the function is deterministic and stable when an NPC is added.
   **Revisit if:** players want an automatic pick to be "locked" so it never changes when voices are installed or removed; add a "Keep these voices" action that copies picks into overrides.

4. **Question:** Voices per provider or one voice per speaker?
   **Choice:** Per provider (`{providerId: voice}`) under each speaker.
   **Rationale:** A Kokoro voice name means nothing to Gemini or the device; players switch providers (and fall back to the device on a cloud failure), so one stored voice would break on switch.
   **Revisit if:** the data proves too bulky or confusing in export; could fall back to "current provider only".

5. **Question:** How does the narrator voice relate to the existing single Voice control?
   **Choice:** The existing control remains the narrator's default; a Narrator row override in the new section takes precedence for that story.
   **Rationale:** Nothing changes for a player who never opens the new section, and every device-global voice setting keeps its meaning.
   **Revisit if:** testers find two narrator controls confusing; collapse them into one when the dialog is opened from a campaign.

6. **Question:** Decompose #772 into child issues?
   **Choice:** Yes: A (model, storage, assignment, export/import), B (per-span pipeline), C (UI and warning), with #772 as the umbrella closed after the manual multi-NPC listening check.
   **Rationale:** Skill step 2: it combines migration/export, runtime behaviour on four engines needing device validation, and UX, each with its own observable test. A is pure logic and ships first.
   **Revisit if:** the maintainer prefers one PR; the phases are ordered so a single branch with three commits works.

7. **Question:** How are runs of same-voice spans handled?
   **Choice:** Adjacent spans with the same voice (including narrator narration plus narrator-read dialogue) are merged before sentence cutting.
   **Rationale:** Keeps the untagged or one-voice passage identical to today's pieces, minimizes `setVoice` calls and cloud requests, and keeps prosody across quote marks.
   **Revisit if:** merged chunks make dialogue sound flat on a provider; split per span instead.

8. **Question:** How are `PlayerSpeaker` spans and NPCs not in the cast read?
   **Choice:** Narrator voice.
   **Rationale:** The issue excludes the player's voice; ADR-022 says nothing unattributable is guessed. The span type keeps room for a later player voice.
   **Revisit if:** a player-voice issue is opened; map `PlayerSpeaker` to a "You" row.

9. **Question:** What does "spread apart" mean concretely?
   **Choice:** Maximin distance in a spread order: voices sorted by locale/name, then interleaved by group (Kokoro accent+gender prefix, device locale) so consecutive picks differ; plain index strides when there is no metadata (Gemini, ElevenLabs).
   **Rationale:** Device engines and the cloud APIs give no reliable gender or timbre data; groups are the only honest signal available, and the result is deterministic and testable.
   **Revisit if:** manual listening shows picks that sound alike; add curated per-voice traits for Gemini and Kokoro.

10. **Question:** When is the "fewer voices than cast" warning shown, and what does it say?
    **Choice:** When available voices (after the language filter) are fewer than speakers (narrator plus NPCs, player excluded); shown in the Story voices section with a button to the Voice provider control, naming cloud voices only for device or speech-server providers.
    **Rationale:** Matches ADR-022's voice-count policy ("a visible warning pointing to cloud voices") without nagging players who already use cloud or Kokoro voices.
    **Revisit if:** players miss it; also show a one-time note on the play screen's read-aloud button.

11. **Question:** Which engines get per-piece voices and how?
    **Choice:** All four: `setVoice` before a piece when the voice changes; `ClipSpeechEngine.beginPassage` gets an optional per-piece `voices` list and keys by `(text, voice)`; the speech server and Kokoro pass the voice name per request.
    **Rationale:** Required by the issue (device, cloud, local audio); the clip engine currently assumes one voice per passage (`clip_speech_engine.dart:187,205`) and would mis-key otherwise.
    **Revisit if:** `flutter_tts` voice switching proves unreliable on a platform; fall back to one voice there and warn.

12. **Question:** Handle drift for old turns after the cast changes.
    **Choice:** Not solved here; build the cast with the exact ordering of `TurnContext.speakerCast` via one shared function, document the limit, and recommend a separate follow-up issue to persist the handle map per turn.
    **Rationale:** Fixing it changes the ADR-022 prompt/storage contract and belongs with an ADR revisit, not a voice feature.
    **Revisit if:** testers report NPCs speaking each other's lines after casting changes.

13. **Question:** What does a cloud or server voice-list failure do to assignment?
    **Choice:** Fall back to the single saved voice for all speakers, no error toast; the dialog keeps its existing inline error.
    **Rationale:** Acceptance requires no errors with one voice; reading should not fail because a list call did.
    **Revisit if:** ElevenLabs restricted keys (no voices permission) are common; add a hint in the row.

14. **Question:** Should snapshot restore roll voices back?
    **Choice:** No; voices are a preference kept across restore (like director mode), carried by safety copies and branch copies.
    **Rationale:** Rolling back a listening preference with the story state would be surprising.
    **Revisit if:** snapshots are used to share exact campaign state between devices.

15. **Question:** Bundle format version handling.
    **Choice:** Write version 13 only when a campaign has `read_aloud_voices`; accept 13; refuse newer.
    **Rationale:** Same pattern as game master stories (#779): campaigns without the feature remain importable by older apps.
    **Revisit if:** more optional campaign fields arrive; consider a single "extensions" version.

16. **Question:** New ADR?
    **Choice:** No. Add a "Built in #772" note under ADR-022's voice-count policy; update `data-model.md` and `portable-bundle.md`.
    **Rationale:** The decisions (one voice per NPC, spread, override, repeat, warning) were made in ADR-022; this plan implements them and records only mechanics.
    **Revisit if:** the engine contract change (`beginPassage(voices:)`) is judged architectural; add a short ADR-020 amendment.
