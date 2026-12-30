# Release notes for 0.9.0

Published on 2026-12-30 as the GitHub release
[`main-pre.19`](https://github.com/mthous72/AzeRPG/releases/tag/main-pre.19), from `main` at 3aaee81.
The text under the line is what was published. See
[Publishing a release](release-and-rollback.md#publishing-a-release-the-update-check-can-read).

This release was drafted as 0.5.5 and renumbered to 0.9.0 on 2026-12-30. No 0.5.5 was published.

---

AzeRPG 0.9.0, a pre-release build of `main` at `3aaee81`.

Database upgrade: back up before installing. The database goes from version 15 to 16, and 0.5.4 cannot open it afterwards.

**New since 0.5.4 (main-pre.18)**

- **Portraits.** A character can have a picture: from a PNG card, one you choose, or one made by an image model on OpenRouter with your own key. The price is shown before anything is sent.
- **Characters.** Fifteen ready-made characters. Cards can be added and edited under Tools › Characters, and the app can fill in a card and its whole D&D sheet. Characters can have pronouns. The Characters screen says whether a character is for a relationship or an adventure, and whether it has D&D statistics.
- **How a character is played.** The main NPC is played by the personality and goals on their card. An NPC's card can hold up to five core traits, each with how it shows, and up to five topics they guard until the relationship is close enough. Another NPC you name is played from their card too, with or without an outline.
- **Relationships: kind and status.** A relationship can be a friendship, a romance, a rivalry or a family tie, chosen when the campaign is made or in Play settings. It has a status, such as friends, partners or estranged, that you can set and the story can change. The status line uses words that fit the kind. A romance needs both characters to be known adults. Existing campaigns play as before.
- **Relationships: promises and the journal.** Promises and plans are kept until they are met or broken, and the journal lists them. The journal also marks setbacks, recoveries and each change of status. How other characters feel can be followed too.
- **Relationships: pace and arcs.** They grow more slowly: about 33, 66 or 85 warm turns to become close, by pace. A finished arc offers a new chapter or an ending.
- **D&D 5e fights.** Initiative, foes with several attacks, breath weapons and resistances, foes that flee or surrender, and companions with a sheet that act and level up. A panel shows how each side is doing. One action can hold a check and an attack, such as leaping a gap to stab someone.
- **D&D 5e rules.** Conditions, healing, death and rests follow the rules more closely. Class features count their uses, and Fighting Styles, Weapon Mastery and the rest of the feats are in. Many spells now have their effect, such as Bless, Mage Armor, Hold Person and Sleep, and only prepared spells can be cast.
- **D&D 5e adventures.** The app keeps and rolls for traps, locks and secrets. There is a Shop, finished quests pay gold (and XP, when you level by XP), and a button picks a potion, spell or feature to use. With Encounters on, a creature or a hazard can break off a rest.
- **After your character dies.** Carry on as someone already in the campaign, or bring in a new character, who is raised to the dead one's level. Not offered in Relationship campaigns or game master stories.
- **Story.** Openings and phrasing vary more, the outline follows what happened, NPCs keep their goals, and the day and time of day are tracked.
- **Models.** New OpenRouter campaigns use Qwen4 35B, a low-cost paid model; existing campaigns keep theirs. A key is tested when you save it. A campaign can name its own model for rules and dice.
- **Get started,** a new page under Tools and on first install, and **Report this reply** on each reply.
- **Fixed:** a character's name no longer goes missing from a sentence where the model wrote a speaker tag in its place.
- **Removed:** NPC actions, which did not make stories better.

**Safety, in every build**

- The under-18 checks now also read a card's other text, lorebook entries and Markdown cards.
- Core traits and guarded topics go through the same content and age checks as the rest of a card.

**Which file**

- Android phone: `azerpg-android-3aaee81.apk` (arm64, which nearly every phone needs). It installs over 0.5.4.
- Windows: `azerpg-windows-setup-3aaee81.exe`, or the `.zip`. Linux: the `.tar.gz`.

Export your campaigns before updating (Settings › Advanced features, then Resume campaign › Export all campaigns).

Database schema 16 (was 15). Export format 14 (was 13): only a file with portraits is written as 14, and 0.5.4 cannot import it. A campaign in which you carried on as another character after a death cannot be imported by 0.5.4 either. Not on Google Play.

**Not tested**

- The database upgrade on a phone with real campaigns, and saved keys after the secure storage upgrade (#1171).
- Most of the new D&D 5e rules in the running app. They are covered by unit tests.
- The relationship kind and status, promises, core traits, guarded topics and carrying on after a death in the running app. They are covered by unit tests and model playtests.
- The Windows integration tests: they are still blocked by the security software on the release computer (#1019), so they did not run.
