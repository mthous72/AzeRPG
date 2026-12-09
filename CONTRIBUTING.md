# Contributing

## Workflow

Use short-lived branches and pull requests against protected `main`. Link every pull request to an issue.

## Before opening a pull request

- Run formatting, linting, type checks, and relevant tests.
- Update documentation for public behavior or architectural decisions.
- Add or update migrations for schema changes: change the model in `backend/app/storage/models.py` and add a numbered step to `MIGRATIONS` in `backend/app/storage/migrations.py` that makes the same change to an existing database. `tests/test_migrations.py` checks that an upgraded database matches a new one.
- Include acceptance-criteria evidence in the pull request.
- Do not include secrets, private campaign data, or unsanitized user uploads.

## Definition of done

A change is complete when implementation, tests, error handling, documentation, and observability requirements are satisfied and the behavior has been demonstrated in a realistic flow.

## Commit style

Use concise conventional prefixes such as `feat:`, `fix:`, `test:`, `docs:`, `refactor:`, and `chore:`.
