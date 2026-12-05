from __future__ import annotations

import json
import logging
import os
import uuid
from pathlib import Path
from typing import Any, Callable, Dict, List, Optional

import firebase_admin
from firebase_admin import auth as fb_auth
from firebase_admin import credentials, firestore, messaging, storage

from app.config import Settings

logger = logging.getLogger("societyai.firebase")


class FirebaseService:
    """Wrapper around Firebase Admin SDK (Auth, Firestore, Storage, FCM)."""

    def __init__(self, settings: Settings) -> None:
        self.settings = settings
        self.app: Optional[firebase_admin.App] = None
        self.db = None
        self.bucket = None
        self.enabled: bool = False
        self._test_token_verifier: Optional[Callable[[str], Dict[str, Any]]] = None
        self._initialize()

    def _has_emulator_or_creds(self) -> bool:
        if self.settings.firebase_service_account_json:
            return True
        if self.settings.firebase_service_account_path and Path(
            self.settings.firebase_service_account_path
        ).is_file():
            return True
        if os.getenv("GOOGLE_APPLICATION_CREDENTIALS") and Path(
            os.environ["GOOGLE_APPLICATION_CREDENTIALS"]
        ).is_file():
            return True
        if os.getenv("FIRESTORE_EMULATOR_HOST") or os.getenv("FIREBASE_AUTH_EMULATOR_HOST"):
            return True
        return False

    def _initialize(self) -> None:
        mode = self.settings.firebase_backend_mode.strip().lower()
        if mode == "memory":
            if self.settings.is_production:
                raise RuntimeError(
                    "FIREBASE_BACKEND_MODE=memory is forbidden in production."
                )
            logger.info("FirebaseService initialized in isolated in-memory dev/test mode.")
            return

        has_creds = self._has_emulator_or_creds()
        if mode == "firebase" and not has_creds:
            raise RuntimeError(
                "FIREBASE_BACKEND_MODE=firebase requires Firebase credentials or emulator env vars."
            )
        if not has_creds:
            if self.settings.is_production:
                raise RuntimeError("Firebase credentials are required in production.")
            logger.warning(
                "No Firebase credentials/emulator configured; falling back to local memory mode for development."
            )
            return

        options: Dict[str, Any] = {}
        if self.settings.firebase_storage_bucket:
            options["storageBucket"] = self.settings.firebase_storage_bucket
        if self.settings.firebase_project_id:
            options["projectId"] = self.settings.firebase_project_id

        try:
            self.app = firebase_admin.get_app()
        except ValueError:
            cred = None
            if self.settings.firebase_service_account_json:
                cred = credentials.Certificate(
                    json.loads(self.settings.firebase_service_account_json)
                )
            elif self.settings.firebase_service_account_path:
                cred = credentials.Certificate(self.settings.firebase_service_account_path)
            elif os.getenv("GOOGLE_APPLICATION_CREDENTIALS"):
                cred = credentials.ApplicationDefault()

            self.app = firebase_admin.initialize_app(credential=cred, options=options or None)

        self.db = firestore.client(app=self.app)
        if self.settings.firebase_storage_bucket:
            self.bucket = storage.bucket(app=self.app)
        self.enabled = True
        logger.info("Firebase Admin SDK initialized (project=%s).", self.app.project_id)

    def set_test_token_verifier(
        self, verifier: Optional[Callable[[str], Dict[str, Any]]]
    ) -> None:
        """Used only in automated tests to verify signed test tokens cleanly."""
        self._test_token_verifier = verifier

    def verify_id_token(self, id_token: str) -> Dict[str, Any]:
        if self._test_token_verifier is not None:
            return self._test_token_verifier(id_token)
        if not self.enabled:
            raise ValueError("Firebase Auth is not initialized in this environment.")
        return fb_auth.verify_id_token(id_token, app=self.app, check_revoked=True)

    def create_auth_user(
        self,
        *,
        email: str,
        password: str,
        display_name: str,
        phone_number: Optional[str] = None,
        uid: Optional[str] = None,
    ) -> str:
        if not self.enabled:
            return uid or f"uid_{uuid.uuid4().hex[:12]}"

        kwargs: Dict[str, Any] = {
            "email": email,
            "password": password,
            "display_name": display_name,
        }
        if uid:
            kwargs["uid"] = uid
        # Firebase requires E.164 phone format if passed to Auth
        if phone_number and phone_number.startswith("+"):
            kwargs["phone_number"] = phone_number
        user_record = fb_auth.create_user(app=self.app, **kwargs)
        return user_record.uid

    def set_custom_claims(self, uid: str, claims: Dict[str, Any]) -> None:
        if not self.enabled:
            return
        fb_auth.set_custom_user_claims(uid, claims, app=self.app)

    def revoke_refresh_tokens(self, uid: str) -> None:
        if not self.enabled:
            return
        fb_auth.revoke_refresh_tokens(uid, app=self.app)

    def upload_bytes(self, blob_path: str, content: bytes, content_type: str) -> str:
        if not self.enabled or self.bucket is None:
            return f"firebase-storage://{blob_path}"
        blob = self.bucket.blob(blob_path)
        blob.upload_from_string(content, content_type=content_type)
        return blob.public_url

    def send_fcm_multicast(
        self,
        tokens: List[str],
        title: str,
        body: str,
        data: Optional[Dict[str, str]] = None,
    ) -> int:
        clean_tokens = [t for t in tokens if t]
        if not clean_tokens or not self.enabled:
            return 0
        message = messaging.MulticastMessage(
            notification=messaging.Notification(title=title, body=body),
            data=data or {},
            tokens=clean_tokens[:500],
        )
        response = messaging.send_each_for_multicast(message, app=self.app)
        return response.success_count
