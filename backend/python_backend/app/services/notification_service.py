from __future__ import annotations

from typing import List, Optional

from app.database.firebase_client import FirebaseService
from app.database.repository import BaseRepository, utcnow
from app.models.schemas import NotificationOut
from app.utils.ids import generate_id


class NotificationService:
    """Persists society/user-scoped notifications and sends optional FCM pushes."""

    def __init__(self, repo: BaseRepository, firebase: FirebaseService) -> None:
        self.repo = repo
        self.firebase = firebase

    def notify(
        self,
        *,
        society_id: str,
        notif_type: str,
        title: str,
        body: str,
        target_user_id: Optional[str] = None,
        target_flat_number: Optional[str] = None,
        reference_id: Optional[str] = None,
    ) -> NotificationOut:
        nid = generate_id("ntf")
        doc = {
            "id": nid,
            "societyId": society_id,
            "targetUserId": target_user_id,
            "targetFlatNumber": target_flat_number,
            "type": notif_type,
            "title": title,
            "body": body,
            "referenceId": reference_id,
            "isRead": False,
            "readAt": None,
            "createdAt": utcnow(),
        }
        self.repo.set_doc("notifications", nid, doc)
        self._dispatch_fcm(society_id, target_user_id, title, body, notif_type, reference_id)
        return NotificationOut(**doc)

    def _dispatch_fcm(
        self,
        society_id: str,
        target_user_id: Optional[str],
        title: str,
        body: str,
        notif_type: str,
        reference_id: Optional[str],
    ) -> None:
        if not self.firebase.enabled:
            return
        tokens: List[str] = []
        if target_user_id:
            user_doc = self.repo.get_doc("users", target_user_id)
            if user_doc:
                tokens.extend(user_doc.get("fcmTokens") or [])
        else:
            for user_doc in self.repo.list_by_society("users", society_id):
                if user_doc.get("approvalStatus") == "approved":
                    tokens.extend(user_doc.get("fcmTokens") or [])
        if tokens:
            self.firebase.send_fcm_multicast(
                tokens,
                title,
                body,
                {"type": notif_type, "societyId": society_id, "referenceId": reference_id or ""},
            )
