# Issue #1442: a disallow list of stock names

When a model invents a name, it must not use one of the 34 stock names in the issue. This plan was
written from the code on `main` at `371b875a`.

## What the code does today

- **There is no name list.** `overusedWording` (`client/lib/engine/src/narration_variety.dart`)
  counts what the last replies repeated. It cannot stop a stock name the first time.
- **The app suggests one of the names itself.** `speakerTagContract`
  (`client/lib/engine/src/speaker_tags.dart:224`) is sent on every turn that has a speaker list, with
  the example `{{c1}}"Stay here," Mara said`.
- **Five places ask a model for text in which it can invent a name:**

| Where | Code | Can it be checked before the player sees it? |
| --- | --- | --- |
| Narration | `DeviceTurnEngine`, `LoadedCampaignContext.turnPrompt` | No, it is streamed |
| Opening ideas | `openingIdeaMessages`, `decideOpening` | Yes |
| Character from a concept | `OpenRouterCharacterGenerator.generate` | Yes |
| Campaign fill | `CampaignFillGenerator._generate` | Yes |
| Outline | `outlineSystemPrompt`, `readOutlineReply` | Yes |

- The other tools (people in a card, card fixes, lorebook, speech style, story map, summary) work on
  text that already exists, so their names are already in use. They do not change.
- Where a note goes matters: the wording note did nothing inside `[this turn]` on Haiku and worked as
  the last thing in the prompt (`docs/research/narration-variety.md`).

## Decisions (made without asking; change them in review)

1. **Drafts are corrected in code, not asked for again.** The prompt asks the model to avoid the
   names. If one still comes back, the app swaps it for a name from a built-in spare list before the
   draft is shown. This always works, costs nothing and adds no wait. The cost is that a spare name
   can fit the setting less well than one the model chose; the player can edit every draft.
2. **Narration is asked, not corrected.** A name in a streamed reply is on screen before it can be
   checked. A listed name that slips through stays, because the story then uses it. The turn log
   counts these (a number, never the name).
3. **A name already in use is allowed.** For a draft, that means any listed name in what the request
   was made from: the concept, the cards and the fields. For a turn, it means any listed name
   anywhere in the assembled prompt: characters, places, facts, history, hidden facts and the
   player's action. One scan covers them all, so nothing has to be listed by hand. An allowed name is
   also left out of the note.
4. **An allowed word is allowed for everyone.** With "Maren Holt" in the campaign, a new "Maren" is
   not stopped.
5. **Ordinary words.** In text a model wrote, a listed word counts only when it starts with a capital
   letter, so "hemlock tea" is left alone. "Hemlock" as the first word of a sentence is swapped by
   mistake; this is rare and accepted. In what the player gave, any case counts as in use.
6. **The list is always on.** There is no setting. Tests and playtests can turn it off, as with
   `npcRules`.
7. **Starter content.** *Rurik Vance* becomes *Rurik Stroud*. Campaigns already started keep their
   own copy and do not change. *Amara Okafor* keeps the alias "Mara": it is short for her own name and
   was not invented by a model.
8. **The speaker tag example** becomes `{{c1}}"Stay here," she said`, so no name is suggested.

## What we are not doing

- A settings page for the list, or renaming anything in a saved campaign.
- Changing narration while it streams. If step 6 shows the note is not enough, that is a new issue.
- Catching near copies, such as "Marren" or "Kaelis". The note asks the model not to; code does not
  check. The playtest lists the most common new names, so the list can grow from evidence.

## Steps

### 1. Playtest first, for a baseline

New `client/tool/playtest/stock_names_playtest_test.dart`, in the pattern of
`setup_features_playtest_test.dart`: it runs only with a key and `AZERPG_PLAYTEST_CONFIRM=yes`, runs
tries side by side, and writes a report to `thoughts/shared/playtests/`.

- **Drafts:** 20 characters, 10 fills and 5 one-act outlines per model.
- **Narration:** 40 single turns per model, each made to need a new name, such as "Ari asks the
  ferrywoman her name". Eight actions over fantasy, modern and science fiction premises.
- **Counted in code, with no judge:** results holding a listed name that was not in the request,
  and the 20 most common new capitalised words.
- **Names used by the test itself** must not be on the list.
- **Models:** Qwen4 35B and DeepSeek V4.1 Flash only.

Commit it and run the baseline before any prompt changes.

### 2. The list and its rules

New `client/lib/engine/src/stock_names.dart`, exported from `engine.dart`:

```dart
/// Names a model must not invent. To add one, add a line.
const stockNames = <String>['Marta', 'Corvin', /* ... all 34 ... */ 'Maren'];

/// Names given in place of a listed one. None is in [stockNames].
const spareFirstNames = <String>[/* about 40, fitting any gender */];
const spareSurnames = <String>[/* about 40 */];

/// The listed names in [source], in any case: those already in use.
Set<String> stockNamesIn(String source);

/// The listed names [written] holds as names (capitalised, whole words),
/// without those in [inUse].
Set<String> inventedStockNames(String written, {Set<String> inUse});

/// The rule for a draft's system prompt, or '' when every name is in use.
String stockNameRule({Set<String> inUse});

/// The same rule as the note that ends a turn's prompt.
String stockNameNote({Set<String> inUse});

/// Swaps listed names in every string of a decoded reply. One swapper
/// serves one draft, so a name gets the same spare everywhere in it.
class StockNameSwapper {
  StockNameSwapper({required Set<String> inUse, required int seed});
  Object? clean(Object? json);
}
```

- One compiled pattern with letter boundaries, as `namePattern` in `names_in_play.dart`, so "Kael"
  is not found in "Kaelen" and "Voss's" is found.
- A listed word straight after another capitalised word gets a surname; any other gets a first name.
  The seed picks the spare. Spares already in the request or the draft are skipped.
- Keys are never changed, only string values. All-capitals names keep their capitals.
- The rule says: do not use these as a first name, a surname or part of a longer name; do not use a
  near copy; choose a name that fits the person, the place and the setting; names already in the
  story stay as they are.

### 3. Drafts

- **Character:** in `generate`, add the rule to the system prompt with the names in `concept` in use.
  Clean the decoded reply before `role` and `provenance` are added.
- **Campaign fill:** the names in `context` are in use. Clean the values of the text fields only,
  never a field with fixed options.
- **Opening ideas:** `openingIdeaMessages` adds the rule from its own user text. `decideOpening`
  cleans the drawn idea, so narration starts from the corrected name.
- **Outline:** `outlineSystemPrompt` adds the rule before `[safety]`. `readOutlineReply` takes an
  optional `clean` and applies it to the decoded reply, before the acts are read.
  `ModelOutlineProvider` keeps one swapper for the whole outline and cleans each act before the next
  one is asked for, so the acts agree. Names in the brief and the campaign's own text (places, cast,
  story so far) are in use.

The safety checks (`allowedFill`, refusal reading) still run on the model's own reply, before any
swap. A reply that cannot be read fails exactly as it does now.

### 4. Narration

- `turnPrompt` gets `nameNote`, placed after `actionNote` and before `wordingNote`. The fixed text
  does not change per turn, so prompt caching still works.
- `DeviceTurnEngine` builds the prompt, scans its text with `stockNamesIn`, and adds the note with
  the names left. It applies to openings and game master stories too, so the note says "the story"
  and never "the player".
- `DeviceTurnEngine` and `DirectTurnProvider` get `stockNames: true`, passed as `npcRules` is.
- `TurnTrace.stockNamesSaid` counts listed names in the finished narration that were not in the
  prompt, logged beside `overused_wordings`.
- Change the example in `speakerTagContract` (decision 8).

### 5. Built-in content

- `local_randomizer.dart`: "Mara" becomes "Tove".
- `starter_quests.json`: the hero's name and the premise. Update `starter_quests_test.dart` and
  the hero's name in `docs/plans/issue-936-starter-quests.md`.

### 6. Measure, then review

Run the playtest again on both models. **Ready for review when:**

- no draft holds a listed name that was not in its request, and
- the share of narration replies with an invented listed name is at most a third of the baseline, or
  5% or less.

If narration misses that, try one other wording: the note also offers four spare names, dealt per
turn from the turn ID. Keep whichever scores lower. If both miss, say so in the pull request and
open an issue for correcting narration as it streams.

Add the results to `docs/research/narration-variety.md` and `docs/roadmap.md`. **The owner reviews
the replies before merge, whatever the numbers say, because this changes prompts.**

## Tests, by acceptance criterion

| Criterion | Test |
| --- | --- |
| One shared list of 34, one line to add | New `stock_names_test.dart`: the 34 names are present, none twice, no spare is listed |
| All the places use it | The rule is in the character, fill, opening and outline prompts and the note is in the turn prompt; not in the card tools' prompts |
| A character draft with a listed name is not offered | `app_services_test.dart`: a fake reply "Captain Maren Voss" comes back with neither word, the same spare is used in the description, and a name in the concept is kept |
| Names in use are kept | Turn tests: a listed name in the cast, a place, a fact, the history or the action is missing from the note; with all of them in use there is no note |
| The randomizer never offers one | `local_randomizer_test.dart`: 500 seeds |
| Starter content | `starter_quests_test.dart` and `starter_characters_test.dart`: no listed name except the "Mara" alias |
| Before and after | The two playtest reports |

Also:

- **Matching:** case, possessives, hyphens, all capitals, "Kael" and "Kaelen", "hemlock" and
  "Hemlock", accents beside a name.
- **Swapping:** the same name gets the same spare across acts, keys and fixed options do not change,
  the same seed gives the same result.
- **The app's own prompts:** a campaign with no listed name builds a prompt with none outside the
  note. This keeps an example such as "Mara" from coming back.
- **Failures:** unreadable, refused and cut-off replies behave as before.
- **Existing tests:** `prompt_caching_test.dart` passes unchanged. Tests that compare a whole prompt
  are updated on purpose.

Gate: `pwsh tools/check.ps1`.

## Risks

- **Listing a name can prompt it.** Step 6 measures this, and the spare-name wording is the fallback.
- **A swap can change a word that is not a person**, such as the title "The Nyx Gate" or the
  goddess Nyx. It is allowed when the player's own text uses it, and the draft can be edited.
- **Length:** the note adds roughly 200 tokens to each turn, after the cached part.
- **No saved data changes**, so there is no migration, and removing the feature is a plain revert.
