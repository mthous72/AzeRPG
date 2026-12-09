from pathlib import Path

import pytest
from sqlalchemy import Engine, inspect, text

from app.storage.database import Database
from app.storage.migrations import LATEST_VERSION, MIGRATIONS, apply_migrations


def _database(tmp_path: Path, name: str) -> Database:
    return Database(f"sqlite:///{(tmp_path / name).as_posix()}")


def _versions(engine: Engine) -> list[tuple[int, str]]:
    with engine.connect() as connection:
        return [
            (row.version, row.name)
            for row in connection.execute(
                text("SELECT version, name FROM schema_migrations ORDER BY version")
            )
        ]


def _schema(engine: Engine) -> dict[str, object]:
    """Tables, columns and indexes, for comparing two databases."""

    inspector = inspect(engine)
    return {
        table: {
            "columns": [
                (column["name"], str(column["type"]), column["nullable"])
                for column in inspector.get_columns(table)
            ],
            "indexes": sorted(
                (index["name"], tuple(index["column_names"]), bool(index["unique"]))
                for index in inspector.get_indexes(table)
            ),
        }
        for table in sorted(inspector.get_table_names())
    }


def _make_version_1(database: Database, *, record_history: bool = True) -> None:
    """Build the schema as it was at migration 1, before the outline index."""

    database.create_schema()
    with database.engine.begin() as connection:
        connection.execute(text("DROP INDEX ux_outline_drafts_campaign_version"))
        connection.execute(text("DELETE FROM schema_migrations WHERE version > 1"))
        if not record_history:
            connection.execute(text("DROP TABLE schema_migrations"))
        connection.execute(
            text(
                "INSERT INTO outline_drafts (id, campaign_id, version, payload, created_at) "
                "VALUES ('c:1', 'c', 1, '{}', '2026-01-01 00:00:00')"
            )
        )


def test_new_database_is_created_at_the_latest_version() -> None:
    database = Database("sqlite://")

    assert apply_migrations(database.engine) == list(MIGRATIONS)
    assert apply_migrations(database.engine) == []
    assert _versions(database.engine) == [(m.version, m.name) for m in MIGRATIONS]
    assert LATEST_VERSION == 2


def test_create_schema_creates_domain_tables_and_migration_history() -> None:
    database = Database("sqlite://")
    database.create_schema()

    tables = set(inspect(database.engine).get_table_names())

    assert {"campaigns", "characters", "turns", "outline_drafts", "snapshots"}.issubset(tables)
    assert "schema_migrations" in tables


def test_version_1_database_upgrades_to_the_same_schema_as_a_new_one(tmp_path: Path) -> None:
    old = _database(tmp_path, "old.db")
    _make_version_1(old)
    new = _database(tmp_path, "new.db")
    new.create_schema()

    applied = apply_migrations(old.engine)

    assert [migration.version for migration in applied] == [2]
    assert _versions(old.engine) == _versions(new.engine)
    assert _schema(old.engine) == _schema(new.engine)
    with old.engine.connect() as connection:
        assert connection.execute(text("SELECT id FROM outline_drafts")).scalars().all() == [
            "c:1"
        ]


def test_database_without_migration_history_is_treated_as_version_1(tmp_path: Path) -> None:
    old = _database(tmp_path, "old.db")
    _make_version_1(old, record_history=False)
    new = _database(tmp_path, "new.db")
    new.create_schema()

    applied = apply_migrations(old.engine)

    assert [migration.version for migration in applied] == [2]
    assert _versions(old.engine) == _versions(new.engine)
    assert _schema(old.engine) == _schema(new.engine)


def test_database_from_a_newer_release_is_refused(tmp_path: Path) -> None:
    database = _database(tmp_path, "future.db")
    database.create_schema()
    with database.engine.begin() as connection:
        connection.execute(
            text("INSERT INTO schema_migrations (version, name) VALUES (99, 'future')")
        )

    with pytest.raises(RuntimeError, match="newer than this version"):
        apply_migrations(database.engine)


def test_failed_migration_is_not_recorded(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch
) -> None:
    from app.storage import migrations

    database = _database(tmp_path, "old.db")
    _make_version_1(database)

    def broken(connection: object) -> None:
        raise RuntimeError("boom")

    monkeypatch.setattr(
        migrations,
        "MIGRATIONS",
        (migrations.MIGRATIONS[0], migrations.Migration(2, "broken", broken)),
    )
    with pytest.raises(RuntimeError, match="boom"):
        migrations.apply_migrations(database.engine)

    assert _versions(database.engine) == [(1, "initial_domain_tables")]
