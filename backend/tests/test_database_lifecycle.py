"""The app closes its database's connections when it shuts down (#187)."""

from pathlib import Path

from fastapi.testclient import TestClient

from app.main import create_app
from app.storage.database import Database


def test_shutting_down_the_app_closes_its_database(tmp_path: Path) -> None:
    app = create_app(f"sqlite:///{tmp_path / 'app.db'}")
    database: Database = app.state.database
    closed: list[bool] = []
    original_close = database.close

    def close() -> None:
        closed.append(True)
        original_close()

    database.close = close  # type: ignore[method-assign]

    with TestClient(app) as client:
        assert client.get("/api/v1/health").status_code == 200
        assert closed == []

    assert closed == [True]


def test_close_releases_pooled_connections_and_can_repeat(tmp_path: Path) -> None:
    database = Database(f"sqlite:///{tmp_path / 'pool.db'}")
    database.create_schema()
    with database.session_factory() as session:
        session.connection()
    assert database.engine.pool.checkedin() == 1

    database.close()
    database.close()

    assert database.engine.pool.checkedin() == 0
