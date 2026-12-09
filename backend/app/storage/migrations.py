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

import json
from collections.abc import Callable
from dataclasses import dataclass
from typing import Any

from sqlalchemy import Column, Integer, MetaData, String, Table, insert, inspect, select, text
from sqlalchemy.engine import Connection, Engine

from app.engine.snapshots import state_digest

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


# The model-setting defaults before #159. Until then a campaign value equal to
# one of these meant "use the server's setting"; now None means that. Fixed
# here, not taken from the schema, because they describe stored data.
_LEGACY_MODEL_DEFAULTS: dict[str, Any] = {
    "model": "openai/gpt-4o-mini",
    "temperature": 0.7,
    "max_output_tokens": 2048,
}


def _unset_legacy_defaults(campaign: Any) -> bool:
    """Set a campaign payload's default-valued model settings to None; return whether any changed."""
    if not isinstance(campaign, dict):
        return False
    prompt_settings = campaign.get("prompt_settings")
    if not isinstance(prompt_settings, dict):
        return False
    model_settings = prompt_settings.get("model_settings")
    if not isinstance(model_settings, dict):
        return False
    changed = False
    for key, legacy in _LEGACY_MODEL_DEFAULTS.items():
        if key in model_settings and model_settings[key] == legacy:
            model_settings[key] = None
            changed = True
    return changed


def _load(payload: Any) -> Any:
    return json.loads(payload) if isinstance(payload, str) else payload


def _model_settings_unset_means_server(connection: Connection) -> None:
    """Version 3: model settings that equal the old defaults become None (#159).

    Keeps today's behaviour for existing campaigns: those fields still use the
    server's settings, while a value chosen from now on is always honoured.
    Snapshots are updated too and their digest recomputed, but only when the
    digest still verifies, so a corrupt snapshot stays detectably corrupt.
    """

    for row in connection.execute(text("SELECT id, payload FROM campaigns")).all():
        payload = _load(row.payload)
        if _unset_legacy_defaults(payload):
            connection.execute(
                text("UPDATE campaigns SET payload = :payload WHERE id = :id"),
                {"payload": json.dumps(payload), "id": row.id},
            )
    for row in connection.execute(text("SELECT id, payload FROM snapshots")).all():
        payload = _load(row.payload)
        state = payload.get("state") if isinstance(payload, dict) else None
        if not isinstance(state, dict) or state_digest(state) != payload.get("integrity_sha256"):
            continue
        if _unset_legacy_defaults(state.get("campaign")):
            payload["integrity_sha256"] = state_digest(state)
            connection.execute(
                text("UPDATE snapshots SET payload = :payload WHERE id = :id"),
                {"payload": json.dumps(payload), "id": row.id},
            )


@dataclass(frozen=True)
class Migration:
    version: int
    name: str
    upgrade: Callable[[Connection], None]


MIGRATIONS = (
    Migration(1, "initial_domain_tables", _baseline),
    Migration(2, "unique_outline_versions", _unique_outline_versions),
    Migration(3, "model_settings_unset_means_server", _model_settings_unset_means_server),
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
