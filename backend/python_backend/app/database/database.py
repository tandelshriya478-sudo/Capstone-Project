from __future__ import annotations

import logging
from typing import Any, Generator, Optional, Tuple

from dotenv import load_dotenv
from sqlalchemy import create_engine, text
from sqlalchemy.engine import Engine
from sqlalchemy.exc import SQLAlchemyError
from sqlalchemy.orm import DeclarativeBase, Session, sessionmaker

from app.config import Settings, get_settings

load_dotenv()

logger = logging.getLogger("societyai.database")


class Base(DeclarativeBase):
    """SQLAlchemy declarative base for SocietyAI PostgreSQL tables."""


def create_db_engine(
    database_url: Optional[str] = None,
    *,
    settings: Optional[Settings] = None,
) -> Engine:
    """Create a configured SQLAlchemy Engine from settings or an explicit URL.

    Never auto-runs create_all() and never drops existing tables.
    """
    cfg = settings or get_settings()
    url = (database_url or cfg.effective_database_url or "").strip()
    if not url:
        raise RuntimeError(
            "PostgreSQL connection details are not configured. Set DATABASE_URL or "
            "PG_HOST, PG_PORT, PG_DB, PG_USER, and PG_PASSWORD in backend/python_backend/.env."
        )

    is_sqlite = url.startswith("sqlite")
    engine_kwargs: dict[str, Any] = {
        "echo": cfg.db_echo,
        "future": True,
        "pool_pre_ping": not is_sqlite,
    }
    if not is_sqlite:
        engine_kwargs["pool_size"] = cfg.db_pool_size
        engine_kwargs["max_overflow"] = cfg.db_max_overflow
    else:
        engine_kwargs["connect_args"] = {"check_same_thread": False}

    return create_engine(url, **engine_kwargs)


def create_session_factory(target_engine: Engine) -> sessionmaker[Session]:
    """Create a SQLAlchemy sessionmaker bound to the provided engine."""
    return sessionmaker(
        bind=target_engine,
        autocommit=False,
        autoflush=False,
        expire_on_commit=False,
    )


_default_settings = get_settings()
engine: Optional[Engine] = None
SessionLocal: Optional[sessionmaker[Session]] = None

if _default_settings.effective_database_url and (
    _default_settings.db_backend.strip().lower() == "postgres"
    or _default_settings.has_postgres_config
):
    try:
        engine = create_db_engine(settings=_default_settings)
        SessionLocal = create_session_factory(engine)
    except Exception as exc:  # pragma: no cover - defensive startup guard
        logger.warning("Could not initialize default SQLAlchemy engine: %s", exc)


def configure_database(
    database_url: Optional[str] = None,
    *,
    settings: Optional[Settings] = None,
) -> Tuple[Engine, sessionmaker[Session]]:
    """Configure module-level engine and SessionLocal explicitly."""
    global engine, SessionLocal
    engine = create_db_engine(database_url, settings=settings)
    SessionLocal = create_session_factory(engine)
    return engine, SessionLocal


def get_db() -> Generator[Session, None, None]:
    """FastAPI dependency yielding a scoped SQLAlchemy database session."""
    if SessionLocal is None:
        configure_database()
    assert SessionLocal is not None
    db = SessionLocal()
    try:
        yield db
    except SQLAlchemyError as exc:
        db.rollback()
        logger.error("Database session error; rolled back transaction: %s", exc)
        raise
    finally:
        db.close()


def check_db_connection(target_engine: Optional[Engine] = None) -> Tuple[bool, Optional[str]]:
    """Verify live SQL database connectivity using `SELECT 1`."""
    try:
        eng = target_engine or engine or create_db_engine()
        with eng.connect() as conn:
            conn.execute(text("SELECT 1"))
        return True, None
    except SQLAlchemyError as exc:
        logger.error("PostgreSQL connection check failed: %s", exc)
        return False, exc.__class__.__name__
    except Exception as exc:
        logger.error("Database configuration/connection error: %s", exc)
        return False, str(exc)
