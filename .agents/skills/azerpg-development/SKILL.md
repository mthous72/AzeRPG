# AzeRPG Development Workflow

Use this workflow when reviewing, planning, or implementing a ticket in AzeRPG.

## Purpose

Ensure every implementation is grounded in the existing code, explicit about assumptions, and approved by the user before mutation.

## Required phases

### Phase 1: Review existing code

Before proposing implementation:

1. Identify the repository, branch, and ticket.
2. Inspect relevant source files, tests, schemas, documentation, and recent history.
3. Identify current behavior and existing extension points.
4. Check for uncommitted or unrelated changes.
5. Report facts separately from interpretations.

Do not modify files during this phase.

### Phase 2: Plan the ticket

Produce a ticket-specific implementation plan containing:

- User-visible outcome.
- Existing code that will be changed.
- New files or modules required.
- Public API, schema, or persistence changes.
- Data flow.
- Error and retry behavior.
- Security and privacy implications.
- Unit, integration, and UI tests.
- Migration or compatibility concerns.
- Explicit assumptions and unresolved questions.

Keep the plan limited to the ticket. Identify out-of-scope follow-up work separately.

### Phase 3: Approval gate

Stop before editing files.

Present assumptions in a compact approval checklist. The user must approve, reject, or revise them. Do not infer approval from silence.

If an assumption has a safe default, state the default but still request approval when it materially affects:

- Public interfaces.
- Persistence or migrations.
- Security.
- User experience.
- Provider behavior.
- Data ownership.
- Compatibility.
- Scope or rollout.

### Phase 4: Implement

Only after approval:

1. Apply the smallest coherent change.
2. Preserve unrelated work.
3. Add tests with the implementation.
4. Update documentation and ADRs when behavior or architecture changes.
5. Avoid committing secrets or private user data.
6. Keep commits focused and descriptive.

### Phase 5: Verify and report

Run or inspect:

- Unit tests.
- Integration tests.
- UI tests.
- Formatting and linting.
- Type checks.
- Migration checks.
- Security checks where relevant.

If the environment cannot run a check, say so explicitly and provide the exact command that should be run.

Report:

- Files changed.
- Behavior implemented.
- Tests run and results.
- Checks not run and why.
- Follow-up issues.
- Any remaining risk.

## Planning format

Use this structure before approval:

### Outcome

One sentence describing the user or system result.

### Current implementation

Facts from the repository, with file references.

### Proposed changes

Grouped by subsystem, not an arbitrary file list.

### Interfaces and data

Describe endpoint, type, schema, storage, or provider changes.

### Tests

List success, failure, edge, and regression scenarios.

### Assumptions requiring approval

Use a numbered checklist. Do not implement until approved.

### Out of scope

List work intentionally deferred.

## Safety rules

- Never expose API keys, tokens, or private campaign data.
- Never send user-owned OpenRouter keys to the AzeRPG backend.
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
