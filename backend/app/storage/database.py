from collections.abc import Generator

from sqlalchemy import create_engine
from sqlalchemy.orm import DeclarativeBase, Session, sessionmaker
from sqlalchemy.pool import StaticPool

# Used when no database URL is configured: a SQLite file in the working directory.
DEFAULT_DATABASE_URL = "sqlite:///./azerpg.db"


class Base(DeclarativeBase):
    pass


class Database:
    def __init__(self, url: str = DEFAULT_DATABASE_URL) -> None:
        connect_args = {"check_same_thread": False} if url.startswith("sqlite") else {}
        engine_options: dict[str, object] = {"connect_args": connect_args}
        if url == "sqlite://":
            engine_options["poolclass"] = StaticPool
        self.engine = create_engine(url, **engine_options)
        self.session_factory = sessionmaker(
            bind=self.engine,
            autoflush=False,
            expire_on_commit=False,
        )

    def create_schema(self) -> None:
        from . import models  # noqa: F401
        from .migrations import apply_migrations

        apply_migrations(self.engine)

    def close(self) -> None:
        """Close every pooled connection. Safe to call more than once.

        For an in-memory database (`sqlite://`) this discards its data.
        """
        self.engine.dispose()

    def sessions(self) -> Generator[Session, None, None]:
        session = self.session_factory()
        try:
            yield session
        finally:
            session.close()
