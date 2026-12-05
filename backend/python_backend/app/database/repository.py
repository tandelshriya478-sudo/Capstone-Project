from __future__ import annotations

import json
import threading
from copy import deepcopy
from datetime import datetime, timezone
from pathlib import Path
from typing import Any, Dict, List, Optional

from app.database.firebase_client import FirebaseService


def utcnow() -> datetime:
    return datetime.now(timezone.utc)


def _serialize_value(value: Any) -> Any:
    if isinstance(value, datetime):
        return value.isoformat()
    if isinstance(value, list):
        return [_serialize_value(v) for v in value]
    if isinstance(value, dict):
        return {k: _serialize_value(v) for k, v in value.items()}
    return value


def _serialize_doc(doc: Dict[str, Any]) -> Dict[str, Any]:
    return {k: _serialize_value(v) for k, v in doc.items()}


class BaseRepository:
    """Multi-society repository contract backed by Firestore or in-memory test storage."""

    def get_doc(self, collection: str, doc_id: str) -> Optional[Dict[str, Any]]:
        raise NotImplementedError

    def set_doc(self, collection: str, doc_id: str, data: Dict[str, Any]) -> Dict[str, Any]:
        raise NotImplementedError

    def update_doc(
        self, collection: str, doc_id: str, updates: Dict[str, Any]
    ) -> Optional[Dict[str, Any]]:
        raise NotImplementedError

    def delete_doc(self, collection: str, doc_id: str) -> bool:
        raise NotImplementedError

    def list_by_society(
        self, collection: str, society_id: str
    ) -> List[Dict[str, Any]]:
        raise NotImplementedError

    def list_all(self, collection: str) -> List[Dict[str, Any]]:
        raise NotImplementedError

    def find_user_by_email(self, email: str) -> Optional[Dict[str, Any]]:
        raise NotImplementedError

    def find_user_by_phone(self, normalized_phone: str) -> Optional[Dict[str, Any]]:
        raise NotImplementedError


class FirestoreRepository(BaseRepository):
    """Cloud Firestore implementation using Firebase Admin SDK."""

    def __init__(self, firebase: FirebaseService) -> None:
        if firebase.db is None:
            raise RuntimeError("Firestore client is not available.")
        self.db = firebase.db

    def get_doc(self, collection: str, doc_id: str) -> Optional[Dict[str, Any]]:
        snap = self.db.collection(collection).document(doc_id).get()
        if not snap.exists:
            return None
        data = snap.to_dict() or {}
        data.setdefault("id", snap.id)
        return data

    def set_doc(self, collection: str, doc_id: str, data: Dict[str, Any]) -> Dict[str, Any]:
        payload = _serialize_doc(data)
        self.db.collection(collection).document(doc_id).set(payload)
        return deepcopy(data)

    def update_doc(
        self, collection: str, doc_id: str, updates: Dict[str, Any]
    ) -> Optional[Dict[str, Any]]:
        ref = self.db.collection(collection).document(doc_id)
        if not ref.get().exists:
            return None
        ref.update(_serialize_doc(updates))
        return self.get_doc(collection, doc_id)

    def delete_doc(self, collection: str, doc_id: str) -> bool:
        ref = self.db.collection(collection).document(doc_id)
        if not ref.get().exists:
            return False
        ref.delete()
        return True

    def list_by_society(
        self, collection: str, society_id: str
    ) -> List[Dict[str, Any]]:
        docs = self.db.collection(collection).where("societyId", "==", society_id).stream()
        results = []
        for snap in docs:
            item = snap.to_dict() or {}
            item.setdefault("id", snap.id)
            results.append(item)
        return results

    def list_all(self, collection: str) -> List[Dict[str, Any]]:
        results = []
        for snap in self.db.collection(collection).stream():
            item = snap.to_dict() or {}
            item.setdefault("id", snap.id)
            results.append(item)
        return results

    def find_user_by_email(self, email: str) -> Optional[Dict[str, Any]]:
        snaps = self.db.collection("users").where("email", "==", email).limit(1).stream()
        for snap in snaps:
            item = snap.to_dict() or {}
            item.setdefault("id", snap.id)
            return item
        return None

    def find_user_by_phone(self, normalized_phone: str) -> Optional[Dict[str, Any]]:
        snaps = (
            self.db.collection("users")
            .where("normalizedPhone", "==", normalized_phone)
            .limit(1)
            .stream()
        )
        for snap in snaps:
            item = snap.to_dict() or {}
            item.setdefault("id", snap.id)
            return item
        return None


class InMemoryRepository(BaseRepository):
    """Isolated multi-society store for local development & automated tests."""

    def __init__(self) -> None:
        self._store: Dict[str, Dict[str, Dict[str, Any]]] = {}

    def _col(self, name: str) -> Dict[str, Dict[str, Any]]:
        return self._store.setdefault(name, {})

    def get_doc(self, collection: str, doc_id: str) -> Optional[Dict[str, Any]]:
        doc = self._col(collection).get(doc_id)
        return deepcopy(doc) if doc is not None else None

    def set_doc(self, collection: str, doc_id: str, data: Dict[str, Any]) -> Dict[str, Any]:
        stored = deepcopy(data)
        stored.setdefault("id", doc_id)
        self._col(collection)[doc_id] = stored
        return deepcopy(stored)

    def update_doc(
        self, collection: str, doc_id: str, updates: Dict[str, Any]
    ) -> Optional[Dict[str, Any]]:
        col = self._col(collection)
        if doc_id not in col:
            return None
        col[doc_id].update(deepcopy(updates))
        return deepcopy(col[doc_id])

    def delete_doc(self, collection: str, doc_id: str) -> bool:
        col = self._col(collection)
        if doc_id not in col:
            return False
        del col[doc_id]
        return True

    def list_by_society(
        self, collection: str, society_id: str
    ) -> List[Dict[str, Any]]:
        return [
            deepcopy(doc)
            for doc in self._col(collection).values()
            if doc.get("societyId") == society_id
        ]

    def list_all(self, collection: str) -> List[Dict[str, Any]]:
        return [deepcopy(doc) for doc in self._col(collection).values()]

    def find_user_by_email(self, email: str) -> Optional[Dict[str, Any]]:
        for doc in self._col("users").values():
            if doc.get("email") == email:
                return deepcopy(doc)
        return None

    def find_user_by_phone(self, normalized_phone: str) -> Optional[Dict[str, Any]]:
        for doc in self._col("users").values():
            if doc.get("normalizedPhone") == normalized_phone:
                return deepcopy(doc)
        return None


class LocalJsonRepository(InMemoryRepository):
    """Persistent JSON-backed multi-society store for local development without Firebase."""

    def __init__(self, file_path: str | Path) -> None:
        super().__init__()
        self._path = Path(file_path)
        self._lock = threading.Lock()
        self._last_mtime_ns: int = -1
        self._load()

    def _load(self) -> None:
        if not self._path.is_file():
            self._last_mtime_ns = -1
            return
        try:
            mtime = self._path.stat().st_mtime_ns
            if mtime == self._last_mtime_ns:
                return
            raw = json.loads(self._path.read_text(encoding="utf-8"))
            if isinstance(raw, dict):
                self._store = raw
                self._last_mtime_ns = mtime
        except Exception:
            pass

    def _sync(self) -> None:
        with self._lock:
            self._load()

    def _save(self) -> None:
        self._path.parent.mkdir(parents=True, exist_ok=True)
        serialized = {
            col: {k: _serialize_doc(v) for k, v in docs.items()}
            for col, docs in self._store.items()
        }
        self._path.write_text(json.dumps(serialized, indent=2), encoding="utf-8")
        self._last_mtime_ns = self._path.stat().st_mtime_ns

    def get_doc(self, collection: str, doc_id: str) -> Optional[Dict[str, Any]]:
        self._sync()
        return super().get_doc(collection, doc_id)

    def list_by_society(
        self, collection: str, society_id: str
    ) -> List[Dict[str, Any]]:
        self._sync()
        return super().list_by_society(collection, society_id)

    def list_all(self, collection: str) -> List[Dict[str, Any]]:
        self._sync()
        return super().list_all(collection)

    def find_user_by_email(self, email: str) -> Optional[Dict[str, Any]]:
        self._sync()
        return super().find_user_by_email(email)

    def find_user_by_phone(self, normalized_phone: str) -> Optional[Dict[str, Any]]:
        self._sync()
        return super().find_user_by_phone(normalized_phone)

    def set_doc(self, collection: str, doc_id: str, data: Dict[str, Any]) -> Dict[str, Any]:
        with self._lock:
            self._load()
            res = super().set_doc(collection, doc_id, _serialize_doc(data))
            self._save()
            return res

    def update_doc(
        self, collection: str, doc_id: str, updates: Dict[str, Any]
    ) -> Optional[Dict[str, Any]]:
        with self._lock:
            self._load()
            res = super().update_doc(collection, doc_id, _serialize_doc(updates))
            if res is not None:
                self._save()
            return res

    def delete_doc(self, collection: str, doc_id: str) -> bool:
        with self._lock:
            self._load()
            deleted = super().delete_doc(collection, doc_id)
            if deleted:
                self._save()
            return deleted


def build_repository(firebase: FirebaseService) -> BaseRepository:
    if firebase.enabled and firebase.db is not None:
        return FirestoreRepository(firebase)
    mode = firebase.settings.firebase_backend_mode.strip().lower()
    if mode == "memory":
        return InMemoryRepository()
    return LocalJsonRepository(firebase.settings.local_db_path)
