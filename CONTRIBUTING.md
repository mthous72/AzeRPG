# Contributing

## Workflow

Use short-lived branches and pull requests against protected `main`. Link every pull request to an issue.

## Before opening a pull request

- Run formatting, linting, type checks, and relevant tests. GitHub Actions is turned off: run `pwsh tools/check.ps1` and say in the pull request what ran (see [Local checks](README.md#local-checks)).
- Update documentation for public behavior or architectural decisions.
- Upgrade existing data for schema changes: raise `schemaVersion` in `client/lib/services/local_database_io.dart` and add the step that brings an existing database to it. `client/test/upgrade_fixtures_test.dart` checks that data saved by earlier builds (`fixtures/upgrade`) still loads, restores and plays. When a change moves data between rows, also read it from the places the upgrade does not rewrite: snapshots (their state is read through `SnapshotState.of`) and bundles from older builds (`CampaignBundle.decode`), as the NPC memories (#600) are.
- Include acceptance-criteria evidence in the pull request.
- Do not include secrets, private campaign data, or unsanitized user uploads.

## Definition of done

A change is complete when implementation, tests, error handling, documentation, and observability requirements are satisfied and the behavior has been demonstrated in a realistic flow.

## Commit style

Use concise conventional prefixes such as `feat:`, `fix:`, `test:`, `docs:`, `refactor:`, and `chore:`.
