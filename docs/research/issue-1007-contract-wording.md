# #1007: contract wording that gets small named details stored

Question: in [#999](issue-999-stored-details.md) the models did not propose small details (a tin of saffron, a toll paid in barley) as facts. Does wording in `campaignFactsContract` change that?

**Short answer:** yes for the stored rate, strongly on Haiku 5.5 and less on DeepSeek Pro. Whether it improves recall, or floods the fact lists over a long campaign, was **not measured**: the 300-turn run was cancelled to stop spending on paid playtests.

## Wording tested

Added to the contract, before "Pin a fact only when ...":

> A small named detail lasts too, because someone may ask for it much later: a name, a number, an amount or price, a password, what an object is and where it was put or hidden, what something is paid with. When this turn's narration or the player's action establishes one, record it, unpinned, even if the story does not yet depend on it. Do not record passing scenery or what only matters to this turn.

The sentence is now in the app's contract (`smallDetailsContract`), added after this measurement for the player's review. The runs below added it to each request from the test tool; `client/tool/playtest/fact_wording.dart` now does the reverse, taking it out to compare with the old contract.

## How it was measured

`client/tool/playtest/fact_wording_probe_test.dart`: one campaign is warmed up with 16 ordinary turns, then each planting turn of the long-run playtest, and six turns that plant nothing, are played on their own copies of it with each wording. Haiku 5 times each, DeepSeek 3 times each. "Stored" means a new fact holds the detail's word right after the turn that planted it. The repeats of one detail are not independent details, and there are only 12 details.

Reports: `thoughts/shared/playtests/2026-12-22-fact-wording-probe-1007-*.md`.

## Results

| | Haiku, app | Haiku, new | DeepSeek, app | DeepSeek, new |
|---|---|---|---|---|
| Early details stored | 7/30 (23%) | 20/30 (67%) | 6/18 (33%) | 10/18 (56%) |
| Depth details stored | 1/30 (3%) | 21/30 (70%) | 4/18 (22%) | 8/18 (44%) |
| Facts per turn (all probed turns) | 0.13 | 0.56 | 0.36 | 0.79 |
| Turns at the cap of 5 | 0 of 70 | 0 of 70 | 0 of 42 | 0 of 42 |
| Facts on turns that plant nothing | 0 in 30 | 0 in 30 | 2 in 18 | 3 in 18 |
| Rejected proposals | 0 | 0 | 0 | 0 |
| Prompt tokens per turn, mean | 6767 | 7192 (+425) | 5125 | 5216 (+91) |
| Completion tokens per turn, mean | 299 | 355 (+56) | 351 | 418 (+67) |

- The sentence itself is about 100 tokens. DeepSeek's prompt growth matches it. Haiku's is larger; the likely cause is that more turns asked the model a second time, which the probe does not count, so this is unconfirmed.
- DeepSeek still misses some: the maren-debt and hidden-key turn (one input) recorded nothing in 3 tries with either wording, and loft-100 and toll-100 were never stored.
- Baseline for comparison: in the 300-turn runs of #999 the depth details were stored at 13% (Haiku) and 21% (DeepSeek) by the end of a run. The probe's app-wording figures are of the same order.

## Not measured

- **Recall at turns 100, 200 and 300.** No completed long run with the new wording. The only long run stopped at turn 18 after two unreadable replies in a row, at a 2048-token output limit (the baselines used 4096); the rerun at 4096 was cancelled after its opening.
- **Flooding over a long campaign.** About four times as many facts a turn on the probed turns (Haiku) could push older facts out of the capped `Known ...` lists. The probe's warm campaign holds only a few facts, so it cannot show that. The probed turns are mostly planting turns, so the long-run increase should be smaller.
- **Turn-200 conditions.** Every planting turn was probed from the same early campaign, without a long history or a recap.
- **Qwen4 35B-A3B**, not rerun.
- **Fit to the test.** The sentence names hiding places, amounts and payment, which are the kinds of detail the playtest plants. Its effect on other kinds of detail is unknown.

## Recommendation

The wording is worth trying: it stores far more planted details and added almost nothing on turns that plant none. Adopt it only after the player has read it, since it changes what the model is told, and knowing that its effect on recall and on the fact lists is untested. The gain in recall may be small: the search of turn text (#998) already brings back most details that were never stored.
