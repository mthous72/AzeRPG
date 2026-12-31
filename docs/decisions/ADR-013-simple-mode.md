# ADR-013: Simple Mode

## Status

Accepted (2026-12-11). Issue [#430](https://github.com/mthous72/AzeRPG/issues/430); epic
[#440](https://github.com/mthous72/AzeRPG/issues/440).

## Context

The app has grown campaign outlines, director mode, the journal, places and the story map,
content limits, play styles, campaign settings, model settings and support screens. Each is
useful, but together they stand between a new player and the first turn. The pilot
([#252](https://github.com/mthous72/AzeRPG/issues/252)) needs one short path: import your cards
and play.

Nothing should be deleted to get there. Players who want the full app keep it, and everything a
campaign saves while it is played the simple way must still be there when they turn the full app
on.

## Decision

1. **One switch.** A global device setting, **Advanced features**, a checkbox under **Tools** on
   the home screen, shown whether it is on or off. It is saved in the local database's settings
   under `advanced_features` by `AdvancedFeaturesStore`
   (`client/lib/services/settings/advanced_features_store.dart`), which `AppServices` holds once.
   It is off by default, for a new install **and** for an existing install that upgrades: there is
   no migration. It is not part of any campaign: an exported bundle does not carry it, and deleting
   a campaign keeps it.
2. **The simple path.** Save an OpenRouter key, import your character card, optionally import NPC
   cards (none, one main NPC, or several, up to `maxCampaignNpcs`, 6), and play. **New campaign**
   shows only those three parts ([#432](https://github.com/mthous72/AzeRPG/issues/432)). The
   first NPC is the main NPC and the others join the cast, saved with the campaign in the same
   write. A campaign may have no NPC: then it has no primary NPC, and `primary_npc_id` is left
   out of its row. The title comes from the cards' names ("Aria's story", "Aria & Brann",
   "Aria, Brann & Cora", "Aria, Brann & 2 more"), and there is no premise. The key comes first
   ([#434](https://github.com/mthous72/AzeRPG/issues/434)): in `direct` mode with no key saved,
   **New campaign** first shows **Connect a provider**: the Providers page in key-step form
   (since [#449](https://github.com/mthous72/AzeRPG/issues/449); it was an OpenRouter-only page
   before). It says "Pick a free provider, get a key from its site, paste it here", and
   **Continue** is enabled once the provider used for stories has a key; it goes straight to
   creation. The step is skipped when that provider can play and never shown in an `offline`
   build. Since [#1164](https://github.com/mthous72/AzeRPG/issues/1164) it no longer says the
   provider is free, and a rejected key does not enable **Continue**. It applies with Advanced features on too, and the
   play screen's connect banner stays as the fallback. During play, **Campaign NPCs** under More
   adds NPC cards with the same import-only step, up to 6 NPCs counting the main NPC
   ([#436](https://github.com/mthous72/AzeRPG/issues/436)).
3. **Simple-mode defaults.** Campaign type adventure (since #1067, relationship when there is an
   NPC; see the amendment). Play style narrative, so imported cards are
   not blocked by rules-mode stat checks: the simple creation page sets both
   ([#432](https://github.com/mthous72/AzeRPG/issues/432)). Model: the default,
   `deepseek/deepseek-v4.1-flash-1214` (`qwen/qwen4-35b-a3b` before 2026-12-31, #1478;
   `anthropic/claude-haiku-5.5` before 2026-12-25, #1192;
   `openai/gpt-4o-mini` before 2026-12-11). Content
   limits: only the adults-only rule. Prompt settings unchanged. A card greeting opens the
   campaign: when both the main NPC's card and the player's card have greetings, the player
   picks one, and otherwise the one card's greeting is used. In direct mode the model rewrites
   it in the story's voice, and offline it is shown as written. With no greeting, the opening
   is generated in direct mode and the template offline
   ([#477](https://github.com/mthous72/AzeRPG/issues/477)).
4. **Hiding, not removing.** The home passes `advancedFeatures` to each screen it opens, and each
   screen passes it on. Screens hide what simple mode hides by that switch, or by being given a
   null service, as they already do for offline mode. No code is deleted. Turning Advanced
   features on brings back today's full app, including everything saved during simple-mode play.
5. **Memory keeps running.** Each turn still saves the recap, journal, places, campaign facts, NPC
   state and continuity notes in the database while their screens are hidden
   ([#437](https://github.com/mthous72/AzeRPG/issues/437)).
6. **The look does not change.** The storybook theme, the open-book screens and the book art stay.
7. **Not a permission or a provider mode.** It is a display choice, not a security boundary, and it
   is independent of the offline or direct provider mode
   ([#438](https://github.com/mthous72/AzeRPG/issues/438)). Release and profile builds default to
   `direct`, debug builds and tests to `offline`; the `AZERPG_PROVIDER_MODE` define overrides
   (#438).

## Consequences

- The app has two paths to keep working. Tests of the full app turn Advanced features on with a
  test helper (`withAdvancedFeatures()` in `client/test/support/advanced_features.dart`);
  simple-mode tests use the default.
- Each simple-mode ticket owns its screen's hiding. The screens take `advancedFeatures`, `true` by
  default, and #430 itself hides nothing.
- Players who upgrade see the simple app until they tick **Advanced features**. The release notes
  must say so.
- The import-only character step's portrait is the picked PNG file, kept with the character since
  #1365 ([ADR-028](ADR-028-character-portraits.md));
  character cards still store no image (#433).
- The docs and the smoke checklists describe the simple path once the simple home
  ([#435](https://github.com/mthous72/AzeRPG/issues/435)) lands.
- A campaign may have no primary NPC (#432). `Campaign.primary_npc_id` is optional on the device,
  a deliberate difference from the retired backend's model: `_deviceOptional` in
  `client/test/engine/schema_parity_test.dart` lists it, and `fixtures/engine/README.md` records
  the one fixture case changed by hand. Such a campaign's prompt names no primary NPC, its
  `npc_state` proposals are skipped, its bundle has no `primary_npc_id`, and the Campaign NPCs and
  NPC state screens say in a plain sentence that it has no main NPC. An NPC added later joins the
  cast; it is not made the main NPC (#436): a main NPC cannot be removed or replaced, it is in
  every scene, and promotion would change the story's framing mid-play. An older app refuses such
  a bundle as "missing its primary NPC". A campaign with a primary NPC, which is every campaign
  made before #432, is unchanged.
- Simple mode counts the main NPC toward the limit of 6, at creation and during play (#436).
  Advanced keeps 6 *other* NPCs besides the main NPC, so a campaign may show as full in simple
  mode and not in Advanced. A card refused during play, for a name another of the campaign's
  characters has, stays in the device library, as at creation.
- The Advanced creation page is unchanged and still requires a primary NPC.
- The key step (#434) has no **Test connection**: a key only has to be non-blank, so setup works
  offline. A key that OpenRouter rejects, or one deleted later, still surfaces through the play
  screen's connect banner and error messages.
- **Credits and licenses** is under **Tools** in both modes (#435): the SRD 5.2.1 CC-BY and the
  font licenses require attribution, so simple mode cannot hide it.
- **Back up everything** and **Restore from backup** are under **Tools** in both modes
  ([#560](https://github.com/mthous72/AzeRPG/issues/560)): simple mode hides Import and Export,
  but a lost or replaced device must not lose everything, and Android's own backup does not
  cover Windows, Linux, or a database over 25 MB. A backup carries every campaign, every library
  character and the settings worth keeping, never keys; it does not carry Advanced features, so
  a restore leaves the player in the mode they are in
  ([portable-bundle.md](../architecture/portable-bundle.md#full-backup-format-10)).
- A campaign with no main NPC keeps its campaign facts and uses them in prompts, but no screen
  lists them: NPC state shows only that it has no main NPC. Memories of cast NPCs are likewise
  saved and prompted but not listed (#437).
- A bare `flutter build ... --release` now plays in `direct` mode and needs an OpenRouter key to
  play; the offline test build needs `--dart-define=AZERPG_PROVIDER_MODE=offline` (or
  `tools/check.ps1 -Release -ProviderMode offline`) (#438).
- Simple mode hides the always-visible character status row above the story (#431), but the
  Characters panel (#514) shows the full sheet in both modes, hit points and conditions included
  (#545). The row was clutter on every turn; the panel opens only when the player asks for their
  sheet, and a sheet without hit points would look broken. A narrative campaign's sheet already
  leaves out current hit points and conditions (#544).
- Removing an NPC from Campaign NPCs (#551) keeps the character on the device and what the
  campaign recorded about them, but leaves the lore and places their card brought (a full
  "remove and forget" is out of scope); lore reaches the prompt only when the story names its
  keys, so a removed NPC mostly goes quiet. A removal is not a turn: Undo (#546) restores turn
  state and leaves the campaign's NPC list as it is, so it neither brings the NPC back nor
  removes one added since.

## Amendment: new campaigns default to a relationship (#1067)

Decision 3 set the campaign type to adventure. A new campaign with an NPC is now a relationship that
starts at Strangers; **Off (adventure)** on the creation screen, or a card suggested as an adventure
(#667), makes an adventure. With no NPC it is still an adventure. The play style stays narrative.
Existing campaigns keep their type.

## Amendment: the start-up screen is replaced by starter quests (#936)

The Simple / Advanced screen below no longer shows. The app opens in the mode used last, which
is Simple on a first install. **Settings › Start-up mode** stays, with **Ask each time** renamed
**Same as last time** (the stored value is still `ask`); **Always Simple** and **Always
Advanced** are unchanged, and **Settings › Advanced features** still switches mode. On a first
install, after the key is saved, a starter-quest screen offers a D&D adventure, a relationship
story or Skip (see `docs/plans/issue-936-starter-quests.md`). The text below is the history.

## Amendment: the mode is chosen at start-up (#789)

Nothing asked at start-up, so a new player might never learn that Advanced exists, and a player
who always uses Advanced had no obvious path. The mode is now chosen when the app opens:

- A screen before the home, and before Connect a provider (#434), offers **Simple** and
  **Advanced**, each with a one-line description, and **Use this mode by default** (off).
  Picking a mode sets **Advanced features** to match.
- With a default chosen, later launches skip the screen and open in that mode. Without one, the
  screen shows at every launch, the last mode used selected, so one tap on Continue goes on. An
  existing install therefore sees it once, with its current mode selected.
- **Settings › Start-up mode** (**Ask each time**, **Always Simple**, **Always Advanced**) changes the
  default. **Settings › Advanced features** still switches mode for the session.
- It is a second global setting, `startup_mode` (`ask`, `simple` or `advanced`), beside
  `advanced_features` and with the same rules: one setting of this device, not in a bundle, not
  changed by a restore. Missing or unreadable, it is `ask`: the screen shows, never a crash.

What Simple and Advanced show is unchanged, and what is off by default is unchanged: the choice
only moves from a checkbox in Tools to the first screen.

## Follow-up work

- [#431](https://github.com/mthous72/AzeRPG/issues/431): the play screen in simple mode: the
  story, the input row, Recap, Cancel, the pacing prompt, check notices and the banners, with
  Campaign NPCs and Reload campaign under More (done).
- [#432](https://github.com/mthous72/AzeRPG/issues/432): campaign creation from cards, with the
  narrative default, and campaigns with no primary NPC (done).
- [#433](https://github.com/mthous72/AzeRPG/issues/433): an import-only character step: the picker
  opens at once, a short review (portrait from a PNG file, name, description start) with Use this
  character and Choose another, and one plain sentence for a card that cannot be used; #432 and
  #436 push the same page with Advanced off (done).
- [#434](https://github.com/mthous72/AzeRPG/issues/434): the key first: with no key in `direct`
  mode, New campaign shows the key step, then goes straight to creation (done; since #449 the
  step is the Providers page, "Connect a provider").
- [#435](https://github.com/mthous72/AzeRPG/issues/435): the simple home and campaign list: the
  home shows New campaign and Continue; Tools holds Providers (OpenRouter settings until #449),
  Credits and licenses and Advanced features (and, since #466, Theme, in both modes, just
  above Advanced features); Continue keeps tap to play and Delete (done).
- [#436](https://github.com/mthous72/AzeRPG/issues/436): the cast during play: Campaign NPCs
  lists the NPCs and adds NPC cards with the import-only step, up to 6 counting the main NPC;
  saved NPCs stay behind Advanced (done). Edit shows in both modes since #515, and Remove since
  [#551](https://github.com/mthous72/AzeRPG/issues/551), so a card added by mistake can be taken
  back; the main NPC is not in the list and still cannot be removed.
- [#437](https://github.com/mthous72/AzeRPG/issues/437): memory while its screens are hidden:
  proved by `client/test/simple_mode_memory_test.dart`; every memory row is written by the turn's
  save, and no screen writes on open (done).
- [#438](https://github.com/mthous72/AzeRPG/issues/438): release builds default to direct mode;
  offline stays for tests, demos and debug runs (done).
- [#439](https://github.com/mthous72/AzeRPG/issues/439), after the pilot.

## Current behaviour (2026-12-24)

The decision and amendments above are history in places. As the app stands:

- **Advanced features** is on the **Settings** screen, not under **Tools** (#951). Settings also holds **Start-up mode**.
- There is no start-up mode screen (#936).
- **Tools** holds actions and destinations in both modes, among them Get started (#1165, which also replaces the first-install jump to starter quests), Providers, Characters, Starter quests, Memory model, backup and restore, and Credits and licenses.
- A new campaign with an NPC defaults to Relationship (#1067).
