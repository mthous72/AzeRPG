# How a turn's prompt is built

This describes the story request of a direct turn, as the code builds it. The order of the whole
turn, with its other requests, is in [LLM orchestration](llm-orchestration.md).

The pieces:

| Code | Job |
| --- | --- |
| `client/lib/services/turns/direct_turn_provider.dart` | Runs the turn and fits the prompt to the model |
| `client/lib/services/turns/device_turn_engine.dart` (`loadTurn`, `prompt`) | Reads the campaign from the database and works out what each section says |
| `client/lib/services/turns/turn_lookup.dart` | What the prompt and the dice both read: each character's numbers, and what earlier turns left standing |
| `client/lib/engine/src/context.dart` (`loadCampaignContext`, `turnPrompt`) | Puts the sections in layers and the layers in messages |
| `client/lib/engine/src/turn_history.dart` | The earlier turns |

## Two messages

A story request is one system message and one user message (#527).

**System message**, in this order:

1. `[engine]`: the engine's instructions that are the same on every turn of a campaign.
2. `[sx5]`: the SX-5 framework.
3. `[rules]`: the rules text, or for Story (no dice) the narrative instructions, then the campaign's
   house rules.
4. `[safety]`: the content boundaries, then the content limits, ending with the adults-only rule.
5. `[this turn]`: the engine's instructions that change from turn to turn.
6. What was rolled for this turn: each death save, then the check result.

Parts 1 to 4 are the same on every turn of a campaign, and are marked as the cacheable prefix
(#532).

**User message**, in this order:

1. `[campaign]`: title, premise, story tone, world rules and custom instructions.
2. `[character]`: the player character and the primary NPC, with what the player may know of the
   NPC's state.
3. `[scene]`: see below.
4. `[Story so far]` and `[Recent turns]`.
5. `Player action: …`. A game master story sends `Game master direction: …`, and an opening sends
   an instruction to write the opening or to retell a card's greeting.

Text written by the player or a card stays in the user message. The layers in the system message
are protected: players and cards do not edit them. House rules and content limits are the player's
settings, which the engine writes into protected layers in its own form.

In a game master story the protected text written for a player says reader, character or game
master instead.

## The engine layer and the per-turn text

The fixed part holds, each only when it applies: the base instructions and the structured reply
contract; how to write the narration and read the player's input; the hidden speaker tags
(ADR-022); relationship instructions, score contract, starting band and pace, and with a kind (#1146) its statuses, and how to report promises (#1152); NPC activity; the
contracts for campaign facts, places, moves, fights and continuity warnings; and, on a turn whose
check decision could not say it, the contract for reporting how things stand.

The per-turn part holds, each only when it applies: the speaker list; the active beat's contract;
how the relationship stands and why it stands there, and with a kind what the two are to each other; hit points and conditions; the promises still open (#1152); who is in the
scene when a child could be; hidden pinned facts, hidden facts this turn names and about the
primary NPC, the primary NPC's private notes and guarded topics (#1401); hidden places and the scene's planned place; what the
NPC draw chose; a random encounter; the fight and its attacks already rolled; the starting prompts
dealt for the turn (#834); and, last, a promise whose time has come (#1152), which takes the place of
the NPC's own aim that turn.

With random encounters on, one small request for the scene's score goes before every reply but an
opening (`sceneScoreMessages`): where the characters will be and how near trouble is, asked of the
end of the last narration and the player's action, with no premise or history. The engine reads the
danger from a grid, then rolls.

In a campaign with rules the same request also asks whether the action starts a short or a long rest
(#1326). A rest is rolled for in the turn's place, at the turn's chance for a short one and twice it
for a long one, and only a creature, foes or a hazard break it (SRD 5.2.1, Interrupting the Rest).
A broken short rest gives nothing. A long one broken at least an hour in gives what a short rest
does, with no hit dice spent. No rest the reply proposes is applied, and the clock moves only by the
hours slept. The odds, and the hour it breaks (0 to 7), are AzeRPG's own. A spell cast during a rest
does not break it here.

## The scene layer

In order, each only when there is something to say:

1. The active scene and its objective, then the active beat and its objective.
2. The campaign's other NPCs, in full for those the scene or the last turns name (#1405).
3. Character details: background and speech style. Then the primary NPC's personality and goals from
   the campaign's copy of the card, at most 500 characters each (`cardNatureText`, #1399); the goals
   only until play has set some. Then
   the core traits of the primary NPC and of the other NPCs described in full (`coreTraitsText`, #1400).
   Then pronouns, with a rule not to guess for each character whose card gives none (#1177).
4. The primary NPC's example messages (#1031).
5. Pinned facts the player may know.
6. Known facts: memories, relationships and world facts, at most 8 of each.
7. Matches from the search of the stored story.
8. The current place, then the places the player knows.
9. How things stand: where the people and things that matter are and what lasting condition they
   are in, within 250 tokens (`standingText` in `standing.dart`). Those the check decision's
   `about` list says the action is about come first, then those the action names, then those here or with the player character, then the latest changed. One the story
   last spoke of more than two turns ago says how long ago that was.

Which facts are chosen, and how hidden ones are ranked, is described in
[LLM orchestration](llm-orchestration.md).

## Memory search and meaning matches

The search looks for the words of the player's action in the player-visible facts that the capped
lists left out and in turns older than the ones quoted (`memory_search.dart`, #998). It adds at
most 3 lines, within about 100 tokens.

Before them come up to 2 lines, one for each name in the check decision's `about` list that has no
record in "How things stand" and that the quoted turns do not say. Such a line needs only to hold
the name, however common it is. The same names count as in play when known facts and places are chosen.

With the optional [memory model](../decisions/ADR-025-on-device-memory-model.md) downloaded, up to
2 more lines close to the action in meaning follow the word matches, with a token ceiling of their
own. The model runs on the device. If there is none, or it fails, the word matches stand alone.
Hidden facts are never searched. An opening searches nothing.

## Earlier turns

The history budget is 1,500 tokens (`appHistoryTokenBudget`). The `historyTokenBudget` of 3,000 in
the same file is the retired backend's, which the engine fixtures hold.

- The latest turns are quoted in full, newest first, up to 8 turns or the budget. If the latest
  turn alone is over the budget, its end is kept.
- Older turns are given as the story summary (#475), at most 600 tokens and reserved before the
  recent turns are fitted, then a recap of the older turns the summary does not cover, in what is
  left. With no summary, they are a recap alone. A line before the summary says how many turns ago
  it ends, and that later text is right where they differ.
- When a turn's narration fits neither, a new summary is asked for after that turn is saved, before
  the next prompt (see [llm-orchestration.md](llm-orchestration.md)).

## Fitting the model's context

When the app knows the model's context length, it estimates the prompt (about 4 ASCII characters a
token and one token for any other character, plus 15%) and compares it with the output limit
(`client/lib/services/context_fit.dart`, #531). When they do not fit, it does these in turn until
they do:

1. Lower the output limit for this request, to no less than 1,024 tokens (or the campaign's limit,
   if that is lower).
2. Build the prompt again without the example messages.
3. Build it again with less history, then with none.

If it still does not fit, the turn fails and the story request is not sent. With an unknown context
length nothing changes.

## The sexual content check

A build without Explicit mode (Google Play, #251) refuses text that is explicit about sex, whoever is
in the scene (`sexual_content.dart`). Other builds do not make this check.

- **The player's input** is checked before a turn sends anything.
- **Every reply** is checked in the shared chat client (`ChatClient.allowedReply` and
  `allowedStream`), so openings, outlines, story maps, characters, card tools and story summaries
  are covered with the turns. A new feature that asks a model for text is covered too.
- **A turn's narration** is also checked sentence by sentence, and a sentence is shown only once it
  has passed. The whole reply, its updates included, is checked before anything is saved. A stopped
  turn saves nothing and is not sent to the backup model.
- **A card's greeting, example lines, and main NPC's personality or goals** are left out when they are explicit.
- **Imports.** A character card (JSON, PNG or Markdown, from a file or a link) or a lorebook with
  sexual content anywhere in it is refused whole: text, tags, lorebook entries, instructions and
  extensions. Being a file already on the phone, or having only adults in it, makes no difference. A
  campaign file or backup with any is refused too, and nothing of it is saved.
- **Everything saved.** `GuardedDatabase` (`content_guard.dart`) is the app's database in this build,
  so text the player types into a character, a campaign, its settings, house rules, places or
  anything else that is stored is checked when it is saved, on every screen. The message names the
  field. The content boundaries and themes to avoid are not checked: they name what to leave out.
- **The tools that fill in cards and campaigns** (generate a character, suggest fixes, speech style,
  find characters, fill in the rest) send nothing when what they would work from is sexual, are told
  to keep everything non-sexual (`nonSexualRule`), and their reply is not used when it is sexual in
  content or tone.
- **What is already saved.** A campaign whose setup or cards are sexual, saved before these checks,
  is not played, outlined or mapped until the text is changed. The message says which character and
  field.

Cards and campaign setup set the tone of every reply, so they are read with a broader list
(`hasSexualizedContent`) than the story (`hasExplicitContent`): it also refuses a sexualized tone,
such as "seductive", "lewd" or a list of kinks. Romance passes, and so does text that rules sexual
content out ("no NSFW").

It matches English words and phrases. It misses euphemism, misspelling and other languages, so it
backs up the content limits in the prompt. Words with an everyday meaning count only in a phrase
that settles it. On 2026-12-26 it stopped nothing in the repository's playtests, fixtures and
bundled assets (9.5 million characters). On 2026-12-29 the broader list did the same on 14 million,
apart from the prompt's and these documents' own sentences about sexual content. This check
reads text only: a PNG card's picture has a check of its own
([ADR-029](../decisions/ADR-029-portrait-check.md)).

## The age gate

The code checks for sexual words with a child in the scene or named (`age_gate.dart`, #1049). The
player's input is checked at the start of the turn, before a death save is rolled or any request is
sent. The reply is checked as it streams when the campaign has a minor or has Explicit mode chosen,
and the whole reply and its updates are checked before anything is saved.
See
[Content limits](../features/play-and-story.md#content-limits).
