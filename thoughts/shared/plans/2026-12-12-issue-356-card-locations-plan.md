# Locations from Imported Character Cards Implementation Plan

Issue [#356](https://github.com/mthous72/AzeRPG/issues/356), part of epic
[#476](https://github.com/mthous72/AzeRPG/issues/476). Branch `feat/issue-356-card-locations`,
based on `dev/epic-476-context` at `bb145a0` (schema v8, bundle format 7). The PR goes into
`dev/epic-476-context`, not main. #474 (lorebook entries as Lore facts) builds on this issue's
entry reader and review; #357 (standalone World Info files) reuses both later.
Research: `thoughts/shared/research/2026-12-12-issue-356-card-locations-research.md` (written at
`bb145a0`; its claims were re-checked for this plan, see "Current State Analysis").
Paths are relative to `client/` unless they start with `docs/`, `fixtures/`, `thoughts/` or
`tools/`. #494 is being built in parallel: this plan does not touch `tool/playtest/` or
`fixtures/campaigns/long-campaign/`.

## Overview

Character cards often describe places: Chara Card v2/v3 cards carry an embedded lorebook
(`character_book`) that the importer keeps, unread, under the character's `extensions`. This plan:

1. **Reads** the embedded lorebook (JSON and PNG cards; the reader also takes #357's World Info
   shape) and a new `# Locations` section of Markdown cards into one entry list, with limits and
   card diagnostics for skipped and shortened entries.
2. **Reviews** the entries right after a card is picked, in both the Advanced and the simple
   import flows: the player ticks which entries are places, with **Show all from the start**. In
   direct mode one model request pre-ticks likely places; offline nothing is pre-ticked
   (Markdown `# Locations` items are always pre-ticked). The review result is a per-entry choice
   (`place` / `skip`) that #474 extends with `lore`.
3. **Stores** the chosen places in the character's payload (`extensions.lorebook_review`); no
   schema or bundle change.
4. **Copies** them into a campaign's `locations` (source `card`, hidden unless Show all,
   unconnected) when a campaign starts with the character, and when an NPC joins the cast later.
   Names and aliases that collide merge into the existing place.
5. **Re-reviews** earlier imports from the card editor (the Places section of the card details).

## Current State Analysis

Verified at `bb145a0`:

- `LocalCardParser._parseJson` (`lib/services/card_import/local_card_parser.dart:110-172`) maps
  `_knownKeys` (:38-52) and puts every other key of `data` into `extensions` (:144-147), wrapper
  keys with `putIfAbsent` (:148-154). So `data.character_book` is `extensions.character_book`,
  read by nothing. PNG cards go through the same path (:92-108).
- `parseMarkdown` (:177-246) keeps an unknown heading in `extensions.markdown_sections` with an
  `unsupported_field` warning (:215-223). `_sections` (:253), `_items` (:280), `_listMarker`
  (:249) exist. `_card` (:359-379) sets `repair_status: needs_review` when any diagnostic exists.
- `DiagnosticCode` (`lib/services/characters/character_card.dart:27-36`) has no code for skipped
  or shortened lorebook entries. `blocksAttach` (:93) is errors only.
- `CharacterCardEditor` (`lib/services/characters/character_card_editor.dart`) builds the saved
  character from `_original.character` (`_characterFromDraft`, :560), so unknown extensions are
  kept; it keeps a separate draft for the sheet (`_sheetDraft`, `_sheetChangedFrom`) that feeds
  `isDirty` (:374-378) and `hasEditsExcept` (:382-387). `save` (:468-495) marks an imported card
  `repaired` whenever the character differs from the original.
- `CharacterSetupPage` (`lib/screens/character_setup_page.dart`): Advanced `_import` (:290-316)
  previews then `_editor.replace(card)`; simple `_chooseCard` (:321-376) previews, checks
  `problemWith`, then shows `CardImportReview` (:435-483); `_attach` (:389-406) saves the
  editor's card. `CharacterCardEditorView.details` (`lib/screens/character_card_editor_view.dart:27`)
  lists Diagnostics (:517), Source and preserved extensions (`_preserved`, :480-500).
- Callers: `CampaignCreationPage._setup` (:104-127, Advanced) and `_import` (:205-212, simple);
  `CampaignCastPage._add` (:96-133), `_addCard` (:137-152), `_edit` (:154-168, the only place a
  saved character is edited, via `initial:`). `main.dart:267` builds `CampaignCreationPage`;
  `conversation_page.dart:374` builds `CampaignCastPage`.
- `LocalCampaignStore.createCampaign` (`lib/services/campaigns/local_campaign_store.dart:61-103`)
  stores ids only and saves through `_campaigns.save` (`database.put`, same `_row` as
  `applyChanges`: `local_database_io.dart:467-473, 606-630`). `CampaignCastService.add`
  (`lib/services/campaigns/campaign_cast_service.dart:180-230`) writes the campaign row with
  `_database.put`.
- Places: `LocationSource.card` exists (`lib/engine/src/locations.dart:49-65`), `visibility`
  defaults to `director`, names/aliases are 1-200 chars, description ≤2000 (:112-113, :183-206).
  `applyStoryPlaces` (`lib/engine/src/location_proposals.dart:470-700`) is the bulk-add model:
  `_Origin` (:1060), `_change` (:1109; drops an alias another place owns, :1163), one
  `LocationMap` rebuilt per change, layout once at the end. `StoryMapBuilder.keep`
  (`lib/services/places/story_map_builder.dart:301-340`) writes with one `applyChanges` of
  `LocationRows.of` rows and logs counts. `StoryMapReviewDialog`
  (`lib/screens/widgets/story_map_review_dialog.dart`) is the review pattern.
- Hidden places reach the narrator through `hiddenPlacesText` (`location_proposals.dart:1430`,
  at most 8, by relevance); reveal is model-driven (#346, :1302-1311); no name matching.
- Model routing: `ModelTask.characters` with `forDefaults` before a campaign exists, as
  `OpenRouterCardRepairer.routed` does (`lib/services/characters/card_repair.dart:215-258`);
  `AppServices` gates model helpers on mode (`lib/services/app_services.dart:246-310`).
- `outline_cast.dart:54-72` denies `character_book` from outline prompts; nothing else in a turn
  prompt reads arbitrary extensions (`story_details.dart:20` reads only `extensions.story`).
- `cardGreetings` (`lib/services/characters/card_greetings.dart:15-26`) also reads
  `extensions.unmapped_fields.*` (cards saved by the old backend editor or bundles), and
  `fillCardMacros` (:47-53) fills `{{char}}`/`{{user}}`.
- `docs/architecture/portable-bundle.md:96` says "currently 6"; the code and the table say 7.
- `fixtures/character_cards/` has 18 cards, none with a lorebook; `test/card_fixtures_test.dart:76`
  expects at least 18.

## Desired End State

- A v2/v3 JSON or PNG card with a `character_book`, or a Markdown card with `# Locations`, opens a
  place review right after it is picked (Advanced and simple flows). Direct mode pre-ticks the
  likely places with one `characters` model request; offline nothing is pre-ticked except
  Markdown locations. The player can tick **Show all from the start**.
- The chosen places are saved in the character's payload as `extensions.lorebook_review`. Cards
  with no lorebook, or a review skipped, are saved exactly as today.
- Starting a campaign copies the places of the player character, the primary NPC and the other
  NPCs into the campaign's `locations` in the same transaction as the campaign row: source
  `card`, `kind: other`, `heard_of`, no parent or links, `director` visibility unless that
  character's review said Show all. An NPC that joins later brings its places the same way.
  Name/alias collisions merge into the existing place (new aliases only) and are counted in the
  log.
- Skipped (disabled, unnamed, over the limit) and shortened entries are reported as card
  diagnostics and on the review screen.
- An earlier import's lorebook can be reviewed from the card details' Places section; doing so
  from a campaign's cast page copies the result into that campaign.
- `pwsh tools/check.ps1` passes. The done-when is covered by a sanitized fixture
  (`fixtures/character_cards/json_chara_v2_lorebook.json`) and a test that starts a campaign from
  it and finds the chosen places in the Places list.

### Key Discoveries:

- The character payload is free JSON stored whole, and characters travel as raw rows in bundles,
  so a key under `extensions` needs no schema or format bump (`local_database_io.dart:27`,
  `campaign_bundle.dart:437, 454`).
- `_change` with an `_Origin` already enforces name/alias uniqueness by `locationKey` and drops
  colliding aliases; passing only `{name, aliases}` for a place that already exists guarantees no
  description or visibility is overwritten, whatever the existing place's source.
- `put` and `applyChanges` write the same row shape, so the campaign row and its card places can
  be written in one `applyChanges` transaction.
- The editor's sheet draft is the model for a lorebook-review draft: it feeds `isDirty`, so the
  simple flow's `_attach` saves it with no new save path.

## What We're NOT Doing

- Not building #357 (World Info file import, Places-list action, `lorebook` source in the UI);
  the reader accepts its shape and the engine merge takes a `source`, nothing more.
- Not building #474 (Lore choice, world facts, keyword triggers); the choice enum has only
  `place` and `skip`.
- No name-matching reveal: card places are revealed by the model's proposals and moves, as today
  (#346).
- No schema bump, no bundle format bump, no new `LocationSource` value.
- Not copying places into existing campaigns automatically (only through a cast-page re-review).
- Not removing a place from campaigns when it is unticked in a later review.
- Not placing card places on the map relative to each other (no parent, links or kinds from the
  lorebook); not changing `maxHiddenPlacesInPrompt`.
- Not sending lorebook text in turn or outline prompts beyond what `hiddenPlacesText` /
  `knownPlacesText` already send for stored places.
- Not touching `tool/playtest/` or `fixtures/campaigns/long-campaign/` (#494).

## Implementation Approach

Pure reader and parser first (with fixtures), then the review model, the editor draft and the
model request, then the engine merge and the campaign copy, then the UI and wiring, then docs.
Each phase ends green on `pwsh tools/check.ps1`.

---

## Phase 1: Entry Reader, Markdown Locations and Diagnostics

### Overview

One reader turns an embedded lorebook, a World Info object or a Markdown `# Locations` body into
`LorebookEntry`s. The parser recognizes `# Locations` and adds aggregated diagnostics. Fixtures
cover both.

### Changes Required:

#### 1. The reader

**File**: `lib/services/card_import/lorebook_reader.dart` (new)

```dart
/// The most lorebook entries read from one card; later ones are skipped.
const maxLorebookEntries = 100;
/// The most trigger keywords kept per entry (they become a place's aliases).
const maxLorebookKeys = 8;
/// An entry's longest name and keyword, as a place's name (200).
const maxLorebookNameLength = 200;
/// An entry's longest content, as a place's description (2000).
const maxLorebookContentLength = 2000;

/// What an entry was read from.
enum LorebookShape { embedded, worldInfo, markdown }

/// One lorebook entry as the review and #474 need it.
class LorebookEntry {
  final int index;          // its position in [LorebookRead.entries]
  final String name;        // '' when it has none (not reviewable)
  final List<String> keys;  // plain keywords, not the name
  final String content;
  final bool enabled;
  final bool constant;
  final bool declaredPlace; // a Markdown `# Locations` item
  final Map<String, dynamic> extensions; // the entry's own `extensions`, as is
}

class LorebookRead {
  final LorebookShape shape;
  final List<LorebookEntry> entries; // every entry up to the limit, disabled ones too
  final int overLimit;   // entries beyond maxLorebookEntries, not read
  final int shortened;   // entries whose name, keys or content were cut
  final bool unreadable; // the book was there but not an object with entries
  int get disabled;      // entries with enabled == false
  int get unnamed;       // enabled entries with no name
  /// Enabled entries with a name: the ones the review lists.
  List<LorebookEntry> get reviewable;
  bool get isEmpty;      // reviewable.isEmpty
}

/// [book] as an embedded `character_book` (`entries` a list, `keys`, `name`,
/// `enabled`) or a World Info file (`entries` an object keyed by number,
/// `key`, `comment`, `disable`). Never throws.
LorebookRead readLorebook(Object? book);

/// The `# Locations` body of a Markdown card (see below). Never throws.
LorebookRead readMarkdownLocations(String body);

/// The lorebook of a saved or previewed character: `extensions.character_book`,
/// else `extensions.unmapped_fields.character_book`, else
/// `extensions.markdown_locations`. Null when it has none.
LorebookRead? lorebookOf(Map<String, dynamic> character);
```

Rules:
- Entries: a list in order, or an object's values ordered by numeric key (non-numeric keys after,
  in key order). A non-object entry is counted unnamed and skipped.
- Name: `name`, else `comment`, else the first plain keyword; trimmed, whitespace runs collapsed,
  cut to 200 (counts as shortened).
- Keys: `keys` (list) or `key` (list or comma-separated string); each trimmed; a key written as a
  regular expression (`/…/flags`) is dropped; keys equal to the name or to an earlier key by
  `locationKey` are dropped; at most 8, each ≤200 (cut keys and dropped extras count as
  shortened). `secondary_keys` are ignored.
- Content: lines starting with `@@` (v3 decorators) removed, trimmed, cut to 2000 (shortened).
  Macros are kept as written (filled at copy time).
- `enabled`: `enabled` when a bool, else `!disable` when a bool, else true. `constant`: `== true`.
- Order, position, depth, probability, recursion, `insertion_order`, `priority`, `selective`,
  `use_regex`, `case_sensitive` are ignored.

Markdown `# Locations` (also `# Places`) body:
```
- Ashford Market: A square of stalls under striped awnings. (also: the market, Ashford Square)
- The Drowned Chapel: Half sunk in the marsh.
  Bells are heard at low tide.
- Saltgate Road
```
Each list item is an entry: the text before the first `:` is the name, the rest the description;
a trailing `(also: a, b)` gives keywords. Non-list lines continue the previous item's description
(joined with a space). Entries are `enabled`, `declaredPlace: true`, same limits.

#### 2. Parser

**File**: `lib/services/card_import/local_card_parser.dart`

- `parseMarkdown`: a heading normalizing to `locations` or `places` stores its raw body in
  `extensions.markdown_locations` (a String; a second such section is appended after a blank
  line, not reported as a conflict). No `unsupported_field` warning for it.
- `_parseJson` and `parseMarkdown`: after building `extensions`, call
  `lorebookDiagnostics(lorebookOf(character))` and append its diagnostics.

**File**: `lib/services/card_import/lorebook_reader.dart`

```dart
/// Card diagnostics for [read]: one `lorebook_entry_skipped` warning
/// counting disabled, unnamed and over-the-limit entries, one
/// `lorebook_entry_shortened` warning, and an `unsupported_field` warning
/// when the lorebook could not be read. field_path `character.lorebook`,
/// requires_review false. Empty when nothing was skipped or cut.
List<Map<String, dynamic>> lorebookDiagnostics(LorebookRead? read);
```

Messages (only the non-zero parts):
`2 lorebook entries were skipped: 1 disabled, 1 without a name.` /
`40 lorebook entries beyond the first 100 were skipped.` (folded into the same message) /
`3 lorebook entries were shortened to fit.` / `The card's lorebook could not be read.`

**File**: `lib/services/characters/character_card.dart`: `DiagnosticCode` gains
`lorebookEntrySkipped('lorebook_entry_skipped')` and
`lorebookEntryShortened('lorebook_entry_shortened')`; update the enum doc ("the backend's codes,
plus the lorebook codes added on device in #356").

#### 3. Outline prompt

**File**: `lib/engine/src/outline_cast.dart`: `_deniedExtensions` gains `'lorebook_review'` and
`'markdown_locations'` (card places reach outlines through `outlinePlacesText` once copied).

#### 4. Fixtures

**Files**: `fixtures/character_cards/json_chara_v2_lorebook.json` (+ `.expected.json`),
`fixtures/character_cards/markdown_locations.md` (+ `.expected.json`),
`fixtures/character_cards/README.md`.

- `json_chara_v2_lorebook.json`: an original, sanitized v2 card (NPC "Wren Halloway", harbor
  pilot) with `data.character_book` = `{name, scan_depth, token_budget, recursive_scanning,
  extensions: {}, entries: [...]}` and seven entries written for this fixture: two places
  (`Ashford Market` with keys `["market", "Ashford Square"]`; `The Drowned Chapel` with
  `["chapel"]`), a person (`Captain Ilsa Brand`), a faction (`The Tidewardens`), a disabled
  place (`Old Lighthouse`, `enabled: false`), a place named only by `comment`
  (`Saltgate Road`, keys `["/salt(gate)?/i", "the road"]`), and a `constant` history entry whose
  content starts with an `@@depth 4` line. Each entry has `keys, content, extensions, enabled,
  insertion_order`, plus `name`/`comment`/`id`/`priority`/`position` as the spec allows.
  Expected: `character_book` kept whole under `extensions`, and one diagnostic
  `lorebook_entry_skipped` / warning / `1 lorebook entry was skipped: 1 disabled.` /
  `character.lorebook` / requires_review false; `repair_status: needs_review`.
- `markdown_locations.md`: name, role NPC, description and a `# Locations` section with three
  items (one with `(also: …)`, one with a continuation line). Expected:
  `extensions.markdown_locations` holds the raw body; no diagnostics.
- README: a "Lorebooks" paragraph documenting the embedded `character_book` shape and the
  `# Locations` format, and that the cards are written for the fixtures (ADR-005).
- `test/card_fixtures_test.dart:76`: at least 20.

### Success Criteria:

#### Automated Verification:
- [x] New `test/lorebook_reader_test.dart` passes: embedded and World Info shapes give the same
      entries; name fallback (`name` → `comment` → first key); regex keys and name-equal keys
      dropped; 8-key cap; `@@` lines removed; 2000/200 cuts counted as shortened; disabled and
      unnamed counted; entries beyond 100 counted, not read; unreadable shapes (`entries` a
      string, book a list) never throw; `unmapped_fields.character_book` is found; Markdown
      items, `(also: …)`, continuation lines.
- [x] `test/local_card_parser_test.dart` gains: `# Locations` gives `markdown_locations` and no
      warning; diagnostics appear for a card with a disabled entry and none for a clean lorebook.
- [x] `cd client; flutter test test/card_fixtures_test.dart test/card_parser_parity_test.dart test/engine/outline_cast_test.dart` passes (outline test: both new keys are denied).
- [x] `pwsh tools/check.ps1` passes.

#### Manual Verification:
- [ ] None.

---

## Phase 2: Review Model, Stored Shape, Editor Draft and the Pre-Tick Request

### Overview

The per-entry choice, the stored `extensions.lorebook_review`, the editor's draft of it, and the
direct-mode model request that suggests choices.

### Changes Required:

#### 1. Choices and the stored review

**File**: `lib/services/characters/lorebook_review.dart` (new)

```dart
/// The extension key that holds what the player chose from a card's lorebook.
const lorebookReviewKey = 'lorebook_review';

/// What the player does with one entry. #474 adds `lore`.
enum LorebookChoice {
  place('place'),
  skip('skip');
  const LorebookChoice(this.wire);
  final String wire;
  static LorebookChoice? fromWire(Object? wire);
}

/// The review screen's result: a choice per reviewable entry index, and
/// whether the places are shown from the start.
class LorebookReview {
  const LorebookReview({required this.choices, required this.showAll});
  final Map<int, LorebookChoice> choices;
  final bool showAll;
}

/// A place kept with a character.
class CardPlace {
  final String name;
  final List<String> aliases;
  final String description;
}

/// `extensions.lorebook_review` as stored:
/// {"version": 1, "reviewed_at": "<timestamp>", "show_all": false,
///  "places": [{"name": "...", "aliases": ["..."], "description": "..."}]}
class StoredLorebookReview {
  final String reviewedAt;
  final bool showAll;
  final List<CardPlace> places;
  /// The stored review of [character], or null when it has none or it
  /// cannot be read (then nothing is copied).
  static StoredLorebookReview? of(Map<String, dynamic> character);
  /// Built from the entries of [read] that [review] marks place.
  factory StoredLorebookReview.from(LorebookRead read, LorebookReview review, {required String now});
  Map<String, dynamic> toJson();
  /// The initial choice for each reviewable entry of [read] when the review
  /// is opened again: place where a stored place has its name (by
  /// `locationKey`), else skip.
  Map<int, LorebookChoice> choicesFor(LorebookRead read);
}
```

`of` reads leniently: `version == 1`, `places` a list of objects with a non-empty String `name`;
other items are left out; unknown keys are ignored (so #474 can add `lore`).

#### 2. Editor draft

**File**: `lib/services/characters/character_card_editor.dart`

- `_reviewDraft` (a `StoredLorebookReview?`) loaded in `_loadDraft` from the card.
- `StoredLorebookReview? get lorebookReview`; `void applyLorebookReview(StoredLorebookReview
  review)` sets the draft and notifies.
- `isDirty` and `hasEditsExcept` also compare the review draft with `_saved` / `_original`
  (JSON equality).
- `_characterFromDraft` writes `extensions.lorebook_review` from the draft (or removes it when
  null) before the narrative/rules branches.
- `save`: the `repaired` check compares the characters without `extensions.lorebook_review`, so
  choosing places does not mark a card repaired.

#### 3. The pre-tick request

**File**: `lib/services/characters/lorebook_suggester.dart` (new)

```dart
/// Suggests a choice for each lorebook entry.
abstract interface class LorebookSuggester {
  /// Choices by entry index for [entries] of [characterName]'s card. Throws
  /// when the model cannot be asked or its reply cannot be read.
  Future<Map<int, LorebookChoice>> suggest(List<LorebookEntry> entries,
      {required String characterName});
}

/// One request to the provider and model chosen for character cards.
class ModelLorebookSuggester implements LorebookSuggester {
  ModelLorebookSuggester.routed(TaskModels models,
      {String? campaignId, DiagnosticLogger logger = const DiagnosticLogger()});
}

const lorebookSuggestInstructions = ...; // system message
String lorebookSuggestMessage(List<LorebookEntry> entries, String characterName);
Map<int, LorebookChoice> parseLorebookSuggestions(String reply, Set<int> indexes);
```

- Task: `forDefaults(ModelTask.characters)` when `campaignId` is null, else
  `forCampaign(campaignId, ModelTask.characters)`; `InferenceException` → `task.explain(error)`,
  as `OpenRouterCardRepairer`.
- System message: "You sort the entries of a character card's lorebook. A place is a location
  someone could be in or travel to: a region, settlement, building, room or wild area. People,
  factions, items, events and history are not places. Return only JSON:
  `{"entries": [{"index": <n>, "choice": "place" or "skip"}]}`. List every entry once."
- User message: the character's name, then one line per reviewable entry:
  `<index>. <name> (keywords: a, b, c): <content>`, name/keywords/content flattened to one line
  (whitespace collapsed), content cut to 300 characters. At most 100 entries (the reader's cap),
  so the message stays under ~45,000 characters.
- Parser: lenient like `parseStoryMapReply` (code fences and text around the object tolerated);
  items with an unknown index or choice are ignored; missing entries are `skip`; a reply with no
  readable object throws `FormatException`.
- Logs `lorebook_places_suggested` with `entries`, `places`, `failed` (counts and a bool only).

### Success Criteria:

#### Automated Verification:
- [x] New `test/lorebook_review_test.dart`: `StoredLorebookReview.from` keeps only `place`
      entries with name, keys as aliases, content as description; `toJson`/`of` round-trip;
      `of` ignores unreadable items and unknown keys; `choicesFor` matches by `locationKey`.
- [x] `test/character_card_editor_test.dart` gains: applying a review makes the editor dirty;
      saving writes `extensions.lorebook_review` and keeps `character_book`; `repair_status`
      stays `original` when only the review changed; `undo` drops an unsaved review; narrative
      and rules editors both write it.
- [x] New `test/lorebook_suggester_test.dart` (fake `TaskModels`): uses `forDefaults` without a
      campaign and `forCampaign` with one; the message cuts content at 300 and flattens newlines;
      parser handles fences, unknown indexes, bad choices, missing entries; an unreadable reply
      throws; the log event holds counts only.
- [x] `pwsh tools/check.ps1` passes.

#### Manual Verification:
- [ ] None.

---

## Phase 3: Engine Merge and the Campaign Copy

### Overview

An engine function adds card places to a campaign's map with the merge rules, and a service
copies every campaign character's places when a campaign is created or an NPC joins.

### Changes Required:

#### 1. Engine

**File**: `lib/engine/src/location_proposals.dart` (beside `applyStoryPlaces`, since `_change`
and `_Origin` are private there)

```dart
/// A place imported with a card (#356) or a lorebook (#357).
typedef ImportedPlace = ({
  String name,
  List<String> aliases,
  String description,
  bool visible,
});

/// What [applyImportedPlaces] did, per place in the order given.
abstract final class ImportedPlaceOutcome {
  static const created = 'created';
  static const merged = 'merged';      // matched a known place and gained aliases
  static const unchanged = 'unchanged'; // matched a known place, nothing to add
  static const rejected = 'rejected';   // the place's model refused it
}

class ImportedPlacesChanges {
  final List<({String outcome, String? placeId})> outcomes;
  final List<Location> created;
  final List<Location> updated;
  final List<Location> rows; // to save
  final int aliasesDropped;  // aliases another place already had
  int get merged; int get unchanged; int get rejected;
}

/// Adds [places] to [existing]: a place whose name or alias matches a known
/// place (by `locationKey`, hidden places included) only gives that place
/// its new aliases; its name, description, kind, visibility and source stay.
/// A new place has [source], kind other, heard_of, no parent or links, and
/// player visibility when `visible`, else director. An alias another place
/// has is left out. Later places in the list see earlier ones, so two cards
/// with the same place make one. New places are laid out once at the end,
/// as in [applyStoryPlaces]. Never throws for a bad place.
ImportedPlacesChanges applyImportedPlaces(
  List<ImportedPlace> places, {
  List<Location> existing = const [],
  String source = LocationSource.card,
  EngineEnv env = const EngineEnv(),
});
```

Implementation: `_Origin(source: source, changesPlayFields: false, holdsLinksOnPlay: false,
usable: _any)` with `newVisibility` per place (two const origins). For a place found with
`map.find` (name or any alias), the payload is `{name: <found.name>, aliases: [card name if
different, ...aliases]}`; otherwise `{name, aliases, description}`. `_unchanged` → `unchanged`;
`_Rejection` / `EngineValueError` → `rejected`. `source` must be `card` or `lorebook`
(`ArgumentError` otherwise). Export from `lib/engine/engine.dart` if `applyStoryPlaces` is
exported there.

#### 2. Copy service

**File**: `lib/services/places/card_places_copier.dart` (new)

```dart
/// Copies the places kept with characters into a campaign (#356).
class CardPlacesCopier {
  CardPlacesCopier(this._database,
      {DiagnosticLogger logger = const DiagnosticLogger(), EngineEnv env = const EngineEnv()});

  /// The location rows that add the places of [characterIds] (in that order)
  /// to campaign [campaignId], whose places are read from the database
  /// (none for a new campaign). `{{char}}` is the owning character's name and
  /// `{{user}}` [userName]'s, as `fillCardMacros` fills them. Logs
  /// `card_places_copied` with characters, places, created, merged,
  /// unchanged, rejected and aliases_dropped (counts only). Characters with
  /// no stored review add nothing.
  Future<List<LocalRow>> rowsFor(String campaignId, List<String> characterIds,
      {required String userName, bool newCampaign = false});
}
```

Names and descriptions after macro filling are cut again to 200/2000.

#### 3. Callers

**File**: `lib/services/campaigns/local_campaign_store.dart`
- Constructor gains `CardPlacesCopier? cardPlaces` and `LocalDatabaseApi? database`;
  `fromDatabase` passes both (and an optional `DiagnosticLogger`).
- `createCampaign`: when both are set, reads the user character's name, gets
  `rowsFor(id, [user, primary?, ...additional], newCampaign: true)` and writes the campaign row
  (`(table: 'campaigns', id: id, payload: payload)`) and those rows in one
  `database.applyChanges`; otherwise `_campaigns.save(payload)` as today.

**File**: `lib/services/campaigns/campaign_cast_service.dart`
- `add`: writes the updated campaign row and `rowsFor(campaignId, [characterId])` in one
  `applyChanges` (an NPC already in the cast still returns early, copying nothing).
- New `Future<void> copyCardPlaces(String campaignId, String characterId)` for a re-review from
  the cast page (Phase 4).
- The copier is built from `_database` (optional `logger` parameter).

**File**: `lib/services/app_services.dart`: `campaignStore` and `campaignCastService` get the
`turnEvents` logger for the copier.

### Success Criteria:

#### Automated Verification:
- [x] `test/engine/location_proposals_test.dart` (or new `test/engine/imported_places_test.dart`)
      covers: new places hidden / visible, kind other, heard_of, source card (and lorebook);
      a name matching a hidden or visible place merges and keeps its description, visibility and
      source; matching by alias; an alias owned by another place is dropped and counted; two
      places with the same name make one; nothing to add → unchanged; an invalid name →
      rejected; a bad source throws; new places get positions.
- [x] New `test/card_places_copier_test.dart` (database as `story_map_builder_test.dart` sets it
      up): macros filled; player, primary NPC and other NPCs contribute in order; characters
      without a review add nothing; log event has counts only.
- [x] `test/campaign_cast_test.dart` gains: adding an NPC with places copies them in the same
      write; adding one already in the cast copies nothing.
- [x] New `test/card_places_campaign_test.dart` (the done-when): parse
      `fixtures/character_cards/json_chara_v2_lorebook.json` through
      `LocalCampaignStore.fromDatabase`, choose Ashford Market and The Drowned Chapel, save,
      create a campaign; `PlacesService` lists both with director mode on (source card, hidden)
      and none with it off; with Show all, both without director mode. A store without a database
      still creates campaigns as before (`card_parser_parity_test.dart` stays green).
- [x] `pwsh tools/check.ps1` passes.

#### Manual Verification:
- [ ] None.

---

## Phase 4: Review Dialog, Import Flows, Editor Places Section and Wiring

### Overview

The review screen, shown after a card is picked in both flows, the Places section of the card
details for earlier imports, and the plumbing of the suggester.

### Changes Required:

#### 1. Dialog

**File**: `lib/screens/widgets/lorebook_review_dialog.dart` (new), modelled on
`StoryMapReviewDialog`.

```dart
/// Lists [entries] with a Place tick each, starting from [initial], and
/// **Show all from the start**. Pops a [LorebookReview], or null on Skip.
class LorebookReviewDialog extends StatefulWidget {
  const LorebookReviewDialog({
    required this.characterName,
    required this.entries,     // LorebookRead.reviewable
    required this.initial,     // Map<int, LorebookChoice>
    this.showAll = false,
    this.compact = false,      // simple mode
    this.note,                 // skipped/shortened counts, or why nothing is pre-ticked
    super.key,
  });
}
```

- Title `Places in <name>'s lorebook`. Intro: `Tick the entries that are places. They join every
  campaign this character is in.`
- Advanced: a `CheckboxListTile` per entry (keys `lorebook-entry-<index>`): name, `Also called
  a, b` when it has keywords, content in 2 lines. Compact (simple mode): the name only, one line,
  pre-ticked entries listed first, so it reads as one short screen.
- `CheckboxListTile` (key `lorebook-show-all`): **Show all from the start**, subtitle
  `Off: each place stays hidden until the story reveals it.`
- Actions: **Skip** (pops null) and **Keep places** (key `lorebook-keep`, always enabled: zero
  ticked saves an empty review).
- `note` in small text above the list: e.g. `2 entries were skipped: 1 disabled, 1 without a
  name.` and/or `Could not suggest places. Tick them yourself.`

#### 2. Setup page flow

**File**: `lib/screens/character_setup_page.dart`

- New parameter `LorebookSuggester? lorebookSuggester` (null offline).
- `_reviewPlaces({required bool compact})`: `read = lorebookOf(_editor.card.character)`; return
  when null or `read.isEmpty`. Initial choices: the editor's stored review → `choicesFor`;
  else Markdown → place for `declaredPlace`; else, with a suggester, one `suggest` call under the
  busy bar labelled `Finding places in the lorebook` (failure → all skip + note); offline → all
  skip. Show the dialog; a non-null result → `_editor.applyLorebookReview(
  StoredLorebookReview.from(read, result, now: formatTimestamp(now)))`.
- Advanced `_import`: after `_editor.replace(card)`, `await _reviewPlaces(compact: false)`.
- Simple `_chooseCard`: after a usable card is shown (`_reviewing`), `await
  _reviewPlaces(compact: true)`; `_attach` saves it because the editor is dirty.
- `CardImportReview` gains optional `placesNote`: `3 places from the lorebook, hidden until the
  story reveals them.` / `…, shown from the start.`
- `CharacterCardEditorView.details` gains `VoidCallback? onReviewPlaces`; the page passes
  `() => _reviewPlaces(compact: false)` when `lorebookOf` finds reviewable entries.

**File**: `lib/screens/character_card_editor_view.dart`

- `_CardDetails` gains a **Places** section (after Diagnostics) when `onReviewPlaces` is set:
  `No places chosen yet.` / `3 places: Ashford Market, The Drowned Chapel, … (hidden until
  found)` and an `OutlinedButton` **Review places** (key `review-places`).
- `_preserved` leaves out `lorebook_review` and `markdown_locations` (shown under Places).
  `character_book` stays listed as preserved data.

#### 3. Wiring

- `lib/services/app_services.dart`: `late final LorebookSuggester? lorebookSuggester = mode ==
  ProviderMode.direct ? ModelLorebookSuggester.routed(modelRouter, logger: …) : null;`
- `lib/main.dart:267`: pass `lorebookSuggester: services.lorebookSuggester` to
  `CampaignCreationPage`, which passes it to every `CharacterSetupPage` (`_setup` and `_import`).
- `CampaignCastService` gains `lorebookSuggester` and `lorebookSuggesterFor(campaignId)` (the
  campaign's `characters` choice in direct mode, like `repairerFor`); `CampaignCastPage` passes
  it in `_add`, `_addCard` and `_edit`.
- `CampaignCastPage._edit`: when the saved character's `extensions.lorebook_review` differs from
  the one it was opened with, `await widget.cast.copyCardPlaces(campaignId, id)` before
  `_load()`.

### Success Criteria:

#### Automated Verification:
- [x] New `test/lorebook_review_dialog_test.dart`: initial ticks, toggling, Show all, Skip pops
      null, Keep pops the choices, compact lists names only with ticked ones first, note shown.
- [x] `test/character_card_import_test.dart` gains (Advanced): importing the fixture card opens
      the dialog; with a fake suggester the places are pre-ticked; offline nothing is; Keep then
      Attach saves `extensions.lorebook_review`; Skip saves no review; a card without a lorebook
      shows no dialog and saves as before; a suggester failure shows the note.
- [x] `test/character_import_only_test.dart` gains (simple): the compact dialog appears after the
      pick, its result is saved by **Use this character**, and the review line appears.
- [x] `test/campaign_cast_test.dart` gains: editing an NPC and keeping a changed review copies its
      places into the campaign; an edit that leaves the review unchanged copies nothing.
- [x] Details view test: the Places section and **Review places** appear for a saved card with a
      lorebook and reopen the dialog with stored places ticked.
- [x] `pwsh tools/check.ps1` passes.

#### Manual Verification:
- [ ] Simple mode, direct: import the fixture card as an NPC; the short screen pre-ticks the
      places; **Play**; with director mode on, the Places page lists them as hidden.
- [ ] Advanced, offline: import the Markdown fixture; its locations are pre-ticked; tick
      **Show all from the start**; the new campaign's Places page shows them without director mode.
- [ ] Cast page: add an earlier-imported NPC with a lorebook, **Edit**, **Review places**, keep;
      the places appear in that campaign.

**Implementation Note**: After this phase's automated checks pass, pause for the manual checks.

---

## Phase 5: Docs and Final Check

### Changes Required:

- `docs/platform-support.md`: a "Places from character cards (#356)" section next to the
  character step text (~:550): what is read (embedded lorebook in JSON/PNG, Markdown
  `# Locations` with its format), the limits (100 entries, 8 keywords, 200/2000 characters), the
  diagnostics, the review in both modes, what the direct-mode request sends (entry names,
  keywords and the first 300 characters of each entry, to the `characters` model; nothing
  offline), Show all, the copy and merge rules, the cast-page re-review. Update the simple-mode
  character step bullet to mention the short places screen.
- `docs/architecture/data-model.md`: `extensions.lorebook_review` (shape, version 1) and
  `extensions.markdown_locations` beside `extensions.character_sheet` (~:119-125); a line under
  the locations table that `card` places are copied from it and never roll back.
- `docs/decisions/ADR-005-sillytavern-reference-boundary.md`: a 2026-12-12 note: embedded
  lorebooks are read for places (format only, written fixtures).
- `docs/decisions/ADR-011-locations-and-map.md`: a Consequences bullet: card places (#356) are
  hidden unless Show all, unconnected, merged by name/alias without changing the existing place,
  and revealed only as other hidden places are.
- `docs/architecture/portable-bundle.md:96`: "currently 7"; a sentence that a character's chosen
  places travel in its row and its campaign's copied places in `engine_state.locations`.
- `fixtures/character_cards/README.md`: done in Phase 1.

### Success Criteria:

#### Automated Verification:
- [x] `pwsh tools/check.ps1` passes.
- [x] `git diff --stat` touches nothing under `tool/playtest/` or `fixtures/campaigns/`.

#### Manual Verification:
- [ ] Docs read correctly against the behaviour.

---

## Testing Strategy

### Unit Tests:
- Reader shapes, limits, fallbacks and diagnostics; Markdown section.
- Stored review round-trip and lenient read; editor draft dirtiness and `repaired` rule.
- Suggester message, routing and lenient parse.
- `applyImportedPlaces` merge, alias and visibility rules.

### Integration Tests:
- Fixture card → review → save → `createCampaign` → `PlacesService` (the done-when).
- Cast add and cast re-review copy in one write.
- Widget flows for Advanced import, simple import and the details Places section.

### Manual Testing Steps:
1. See Phase 4 manual checks (direct simple, offline Advanced Markdown, cast re-review).
2. Play a few turns in the direct campaign and check the Last prompt view shows card places under
   the hidden places heading, and that a place the narration reveals turns player-visible.

## Performance Considerations

- The reader is linear and capped at 100 entries; the review dialog lists at most 100 tiles.
- One model request per import with a lorebook, ≤ ~45,000 characters; none offline, none on
  re-review.
- Campaign creation reads each contributing character once and writes one transaction.

## Migration Notes

None: schema v8 and bundle format 7 are unchanged. Characters imported earlier keep their
`character_book` and can be reviewed from the card details; existing campaigns get nothing
automatically. Older apps reading a character with `extensions.lorebook_review` keep it as
preserved data.

## Follow-ups to Suggest

- #474: add `LorebookChoice.lore`, a three-way control in the dialog and `lore` in the stored
  review; extend the suggester contract.
- #357: a World Info file action on the Places list using `readLorebook`, the dialog and
  `applyImportedPlaces(source: lorebook)`.
- A characters page (none exists) to review the player character's or primary NPC's lorebook
  outside the cast page.

## Decisions Made Autonomously

1. **Storage (research OQ1).** Question: where are chosen places kept with the character? Choice:
   in the character payload at `extensions.lorebook_review` = `{version: 1, reviewed_at,
   show_all, places: [{name, aliases, description}]}`; no schema or bundle bump. Rationale:
   orchestrator guidance; payload is stored and exported whole; `places` materialized so a copy
   does not depend on the raw book; unknown keys ignored so #474 adds `lore`. Revisit if
   characters need queryable places (then a v9 table).
2. **Key name.** Choice: `lorebook_review` (with `markdown_locations` for the raw Markdown
   section), not namespaced. Rationale: matches the app-owned `story` and `character_sheet`
   keys; a card shipping a `data.lorebook_review` key is implausible. Revisit if a card format
   uses that key.
3. **Contributors (OQ3).** Choice: player character, primary NPC, then other NPCs in order, on
   campaign creation (same transaction as the campaign row) and when an NPC joins the cast later
   (same write as the cast change). Rationale: orchestrator guidance; one transaction avoids a
   campaign without its places. Revisit if copying should be optional per campaign.
4. **Collisions (OQ9).** Choice: a place matching a known place by name or alias (hidden
   included, any source) merges: the existing place keeps name, description, kind, visibility
   and source and only gains new aliases; an alias another place owns is dropped; outcomes and
   dropped aliases are counted in the `card_places_copied` log event (counts only). Rationale:
   orchestrator guidance; reuses `_change`'s rules. Revisit if players want card descriptions to
   fill empty ones.
5. **Diagnostics of merges.** Choice: merge counts go to the diagnostic log, not card
   diagnostics, because no card is on screen when a campaign is created. Rationale: card
   diagnostics belong to the import screen. Revisit if players need to see merges.
6. **Reader shape for #474/#357 (OQ10).** Choice: `LorebookEntry` carries index, name, keys,
   content, enabled, constant, declaredPlace and the entry's `extensions`; `readLorebook` accepts
   both the embedded and the World Info shape now (a few lines), with no #357 UI. Rationale:
   orchestrator guidance; #474/#357 need no second reader. Revisit if #357's files differ more.
7. **Choice enum (OQ10).** Choice: `LorebookChoice { place, skip }` with wire values; the dialog
   result is `Map<int, LorebookChoice>` plus `showAll`; the suggester returns the same map.
   Rationale: #474 adds `lore` without reshaping. Revisit with #474's UI.
8. **Review placement (OQ4).** Choice: a dialog after the card is picked, in Advanced `_import`
   and simple `_chooseCard`, only when the card has reviewable entries; simple mode uses a
   compact one-screen variant (names only, pre-ticked first). Skip saves nothing. Rationale:
   orchestrator guidance; reuses the story-map dialog pattern. Revisit if the compact list is too
   long for big lorebooks.
9. **Pre-tick request (OQ5).** Choice: one `ModelTask.characters` request, `forDefaults` before a
   campaign exists; from the cast page the campaign's own `characters` choice (like
   `repairerFor`); sends name, keywords and the first 300 characters of each entry; failure →
   nothing pre-ticked with a note. Offline nothing is pre-ticked. Rationale: orchestrator
   guidance and the #446 pattern. Revisit if the cast page should use defaults too.
10. **Markdown pre-ticks.** Choice: `# Locations` items are always pre-ticked (offline too),
    since the author declared them places; they still go through the review. Rationale: the
    section says they are places. Revisit if players prefer no dialog for Markdown.
11. **Markdown format (OQ7).** Choice: `# Locations` or `# Places`; list items `Name:
    description`, optional trailing `(also: a, b)`, non-list lines continue the description; the
    parser keeps the raw body at `extensions.markdown_locations` and no longer warns about it.
    Rationale: orchestrator guidance; the reader owns the format. Revisit if authors want
    sub-headings per place.
12. **Limits (OQ8).** Choice: 100 entries, 8 keywords, names/keywords 200 and content 2000
    characters (the place schema's limits); regex keywords and keywords equal to the name dropped;
    `@@` decorator lines removed. Rationale: keeps the request and the dialog bounded and the
    places valid. Revisit with real large lorebooks.
13. **Diagnostic codes (OQ8).** Choice: new `lorebook_entry_skipped` and
    `lorebook_entry_shortened` warnings (aggregated, one each, field path `character.lorebook`,
    requires_review false) plus `unsupported_field` for an unreadable book; the dialog repeats
    the counts. A card with skipped entries becomes `needs_review`, as any diagnostic does.
    Rationale: clear codes; aggregate avoids 100-line lists; a field path the editor never
    "resolves". Revisit if `needs_review` for disabled entries confuses players.
14. **Disabled, unnamed and constant entries.** Choice: disabled and unnamed entries are read
    but not listed (counted as skipped); `constant` is read but unused here (#474 pins it).
    Rationale: #474/#357 say disabled entries are skipped. Revisit with #474.
15. **Hidden by default and reveal (OQ2).** Choice: new card places are `director` unless that
    character's review ticked Show all; reveal stays model-driven (#346); no name-matching reveal
    (not trivial: it needs play-text scanning and a new write path). Merging never changes an
    existing place's visibility. Known limit: at most 8 hidden places reach a prompt
    (`maxHiddenPlacesInPrompt`), unchanged. Rationale: orchestrator guidance. Revisit if card
    places are rarely revealed in playtests.
16. **Place details.** Choice: kind `other`, discovery `heard_of`, no parent or links, laid out
    like story-map places; the model request returns no kinds. Rationale: lorebooks do not say
    where or what kind; keeps the request simple. Revisit if the map looks poor.
17. **Macros.** Choice: `{{char}}`/`{{user}}` stay in the stored places and are filled at copy
    time with the owning character's and the campaign's player character's names. Rationale:
    only the campaign knows the player character. Revisit if other macros appear in lorebooks.
18. **Earlier imports (OQ6).** Choice: a Places section with **Review places** in the card
    details (`CharacterCardEditorView.details`), shown whenever the editor holds a card with a
    reviewable lorebook; re-review pre-ticks stored places by name, makes no model request, and
    from the cast page copies the result into that campaign when it changed. Existing campaigns
    otherwise get nothing; unticking never removes campaign places. Rationale: orchestrator
    guidance (editor, no new page); the cast page is the only place a saved character is
    edited. Revisit with a characters page.
19. **Repaired status.** Choice: choosing places does not mark an imported card `repaired`.
    Rationale: the card's own data did not change. Revisit if provenance should record it.
20. **Legacy location.** Choice: `lorebookOf` also reads `extensions.unmapped_fields.character_book`,
    as `cardGreetings` does for greetings. Rationale: cheap, covers cards saved by older paths.
21. **Outline prompt.** Choice: `lorebook_review` and `markdown_locations` join
    `_deniedExtensions`; copied places reach outlines through `outlinePlacesText`. Rationale:
    avoids duplicate, uncapped place text in card JSON. Revisit never likely.
22. **Done-when visibility.** Choice: the done-when test checks the Places list with director
    mode on for hidden places and without it for Show all. Rationale: hidden places are listed
    only in director mode by design.
23. **Docs and bundle doc (OQ11).** Choice: fix `portable-bundle.md` to "currently 7" here, and
    update platform-support, data-model, ADR-005 and ADR-011 notes and the fixtures README.
    Rationale: orchestrator guidance.
24. **Fixtures.** Choice: one written v2 JSON card with a seven-entry `character_book` and one
    Markdown card with `# Locations`; no PNG fixture (PNG goes through the same `_parseJson`).
    Rationale: ADR-005 sanitized fixtures; keeps fixtures small. Revisit if a PNG lorebook
    behaves differently.
25. **SOPs.** Choice: the Motz SOPs on `M:` were checked and do not cover this Flutter project;
    the repo's own conventions (recent plans, `tools/check.ps1`) are followed. Revisit if an
    AzeRPG SOP appears.

## References

- Issue: https://github.com/mthous72/AzeRPG/issues/356 (also #474, #357)
- Research: `thoughts/shared/research/2026-12-12-issue-356-card-locations-research.md`
- Pattern: `lib/engine/src/location_proposals.dart:470-700` (`applyStoryPlaces`),
  `lib/services/places/story_map_builder.dart:301-340`,
  `lib/screens/widgets/story_map_review_dialog.dart`,
  `lib/services/characters/card_repair.dart:215-258`
- Format reference: `thoughts/shared/plans/2026-12-12-issue-487-pinned-facts-plan.md`
