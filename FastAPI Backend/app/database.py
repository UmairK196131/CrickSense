"""Database engine, session factory and schema initialisation (SQLite + SQLAlchemy)."""
from sqlalchemy import create_engine, event, text
from sqlalchemy.orm import DeclarativeBase, sessionmaker

from app.config import get_settings


class Base(DeclarativeBase):
    """Base class for all ORM models."""


def build_engine(database_url: str):
    connect_args = {"check_same_thread": False} if database_url.startswith("sqlite") else {}
    engine = create_engine(database_url, connect_args=connect_args)

    if database_url.startswith("sqlite"):
        # SQLite ignores foreign keys unless this pragma is enabled for every connection.
        @event.listens_for(engine, "connect")
        def _enable_foreign_keys(dbapi_connection, _record):
            cursor = dbapi_connection.cursor()
            cursor.execute("PRAGMA foreign_keys=ON")
            cursor.close()

    return engine


engine = build_engine(get_settings().database_url)
SessionLocal = sessionmaker(bind=engine, autoflush=False, expire_on_commit=False)


def get_db():
    """FastAPI dependency that yields a database session and always closes it."""
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()


def init_db(bind=None) -> None:
    """Create all tables if they do not exist yet (schema initialisation)."""
    from app import models  # noqa: F401  (registers every model on Base.metadata)

    target_engine = bind or engine
    Base.metadata.create_all(bind=target_engine)

    # Idempotently migrate existing SQLite databases when new optional columns are added.
    if str(target_engine.url).startswith("sqlite"):
        with target_engine.begin() as conn:
            cols = {row[1] for row in conn.execute(text("PRAGMA table_info(videos)"))}
            if "annotated_file_path" not in cols:
                conn.execute(text("ALTER TABLE videos ADD COLUMN annotated_file_path VARCHAR(255)"))
            if "analysis_json" not in cols:
                conn.execute(text("ALTER TABLE videos ADD COLUMN analysis_json TEXT"))
