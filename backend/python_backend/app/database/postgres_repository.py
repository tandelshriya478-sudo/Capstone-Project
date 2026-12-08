from __future__ import annotations

import logging
from contextlib import contextmanager
from typing import Any, Callable, Dict, Iterator, List, Optional, Tuple

from sqlalchemy import func, select
from sqlalchemy.engine import Engine
from sqlalchemy.exc import SQLAlchemyError
from sqlalchemy.orm import Session, sessionmaker

from app.database.database import check_db_connection, create_session_factory
from app.database.repository import BaseRepository
from app.models.db_models import (
    ApprovalRequestRecord,
    COLLECTION_MODEL_MAP,
    DocumentTableMixin,
    UserRecord,
)

logger = logging.getLogger("societyai.postgres_repo")


class PostgresRepository(BaseRepository):
    """PostgreSQL-backed repository implementing BaseRepository via SQLAlchemy ORM."""

    def __init__(self, engine: Engine) -> None:
        self.engine = engine
        self._session_factory: sessionmaker[Session] = create_session_factory(engine)

    @staticmethod
    def _model_for(collection: str) -> type[DocumentTableMixin]:
        model = COLLECTION_MODEL_MAP.get(collection)
        if model is None:
            raise ValueError(f"Unsupported PostgreSQL collection: {collection}")
        return model

    @contextmanager
    def _session(self) -> Iterator[Session]:
        session = self._session_factory()
        try:
            yield session
            session.commit()
        except SQLAlchemyError as exc:
            session.rollback()
            logger.error("PostgreSQL repository error: %s", exc)
            raise
        except Exception:
            session.rollback()
            raise
        finally:
            session.close()

    def ping(self) -> Tuple[bool, Optional[str]]:
        return check_db_connection(self.engine)

    def get_doc(self, collection: str, doc_id: str) -> Optional[Dict[str, Any]]:
        model_cls = self._model_for(collection)
        with self._session() as session:
            row = session.get(model_cls, doc_id)
            return row.to_doc() if row is not None else None

    def set_doc(
        self, collection: str, doc_id: str, data: Dict[str, Any]
    ) -> Dict[str, Any]:
        model_cls = self._model_for(collection)
        payload = {**data, "id": doc_id}
        with self._session() as session:
            existing = session.get(model_cls, doc_id)
            if existing is not None:
                existing.apply_updates(payload)
                session.flush()
                return existing.to_doc()
            row = model_cls.from_doc(payload)
            session.add(row)
            session.flush()
            return row.to_doc()

    def update_doc(
        self, collection: str, doc_id: str, updates: Dict[str, Any]
    ) -> Optional[Dict[str, Any]]:
        model_cls = self._model_for(collection)
        with self._session() as session:
            row = session.get(model_cls, doc_id)
            if row is None:
                return None
            row.apply_updates(updates)
            session.flush()
            return row.to_doc()

    def delete_doc(self, collection: str, doc_id: str) -> bool:
        model_cls = self._model_for(collection)
        with self._session() as session:
            row = session.get(model_cls, doc_id)
            if row is None:
                return False
            session.delete(row)
            session.flush()
            return True

    def list_by_society(
        self, collection: str, society_id: str
    ) -> List[Dict[str, Any]]:
        model_cls = self._model_for(collection)
        with self._session() as session:
            if hasattr(model_cls, "society_id"):
                stmt = select(model_cls).where(model_cls.society_id == society_id)  # type: ignore[attr-defined]
                rows = session.scalars(stmt).all()
                return [row.to_doc() for row in rows]
            rows = session.scalars(select(model_cls)).all()
            return [
                row.to_doc()
                for row in rows
                if row.to_doc().get("societyId") == society_id
            ]

    def list_all(self, collection: str) -> List[Dict[str, Any]]:
        model_cls = self._model_for(collection)
        with self._session() as session:
            rows = session.scalars(select(model_cls)).all()
            return [row.to_doc() for row in rows]

    def find_user_by_email(self, email: str) -> Optional[Dict[str, Any]]:
        target = email.strip().lower()
        if not target:
            return None
        with self._session() as session:
            stmt = select(UserRecord).where(func.lower(UserRecord.email) == target)
            row = session.scalars(stmt).first()
            return row.to_doc() if row is not None else None

    def find_user_by_phone(self, normalized_phone: str) -> Optional[Dict[str, Any]]:
        target = "".join(ch for ch in normalized_phone if ch.isdigit())
        if not target:
            return None
        with self._session() as session:
            stmt = select(UserRecord).where(UserRecord.normalized_phone == target)
            row = session.scalars(stmt).first()
            if row is not None:
                return row.to_doc()
            for candidate in session.scalars(select(UserRecord)).all():
                doc = candidate.to_doc()
                stored = "".join(
                    ch for ch in str(doc.get("phone", "")) if ch.isdigit()
                )
                if stored == target:
                    return doc
            return None

    def find_user_by_resident_code(self, resident_code: str) -> Optional[Dict[str, Any]]:
        target = resident_code.strip().upper()
        if not target:
            return None
        with self._session() as session:
            stmt = select(UserRecord).where(
                func.upper(UserRecord.resident_code) == target
            )
            row = session.scalars(stmt).first()
            return row.to_doc() if row is not None else None

    def review_user_atomic(
        self,
        user_id: str,
        request_id: str,
        processor: Callable[
            [Optional[Dict[str, Any]], Optional[Dict[str, Any]]],
            Tuple[Dict[str, Any], Optional[Dict[str, Any]]],
        ],
    ) -> Dict[str, Any]:
        use_lock = self.engine.dialect.name == "postgresql"
        with self._session() as session:
            user_stmt = select(UserRecord).where(UserRecord.id == user_id)
            req_stmt = select(ApprovalRequestRecord).where(
                ApprovalRequestRecord.id == request_id
            )
            if use_lock:
                user_stmt = user_stmt.with_for_update()
                req_stmt = req_stmt.with_for_update()

            user_row = session.scalars(user_stmt).first()
            req_row = session.scalars(req_stmt).first()

            new_user_doc, new_req_doc = processor(
                user_row.to_doc() if user_row is not None else None,
                req_row.to_doc() if req_row is not None else None,
            )

            if user_row is not None:
                user_row.apply_updates({**new_user_doc, "id": user_id})
            else:
                user_row = UserRecord.from_doc({**new_user_doc, "id": user_id})
                session.add(user_row)

            if new_req_doc is not None:
                if req_row is not None:
                    req_row.apply_updates({**new_req_doc, "id": request_id})
                else:
                    req_row = ApprovalRequestRecord.from_doc(
                        {**new_req_doc, "id": request_id}
                    )
                    session.add(req_row)

            session.flush()
            return user_row.to_doc()

    def create_approval_request_atomic(
        self,
        request_id: str,
        builder: Callable[[Optional[Dict[str, Any]]], Tuple[Dict[str, Any], bool]],
    ) -> Tuple[Dict[str, Any], bool]:
        use_lock = self.engine.dialect.name == "postgresql"
        with self._session() as session:
            stmt = select(ApprovalRequestRecord).where(
                ApprovalRequestRecord.id == request_id
            )
            if use_lock:
                stmt = stmt.with_for_update()
            req_row = session.scalars(stmt).first()
            new_doc, created = builder(req_row.to_doc() if req_row is not None else None)
            if req_row is not None:
                req_row.apply_updates({**new_doc, "id": request_id})
            else:
                req_row = ApprovalRequestRecord.from_doc({**new_doc, "id": request_id})
                session.add(req_row)
            session.flush()
            return req_row.to_doc(), created
