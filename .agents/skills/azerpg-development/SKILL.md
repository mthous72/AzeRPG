---
name: azerpg-development
description: Develop an AzeRPG issue from code review through implementation, verification, and a draft pull request.
---

# AzeRPG Development Workflow

Use this workflow when reviewing, planning, or implementing a ticket in AzeRPG.

## Purpose

Carry a requested issue through review, implementation, verification, and a review-ready pull request. Continue between steps without asking the user to restate the task. Treat an instruction to implement an issue as authorization to edit, test, create a branch, commit, push, and open a draft pull request for that issue. Respect any narrower direction from the user.

## Ticket shortcuts

Accept a positive issue number with or without a leading `#`. If the number
is missing or ambiguous, ask which issue to use. Verify the issue in
`mthous72/AzeRPG` and check its comments, linked plans, and existing PRs
before acting. Respect any additional instructions in the request.

- `/review_ticket 694` — Review against current code and tests. Report evidence,
  gaps, dependencies, and recommended changes in chat. Keep the review read-only.
- `/create_plan 694` — Review the issue and write a code-based plan with scope,
  implementation steps, error handling, and tests for each acceptance criterion.
  Update the existing plan or use `docs/plans/issue-694-<slug>.md`, substituting
  the requested number. Push a documentation branch, open or update a plan PR,
  and link the commit-pinned Markdown from the issue. Stop before implementation.
- `/implement_plan 694` — Find the agreed plan in the conversation, issue links,
  or repository, including an open plan PR. If no plan exists or versions
  conflict materially, ask which plan to use. Check it against current code,
  implement it, run the local gate (`tools/check.ps1`, see Workflow step 6),
  audit the criteria, and open or update a linked draft PR. Report evidence and blockers.
- `/ship_ticket 694` — Name the chat first (Workflow step 0), then run the complete
  workflow. Reuse existing work or
  develop a plan and implement it in the same run. Run the local gate
  (`tools/check.ps1`), investigate failures, fix relevant problems and rerun it
  on the latest commit. GitHub Actions is disabled for this repository, so CI
  does not run; the local gate is the check. Mark the PR ready for review only
  after every criterion has evidence and the local gate passes. Report the gate
  result and any external blockers explicitly. Merge only with explicit authorization.

## Workflow

0. **Name the chat (`/ship_ticket` only, before anything else).** Run
   `pwsh tools/rename-session.ps1 -Title "AzeRPG #<number> <short issue title>"` so the chat
   can be found later by its issue. Claude cannot type `/rename`; the script writes the same
   title line `/rename` does, for the chat named by `CLAUDE_CODE_SESSION_ID`. Skip it if the
   user already named the chat, or if the script fails (report that in one line and go on).
1. Mark the issue in progress as soon as work starts (before research, planning, or coding): `gh issue edit <n> --add-label "in progress"`. Skip it for a review-only request. If the issue is labelled `on hold`, stop instead. Remove the label (`gh issue edit <n> --remove-label "in progress"`) when the PR merges, when work is handed back unfinished, or when it is abandoned. A parent issue that stays open after a partial step (for example one half of a two-release upgrade) loses the label too, so the label always means someone is working on it now.
2. Inspect the issue, repository instructions, relevant code, tests, and Git status. Identify existing changes and preserve work outside the issue.
3. Audit whether the issue is one coherent deliverable. If it combines architecture, runtime behavior, platform validation, migration, or UX with separate testable outcomes, decompose it into child issues before coding. Each child issue must have explicit in-scope and out-of-scope criteria, dependencies, and an observable completion test. Revise the parent issue to describe only the remaining deliverable.
4. Work out the outcome, interfaces, data flow, error handling, security and compatibility implications, and tests. Share material assumptions briefly and proceed with reasonable defaults. Ask only when an essential decision cannot be inferred, or before an action that requires separate authorization.
5. Implement the smallest coherent change that satisfies the issue, including appropriate tests and documentation. Reuse existing behavior and preserve unrelated changes.
6. Run the relevant unit, integration, UI, formatting, lint, type, migration, and security checks as applicable. Investigate failures, fix task-related problems, and rerun affected checks. Report checks that cannot run and why. Run the quality gate from the repository root with `pwsh tools/check.ps1` (format, analyze, tests). GitHub Actions is disabled, so this is the only check; the pre-push hook runs it on `git push`, and only one gate runs at a time.
7. Review the finished diff against every acceptance criterion. Do not call a foundation, scaffold, or partial vertical slice complete when runtime wiring, platform validation, or recovery behavior is still absent. Mark each criterion implemented, partially implemented, deferred, or blocked with evidence.
8. Check the current base branch and existing pull requests. Create or use an appropriate issue branch without discarding user work. Commit only the intended files, push the branch, and open a draft pull request linked to the issue. Describe the outcome, validation, and remaining limitations for reviewers. If a prerequisite or permission blocks a step, complete the remaining independent work and report the specific blocker. Do the work in its own git worktree under `AzeRPG.worktrees/`, branched from the latest base, not in the main checkout. If the issue names an integration branch (for example `dev/epic-714`), branch from it and set the PR base to it instead of `main`.
9. Report the pull request, what changed, evidence from checks, and outstanding work. Do not merge, close issues manually, or start another issue unless the user authorizes that action. Check the `in progress` label is removed.

When the user requests only a review, plan, or another narrower outcome, stop at that requested outcome. If a change needs explicit authorization due to applicable policy or a genuinely irreversible action, prepare the work for review before asking.

## Safety rules

- Never expose API keys, tokens, or private campaign data.
- Send each user-owned provider key only to its own provider: the OpenRouter key only to OpenRouter (ADR-014).
- Treat imported character-card content as untrusted input.
- Validate LLM output before applying state changes.
- Keep protected engine, rules, and safety prompt layers separate from user-authored instructions.
- Do not perform destructive operations without explicit scope confirmation.

## Special handling for AzeRPG

For engine changes, inspect and consider:

- Domain schemas and schema versions.
- Campaign/Act/scene/beat lifecycle.
- Narrative versus mechanical state.
- Prompt-layer ordering.
- Primary NPC continuity.
- Snapshot and restore behavior.
- OpenRouter BYOK behavior.
- Flutter Android-first UX.
- SillyTavern compatibility boundaries.

For a D&D 5e rule or mechanic, in a review, a plan, an issue or code:

- Read the rule in [mthous72/dnd-5e-srd-markdown](https://github.com/mthous72/dnd-5e-srd-markdown)
  (the SRD 5.2.1 text) before deciding. Which file answers which question is in
  `docs/architecture/srd-data-sources.md`, under "Rules reference for decisions".
- Name the file and section you used in the issue, plan or pull request.
- Where the SRD has no rule, say the value is AzeRPG's own.
- It is a reference only: bundle nothing from it. Story (no dice) campaigns have no rules to look up.

For UI changes, include:

- Loading, streaming, offline, retry, and error states.
- Android layout behavior.
- Accessibility.
- Widget tests.
- API failure handling.

For provider changes, include:

- Key storage boundaries.
- Authorization redaction.
- Timeout and retry policy.
- Mock provider tests.
- Usage and cost metadata.
- No-key and invalid-key behavior.
