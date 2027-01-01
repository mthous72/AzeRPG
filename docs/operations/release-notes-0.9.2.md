# Release notes for 0.9.2

Draft, not published. Planned as the GitHub release `main-pre.21`. Before publishing, replace
`<commit>` with the short hash of the `main` commit the files were built from, and update
**Not tested** with what was tried. See
[Publishing a release](release-and-rollback.md#publishing-a-release-the-update-check-can-read).

---

AzeRPG 0.9.2, a pre-release build of `main` at `<commit>`.

**New since 0.9.1 (main-pre.20)**

- **Take a character into a new campaign.** **Save this character**, on the character sheet, saves your character with their level, experience, gear, money and attunement. Hit points, spell slots and conditions start fresh. A dead character cannot be saved.
- **Character files** (JSON or PNG) now keep experience, gear and attunement when they are exported and added again.
- **Money.** The D&D character sheet has silver and copper beside gold, with a button to edit them.
- **Relationships: kindness.** A kind player is no longer held on a disagreement, and is answered coldly far less often. A disagreement waits until you or the character starts one. A player who is only kind will mostly meet none.
- **Relationships: turning points.** From the sixth turn of a story beat the character commits to their own side of it, so it is less likely to fade away when you do not answer.
- **Relationships: status.** The story is asked to propose a closer status, such as best friends, on the turn both characters show it.
- **Names.** Models are asked not to invent 34 stock names, and any in a generated character or outline are swapped.
- **Removed:** **End the story**. When an arc finishes, start a new chapter or keep playing. A campaign that had chosen an ending opens as an ordinary one.
- **Fixed:** attunement, spent item charges and the penalty after being revived are no longer lost on the next turn. A character who already lost attunement must attune again.
- **Fixed:** experience a character brings into a new campaign shows from the start, before the first turn.

No database or export format change since 0.9.1. 0.9.1 cannot read a character sheet that has silver or copper, so export your campaigns before updating (Settings › Advanced features, then Resume campaign › Export all campaigns).

**Which file**

- Android phone: `azerpg-android-<commit>.apk` (arm64, which nearly every phone needs). It installs over 0.9.1, 0.9.0 or 0.5.4.
- Windows: `azerpg-windows-setup-<commit>.exe`, or the `.zip`. Linux: the `.tar.gz`.

Coming from 0.5.4: the database is upgraded and 0.5.4 cannot open it afterwards. See the 0.9.0 release notes.

Database upgrade: back up before installing, if you are coming from 0.5.4.

Not on Google Play.

**Not tested**

- The new features in the running app. They are covered by unit tests, and the relationship changes by model playtests.
- The Windows integration tests: they are still blocked by the security software on the release computer (#1019), so they did not run.
