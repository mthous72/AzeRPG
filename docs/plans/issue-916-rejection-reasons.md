# Issue #916: log the reason for each rejected mechanical, NPC and fact proposal

## Outcome
`TurnTrace` and the `turn` log line carry three new fixed-word fields:
`mechanical_rejection_reasons`, `npc_rejection_reasons`,
`fact_rejection_reasons`, in the style of `location_rejection_reasons`
(`TurnTrace.joinedWords`, distinct, sorted, `; `-joined, null when none).

## Decisions made autonomously
- Reasons come only from `ProposalRejection.problem`. The only dynamic text in
  any problem is the field name in two fact messages, and it is one of the literals
  `character`, `from` or `to` that the engine passes, never campaign text.
- A mechanical reason is `<change type>: <problem>`. Every mechanical proposal
  has the proposal type `mechanical_change`, so the useful type is the payload's
  `change`. That is model text, so `mechanicalChangeWord` returns it only when
  it is a type the engine knows (hit points, inventory, rests, XP) and `other`
  otherwise.
- NPC rejections: `applyNpcProposals` / `applyTurn` passed the proposal but not
  the rejection. `onRejected` now gets `(proposal, rejection)`. An NPC update
  that fails schema checks (such as a score outside -1 to 1) is an
  `EngineValueError`, which the applier already words as `not a valid change`,
  so that is the NPC reason. No finer word is added: the engine's own error
  text can hold the model's values.
- Sending anything off device, and telling the player, are out of scope (#917).
- Also documented the #835 log fields in `observability.md`, which I had added
  without documenting.

## Tests
`test/rejection_reasons_test.dart`: refused item loss, spend, gold and an
unknown change type give their word and none of the story; an out-of-range NPC
score gives `not a valid change`; a fact naming a stranger gives its reason and
not the name; a clean turn has no reasons.
