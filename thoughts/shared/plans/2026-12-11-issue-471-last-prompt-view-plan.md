# Last Prompt View and Long Fixture Campaign Implementation Plan

Issue [#471](https://github.com/mthous72/AzeRPG/issues/471), the first issue of epic
[#476](https://github.com/mthous72/AzeRPG/issues/476) (send the model what matters in long
campaigns). Branch `feat/issue-471-last-prompt-view`, based on `dev/epic-476-context`.
Research: `thoughts/shared/research/2026-12-11-issue-471-last-prompt-view-research.md`.
Paths are relative to `client/` unless they start with `docs/`, `fixtures/`, `thoughts/` or
`tools/`.

## Overview

Before the epic changes how the engine picks what goes into a turn's prompt, we need two
measuring tools:

1. **Last prompt view.** On the play screen, with Advanced features on and the campaign's
   director mode on, a **Last prompt** page shows the messages the latest story turn sent. It
   shows each message's role, its layers (`[engine]`, `[scene]`, `[Story so far]`,
   `[Recent turns]` and so on) and an approximate token count for each layer, each message and
   the whole prompt. A copy button puts the exact prompt text on the clipboard. The prompt is
   held in the play screen's controller only. It is never saved, cached, exported, logged or put
   in crash reports.
2. **Long fixture campaign.** A scripted campaign with an opening and 40 played turns, stored
   as data in `fixtures/campaigns/long-campaign/`. A test replays it through the engine's real
   save path with a fixed clock and fixed IDs, then builds the next turn's prompt without a
   model. It checks that prompt against a committed baseline: which early facts, places, NPCs
   and events are in the prompt, where they are, and the token counts. One command rewrites the
   baseline and the prompt text, so each later PR in the epic shows its effect as a diff.

## Current State Analysis

- The story prompt is built by `DeviceTurnEngine.prompt` (`lib/services/turns/device_turn_engine.dart:145-256`)
  and returned as a `DeviceTurnPrompt` (extends `TurnPrompt`, `lib/engine/src/context.dart:66-75`).
  `TurnPrompt.text` renders `<role>\ncontent` blocks joined by blank lines. `estimateTokens`
  (`context.dart:26-29`) is characters / 4, at least 1.
- The prompt has 3 to 5 messages:
  - `system`: `[engine]`, `[sx5]`, `[rules]`, `[safety]`. The engine layer can hold hidden
    places.
  - `user` context: `[campaign]`, `[character]`, `[scene]`.
  - `user` history: `[Story so far]`, `[Recent turns]`. This message is left out when empty.
  - `user`: `Player action: …`, or the opening instruction.
  - An optional `system` check result.

  Layers are joined as `[name]\ncontent` with blank lines between them (`context.dart:91-94`,
  `turn_history.dart:72-75`). The layer names are lowercase.
- The only production caller is `DirectTurnProvider.stream` (`lib/services/turns/direct_turn_provider.dart:201-210`).
  It creates a new `DeviceTurnEngine` on every call (`:87`), sends the prompt (`:219-228`), and
  may send the same prompt once more to a backup provider (`:232-245`).
  - A card-greeting opening returns before any prompt is built (`:89-111`).
  - The optional check-decision request (`:159-200`) is a separate, smaller prompt.
- Data from the provider reaches the controller only as `TurnEvent`s, a sealed class in
  `lib/services/turns/turn_provider.dart:11-85`. `TurnUsage` is the precedent for an event the
  story does not show. `TurnStreamClient` re-exports the event types (`lib/services/turn_stream_client.dart:18-25`)
  and logs one content-free `turn_stream` event per turn (`:157-217`). Its `chunks` count
  includes every event.
- `ConversationController._play` (`lib/services/conversation/conversation_controller.dart:337-388`)
  handles `TurnUsage` before the stale-run check. It then uses an exhaustive `switch (event)`
  and sets `_status = streaming` for any other event. Session-only state such as
  `_sessionCost` lives in fields. `ConversationCache` saves only `{turnId, input}` and the
  history.
- `ConversationPage` (`lib/screens/conversation_page.dart`) builds its app-bar actions in
  `_appBarActions` (`:490-574`):
  - In simple mode it shows Recap and More only.
  - When wide, it shows every action as an icon.
  - When compact, it shows Recap, Journal and Map, with the rest under More in groups.

  The page has no director mode of its own. `DirectorModeStore` (`lib/services/settings/director_mode_store.dart`)
  is per campaign, and `DirectorModeSwitch` and `DirectorOnly` are in `lib/screens/widgets/director_mode.dart`.
  `main.dart:286-304` builds the page.
- The clipboard pattern is `Clipboard.setData(ClipboardData(text: …))`, then
  `if (!mounted) return;`, then `context.showMessage('… copied.')`. It is used in
  `crash_reports_page.dart:34-38` and `turn_events_page.dart:36-40, 94-99`.
  `SessionCost.formatTokens` (`lib/services/conversation/session_cost.dart:59`) formats token
  counts.
- No multi-turn fixture campaign exists. `fixtures/engine/*.json` are frozen parity cases, and
  their README asks that new behaviour not be added there. `fixtures/upgrade/` shows how
  generated fixtures are written: `test/upgrade_fixture_writer_test.dart` is skipped unless
  `FIXTURE_OUT` is set, and it writes a bundle with `CampaignPorter(database).export([...])`.
- `DeviceTurnEngine(store, env: …)` takes an `EngineEnv`. `env.now()` and `env.newId()` set
  fact and place IDs and times and each turn's `created_at`. Test envs that fix them already
  exist (`test/engine/support.dart:22`, `test/engine_state_store_test.dart:769`).
  `DirectTurnProvider` always uses the default env, so turns played through it are not
  deterministic. That is why the fixture calls the engine directly.
- `git config core.autocrlf` is `true` in this checkout. Text fixtures need an LF rule in
  `.gitattributes`, or a comparison of exact text breaks on Windows.

## Desired End State

- A direct story turn yields one `TurnPromptSent` event, holding the `TurnPrompt` it is about to
  send, before its first request. This includes a generated opening. A resend to the backup
  yields none. A card-greeting opening, a replayed turn and offline mode yield none.
- `ConversationController.lastPrompt` is a `LastPrompt?`, the breakdown of the latest such
  event of the current run. It is kept when the turn fails, is cancelled or reloads, and is
  replaced only by the next story prompt. It lives only in the controller's memory: it is gone
  when the play screen closes, and no cache, database row, bundle, diagnostic event or crash
  report holds it.
- With Advanced features on in direct mode, the play screen has a **Last prompt** action. It is
  an icon when wide and sits under More when compact. It opens `LastPromptPage`:
  - **Director mode off for the campaign:** the page shows the `DirectorModeSwitch` and no
    prompt text. Copy is disabled.
  - **Director mode on:** the page shows a "Director only" spoiler note, the total
    ("About 9,876 tokens in 4 messages"), and each message (number, role, tokens) with its
    layers (name, tokens, selectable text). **Copy prompt** puts exactly `TurnPrompt.text` on
    the clipboard and shows "Prompt copied."
  - **No prompt yet:** the page says so.
- `fixtures/campaigns/long-campaign/` holds four files:
  - `script.json` (written by hand): characters, the campaign row, the opening and 40 turns of
    player input and model reply, the next action, and probes.
  - `baseline.json` (generated): which probes are in the next prompt and where, and the tokens
    per layer, per message and in total.
  - `next-prompt.txt` (generated): the exact next prompt text.
  - `long-campaign.azerpg.json` (generated): an importable bundle for manual checks.
- `test/long_campaign_test.dart` replays the script and builds the next prompt. It checks fixed
  invariants and compares the result with `baseline.json` and `next-prompt.txt`.
  `UPDATE_LONG_CAMPAIGN=1` rewrites the three generated files instead.
- The docs describe the view, the held-in-memory rule and the fixture:
  - ADR-006 note
  - `docs/platform-support.md`
  - `docs/architecture/llm-orchestration.md`
  - `fixtures/campaigns/README.md`
  - the `DirectorModeStore` doc
- `pwsh tools/check.ps1` passes.

### Key Discoveries:
- `TurnPrompt` is already an engine class name (`context.dart:66`), so the event is named
  `TurnPromptSent`.
- The layers are always joined in a fixed order: system `engine, sx5, rules, safety`; context
  `campaign, character, scene`; history `Story so far, Recent turns`. Each is emitted only when
  non-empty. So the parser scans for the known headings in that order, each after the last,
  and finds each at most once. Narration that quotes `[scene]` cannot split the history
  message, because `[Recent turns]` is the last heading looked for.
- `DeviceTurnEngine.save(...)` (`device_turn_engine.dart:382-557`) is public. With a fixed
  `EngineEnv` and fixed turn IDs it stores turns, facts, places and moves deterministically.
  Only the snapshot's `created_at` uses `DateTime.now()` (`local_turn_store.dart:111`), and
  that value is in the bundle, not the prompt.
- `CampaignPorter(database, clock:, newId:)` (`lib/services/portable/campaign_porter.dart:105`)
  accepts a fixed clock and fixed IDs.
- These limits decide what an early item needs in order to drop out:
  - facts: 8 per kind, latest by `changedAt` (`campaign_facts.dart:387-419`)
  - known places: 12; hidden places: 8 (`location_proposals.dart:26-29`)
  - cast: 6 other NPCs
  - history: 8 recent turns within 3,000 tokens, with the rest of the budget for
    `[Story so far]`, keeping its end (`turn_history.dart`)
- `test/narrative_checks_test.dart:417, 461, 476, 569` compare whole event lists from
  `DirectTurnProvider`. Exhaustive switches over `TurnEvent` exist in the controller,
  `test/device_turn_engine_test.dart:110` and `test/nova_style_turns_test.dart:144`.

## What We're NOT Doing

- No change to what goes into any prompt. The engine's prompt text is the same before and
  after this PR.
- No view of the check-decision request's prompt.
- No "preview the next prompt" button that builds a prompt without playing. The view shows
  the last prompt actually sent.
- No storage of prompts anywhere: no database row, `ConversationCache`, settings key, bundle,
  diagnostic event, turn event or crash report.
- No prompt history across turns or sessions. Only the latest prompt is held, and only while
  the play screen is open.
- No per-item spoiler marking inside the prompt text. The whole view is behind director mode.
- No new parity cases in `fixtures/engine`. No changes to the `fixtures/upgrade` files.
- No fact selection, sticky facts, summary or lore. Those are #472, #473, #475 and #474, which
  will reuse this fixture and update its baseline.
- No offline-mode view. The offline provider sends no prompt.

## Implementation Approach

The prompt travels the same way as everything else from provider to controller: as a new
`TurnEvent`. The controller keeps a parsed `LastPrompt` in a field, the way `_sessionCost` is
kept. One pure-Dart class, `LastPrompt`, does the message and layer breakdown and the token
counts. The play-screen view and the fixture baseline both use it, so the baseline's numbers
are the numbers the view shows.

The fixture is data (JSON) played through the engine's real save path with a fixed
environment, not through a mocked HTTP model. That keeps it deterministic and model-free, and
later PRs can extend it as data.

The phases:

1. The event and the held prompt (no UI).
2. The view.
3. The fixture and baseline. They depend on phase 1's `LastPrompt` only.
4. Docs.

**Standards note.** The Motz SOPs on `M:\Software Development\Docs\SOP\` cover .NET and WPF.
This is a Flutter client, and earlier AzeRPG plans follow the project's own docs
(`docs/design/storybook-theme.md`, ADRs). The implementer should still open the Standards
Index at the start of the session, as the global instructions require. If an SOP conflicts
with Flutter practice, flag it and do not apply it.

## Phase 1: The Prompt Travels to the Controller

### Overview
A new `TurnPromptSent` event, emitted by `DirectTurnProvider`, carries the story prompt to the
`ConversationController`. The controller holds its `LastPrompt` breakdown in memory.

### Changes Required:

#### 1. The breakdown
**File**: `lib/services/turns/last_prompt.dart` (new)

```dart
import '../../engine/engine.dart'
    show ChatMessage, PromptLayerName, TurnPrompt, estimateTokens;

/// The prompt a story turn sent, by message and layer, with approximate
/// token counts (#471). Built from the [TurnPrompt] itself, so [text] is
/// exactly what the model was sent.
///
/// Held only in memory: it can name hidden places, so it is never saved,
/// cached, exported, logged or put in a crash report.
class LastPrompt {
  factory LastPrompt.of(TurnPrompt prompt) => LastPrompt._(
        [for (final message in prompt.messages) PromptMessage.of(message)],
        prompt.text,
      );

  const LastPrompt._(this.messages, this.text);

  final List<PromptMessage> messages;

  /// The whole prompt as `TurnPrompt.text` renders it: what Copy puts on
  /// the clipboard and what the long-campaign fixture records.
  final String text;

  /// The sum of the messages' estimates.
  int get tokens => messages.fold(0, (sum, message) => sum + message.tokens);

  @override
  String toString() => 'LastPrompt(${messages.length} messages)'; // no content
}

class PromptMessage {
  PromptMessage.of(ChatMessage message)
      : role = message.role,
        tokens = estimateTokens(message.content),
        layers = promptLayers(message.content);

  final String role;
  final int tokens;
  final List<PromptLayerPart> layers;
}

/// One layer of a message. [name] is the heading as sent, without brackets
/// (`engine`, `Story so far`), or null for text with no heading, such as
/// "Player action: …".
class PromptLayerPart {
  const PromptLayerPart(this.name, this.content);
  final String? name;
  final String content;
  int get tokens => estimateTokens(content);
}

/// The headings a prompt message can hold, in the order the engine joins
/// them (`ContextAssembly._join`, `TurnHistory.text`).
const promptHeadings = [
  ...PromptLayerName.values, // engine, sx5, campaign, character, scene, rules, safety
  'Story so far',
  'Recent turns',
];
```

`promptLayers(content)` scans `promptHeadings` in order. A heading counts only at the start of
the content or right after `\n\n`, as `[name]\n`, and only after the previous heading found.
Text before the first heading, or a message with none, is one part with `name: null`. Each
part's content excludes its heading line and the blank line that separates it from the next.
Trim only those separators, never the layer's own text.

Export it from `turn_stream_client.dart`, or import it directly where needed.

#### 2. The event
**File**: `lib/services/turns/turn_provider.dart`
**Changes**: Add `TurnPrompt` to the engine `show` list and add:

```dart
/// The prompt a story turn is about to send to the model (#471): once a
/// turn, before its first request. Not shown in the story. It can name
/// hidden places, so it is held in memory only (see `LastPrompt`).
final class TurnPromptSent extends TurnEvent {
  const TurnPromptSent(this.prompt);

  final TurnPrompt prompt;

  // Identity equality: prompts are not compared.

  @override
  String toString() =>
      'TurnPromptSent(${prompt.messages.length} messages)'; // never the text
}
```

Update the `TurnEvent` doc ("narration text, a summary of the state changes …, what a request
used, or the prompt a turn sent").

**File**: `lib/services/turn_stream_client.dart`: add `TurnPromptSent` to the `export … show`
list (`:18-25`). The `streamTurnEvents` doc can mention it. Count it in `chunks` like any
event, and do not special-case it. Log nothing new.

#### 3. The provider emits it
**File**: `lib/services/turns/direct_turn_provider.dart`
**Changes**: Right after `final prompt = await engine.prompt(...)` (`:201-210`) and before
the send loop:

```dart
    // What the turn sends, for the play screen's Last prompt view (#471).
    // Once: a resend to the backup sends the same messages.
    yield TurnPromptSent(prompt);
```

Add a sentence to the class doc: each story turn reports its prompt once as a
`TurnPromptSent`, before sending it, and the check request is not reported.

#### 4. The controller holds it
**File**: `lib/services/conversation/conversation_controller.dart`
**Changes**:
- Import `../turns/last_prompt.dart` and add a field `LastPrompt? _lastPrompt;`.
- Add a getter with this doc: "The prompt the latest story turn of this session sent, or null
  before one has. Kept when that turn fails or is cancelled. Held only here: it is never
  cached or saved, because it can name hidden places."
- In the `listen` callback, after the `TurnUsage` block:

```dart
      if (event is TurnPromptSent) {
        // Not story progress: the status stays as it is.
        if (run == _runVersion) {
          _lastPrompt = LastPrompt.of(event.prompt);
          _notify();
        }
        return;
      }
```

- Add `case TurnPromptSent(): break;` to the exhaustive switch.
- `reload()` and `cancel()` do not clear `_lastPrompt`.

#### 5. Existing tests that see the new event
- `test/device_turn_engine_test.dart:110` and `test/nova_style_turns_test.dart:144`: add a
  `TurnPromptSent` case. In `device_turn_engine_test`, record it on `Played`
  (`played.prompts.add(...)`) so tests can assert on it.
- `test/narrative_checks_test.dart:360-370`: the `play` helper drops `TurnPromptSent`
  (`.where((event) => event is! TurnPromptSent)`), with a comment. The event-list expectations
  at `:417, 461, 476, 569` then stay as they are.
- Run the full suite and fix any other whole-event-list comparison the same way.

#### 6. New tests
- **`test/last_prompt_test.dart`** (unit):
  - A system message with all four protected layers splits into `engine, sx5, rules, safety`
    with their text.
  - A history message splits into `Story so far` and `Recent turns`.
  - `Player action: go` is one part with a null name.
  - Narration in `[Recent turns]` that holds `\n\n[scene]\n` is not split.
  - Campaign text that holds `[engine]` (out of order) is not split.
  - `tokens` for each message equals `estimateTokens(content)`, and the total is their sum.
  - `text == prompt.text`.
  - `toString()` holds no content.
- **Provider** (in `test/device_turn_engine_test.dart`, using its `direct(...)` and `play(...)`
  helpers):
  - A player turn yields exactly one `TurnPromptSent`, before any `TurnNarration`. Its
    messages, as JSON, equal `requests.last['messages']`.
  - A generated opening yields one, and its last message is the opening instruction.
  - A card-greeting opening and a replayed turn yield none.
  - With `narrativeChecks`, the held prompt equals the second request, not the check request.
- **Backup** (in the #448 backup test file; find it with
  `grep -rln "backupFor\|BackupState" test`): a turn that switches to the backup yields one
  `TurnPromptSent`, not two.
- **Controller** (in `test/session_cost_test.dart` style, with a scripted provider via
  `TurnStreamClient.withProvider`):
  - After a turn whose provider yields `TurnPromptSent`, `lastPrompt` is set and has the
    expected messages.
  - The prompt event alone does not change `status` to `streaming`.
  - A failed turn keeps `lastPrompt`.
  - A later turn replaces it.
  - A stale run's prompt (cancel, then a new turn) is ignored.
  - After the turn, no row in the `MemoryDatabase` (every table and setting, JSON-encoded)
    holds a sentinel string that appears only in the prompt.
- **Diagnostics** (`test/client_diagnostics_test.dart`): a scripted provider yields
  `TurnPromptSent` with a sentinel in its messages. The logged `turn_stream` event holds no
  sentinel (`logs.expectNoContent()` plus an explicit `contains` check), even when the turn
  then fails.

### Success Criteria:

#### Automated Verification:
- [x] Format check passes: `cd client; dart format --output=none --set-exit-if-changed .`
- [x] Analysis passes: `cd client; flutter analyze`
- [x] All tests pass: `cd client; flutter test`
- [x] New tests pass: `flutter test test/last_prompt_test.dart test/device_turn_engine_test.dart test/session_cost_test.dart test/client_diagnostics_test.dart test/narrative_checks_test.dart`

#### Manual Verification:
- [ ] None for this phase. It has no visible change.

**Implementation Note**: After completing this phase and all automated verification passes,
pause here for manual confirmation from the human that the manual testing was successful
before proceeding to the next phase.

---

## Phase 2: The Last Prompt View

### Overview
A **Last prompt** action on the play screen, shown with Advanced features on in direct mode,
opens a page. The page shows the held prompt when the campaign's director mode is on and can
copy it.

### Changes Required:

#### 1. The page
**File**: `lib/screens/last_prompt_page.dart` (new)

`LastPromptPage({required String campaignId, required ConversationController controller,
required DirectorModeStore directorMode})`, a `StatefulWidget`:
- **Director mode.** `initState` loads `directorMode.isOn(campaignId)`. Until it loads, show a
  progress indicator. The switch saves with `directorMode.set(...)`, as `journal_page.dart:55-80`
  does: on a failed save, revert and show a message.
- **Body.** A `ListView`:
  1. `DirectorModeSwitch(value:, onChanged:, reveals: 'the prompt the latest story turn sent to the model, which can name hidden places and the director's layer')`.
  2. Director mode off: `Text('Turn on director mode to see the prompt.')` and nothing else.
  3. On, with `controller.lastPrompt == null`:
     `Text('No story turn has sent a prompt since this campaign was opened. Play a turn to see it here.')`.
  4. On, with a prompt:
     - `DirectorOnly('The prompt can name hidden places and other spoilers.')`
     - A total line, key `last-prompt-total`:
       `'About ${SessionCost.formatTokens(p.tokens)} tokens in ${p.messages.length} messages. Kept only while this campaign is open.'`
     - For each message, an `ExpansionTile`, key `last-prompt-message-$i`, collapsed by
       default. Its title is `'${i + 1}. ${role}'`. Its subtitle is
       `'About ${formatTokens(m.tokens)} tokens'`.
     - Inside each message, one block per layer, key `last-prompt-layer-$i-${name ?? 'text'}`:
       a heading (`'[${name}]'`, or no heading for a null name) with
       `'about N tokens'`, and the content as `SelectableText`.
- **Live updates.** Wrap the body in a `ListenableBuilder` on `controller`, so a turn that
  finishes while the page is open shows its prompt.
- **App bar.** Title `'Last prompt'`. Action: `IconButton(key: Key('last-prompt-copy'),
  tooltip: 'Copy prompt', icon: Icon(Icons.copy))`. It is enabled only when director mode is
  on and a prompt is held. It runs `Clipboard.setData(ClipboardData(text: prompt.text))`, then
  `if (!mounted) return;`, then `context.showMessage('Prompt copied.')`.

Follow the storybook theme and the existing pages' spacing (`turn_events_page.dart` is the
closest model). Use no new colours.

#### 2. The play screen
**File**: `lib/screens/conversation_page.dart`
**Changes**:
- Add a constructor parameter with this doc: "Each campaign's director mode. The Last prompt
  view (#471) shows the prompt only with it on. Null hides Last prompt."

  ```dart
  final DirectorModeStore? directorMode;
  ```

- In `_appBarActions`:

  ```dart
      final directorMode = widget.directorMode;
      final lastPrompt = !_direct || directorMode == null
          ? null
          : _PlayAction('Last prompt', Icons.receipt_long_outlined,
              () => _openLastPrompt(controller, directorMode),
              key: const Key('last-prompt'));
  ```

  It is not wrapped in `unlessBusy`: it only reads memory, like Recap. Update the method doc
  ("every action but Recap and Last prompt is disabled while a turn plays").
  - Simple mode: not added.
  - Wide: after `model`, in the first icon list `[outline, npc, npcs, style, limits, model, lastPrompt]`.
  - Compact: in the third More group `[style, limits, model, lastPrompt]`.
- Add `_openLastPrompt` to push a `MaterialPageRoute` to `LastPromptPage(campaignId:
  widget.campaignId, controller: controller, directorMode: directorMode)`.

**File**: `lib/main.dart:286-304`: pass `directorMode: DirectorModeStore(services.database)`.
Import the store.

#### 3. Tests
**File**: `test/last_prompt_page_test.dart` (new). Use the existing play-screen test setup
(`test/conversation_page_test.dart`, `test/support/advanced_features.dart`, `FakeTurnProvider`
with a scripted turn that yields `TurnPromptSent`), a `MemoryDatabase`-backed
`DirectorModeStore`, and isolated storage (`useIsolatedAppStorage()`) where any real database
is opened.
- Advanced features off: no `last-prompt` action at wide or compact widths, and none under
  More.
- Advanced on, direct: the icon has the tooltip "Last prompt" when wide. It is a More item
  when compact. It is enabled while a turn plays.
- Advanced on, offline (`ProviderMode.offline`): no action.
- `directorMode: null`: no action.
- Director mode off:
  - The page shows the switch and "Turn on director mode to see the prompt."
  - It shows none of the prompt's text (find a sentinel: `findsNothing`).
  - Copy is disabled.
- Turning the switch on saves `director_mode:<id> = true` and shows the prompt.
- Director mode on, no turn played: the "No story turn has sent a prompt…" text shows, and
  Copy is disabled.
- After a turn:
  - The total reads "About N tokens in M messages" (N computed with `LastPrompt.of`).
  - Each message tile shows its role and tokens.
  - Expanding the system message shows `[engine]` and its token line.
  - The sentinel is visible.
- Copy: mock the platform clipboard as `conversation_page_test.dart` or `crash_reports_test.dart`
  already do. The clipboard holds exactly `prompt.text`, and "Prompt copied." shows.
- A failed turn after a successful one still shows the earlier prompt.

**File**: `test/play_screen_layout_test.dart` (and any test that counts app-bar icons or lists
More items): update for the new action.

### Success Criteria:

#### Automated Verification:
- [x] Format, analyze and test pass: `pwsh tools/check.ps1` (or the three commands from `client/`)
- [x] New page tests pass: `flutter test test/last_prompt_page_test.dart test/play_screen_layout_test.dart test/conversation_page_test.dart`

#### Manual Verification:
- [ ] With Advanced features on, on a campaign with a key saved, play a turn. Last prompt is in
      the app bar (wide) or under More (narrow).
- [ ] With director mode off, the page shows only the switch and the hint. Turning it on shows
      the prompt. The Journal, Places and NPC state screens now show director mode on as well
      (it is the same setting).
- [ ] The messages, layers and token counts look right. The total is close to the provider's
      reported prompt tokens in the session cost bar (within a rough factor, since it is an
      estimate).
- [ ] Copy prompt, then paste into a text editor. The text is `<system>…`, `<user>…` blocks,
      identical to what the page shows.
- [ ] Restart the app and open the same campaign. Last prompt says no prompt has been sent yet.
- [ ] After a failing turn (for example a bad key), Last prompt still shows the previous
      turn's prompt.
- [ ] In simple mode (Advanced off) there is no Last prompt anywhere.

**Implementation Note**: After completing this phase and all automated verification passes,
pause here for manual confirmation from the human that the manual testing was successful
before proceeding to the next phase.

---

## Phase 3: The Long Fixture Campaign and Its Baseline

### Overview
A data-driven, 40-turn campaign replayed through the engine with a fixed clock and IDs. A test
builds its next prompt and compares it with a committed baseline. A flag rewrites the baseline
for the epic's later PRs.

### Changes Required:

#### 1. The script (written by hand)
**File**: `fixtures/campaigns/long-campaign/script.json`

```jsonc
{
  "format": 1,
  "campaign_id": "long-campaign",
  "characters": [ /* rows for the `characters` table, fixed IDs */ ],
  "campaign": { /* the `campaigns` row: id, title, premise, user_character_id,
                   primary_npc_id, additional_npc_ids, play_style: "narrative",
                   campaign_type: "adventure" */ },
  "opening": { "reply": { "narration": "…", "proposals": [ … ] } },
  "turns": [   // exactly 40, played as turns 1..40
    { "player_input": "…", "reply": { "narration": "…", "proposals": [ … ] } }
  ],
  "next_action": "…",          // turn 41's player action, used for the prompt
  "probes": [
    { "id": "gate-password", "introduced_turn": 3, "recalled_turn": 41,
      "kind": "world_fact", "hidden": false,
      "needle": "The Silver Gate opens to the word Saltglass",
      "note": "Told by Maren in turn 3; asked about in the next action." }
  ]
}
```

What to write:
- **Cast.** Ari (user), Edrin (primary NPC, harbour master), and two other NPCs in the cast
  (Brann, a smith; Cora, a pilot). The cast stays well under 6, so cast members are always in
  the prompt and serve as controls. Maren, a smuggler, is not a cast character. She exists
  only in narration and facts. She is the "NPC introduced early who comes back".
- **Shape.**
  - Turns 1-10 introduce the probed items.
  - Turns 11-30 move the story elsewhere. They add enough newer facts and places to push early
    ones past the caps: about 20 world facts, 12 memories, 4 relationship records, about 16
    known places and 2 hidden places in total, with moves between places.
  - Turns 31-40 come back. Turns 39 and 40 name the Silver Gate and Maren in player input or
    narration, and `next_action` asks about the password, so #472's name matching (action plus
    the last 2 turns) has something to find.
- **Size.** Each narration is 700-1,100 characters, written as real prose with the names in
  it. Then the 8 recent turns use about 2,000 tokens of the 3,000-token history budget, and
  `[Story so far]` holds only the latest few older turns. This is the realistic state #475
  targets.
- **Proposals.** Use the shapes already in tests:
  - `simple_mode_memory_test.dart:59-109`
  - `campaign_facts_turns_test.dart`
  - `location_turns_test.dart`
  - `current_place_turns_test.dart`

  Keep within the engine's limits: at most `maxFactsPerTurn` (5) facts and
  `maxLocationsPerTurn` (3) places per turn. Every proposal must be accepted. The loader fails
  the test on any rejection (see below).
- **Probes, about 10, all introduced in turns 1-10.** Cover each kind, and mix items named
  again late with items not named again (controls):

| id | introduced | kind | named again late? |
|---|---|---|---|
| `gate-password` | 3 | world fact | yes (next action) |
| `maren-debt` | 5 | memory (Ari) | yes (turns 39-40 name Maren) |
| `edrin-trust` | 4 | relationship (Edrin → Ari) | no |
| `silver-gate` | 2 | known place | yes |
| `drowned-chapel` | 7 | hidden place | no |
| `lighthouse-fire` | 6 | world fact | no |
| `brann-oath` | 8 | memory (Brann) | no |
| `maren-arrives` | 3 | event (narration text of turn 3) | yes |
| `first-storm` | 1 | event (narration text of turn 1) | no |
| `cora-route` | 9 | known place | no |

Each `needle` is a short substring copied exactly from the stored text: the fact's statement or
content, the place's name, or a phrase of the turn's narration. The test then finds it
wherever the engine puts it (a fact line, the places list, `[Story so far]`, `[Recent turns]`).
`hidden: true` marks items the player must never see (`drowned-chapel`).

#### 2. The loader
**File**: `test/support/long_campaign.dart` (new)

```dart
/// The long fixture campaign (#471): `fixtures/campaigns/long-campaign/`.
/// Replays its script through the engine's own save path with a fixed
/// clock and IDs, so the same script always gives the same campaign and the
/// same next prompt. No model is called.
class LongCampaign {
  static final directory = Directory('../fixtures/campaigns/long-campaign');

  static LongCampaign load();     // reads script.json
  Future<void> playInto(LocalDatabaseApi database);  // characters, campaign, opening, 40 turns
  Future<DeviceTurnPrompt> nextPrompt(LocalDatabaseApi database);
  final List<Probe> probes;
  final String nextAction;
}

/// A clock that moves on one minute each time it is read, from
/// 2026-01-01T00:00:00Z, and IDs counted from 1, shaped as UUIDs.
class FixtureEnv extends EngineEnv { … }
```

- **`playInto`:**
  - Put the `characters` and `campaign` rows as written.
  - Make `engine = DeviceTurnEngine(LocalTurnStore(database, recapLabel: 'Recap'), env: FixtureEnv())`.
  - `campaign = await engine.loadCampaign(id, TurnTrace('fixture'))`.
  - Play the opening with `engine.save(... id: '$id-t00', playerInput: '', raw: jsonEncode(opening.reply), shown: narration, opening: OpeningSource.generated)`.
  - For each turn `n`, `engine.save(... existing: await store.listTurns(id), id: '$id-t${n.toString().padLeft(2, '0')}', playerInput:, raw:, shown:)`.
    Reload the campaign before each save, because `save` reads it, as `DirectTurnProvider` does
    per turn.
  - After each save, check the `TurnTrace` and fail with the turn number if anything was
    refused: `factProposalsRejected`, `locationProposalsRejected`, `moveProposalsRejected`,
    `locationPartsDropped` or `beatProposalsRejected` is non-zero, or `replyProblem` is
    non-null. A script change that the engine silently refuses must not pass.
- **`nextPrompt`:** call `engine.prompt(campaign:, existing: await store.listTurns(id),
  playerInput: nextAction, sx5Instructions: Sx5Framework.builtIn.instructions, defaults:
  ModelOverrides(model: defaultModel, temperature: …, maxOutputTokens: …), trace:)`. Take the
  default model values from the constants `effectiveModelSettings` uses (`context.dart:213`).
- Expose the env and turn-ID scheme so #475 (scripted summary replies) and #474 (a lorebook
  card in `characters`) can extend the script without changing the replay.

#### 3. The baseline test
**File**: `test/long_campaign_test.dart` (new)

```dart
// The long fixture campaign's next prompt against its baseline (#471, epic
// #476). To record a change on purpose, rewrite the baseline and commit the
// diff with the PR:
//
//   UPDATE_LONG_CAMPAIGN=1 flutter test test/long_campaign_test.dart
//   (PowerShell: $env:UPDATE_LONG_CAMPAIGN='1'; flutter test test/long_campaign_test.dart; Remove-Item Env:UPDATE_LONG_CAMPAIGN)
```

The tests:
- `useIsolatedAppStorage()` at the top, as every database test does. The campaign itself lives
  in a `MemoryDatabase`.
- **"the script replays with every proposal accepted":** `playInto`. The checks are in the
  loader. Then assert:
  - 41 turns are stored.
  - Each probe's needle is found in the stored data: a campaign fact, a location's name or
    description, or a turn's narration. A typo cannot make a probe silently "out".
- **"the next prompt is deterministic":** play into two fresh `MemoryDatabase`s and assert that
  both `nextPrompt(...).text` values are equal. #472 needs this property too.
- **"hidden items never reach a player-visible message"** (always true, not part of the
  baseline): for each probe with `hidden: true`, the needle is in no `user` message.
- **"the next prompt matches the baseline":**
  - `final prompt = LastPrompt.of(await campaign.nextPrompt(db))`.
  - Build `actual`:

    ```jsonc
    {
      "next_action": "…",
      "total_tokens": 9876,
      "messages": [
        { "role": "system", "tokens": 4321,
          "layers": [ { "name": "engine", "tokens": 1234 }, … ] }
      ],
      "probes": {
        "gate-password": { "in_prompt": false },
        "silver-gate": { "in_prompt": true, "message": 1, "layer": "scene" }
      }
    }
    ```

    A probe's location is the first message and layer whose content contains its needle. A
    null layer name is written as `"text"`.
  - When `UPDATE_LONG_CAMPAIGN` is set to a non-empty value:
    - Write `baseline.json` (`JsonEncoder.withIndent('  ')` plus a trailing newline).
    - Write `next-prompt.txt` (`prompt.text` plus a trailing newline, LF line endings).
    - Write `long-campaign.azerpg.json`:
      `CampaignPorter(db, clock: () => DateTime.utc(2026, 1, 2), newId: <counter>).export(['long-campaign'])`.
    - `markTestSkipped('Baseline rewritten')`, or print the paths.
  - Otherwise:
    - `expect(actual, jsonDecode(baseline.json))`.
    - `expect(prompt.text, normalized(next-prompt.txt))`, with `\r\n` replaced by `\n` and the
      one trailing newline removed.
    - On failure, the `reason:` says: "The long campaign's next prompt changed. If this is
      intended, rewrite the baseline with UPDATE_LONG_CAMPAIGN=1 (see the top of this file)
      and record the probe and token changes in the PR."

  The bundle is not compared, because its snapshots carry the time they were written.

#### 4. Repository files
- **`fixtures/campaigns/README.md`** (new). It covers:
  - What the long campaign is and why it exists (epic #476).
  - The file list: hand-written versus generated files.
  - How to rewrite the baseline, in bash and in PowerShell.
  - The rule that each epic PR rewrites the baseline and pastes the probe table changes and the
    total token change into its PR description.
  - How to load the bundle in the app for a manual check (Import campaign, then play one turn
    and open Last prompt).
  - That the script may grow: a lorebook card for #474, scripted summary replies for #475.
    Existing turns and probes should not be changed casually, because the probes measure
    those turns.
  - That it is not a parity fixture (see `fixtures/engine/README.md`).
- **`.gitattributes`**: add the following, so `next-prompt.txt` compares byte for byte on
  Windows checkouts with `autocrlf=true`:

  ```
  # The long-campaign fixture is compared as exact text (#471).
  fixtures/campaigns/** text eol=lf
  ```

- Generate the first `baseline.json`, `next-prompt.txt` and `long-campaign.azerpg.json` with the
  update command, review them, and commit them with the PR. The PR description records the
  baseline probe table (which early items are in or out today) and the total tokens. This is
  the "before" for #472.

### Success Criteria:

#### Automated Verification:
- [x] `flutter test test/long_campaign_test.dart` passes with no environment variable set
- [x] Running it twice gives no file changes, and `git status` is clean after a normal run
- [x] With `UPDATE_LONG_CAMPAIGN=1`, it rewrites the three files and a rerun without the
      variable passes
- [x] `pwsh tools/check.ps1` passes. Its decoy check proves that no test touched real
      `%APPDATA%`.

#### Manual Verification:
- [ ] Read `next-prompt.txt`: it looks like a real turn prompt, `[Story so far]` holds only
      recent older narration, and the early probes marked out are truly absent
- [ ] `baseline.json`'s probe results match intuition: the controls are out, and cast members
      are in
- [ ] Import `fixtures/campaigns/long-campaign/long-campaign.azerpg.json` in the app (Advanced
      on), open it, and play one turn with a real model. Last prompt shows a prompt of the same
      shape and similar size as `next-prompt.txt`. The campaign's journal, places and facts
      look coherent.

**Implementation Note**: After completing this phase and all automated verification passes,
pause here for manual confirmation from the human that the manual testing was successful
before proceeding to the next phase.

---

## Phase 4: Docs

### Overview
Record the view, the memory-only rule and the fixture where behaviour is documented.

### Changes Required:
- **`docs/decisions/ADR-006-layered-system-prompt.md`**: add a note dated 2026-12-11, #471:
  - Director mode on the device now shows the last story prompt: messages, layers and
    approximate tokens (characters / 4), with a copy of the exact text.
  - It is the narration prompt only, not the check request.
  - It is held in the play screen's memory only, and never saved, exported or put in a crash
    report, because the engine layer can name hidden places.
  - It is shown only with the campaign's director mode on.
- **`docs/platform-support.md`**:
  - In "Director mode" (`:417-436`), add the play screen's Last prompt to the list of what it
    reveals. Reword "It changes only what these screens show" so it includes the play screen,
    and keep "A turn's prompt is the same either way."
  - Add a short "Last prompt" subsection: where it is (Advanced features, direct mode), what it
    shows, Copy, memory-only, the check request not shown, and none for card greetings or
    offline turns.
- **`docs/architecture/llm-orchestration.md`**: one paragraph after `:22`:
  - The story prompt is reported once per turn to the play screen (`TurnPromptSent`) for the
    Last prompt view and held only in memory.
  - The long fixture campaign (`fixtures/campaigns/long-campaign/`, `test/long_campaign_test.dart`)
    is the yardstick for changes to what the prompt holds.
- **`lib/services/settings/director_mode_store.dart`**: the class doc adds that it also gates
  the play screen's Last prompt view. "A turn's prompt is the same either way" stays.
- **`docs/decisions/ADR-013-simple-mode.md`**: if it lists the play screen's advanced-only
  actions, add Last prompt. Otherwise leave it.

### Success Criteria:

#### Automated Verification:
- [x] `pwsh tools/check.ps1` passes
- [x] `grep -rn "Last prompt" docs` finds the ADR-006 note and the platform-support section

#### Manual Verification:
- [ ] The docs read correctly and match the behaviour

---

## Testing Strategy

### Unit Tests:
- `LastPrompt` parsing: ordered headings, untitled parts, no false splits, token sums, exact
  text, and a `toString` with no content.
- `TurnPromptSent.toString` has no content.

### Integration Tests:
- **Provider emission.** One prompt per turn, matching the request. Generated openings
  included. None for card greetings or replays, and none extra for a backup resend. The check
  request is not the held prompt.
- **Controller.** Holds, keeps on failure, replaces, ignores stale runs, leaves status
  unchanged, and persists nowhere (sentinel scan).
- **Diagnostics.** No prompt content in the `turn_stream` event.
- **Long campaign.** Replay with no rejections, needles present, deterministic, hidden items
  only in system messages, and baseline equality.

### Widget Tests:
- Action visibility by mode, width, provider mode and director store.
- The director-mode gate and switch persistence.
- The empty state, the breakdown display, copy to the clipboard, and the prompt kept after a
  failure.

### Manual Testing Steps:
1. Advanced features on, a direct campaign with a key: play a turn, open Last prompt. The page
   shows the switch only. Turn director mode on: the prompt shows.
2. Expand each message. Check the layer names and tokens, and copy and paste the prompt into a
   diff tool.
3. Make a turn fail. Last prompt keeps the last good prompt.
4. Close and reopen the campaign. There is no prompt until a turn is played.
5. Turn Advanced features off. No Last prompt.
6. Import the long-campaign bundle, play one turn, and compare its Last prompt with
   `fixtures/campaigns/long-campaign/next-prompt.txt` in a diff tool. They differ in the action
   and the latest turn, and match in shape.

## Performance Considerations

- `LastPrompt.of` runs once per turn on a prompt of about 10-40 KB. This is negligible.
- The page uses a `ListView` with collapsed `ExpansionTile`s, so the long SX-5 layer is not
  laid out until it is expanded.
- The fixture test does 41 engine saves on a `MemoryDatabase` twice (determinism) plus once for
  the baseline. Reuse one replay per database where possible. It should take a few seconds.

## Migration Notes

None. Nothing is stored, the schema and bundle format are unchanged, and director mode reuses
the existing `director_mode:<campaign id>` setting.

## Decisions Made Autonomously

1. **Question:** What gates the view: the per-campaign `DirectorModeStore`, or only Advanced
   features? (Research OQ1)
   **Choice:** Both.
   - The **Last prompt** action appears only with Advanced features on (and in direct mode,
     with a director store passed).
   - The page shows the prompt only when the campaign's director mode is on. It carries the
     standard `DirectorModeSwitch`, so the player can turn it on right there.

   **Rationale:** The issue says "In director mode (Advanced features on)". In this app,
   director mode is the per-campaign spoiler switch, and every other screen that shows hidden
   places requires it. The prompt names hidden places, so showing it to anyone with Advanced
   features on would bypass the spoiler model. An in-page switch keeps it one tap away.
   **Revisit if:** the owner meant Advanced features alone. In that case, drop the switch and
   the gate on the page and keep the `DirectorOnly` note.

2. **Question:** Where is the prompt held, and how does it get there? (Research OQ2)
   **Choice:** It travels as a new sealed subtype `TurnPromptSent(TurnPrompt)`, yielded by
   `DirectTurnProvider`. The `ConversationController` holds its `LastPrompt` breakdown in a
   field.
   **Rationale:** Data from the provider reaches the controller only as `TurnEvent`s (the
   `TurnUsage` precedent). The engine is recreated per turn. Keeping the prompt on the
   provider or `TurnStreamClient` would make it outlive the play screen and be shared across
   campaigns. The controller's lifetime is exactly "this campaign's play session". Updating
   the 3 exhaustive switches is a small cost.
   **Revisit if:** another screen needs the prompt after the play screen closes.

3. **Question:** Which prompt counts as "last"? (Research OQ3)
   **Choice:**
   - It is the **story (narration) prompt** only, yielded once per turn right after it is
     built and before the first request. That includes a generated opening.
   - It is not the check-decision request.
   - A resend to the backup yields no second event.
   - Card-greeting openings, replays and offline turns yield none, and the previous prompt
     stays.
   - A failed or cancelled turn's prompt is kept, because it was built for sending and helps
     explain the failure.
   - A stale run's prompt is ignored.

   **Rationale:** The epic measures what the narration prompt holds. The check request is
   small and unrelated. Keeping the prompt on failure makes the view useful for debugging.
   **Revisit if:** the check request's prompt is needed. It could then be a second, labelled
   entry.

4. **Question:** How is the layer display done? (Research OQ4)
   **Choice:** `LastPrompt` parses each message by scanning the known headings in the
   engine's fixed join order, each at most once and only at the start or after a blank line.
   Names are shown as sent (lowercase `[engine]`, `[scene]`, plus `[Story so far]` and
   `[Recent turns]`). Text with no heading (the player action, opening instruction or check
   result) is an untitled part.
   **Rationale:** It needs no change to the engine port, and it cannot be fooled by quoted
   headings in later layers. Copy and the fixture use the exact `TurnPrompt.text` anyway, so
   a mis-split could only affect the display.
   **Revisit if:** the engine starts adding headings or reorders layers. Then carry the layer
   structure on `DeviceTurnPrompt` instead of parsing.

5. **Question:** Should hidden places be marked individually? (Research OQ5)
   **Choice:** No. The whole prompt is behind director mode, with one
   `DirectorOnly('The prompt can name hidden places and other spoilers.')` note at the top.
   **Rationale:** Marking would mean parsing the engine layer's place list. The gate already
   protects the player.
   **Revisit if:** players want to show the prompt to others without spoilers.

6. **Question:** What form does the fixture take: a Dart builder or JSON; played turns or
   direct rows? (Research OQ6)
   **Choice:**
   - A hand-written JSON script at `fixtures/campaigns/long-campaign/script.json`, with the
     characters, the campaign row, the opening, 40 turns of input and model reply, the next
     action and the probes.
   - A loader in `test/support/long_campaign.dart` replays it through `DeviceTurnEngine.save`
     with a fixed `FixtureEnv` (a clock that advances one minute per read, counted IDs) and
     fixed turn IDs.
   - It does not go through `DirectTurnProvider` with a mock HTTP model, and it is not a
     parity case.

   **Rationale:** Replies with proposals exercise the real apply path, so facts, places and
   moves are made as in play. The fixed env makes `changedAt` and IDs deterministic, which
   `DirectTurnProvider` cannot do, because it always uses the default env. JSON makes later
   PRs' changes reviewable as data, and `fixtures/engine`'s README forbids new parity cases.
   The loader fails on any refused proposal, so the script cannot drift silently.
   **Revisit if:** the engine's save path starts needing provider-only steps, such as #475's
   background summary. Then add those steps to the loader, scripted.

7. **Question:** How are manual checks done? (Research OQ7)
   **Choice:** The update mode also writes `next-prompt.txt` (the exact next prompt) and
   `long-campaign.azerpg.json` (an importable bundle made with `CampaignPorter`, using a fixed
   clock and IDs). There is no debug-only seed code in the app.
   **Rationale:** The text file can be read and diffed directly. The bundle uses the existing
   import, so the campaign can be played and inspected with Last prompt in the real app, with
   no new app code.
   **Revisit if:** the bundle churns too much between updates (its snapshot times come from
   `DateTime.now()`). Then stop committing it and generate it on demand.

8. **Question:** What does the baseline pin? Exact tokens, or only facts in and out? (Research
   OQ8)
   **Choice:** All of it. It pins each probe's in/out result and its message and layer, the
   tokens per layer and per message, the total, and the full prompt text (`next-prompt.txt`).
   One command (`UPDATE_LONG_CAMPAIGN=1`) rewrites them. Hidden-item safety and determinism
   are separate, always-on assertions.
   **Rationale:** The epic wants each PR to record which early items reach the prompt and the
   token count, as a diff. Pinning everything makes that diff automatic and impossible to
   forget. Unrelated prompt-wording PRs must rerun one command, and their diffs then show
   their own token effect.
   **Revisit if:** unrelated PRs find the rewrite burdensome. Then drop the text and
   per-layer tokens from the equality and keep probes plus the total.

9. **Question:** Event name and its `toString`.
   **Choice:** `TurnPromptSent`. `toString` gives only the message count, equality is by
   identity, and `LastPrompt.toString` is likewise content-free.
   **Rationale:** `TurnPrompt` is taken by the engine. Content-free strings keep the prompt
   out of any log, test output or error text that prints events.
   **Revisit if:** never, unless naming conventions change.

10. **Question:** Should the new event count in the `turn_stream` event's `chunks`?
    **Choice:** Yes. It is counted like every other event, with no special case, and nothing
    new is logged.
    **Rationale:** `TurnUsage` is counted the same way, and `chunks` is already "events", not
    narration pieces. Existing diagnostics tests use scripted providers and are unaffected.
    **Revisit if:** someone reads `chunks` as narration pieces in analysis.

11. **Question:** How are token counts computed?
    **Choice:**
    - A message's tokens are `estimateTokens(message.content)`.
    - A layer's tokens are `estimateTokens(layer content without its heading)`.
    - The prompt total is the sum of the message estimates.
    - Counts are shown with `SessionCost.formatTokens` and the word "About".

    **Rationale:** This is the issue's stated estimator (4 characters per token), consistent
    between the view and the baseline. Layer sums can differ slightly from the message
    estimate because of headings and rounding, and that is acceptable for an estimate.
    **Revisit if:** a real tokenizer is added.

12. **Question:** Where does the action go, and is it disabled while a turn plays?
    **Choice:**
    - Label **Last prompt**, icon `receipt_long_outlined`, key `last-prompt`.
    - Wide: after Model in the first icon group.
    - Compact: in the third More group, after Model.
    - It stays enabled while a turn plays, like Recap.
    - It is hidden in simple mode, in offline mode, and when no director store is passed.

    **Rationale:** It sits beside the other campaign/model tools. It only reads memory, so it
    is safe during play, and seeing the prompt of the turn now streaming is useful.
    **Revisit if:** the compact More menu becomes too long.

13. **Question:** Should the view be a dialog or a page, and a snapshot or live?
    **Choice:** A pushed full page (`LastPromptPage`) that listens to the controller, so it
    updates when a new prompt arrives.
    **Rationale:** Prompts are long (the SX-5 layer alone is large). A page with collapsible
    messages reads better than a dialog. Listening avoids showing a stale prompt.
    **Revisit if:** the update while reading is confusing. Then take a snapshot on open.

14. **Question:** How long is the prompt held?
    **Choice:** For the `ConversationController`'s lifetime, which is while that campaign's play
    screen is open. It is not app-wide and survives no restart.
    **Rationale:** The issue says "held in memory for the session only". The controller is the
    existing session-only holder (`_sessionCost`), and a shorter life means less exposure of
    hidden data.
    **Revisit if:** users want to compare prompts across campaigns in one app session.

15. **Question:** No "preview next prompt" button?
    **Choice:** None. The view shows only what was sent.
    **Rationale:** It is out of the issue's scope. The fixture test and `next-prompt.txt` cover
    model-free prompt building.
    **Revisit if:** the epic's manual comparisons need a live preview on real campaigns.

16. **Question:** What is the copy format?
    **Choice:** Exactly `TurnPrompt.text` (`<role>\ncontent` blocks joined by blank lines),
    with no header or token lines.
    **Rationale:** It is the exact prompt and matches `next-prompt.txt`, so a copied prompt
    diffs cleanly against the fixture's.
    **Revisit if:** model or token metadata is wanted in the copy.

17. **Question:** What should the fixture's shape and contents be?
    **Choice:**
    - A narrative adventure with no outline.
    - Ari, primary NPC Edrin, and cast Brann and Cora. Maren appears only in narration and
      facts.
    - An opening and 40 turns, with narrations of 700-1,100 characters.
    - About 20 world facts, 12 memories, 4 relationships, about 16 known places and 2 hidden
      places, introduced so early items cross every cap.
    - Turns 39-40 and the next action name the Silver Gate and Maren.
    - About 10 probes from turns 1-10, mixing items named again late with controls (table in
      Phase 3).

    **Rationale:**
    - Narrative play avoids the check request and mechanics noise.
    - The narration length makes the 3,000-token history budget bind realistically.
    - The counts exceed the caps (8 facts per kind, 12 known places), so the baseline shows
      early items dropping out.
    - The late mentions give #472 and #473 something to match.
    - The controls show that a change only adds what is relevant.

    **Revisit if:** #474 or #475 need a lorebook card or an outline. Add them to the script and
    rewrite the baseline.

18. **Question:** How is the baseline rewritten, and how is line-ending drift handled?
    **Choice:**
    - Use the environment variable `UPDATE_LONG_CAMPAIGN=1`. This follows `FIXTURE_OUT` in
      `upgrade_fixture_writer_test.dart`.
    - Add `fixtures/campaigns/** text eol=lf` to `.gitattributes`.
    - Normalize `\r\n` when reading `next-prompt.txt`.

    **Rationale:** This repo already uses environment variables for fixture writers. This
    checkout has `core.autocrlf=true`, which would otherwise make exact-text comparison fail on
    Windows.
    **Revisit if:** the project moves to a different golden mechanism.

19. **Question:** How is "not saved, exported or in crash reports" verified?
    **Choice:** Use tests rather than new code:
    - A sentinel scan of every `MemoryDatabase` table and setting after a turn.
    - A sentinel check of the `turn_stream` diagnostic event.
    - Content-free `toString`s.

    The existing crash reporter already never keeps error messages, and the prompt is never
    thrown.
    **Rationale:** The data path has no write, so the tests guard against regressions.
    **Revisit if:** a future feature persists anything from the controller.

20. **Question:** A new ADR or doc updates only?
    **Choice:** No new ADR. Add a dated note to ADR-006, which planned this director-mode view,
    and update `platform-support.md`, `llm-orchestration.md`, the `DirectorModeStore` doc and
    ADR-013 if it lists play-screen actions.
    **Rationale:** This implements ADR-006's stated director-mode preview and does not change
    the architecture.
    **Revisit if:** reviewers want the memory-only rule for prompts recorded as its own
    decision.

21. **Question:** Do the Motz SOPs (`M:\Software Development\Docs\SOP\`) apply?
    **Choice:** The implementer reads the Standards Index as the global instructions require.
    The project's own docs and existing Flutter patterns govern, because the SOPs target
    .NET/WPF. Any conflict is flagged, not applied.
    **Rationale:** Earlier AzeRPG plans (#466, #449) follow the project's docs. The SOP index
    does not mention Flutter.
    **Revisit if:** Motz publishes Flutter-specific standards.

## References

- Original ticket: https://github.com/mthous72/AzeRPG/issues/471 (epic #476; later #472, #473,
  #475, #474)
- Research: `thoughts/shared/research/2026-12-11-issue-471-last-prompt-view-research.md`
- Prompt building: `client/lib/services/turns/device_turn_engine.dart:145-256`,
  `client/lib/engine/src/context.dart:22-95, 198-208`, `client/lib/engine/src/turn_history.dart:66-87`
- Event precedent: `client/lib/services/turns/turn_provider.dart:52-85` (`TurnUsage`),
  `client/lib/services/conversation/conversation_controller.dart:344-360`
- Director mode: `client/lib/services/settings/director_mode_store.dart`,
  `client/lib/screens/widgets/director_mode.dart`, `client/lib/screens/journal_page.dart:55-80`
- Clipboard pattern: `client/lib/screens/turn_events_page.dart:36-40, 94-99`
- Scripted-campaign precedent: `client/test/simple_mode_memory_test.dart:59-267`
- Fixture writer precedent: `client/test/upgrade_fixture_writer_test.dart`, `fixtures/upgrade/README.md`
- Fixed engine env precedent: `client/test/engine/support.dart:22-34`,
  `client/test/engine_state_store_test.dart:769-775`
- Plan format: `thoughts/shared/plans/2026-12-11-issue-466-theme-setting-plan.md`
