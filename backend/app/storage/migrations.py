"""Versioned schema migrations for the embedded SQLite store.

Each migration is an explicit upgrade step with a version number. On startup:

- A new, empty database gets the current schema from the ORM models and is
  marked as being at the latest version, because those models already include
  every migration.
- An existing database runs, in order, only the migrations it has not applied
  yet. Each one runs in its own transaction and is recorded when it succeeds.
- A database created before migrations were recorded, which has the domain
  tables but no ``schema_migrations`` table, is treated as being at the
  baseline (version 1).

To change the schema, change the models *and* add a migration that makes the
same change to an existing database. ``tests/test_migrations.py`` checks that
an upgraded database ends up with the same tables, columns and indexes as a
new one.
"""

from collections.abc import Callable
from dataclasses import dataclass

from sqlalchemy import Column, Integer, MetaData, String, Table, insert, inspect, select, text
from sqlalchemy.engine import Connection, Engine

from .database import Base

MIGRATION_TABLE = "schema_migrations"


def _baseline(connection: Connection) -> None:
    """Version 1: the domain tables as they were when migrations began.

    Only reached by a database that has no migration history and no domain
    tables, which is handled as a new database instead, so there is nothing
    to do here. It is kept so version 1 has a name in the history.
    """


def _unique_outline_versions(connection: Connection) -> None:
    """Version 2: one outline row per campaign and version number."""

    connection.execute(
        text(
            "CREATE UNIQUE INDEX IF NOT EXISTS ux_outline_drafts_campaign_version "
            "ON outline_drafts (campaign_id, version)"
        )
    )


@dataclass(frozen=True)
class Migration:
    version: int
    name: str
    upgrade: Callable[[Connection], None]


MIGRATIONS = (
    Migration(1, "initial_domain_tables", _baseline),
    Migration(2, "unique_outline_versions", _unique_outline_versions),
)

LATEST_VERSION = MIGRATIONS[-1].version


def _migration_table() -> Table:
    # Kept outside the ORM metadata so it stays the same whatever later
    # migrations do to the mapped models.
    return Table(
        MIGRATION_TABLE,
        MetaData(),
        Column("version", Integer, primary_key=True),
        Column("name", String(200), nullable=False),
    )


def _record(connection: Connection, table: Table, migration: Migration) -> None:
    connection.execute(insert(table).values(version=migration.version, name=migration.name))


def apply_migrations(engine: Engine) -> list[Migration]:
    """Bring the database up to the latest version and return what was applied."""

    migrations = _migration_table()
    existing_tables = set(inspect(engine).get_table_names())
    domain_tables = set(Base.metadata.tables)
    has_history = MIGRATION_TABLE in existing_tables
    has_domain_tables = bool(existing_tables & domain_tables)

    if not has_history and not has_domain_tables:
        # A new database: the models already describe the latest version.
        with engine.begin() as connection:
            migrations.create(connection)
            Base.metadata.create_all(connection)
            for migration in MIGRATIONS:
                _record(connection, migrations, migration)
        return list(MIGRATIONS)

    with engine.begin() as connection:
        if not has_history:
            # Created before migrations were recorded: the baseline schema.
            migrations.create(connection)
            _record(connection, migrations, MIGRATIONS[0])
        applied = {row.version for row in connection.execute(select(migrations.c.version))}

    unknown = applied - {migration.version for migration in MIGRATIONS}
    if unknown:
        raise RuntimeError(
            f"The database has schema version {max(unknown)}, which is newer than "
            f"this version of AzeRPG supports ({LATEST_VERSION}). Update AzeRPG."
        )

    newly_applied: list[Migration] = []
    for migration in MIGRATIONS:
        if migration.version in applied:
            continue
        with engine.begin() as connection:
            migration.upgrade(connection)
            _record(connection, migrations, migration)
        newly_applied.append(migration)
    return newly_applied
