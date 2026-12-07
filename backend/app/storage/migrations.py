"""Small, explicit database migration runner for the embedded SQLite store.

The application stores versioned domain payloads in relational records.  This
runner makes the database schema itself versioned too, without requiring a
separate migration service for the local-first MVP.
"""

from dataclasses import dataclass

from sqlalchemy import Column, Integer, MetaData, String, Table, insert, select
from sqlalchemy.engine import Engine

from .database import Base


MIGRATION_TABLE = "schema_migrations"


@dataclass(frozen=True)
class Migration:
    version: int
    name: str


MIGRATIONS = (
    Migration(1, "initial_domain_tables"),
)


def apply_migrations(engine: Engine) -> list[Migration]:
    """Create the current schema and record each applied migration once."""

    # Keep this table separate from ORM metadata so it remains available even
    # when a future migration changes mapped models.
    migrations = Table(
        MIGRATION_TABLE,
        MetaData(),
        Column("version", Integer, primary_key=True),
        Column("name", String(200), nullable=False),
    )
    migrations.metadata.create_all(engine)
    Base.metadata.create_all(engine)

    with engine.begin() as connection:
        applied = {
            row.version for row in connection.execute(select(migrations.c.version)).all()
        }
        newly_applied: list[Migration] = []
        for migration in MIGRATIONS:
            if migration.version not in applied:
                connection.execute(
                    insert(migrations).values(
                        version=migration.version,
                        name=migration.name,
                    )
                )
                newly_applied.append(migration)
    return newly_applied
