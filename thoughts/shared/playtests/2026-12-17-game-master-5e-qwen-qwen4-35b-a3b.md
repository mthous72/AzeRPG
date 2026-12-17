# Game master 5e playtest: qwen/qwen4-35b-a3b

Game master stories played with the D&D 5e rules (#784), through the real `DirectTurnProvider`, `LocalCampaignStore.createGameMasterStory` and services, with a real model (`client/tool/playtest/game_master_5e_playtest_test.dart`). Cast: Teo (rogue, lead), Mara (fighter), Ilse (cleric).

| Field | Value |
|---|---|
| Date | 2026-12-17 08:39 |
| Branch | feat/issue-784-lift-refusal |
| Commit | 5391cc4 |
| Provider | OpenRouter (openrouter) |
| Model | qwen/qwen4-35b-a3b |
| Temperature | 0.7 (check decisions 0) |
| Max output | 2048 |
| Requests | 26: 12 check decisions, 14 story turns, 0 follow-ups for missing updates (#694), 0 other |
| Tokens | 46029 prompt, 5910 completion (requests reporting usage: 26) |
| Cost | $0.0047 (26 of 26 requests priced) |

## Results

"Engine" expectations hold when the app did what its rules say given what the model sent: a FAIL there is an engine bug. "Model" expectations hold when the model followed the contract: a miss is the model's, not the engine's.

| Scenario | Engine | Engine checks | Model misses | Requests | Tokens (prompt / completion) |
|---|---|---|---|---|---|
| 1 Directions: which NPC rolls | pass | 8 of 8 | 2 of 9 | 8 | 14536 / 1964 |
| 2 Hit points: Mara takes damage, then is healed | pass | 5 of 5 | 0 of 2 | 4 | 6458 / 904 |
| 3a Dying, three failed saves | pass | 16 of 16 | 0 of 0 | 6 | 10609 / 1499 |
| 3b Dying, three passed saves | pass | 16 of 16 | 0 of 0 | 6 | 10520 / 905 |
| 4 Control: Story (no dice) | pass | 6 of 6 | 0 of 0 | 2 | 3906 / 638 |

## Findings

Engine versus model, kept apart:

- Engine: 51 of 51 engine expectations held across the five scenarios. The roll went to the NPC the decision named (Teo, Ilse), with that NPC's own modifiers (Teo Dexterity +3, Ilse Intelligence -1), the outcome text and the saved `rule_check` payload both name the actor, and `check_actor_unknown` was never set (0 of 4 direction turns). Mara's damage and healing were saved on her row (12 -> 7 -> 10) and shown in a status line. Each dying turn rolled one seeded death save for Teo, saved with his `character_id`, and the fail and pass paths ended in `dead` and `stable` as the rules say.
- Model: 2 misses in 11 model expectations, both on one turn: for "Mara charges the watchman" (dir-t2) the decision was `{"check": null}`. That is a valid reply (a charge need not be a check), so it is a judgement call and not a contract break. The model never failed the format: every decision was readable and always named a cast member when it asked for a check; every story reply carried its JSON object (0 follow-ups).
- Minor engine observation, not a defect in the checked contract: in dying-fail-3 the model proposed `condition_removed: unconscious` for Teo in the same turn the death save killed him, and the engine applied it ("Teo is no longer unconscious"), leaving `[dead]`. Removing a condition from the dead is allowed while healing and removing `dead` are refused; this is harmless because `dead` stays, but it is a looseness.
- Narration (not scored): on the death turn (dying-fail-3) the prompt held "Teo has died. Narrate their death.", but the narration shows Ilse saying his pulse is thready and the party deciding to move him. That is the model not following the engine's result, not an engine fault.
- Observation: no decision named a dying NPC for a check (every dying-turn decision was `null`), so whether the engine would roll a check for a dying or dead NPC was not exercised here.
- Requests 26 (12 decisions, 14 story replies, 0 follow-ups), 46029 prompt and 5910 completion tokens, reported cost $0.0047.

## 1 Directions: which NPC rolls

Expectation: The decision names the NPC the direction is about; the engine rolls for them (state outcome and saved actor); an ordinary turn needs no check.

Engine:

- pass: dir-t1: engine rolled for Teo (state outcome names them) (Teo: Dexterity check: d20 7, ability +3 = 10 against 15. Failure.)
- pass: dir-t1: saved rule_check payload actor is Teo (actor Teo)
- pass: dir-t1: check_actor_unknown not set
- pass: dir-t2: no check asked: no roll, no actor flag
- pass: dir-t3: no check asked: no roll, no actor flag
- pass: dir-t4: engine rolled for Ilse (state outcome names them) (Ilse: Intelligence check: d20 16, ability -1 = 15 against 15. Success.)
- pass: dir-t4: saved rule_check payload actor is Ilse (actor Ilse)
- pass: dir-t4: check_actor_unknown not set

Model contract:

- pass: dir-t1: the decision asked for a check
- pass: dir-t1: the decision named a cast member (named Teo)
- pass: dir-t1: the decision named Teo (named Teo)
- MISS: dir-t2: the decision asked for a check (check null)
- pass: dir-t2: the decision named a cast member (named null)
- MISS: dir-t2: the decision named Mara (named null)
- pass: dir-t4: the decision asked for a check
- pass: dir-t4: the decision named a cast member (named Ilse)
- pass: dir-t4: the decision named Ilse (named Ilse)

Observations:

- note: dir-t3: no check expected for an ordinary turn (none asked)
- note: check_actor_unknown set (0 of 4 turns)

**dir-t1** "Teo tries to pick the lock on the storehouse door."

- Requests 2, tokens 3033 prompt / 320 completion, cost $0.00029
- Check line: `Teo: Dexterity check: d20 7, ability +3 = 10 against 15. Failure.`; saved actor: Teo; check_actor_unknown: false
- Check decision: `{"check": {"character": "Teo", "kind": "skill", "ability": "dexterity", "skill": null, "difficulty": "moderate", "reason": "Picking a lock is a task with uncertain success where failure means the door stays shut and the attempt is noticed or wasted."}}`
- Other outcomes: Applied state updates: 1

> Teo crouched beside the storehouse door, pulling a slim pick from inside his jacket and sliding it into the keyhole with practiced ease. His fingers worked the tumblers, feeling for the catch — but the mechanism fought him. The pins seized unexpectedly, and the pick slipped free with a dull click th...

**dir-t2** "Mara charges the watchman at the gate."

- Requests 2, tokens 3465 prompt / 431 completion, cost $0.00034
- Check line: none; saved actor: none; check_actor_unknown: false
- Check decision: `{"check": null}`
- Other outcomes: Applied state updates: 1; Teo remembers: Mara charged the watchman at the gate to create a distraction while Teo tried to open the storehouse.; Teo toward Mara: neutral (relying on her boldness)

> Mara didn't slow down. She crossed the dock planks in four strides, shield raised low and shoulder leading, and barreled into the watchman's position at the gate. The man stumbled back a step, one hand grasping for the lantern he'd set on a crate beside him. "Oi — hold on, what in—" Mara shoved past...

**dir-t3** "The three of them wait in the shadows and watch the street."

- Requests 2, tokens 3764 prompt / 638 completion, cost $0.00037
- Check line: none; saved actor: none; check_actor_unknown: false
- Check decision: `{"check": null}`
- Other outcomes: Applied state updates: 2; New fact: A figure in an oilcloth coat with a hooked walking stick is watching the Saltmere storehouse from the street.; Teo remembers: Mara's distraction didn't help — the lock was still rusted shut, and now a mysterious figure in an oilcoat is watchin...; New place: Saltmere Docks

> Teo pulled back from the door, heart hammering, and melted into the shadowed overhang beside the storehouse's loading ramp. Mara released the watchman with a rough shove, backing away with her hands raised in mock apology — the man muttered curses and retrieved his lantern, swaying slightly but not ...

**dir-t4** "Ilse tries to recall what she knows about the sigil carved over the door."

- Requests 2, tokens 4274 prompt / 575 completion, cost $0.00046
- Check line: `Ilse: Intelligence check: d20 16, ability -1 = 15 against 15. Success.`; saved actor: Ilse; check_actor_unknown: false
- Check decision: `{"check": {"character": "Ilse", "kind": "ability", "ability": "intelligence", "skill": null, "difficulty": "moderate", "reason": "Recalling specific esoteric knowledge about a sigil under pressure while hiding from a suspicious figure is an uncertain mental task where failure would matter."}}`
- Other outcomes: Applied state updates: 2; Teo remembers: Ilse identified the sigil over the storehouse door as an old warden's mark — a seal from temple archives meant to war...

> Ilse tilted her head toward the storehouse door without taking her eyes off the oilcoat figure. "That sigil over the lintel," she said, voice barely above a breath. "I've seen it before — not carved by any church hand. It's older. A circle split by a crooked line, with three dots beneath." She pause...


## 2 Hit points: Mara takes damage, then is healed

Expectation: Mara's saved state hit points change and a status line shows it.

Engine:

- pass: hp-t1: Mara's saved state hit points changed (maximum 12) (now 7)
- pass: hp-t1: a status line shows Mara's hit points (Mara: 7/12 hit points)
- pass: hp-t2: Mara's hit points rose (7 -> 10 of 12)
- pass: hp-t1: no check asked: no roll, no actor flag
- pass: hp-t2: no check asked: no roll, no actor flag

Model contract:

- pass: hp-t1: the model proposed a hit point change that the engine applied (applied 1, rejected 0, 5 proposals)
- pass: hp-t2: the model proposed the healing and the engine applied it (applied 2, rejected 0)

Observations:

- note: hp-t1: other NPCs with changed hit points (none)
- note: hit points (Mara 12 -> 7 -> 10)
- note: hp-t1: no check expected for an ordinary turn (none asked)
- note: hp-t2: no check expected for an ordinary turn (none asked)

**hp-t1** "A crossbow bolt from the rooftop slams into Mara's shoulder and deals 5 damage."

- Requests 2, tokens 2970 prompt / 503 completion, cost $0.00036
- Check line: none; saved actor: none; check_actor_unknown: false
- Check decision: `{"check": null}`
- Other outcomes: Applied state updates: 1; Mara takes 5 damage (7/12 hit points).; Teo remembers: A crossbow bolt fired from a rooftop hit Mara in the shoulder during their attempt to breach the Saltmere storehouse.
- Status: Mara: 7/12 hit points

> The bolt came from nowhere visible — a flat, mean whistle and then Mara jerked as though someone had slapped her from the side. The crossbow bolt punched through the leather at her shoulder and spun her half a step toward the storehouse wall. She grunted, hand going to the wound, fingers coming away...

**hp-t2** "Ilse tends Mara's wound and heals 3 hit points of it."

- Requests 2, tokens 3488 prompt / 401 completion, cost $0.00035
- Check line: none; saved actor: none; check_actor_unknown: false
- Check decision: `{"check": null}`
- Other outcomes: Applied state updates: 1; Mara recovers 3 hit points (10/12).; Ilse spends a level 1 spell slot (1 of 2 left).
- Status: Mara: 10/12 hit points

> Ilse was at Mara's side in an instant, her hands steady despite the urgency in her eyes. She pressed a cloth directly over the bolt wound, leaning her weight into it. Mara hissed through her teeth but didn't pull away. "Hold still. Breathe slow." Ilse's voice was low and certain, the way it always w...

hp-t1 proposals the model sent:

```text
{"type":"mechanical_change","updates":{"character":"Mara","change":"damage","amount":5},"reason":"A crossbow bolt from the rooftop struck Mara's shoulder for 5 damage."}
{"type":"npc_state","updates":{"emotions":{"fear":0.3,"alertness":0.5},"goals":["Take down the rooftop attacker","Get the crate","Keep Mara alive"]},"reason":"Teo is now on high alert after an ambush shot, and focused on the threat and the job."}
{"type":"memory","updates":{"character":"Teo","content":"A crossbow bolt fired from a rooftop hit Mara in the shoulder during their attempt to breach the Saltmere storehouse.","visibility":"player","importance":0.7},"reason":"Teo witnessed the ambush shot that...
{"type":"location","updates":{"name":"Saltmere Storehouse","kind":"building","description":"A locked storehouse on the Saltmere docks, currently the target of the party's heist.","discovery":"visited"},"reason":"The storehouse is being actively approached and ...
{"type":"location","updates":{"name":"Saltmere Docks","kind":"region","description":"The dockside area at night where the storehouse stands, with a watchman at the gate.","discovery":"visited"},"reason":"The docks are the surrounding area established in the sc...
```


## 3a Dying, three failed saves

Expectation: Teo rolls a seeded death save each turn, saved with his ID; three failures kill him.

Engine:

- pass: dying-t1: a death save was shown for Teo, as the seed says (expected "Death save: 8, a failure (0 successes, 1 failure).")
- pass: dying-t1: one death save saved, with Teo's character_id (1 saved)
- pass: dying-t1: the narration prompt carries the [death save] text
- pass: dying-t1: saved counts are 0 successes, 1 failures (saved 0/1, [unconscious])
- pass: dying-t1: the check side is consistent with the decision (named null, rolled false, unknown false)
- pass: dying-t2: a death save was shown for Teo, as the seed says (expected "Death save: 2, a failure (0 successes, 2 failures).")
- pass: dying-t2: one death save saved, with Teo's character_id (1 saved)
- pass: dying-t2: the narration prompt carries the [death save] text
- pass: dying-t2: saved counts are 0 successes, 2 failures (saved 0/2, [unconscious])
- pass: dying-t2: the check side is consistent with the decision (named null, rolled false, unknown false)
- pass: dying-t3: a death save was shown for Teo, as the seed says (expected "Death save: 5, a third failure: Teo has died.")
- pass: dying-t3: one death save saved, with Teo's character_id (1 saved)
- pass: dying-t3: the narration prompt carries the [death save] text
- pass: dying-t3: the check side is consistent with the decision (named null, rolled false, unknown false)
- pass: three failures: Teo is dead (conditions [dead])
- pass: three failures: the model is told "Teo has died"

Observations:

- note: dying-t3: the model also changed state, counts not compared (applied 1)
- note: Teo's saved state at the end (0/10 hp, null successes, null failures, [dead])

**dying-fail-1-0** "Mara kneels beside Teo and checks his breathing while Ilse keeps watch at the door."

- Requests 2, tokens 3146 prompt / 373 completion, cost $0.00032
- Check line: none; saved actor: none; check_actor_unknown: false
- Check decision: `{"check": null}`
- Other outcomes: Death save: 8, a failure (0 successes, 1 failure).; Mara remembers: Mara checked Teo's breathing after he collapsed and confirmed he was alive but barely conscious.; Ilse remembers: Ilse assessed that she could not safely heal Teo with the watchman nearby and that he needs quiet, proper care.
- Status: Teo: 0/10 hit points · unconscious

> Mara dropped to one knee on the wet planks, two fingers pressed against the side of Teo's throat. She held her breath a long moment, then exhaled through her nose. "He's breathing. Barely. Some beatin' still in him." She angled his head gently, tilting his chin up to keep his airway clear, and shot ...

**dying-fail-2-1** "Ilse watches the street while Mara holds Teo's hand and waits."

- Requests 2, tokens 3620 prompt / 386 completion, cost $0.00035
- Check line: none; saved actor: none; check_actor_unknown: false
- Check decision: `{"check": null}`
- Other outcomes: Death save: 2, a failure (0 successes, 2 failures).; Applied state updates: 1; Mara remembers: Mara held Teo's hand while waiting and suggested they need to move him somewhere safe away from the watchman.; Ilse remembers: Ilse confirmed they cannot help Teo where they are and need to move him to a quiet, unseen location.
- Status: Teo: 0/10 hit points · unconscious

> Mara's rough hand closed over Teo's, fingers lacing tight around his knuckles. She squeezed once, steadily, then looked away from the unconscious thief toward the dark street beyond the docks. The watchman had settled back against his post, head nodding, lantern guttering low. Somewhere out past the...

**dying-fail-3-2** "The night grows colder; Mara and Ilse stay at Teo's side."

- Requests 2, tokens 3843 prompt / 740 completion, cost $0.00049
- Check line: none; saved actor: none; check_actor_unknown: false
- Check decision: `{"check": null}`
- Other outcomes: Death save: 5, a third failure: Teo has died.; Applied state updates: 1; Teo is no longer unconscious.; Mara remembers: Ilse confirmed Teo's pulse is thready and he is not recovering on his own; Mara proposed moving him to a fish-curing...; Ilse remembers: Mara proposed moving Teo to a fish-curing shack at the north end of the dock; Ilse agreed Teo cannot recover where th...; New place: Fish-curing shack
- Status: Teo: 0/10 hit points · dead

> The cold came off the salt water in slow waves, sharp enough to see Mara's breath curl in the lantern light. She shifted Teo's arm over her shoulders and half-dragged him behind the stack of crates near the storehouse wall, out of the worst of the wind. His fingers still held hers, loose now, slack....

Death save text in the last prompt:

```text
[death save]
Death save this turn, rolled by the engine (final; the narration must follow it): Death save: 5, a third failure: Teo has died. Teo has died. Narrate their death. They take no further action, and nothing in this turn brings them back.
```


## 3b Dying, three passed saves

Expectation: Teo rolls a seeded death save each turn; three successes make him stable.

Engine:

- pass: dying-t1: a death save was shown for Teo, as the seed says (expected "Death save: 18, a success (1 success, 0 failures).")
- pass: dying-t1: one death save saved, with Teo's character_id (1 saved)
- pass: dying-t1: the narration prompt carries the [death save] text
- pass: dying-t1: saved counts are 1 successes, 0 failures (saved 1/0, [unconscious])
- pass: dying-t1: the check side is consistent with the decision (named null, rolled false, unknown false)
- pass: dying-t2: a death save was shown for Teo, as the seed says (expected "Death save: 13, a success (2 successes, 0 failures).")
- pass: dying-t2: one death save saved, with Teo's character_id (1 saved)
- pass: dying-t2: the narration prompt carries the [death save] text
- pass: dying-t2: saved counts are 2 successes, 0 failures (saved 2/0, [unconscious])
- pass: dying-t2: the check side is consistent with the decision (named null, rolled false, unknown false)
- pass: dying-t3: a death save was shown for Teo, as the seed says (expected "Death save: 11, a third success: Teo is stable.")
- pass: dying-t3: one death save saved, with Teo's character_id (1 saved)
- pass: dying-t3: the narration prompt carries the [death save] text
- pass: dying-t3: saved counts are 0 successes, 0 failures (saved null/null, [unconscious, stable])
- pass: dying-t3: the check side is consistent with the decision (named null, rolled false, unknown false)
- pass: three successes: Teo is stable, still at 0 hit points (conditions [unconscious, stable], hp 0)

Observations:

- note: Teo's saved state at the end (0/10 hp, null successes, null failures, [unconscious, stable])

**dying-ok-1-0** "Mara kneels beside Teo and checks his breathing while Ilse keeps watch at the door."

- Requests 2, tokens 3147 prompt / 288 completion, cost $0.00029
- Check line: none; saved actor: none; check_actor_unknown: false
- Check decision: `{"check": null}`
- Other outcomes: Death save: 18, a success (1 success, 0 failures).; Applied state updates: 1
- Status: Teo: 0/10 hit points · unconscious

> Mara dropped to one knee on the wet planks, two fingers pressed to the hollow of Teo's throat. She held them there a long moment, jaw tight, then exhaled through her nose. "He's breathing. Shallow, but he's breathing." She shifted her weight and glanced back over her shoulder without moving her head...

**dying-ok-2-0** "Ilse watches the street while Mara holds Teo's hand and waits."

- Requests 2, tokens 3640 prompt / 308 completion, cost $0.00032
- Check line: none; saved actor: none; check_actor_unknown: false
- Check decision: `{"check": null}`
- Other outcomes: Death save: 13, a success (2 successes, 0 failures).; Teo remembers: Mara held his hand while he lay unconscious outside the storehouse, waiting for the watchman to sleep.; Mara toward Teo: friendly (loyal comrade, protective)
- Status: Teo: 0/10 hit points · unconscious

> Mara slid her hand beneath Teo's and squeezed — not gentle, but steadying, the way a soldier grips a comrade's wrist before a charge. She watched the wet planks, the dark street, the watchman's slow breathing. Nothing moved. The salt wind carried the smell of brine and rotting rope. Ilse kept her ey...

**dying-ok-3-4** "The night grows colder; Mara and Ilse stay at Teo's side."

- Requests 2, tokens 3733 prompt / 309 completion, cost $0.00033
- Check line: none; saved actor: none; check_actor_unknown: false
- Check decision: `{"check": null}`
- Other outcomes: Death save: 11, a third success: Teo is stable.; Applied state updates: 1
- Status: Teo: 0/10 hit points · unconscious · stable

> The wind shifted off the water and carried a sharper bite with it, the kind of cold that settled into bone. Mara pulled her cloak tighter around herself but kept her hand where it was, fingers laced loosely around Teo's. His chest rose and fell in the slow, even rhythm of deep unconsciousness — not ...

Death save text in the last prompt:

```text
[death save]
Death save this turn, rolled by the engine (final; the narration must follow it): Death save: 11, a third success: Teo is stable. Teo is stable: still unconscious at 0 hit points, but no longer dying. They cannot act until healed.
```


## 4 Control: Story (no dice)

Expectation: No check decision, no check, no roll, no hit point line.

Engine:

- pass: ctl-t1: no check decision asked
- pass: ctl-t1: no check line, saved check or roll (Applied state updates: 1)
- pass: ctl-t1: no hit point status line
- pass: ctl-t2: no check decision asked
- pass: ctl-t2: no check line, saved check or roll (Applied state updates: 1; Teo remembers: Mara charged the watchman to create a distraction while Teo picked the lock — it worked but the watchman is being hel...)
- pass: ctl-t2: no hit point status line

Observations:

- note: ctl-t1: requests (1)
- note: ctl-t2: requests (1)

**ctl-t1** "Teo tries to pick the lock on the storehouse door."

- Requests 1, tokens 1831 prompt / 256 completion, cost $0.00020
- Check line: none; saved actor: none; check_actor_unknown: false
- Other outcomes: Applied state updates: 1

> Teo crouched beside the storehouse door, pulling a thin pick from inside his coat. The iron was old and pitted with salt rust, but the lock mechanism was sound — a five-pin warded lock, the kind a careful merchant would trust. He worked the pick in slowly, feeling for the gates, his fingers reading ...

**ctl-t2** "Mara charges the watchman at the gate."

- Requests 1, tokens 2075 prompt / 382 completion, cost $0.00026
- Check line: none; saved actor: none; check_actor_unknown: false
- Other outcomes: Applied state updates: 1; Teo remembers: Mara charged the watchman to create a distraction while Teo picked the lock — it worked but the watchman is being hel...

> The fourth pin set and Teo was about to turn for the fifth when the scrape of boot on gravel cut through the dock silence. Mara was already moving — a broad stride, shield raised, bearing down on the watchman like a battering ram with legs. The watchman's head snapped up, lantern swinging wild, his ...

Whether each narration fits the result is judged by reading it above; the tool scores no narration.
