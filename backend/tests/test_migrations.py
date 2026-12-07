from sqlalchemy import text

from app.storage.database import Database
from app.storage.migrations import MIGRATIONS, apply_migrations


def test_initial_migration_is_recorded_and_idempotent() -> None:
    database = Database("sqlite://")

    assert apply_migrations(database.engine) == list(MIGRATIONS)
    assert apply_migrations(database.engine) == []

    with database.engine.connect() as connection:
        versions = connection.execute(
            text("SELECT version, name FROM schema_migrations ORDER BY version")
        ).all()

    assert versions == [(1, "initial_domain_tables")]


def test_create_schema_creates_domain_tables_and_migration_history() -> None:
    database = Database("sqlite://")
    database.create_schema()

    with database.engine.connect() as connection:
        tables = {
            row[0]
            for row in connection.execute(
                text("SELECT name FROM sqlite_master WHERE type = 'table'")
            )
        }

    assert {"campaigns", "characters", "turns", "outline_drafts", "snapshots"}.issubset(tables)
    assert "schema_migrations" in tables
