# Release notes for 0.5.5 (draft)

For the GitHub release `main-pre.19`. Before publishing: replace `<commit>`, bring **Not tested** up to
date, and add what was merged after 2026-12-29. Copy what is under the line. See
[Publishing a release](release-and-rollback.md#publishing-a-release-the-update-check-can-read).

---

AzeRPG 0.5.5, a pre-release build of `main` at `<commit>`.

Database upgrade: back up before installing. The database goes from version 15 to 16, and 0.5.4 cannot open it afterwards.

**New since 0.5.4 (main-pre.18)**

- **Portraits.** A character can have a picture: from a PNG card, one you choose, or one made by an image model on OpenRouter with your own key. The price is shown before anything is sent.
- **Characters.** Fifteen ready-made characters. Cards can be added and edited under Tools › Characters, and the app can fill in a card and its whole D&D sheet. Characters can have pronouns.
- **D&D 5e fights.** Initiative, foes with several attacks, breath weapons and resistances, foes that flee or surrender, and companions with a sheet that act and level up. A panel shows how each side is doing.
- **D&D 5e rules.** Conditions, healing, death and rests follow the rules more closely. Class features count their uses. Many spells now have their effect, such as Bless, Mage Armor, Hold Person and Sleep, and only prepared spells can be cast.
- **D&D 5e adventures.** The app keeps and rolls for traps, locks and secrets. There is a Shop, finished quests pay gold (and XP, when you level by XP), and a button picks a potion, spell or feature to use.
- **Relationships.** They grow more slowly: about 33, 66 or 85 warm turns to become close, by pace. How other characters feel can be followed too, the journal marks setbacks and recoveries, and a finished arc offers a new chapter or an ending.
- **Story.** Openings and phrasing vary more, the outline follows what happened, NPCs keep their goals, and the day and time of day are tracked.
- **Models.** New OpenRouter campaigns use Qwen4 35B, a low-cost paid model; existing campaigns keep theirs. A key is tested when you save it. A campaign can name its own model for rules and dice.
- **Get started,** a new page under Tools and on first install, and **Report this reply** on each reply.
- **Removed:** NPC actions, which did not make stories better.

**Safety, in every build**

- The under-18 checks now also read a card's other text, lorebook entries and Markdown cards.

**Which file**

- Android phone: `azerpg-android-<commit>.apk` (arm64, which nearly every phone needs). It installs over 0.5.4.
- Windows: `azerpg-windows-setup-<commit>.exe`, or the `.zip`. Linux: the `.tar.gz`.

Export your campaigns before updating (Settings › Advanced features, then Resume campaign › Export all campaigns).

Database schema 16 (was 15). Export format 14 (was 13): only a file with portraits is written as 14, and 0.5.4 cannot import it. Not on Google Play.

**Not tested**

- The database upgrade on a phone with real campaigns, and saved keys after the secure storage upgrade (#1171).
- Most of the new D&D 5e rules in the running app. They are covered by unit tests.
- The Windows integration tests, if they are still blocked on the release computer (#1019).
