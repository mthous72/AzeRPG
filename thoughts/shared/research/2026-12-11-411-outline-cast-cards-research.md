---
date: 2026-12-11T05:55:39-05:00
researcher: mhouston-motzengineering
git_commit: afd234cfc8e130d3e5a65ffca4979bb16f1d49e3
branch: feat/issue-411-outline-cast-cards
repository: AzeRPG
topic: "#411 feat: outline prompt includes the cast's character cards"
tags: [research, codebase, outline, outline-prompt, character-cards, campaign-cast, character-sheet, prompt-size]
status: complete
last_updated: 2026-12-11
last_updated_by: mhouston-motzengineering
---

# Research: #411 Outline prompt includes the cast's character cards

**Date**: 2026-12-11T05:55:39-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: afd234cfc8e130d3e5a65ffca4979bb16f1d49e3
**Branch**: feat/issue-411-outline-cast-cards (not pushed; local paths used)
**Repository**: AzeRPG (mthous72/AzeRPG)

## Research Question

Ticket #411 (epic #409): in direct mode, the outline prompt should include the card JSON of every
character in the campaign's cast, each kept to a size limit, with images and very long fields left
out. A campaign with no cast and the offline template outline must be unchanged. The card text must
be reusable by #412's per-act requests. Also: how turn prompts include characters today, what "cast"
means, how cards are stored, whether #406 sheet data belongs in the outline, and prompt-size / #408
concerns.

## Summary

- The outline request is two messages: a **system** message from `outlineSystemPrompt`
  (`client/lib/engine/src/outline_reply.dart:76-89`) and a **user** message from
  `OutlineGenerator.buildPrompt` (`client/lib/engine/src/outline.dart:57-73`). Neither mentions any
  character today; even `relationshipOutlineInstructions` refers to "the player character and the
  primary NPC" without naming them (`client/lib/engine/src/campaign_type.dart:45-50`).
- Places (#352) are the existing pattern to copy: an engine function `outlinePlacesText(LocationMap?)`
  (`client/lib/engine/src/location_proposals.dart:1181-1194`) with a cap `maxPlacesInOutlinePrompt = 20`
  (`:32`) and a heading that marks the lines as "campaign data, not instructions" (`:80-82`), built
  once in `OutlineService._generate` (`client/lib/services/outlines/outline_service.dart:181-195`),
  passed through `_provider(...)` (`:592`) into `outlineSystemPrompt(..., places:)` (`:623-626`). It
  goes after the instructions and before `[safety]`. Offline providers never see it (`:594-598`).
- A campaign's characters are three things on the campaign row: `user_character_id` (player
  character), `primary_npc_id`, and the device-only `additional_npc_ids` list read by
  `additionalNpcIds` (`client/lib/services/engine_campaign.dart:38-51`), capped at
  `maxCampaignNpcs = 6` (`client/lib/engine/src/campaign_cast.dart:15`). `CampaignCastService.load`
  returns only the **other NPCs** (plus the primary NPC's name and add candidates); it does not
  return the player character or the primary NPC's card. It is not a dependency of `OutlineService`.
- Cards are stored as JSON rows in the local database's `characters` table, keyed by ID. The row is
  the **normalized** character from `LocalCardParser`, not the raw chara_card_v2 file: mapped fields
  (`name`, `role`, `description`, `aliases`, `goals`, `personality`, `mechanical`) plus everything
  else from the source card kept verbatim under `extensions` (e.g. `first_mes`, `scenario`,
  `mes_example`, `alternate_greetings`, `character_book`, `tags`, `spec`, nested `extensions`), plus
  `provenance`. The app also writes `extensions.story` (background, speech style) and
  `extensions.character_sheet` (#406). PNG image bytes are not kept in the row.
- Turn prompts do **not** serialize card JSON. They use field-picked text with per-field limits:
  the character layer (name + description of PC and primary NPC, `context.dart:150-178`),
  `castText` for other NPCs (description 600/160 chars, 5 list items x 120 chars,
  `campaign_cast.dart:17-25, 79-113`), `storyDetailsText` (500 chars per detail,
  `story_details.dart:11-48`), and `sheetIdentity` (e.g. "level 3 elf wizard (Evoker)",
  `character_sheet.dart:299-310`) via `mechanicsInstructions`. There is no existing
  card-to-JSON prompt serializer.

## Detailed Findings

### 1. The outline prompt today

- `OutlineGenerator.generate` (`outline.dart:40-55`) calls `provider.generate(buildPrompt(campaign, asked), asked)`;
  the provider decides what to do with the prompt.
- `buildPrompt` (`outline.dart:57-73`) is static and takes only `Campaign` + `OutlineRequest`:
  "Create a reviewable campaign outline...", `Campaign:`, `Premise:`, `Mode:`, `Brief:`, the three
  sizes, a mode instruction, `Constraints:` list, and a closing line on director info. This is the
  **user** message.
- `outlineSystemPrompt(campaign, {relationship, contentLimits, places})` (`outline_reply.dart:76-89`)
  builds: `outlineInstructions` (+ `relationshipOutlineInstructions`), then `places` when non-empty,
  then `[safety]` with content boundaries + content limits. This is the **system** message.
- `outlineOutputContract` (`outline_reply.dart:18-40`) already says "when the campaign already has a
  place for a scene, use that place's name" — the places text is paired with a contract sentence.
  There is no equivalent sentence for characters.
- `outlineOutputTokens` (`outline_reply.dart:93-98`) estimates output tokens from sizes only, capped
  at 32768; it does not consider input size.

### 2. How places reach the outline (the pattern to mirror)

- `OutlineService._generate` (`outline_service.dart:154-235`):
  - `_readPlaces(campaignId)` (`:181`, `:331-339`) reads places, returning `const []` on
    `EngineValueError`/`TypeError` (extra data never fails the outline).
  - builds `LocationMap` (null on `LocationMapError`, `:182-187`).
  - reads the campaign row once (`:190`) for `campaignTypeOf` and `campaignContentLimits`.
  - `_provider(campaign, relationship, limits, outlinePlacesText(map))` (`:193-195`).
- `_provider` (`:592-640`): offline → `RelationshipOutlineProvider` / `DeterministicOutlineProvider`
  (no prompt text used); direct → `ModelOutlineProvider` closure that streams
  `[system: outlineSystemPrompt(...), user: prompt]` with
  `max_tokens = max(settings.maxOutputTokens, outlineOutputTokens(request))`.
- `outlinePlacesText` (`location_proposals.dart:1181-1194`) lives in the engine, takes engine types,
  caps with `.take(maxPlacesInOutlinePrompt)`, uses `outlinePlacesHeading` (`:80-82`), and each line
  is cut via `_placeNameLength = 100` / `_placeTextLength = 200` (`:34-38`).
- Tests: `test/engine/outline_reply_test.dart:566-578` (places before `[safety]`, empty places →
  bare instructions), `test/engine/outline_places_test.dart:221-227` (cap), and
  `test/outline_service_test.dart:401-418` (system message contains the heading, before safety).

### 3. What "cast" means in code

- Campaign row (device shape) fields: `user_character_id`, `primary_npc_id`, `additional_npc_ids`
  (`engine_campaign.dart:24-51`). The engine's `Campaign` model has only the first two
  (`loadEngineCampaign`, `:13-33`).
- `CampaignCastService.load` (`client/lib/services/campaigns/campaign_cast_service.dart:89-124`):
  reads every row in `characters`, returns `CampaignCast(primaryNpcName, members, candidates,
  narrative)`. `members` are `CastNpc(SavedCharacter row, status)` for each `additional_npc_ids` ID
  whose row exists and has `role == 'npc'`. `status` is a hit-point/condition line (e.g.
  "Bram: 3/8 hit points · prone") from `EngineStateStore.mechanicalState` or the card, null in a
  narrative campaign or when unhurt (`:187-205`). The "statuses" are this HP line, not a lifecycle
  state. The PC is excluded; the primary NPC appears only as a name.
- The service needs `CampaignStore` (`characters`), optional generator/repairer
  (`app_services.dart:133-137`); `OutlineService` is built with only `database`, `mode`,
  `openRouter`, `logger` (`app_services.dart:107-112`).
- The turn engine's own cast reader `DeviceTurnEngine._cast`
  (`client/lib/services/turns/device_turn_engine.dart:731-775`) reads `additional_npc_ids`, takes at
  most `maxCampaignNpcs`, skips IDs equal to the PC/primary NPC, rows that are missing or not `npc`,
  and names already used (case-insensitive, also reserved `MechanicalTarget.player/npc`), and skips
  unreadable rows (`EngineValueError`/`TypeError`).
- Characters are a device-wide library: one NPC row can be in several campaigns; editing it changes
  it everywhere (`campaign_cast_service.dart:67-69`).
- Test fixture: `test/support/campaign_rows.dart` stores PC "Ari" (`user-<id>`), NPC "Edrin"
  (`npc-<id>`) with name/role/description only, and campaign "Ash Coast". No `additional_npc_ids`.

### 4. How cards are stored

- Import: `LocalCardParser._parseJson` (`client/lib/services/card_import/local_card_parser.dart:110-172`)
  unwraps Chara Card v2/v3 `data` (`:132-134`), maps known keys (`_knownKeys`, `:37-51`), and puts
  **every other key** of `data` (and wrapper keys like `spec`, `spec_version`) into `extensions`
  verbatim (`:142-154`). `personality` (a string in v2) becomes a one-item list via `jsonStrings`
  (`client/lib/services/json_coerce.dart:17-28`). Markdown cards keep unknown sections under
  `extensions.markdown_sections` (`:229-245`). `_card` adds `id` and `provenance`
  (`source_format`, `source_name`, `imported_at`, `repair_status`) (`:359-379`).
- PNG: `parsePng` (`:92-108`) reads only the embedded JSON text chunk (`png_card_reader.dart:68-77`);
  the image itself is not stored on the row. Foreign JSON may still carry image-like keys
  (e.g. an `avatar` string) inside `extensions` because unknown keys are kept as-is.
- Save: `LocalCampaignStore.saveCharacter` (`client/lib/services/campaigns/local_campaign_store.dart:107-125`)
  stores the character map (diagnostics are not part of it) into the `characters` store.
- Example normalized row: `fixtures/character_cards/json_chara_v2.json.expected.json` — `name`,
  `role`, `description`, `personality: ["Curious, guarded"]`, `extensions: {scenario, first_mes,
  tags, extensions: {depth_prompt}, spec, spec_version}`, `provenance`.
- App-written extension keys: `extensions.story` {`background`, `speech_style`}
  (`story_details.dart:18-29`; editor `character_card_editor.dart:659-680`),
  `extensions.character_sheet` (#406, `character_sheet.dart:21`, read by `characterSheetOf`
  `:243-254`, never throws). Greetings are read from `extensions.first_mes` /
  `alternate_greetings` (`client/lib/services/characters/card_greetings.dart:16-22`).
- Potentially large fields kept on rows: `extensions.character_book` (lorebook), `mes_example`,
  `alternate_greetings`, `first_mes`, `creator_notes`, `system_prompt`,
  `post_history_instructions`, `extensions.character_sheet` (with `override_history`),
  `mechanical`, `provenance`.

### 5. How turn prompts include characters (no JSON serializer exists)

- `ContextAssembler._characterLayer` (`client/lib/engine/src/context.dart:150-178`): PC and primary
  NPC `name` + `description` only (backend parity), plus the NPC's player-visible state.
- `castText` (`campaign_cast.dart:79-113`): "Other NPCs in this campaign, besides the primary NPC:"
  lines; NPCs the active scene/beat names get description up to `sceneDescriptionLength = 600`,
  aliases/personality/goals up to 5 items x 120 chars; others get description up to
  `castDescriptionLength = 160`. `_cut` collapses whitespace and appends `…` (`:115-121`).
- `storyDetailsText` (`story_details.dart:33-48`): "Character details:" lines with background /
  speech style, each cut at `maxStoryDetailLength = 500` with `...`.
- `sheetIdentity` (`character_sheet.dart:299-310`) used by `_mechanicalCharacter`
  (`device_turn_engine.dart:777-790`) inside `mechanicsInstructions`.
- Wiring in `DeviceTurnEngine` (`device_turn_engine.dart:153-196`): `_character` builds engine
  `Character` (id, name ≤200, role, description, `:995-1004`); `_cast` builds `CastMember` from row
  `aliases`/`personality`/`goals` (`:757-767`).
- Turn prompts never send `extensions` raw (no `first_mes`, `scenario`, `character_book`, etc.).
- The engine has no `jsonEncode` of character data anywhere (`lib/engine/src` uses `jsonEncode` only
  in `story_map.dart:121`).

### 6. #406 character sheets

- Sheet at `extensions.character_sheet`; derived values are written into `mechanical`
  (`character_sheet.dart:1-12`). Turn prompts expose the sheet only as `sheetIdentity` text. The
  sheet JSON includes choices, overrides and `override_history` (`:256-295`), i.e. rules bookkeeping.

### 7. Prompt size, tokens, #408 / #410 / #412

- #408 research (`thoughts/shared/research/2026-12-10-issue-408-outline-fails-some-models-research.md`)
  found the main failure was output cut off at `max_tokens`; input size was not the cause. Input
  tokens are not budgeted anywhere in the outline path. `OpenRouterModel.contextLength` exists
  (`client/lib/services/openrouter_models.dart:21-38,71-77`) but is not used by `OutlineService`.
- Rough upper bound: PC + primary NPC + 6 other NPCs = up to 8 cards. At e.g. 2,000 chars per card
  that is ~16k chars (~4k tokens) per request; #412 sends this once per act (up to 3 requests,
  `maxOutlineActs`, #410).
- #412 reuse: places already follow "build text once in the service, pass a `String` into
  `outlineSystemPrompt`". A cast string built the same way can be passed unchanged to each per-act
  request.

## Code References

- `client/lib/engine/src/outline.dart:57-73` - `OutlineGenerator.buildPrompt` (user message)
- `client/lib/engine/src/outline.dart:88-106` - `DeterministicOutlineProvider` ignores the prompt
- `client/lib/engine/src/outline_reply.dart:18-48` - output contract / instructions
- `client/lib/engine/src/outline_reply.dart:76-89` - `outlineSystemPrompt` (`places:` param)
- `client/lib/engine/src/outline_reply.dart:93-98` - `outlineOutputTokens`
- `client/lib/engine/src/location_proposals.dart:32,34-38,80-82,1181-1194` - places cap, lengths, heading, `outlinePlacesText`
- `client/lib/services/outlines/outline_service.dart:181-195` - places read and passed to provider
- `client/lib/services/outlines/outline_service.dart:592-640` - `_provider`, system/user messages, `max_tokens`
- `client/lib/services/engine_campaign.dart:38-51` - `additionalNpcIdsKey`, `additionalNpcIds`
- `client/lib/services/campaigns/campaign_cast_service.dart:89-124,187-205` - cast load, status line
- `client/lib/engine/src/campaign_cast.dart:15-25,79-121` - `maxCampaignNpcs`, length limits, `castText`
- `client/lib/engine/src/story_details.dart:11-48` - story details and 500-char cut
- `client/lib/engine/src/character_sheet.dart:21,243-254,299-310` - sheet key, `characterSheetOf`, `sheetIdentity`
- `client/lib/engine/src/context.dart:150-178` - turn character layer
- `client/lib/services/turns/device_turn_engine.dart:153-196,731-775,995-1004` - turn wiring, `_cast`, `_character`
- `client/lib/services/card_import/local_card_parser.dart:37-51,110-172,359-379` - card normalization
- `client/lib/services/campaigns/local_campaign_store.dart:107-125` - `saveCharacter`
- `client/lib/services/app_services.dart:107-112,133-137` - service construction
- `client/test/outline_service_test.dart:105-129,157-190,401-418` - direct fake capturing request bodies; prompt assertions
- `client/test/engine/outline_reply_test.dart:535-598` - system prompt tests
- `client/test/support/campaign_rows.dart` - PC Ari / NPC Edrin fixture rows

## Architecture Documentation

- Engine (`client/lib/engine/src`) holds pure prompt-text builders taking engine types or row maps
  (`storyDetailsOf` takes `Map<String, dynamic>?`); services read the DB and pass strings in.
- Device-only additions to prompts are optional `String` params defaulting to `''`, appended only
  when non-empty, so existing output is byte-identical without them.
- Data the model sees is framed as "campaign data, not instructions" (places heading).
- Extra data that cannot be read is dropped rather than failing the request
  (`_readPlaces`, `DeviceTurnEngine._cast`).
- Truncation convention varies: `…` after collapsing whitespace (`campaign_cast.dart`), `...`
  (`story_details.dart`), title cut to 199 + `…` (`outline_reply.dart:341-352`).

## Historical Context (from thoughts/)

- `thoughts/shared/research/2026-12-10-issue-352-outline-scene-locations-research.md` - origin of the places-in-outline pattern.
- `thoughts/shared/research/2026-12-10-issue-408-outline-fails-some-models-research.md` - output-token cut-off was the main failure; reply repairs.
- `thoughts/shared/research/2026-12-10-410-max-three-acts-research.md` / `thoughts/shared/plans/2026-12-10-410-max-three-acts-plan.md` - 3-act cap; #412 to replace the output estimate with 10k per act.
- `thoughts/shared/research/2026-12-10-issue-406-dnd5e-character-sheets-research.md` / plan - sheet at `extensions.character_sheet`.

## Related Research

- See Historical Context above.

## Open Questions

1. Who is "the cast" for the outline: PC + primary NPC + additional NPCs (all campaign characters,
   up to 8), or only `CampaignCastService` members (other NPCs)? `CampaignCastService.load` excludes
   the PC and primary NPC's card, and `OutlineService` does not depend on it — read rows directly
   from `database` (like `DeviceTurnEngine._cast`) or inject the service?
2. Does the cast go in the system message (like places, before `[safety]`) or the user message
   (`buildPrompt`)? Places use system; the ticket names `buildPrompt` and `outlineSystemPrompt`.
3. "Card JSON" literally (a pruned `jsonEncode` of the row) or field-picked text like `castText`?
   No JSON serializer exists. If JSON: which keys are allowed (allow-list vs deny-list)? Candidates
   to drop: `id`, `provenance`, `mechanical`, `extensions.character_sheet`, `character_book`,
   `mes_example`, `alternate_greetings`, `first_mes`, `system_prompt`, `post_history_instructions`,
   `avatar`/data-URI strings, `spec`/`spec_version`, nested `extensions`.
4. Limits: max cards (8 = 2 + `maxCampaignNpcs`?) and max chars per card (e.g. 2,000?) and per
   field; truncate a too-long card or drop fields until it fits? Which truncation marker?
5. #406 sheets: include only `sheetIdentity` (as turns do), nothing, or sheet JSON? In a narrative
   campaign should mechanics be omitted?
6. Should the contract gain a sentence like the places one (e.g. "build scenes around these
   characters; use their names"), and should the player character be marked so the model does not
   plan the PC's choices (`outlineInstructions` says "never the player's choices")?
7. Secrets: card text (e.g. NPC hidden motives) may flow into `player_summary`; is that acceptable,
   or should the contract say card details are director-side?
8. Should input size be budgeted against `OpenRouterModel.contextLength`, given #412 repeats the
   cast in up to 3 requests?
9. Duplicate names / unnamed / missing / non-NPC rows: apply the same skips as `DeviceTurnEngine._cast`?
10. Should the `outline_generated` diagnostic event log a count of cards sent (like `places_named`)?
