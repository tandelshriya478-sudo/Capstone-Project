from __future__ import annotations

from typing import List, Optional

from app.database.firebase_client import FirebaseService
from app.database.repository import BaseRepository, utcnow
from app.models.schemas import (
    ComplaintCategory,
    ComplaintCreate,
    ComplaintOut,
    ComplaintPriority,
    ComplaintStatus,
    ComplaintUpdate,
    UserOut,
)
from app.services.notification_service import NotificationService
from app.utils.exceptions import BadRequestError, ForbiddenError, NotFoundError
from app.utils.ids import generate_id


class ComplaintService:
    """Complaint registration, attachments, status tracking & ML feedback storage."""

    def __init__(
        self,
        repo: BaseRepository,
        firebase: FirebaseService,
        notifications: NotificationService,
        classifier=None,
        priority_predictor=None,
    ) -> None:
        self.repo = repo
        self.firebase = firebase
        self.notifications = notifications
        self.classifier = classifier
        self.priority_predictor = priority_predictor

    def list_complaints(
        self,
        actor: UserOut,
        *,
        status: Optional[ComplaintStatus] = None,
        priority: Optional[ComplaintPriority] = None,
        category: Optional[ComplaintCategory] = None,
        flat_number: Optional[str] = None,
    ) -> List[ComplaintOut]:
        items = self.repo.list_by_society("complaints", actor.societyId)
        filtered = []
        for raw in items:
            if status and raw.get("status") != status.value:
                continue
            if priority and raw.get("priority") != priority.value:
                continue
            if category and raw.get("category") != category.value:
                continue
            if flat_number and raw.get("flatNumber", "").upper() != flat_number.strip().upper():
                continue
            filtered.append(ComplaintOut(**raw))
        filtered.sort(key=lambda c: c.createdAt, reverse=True)
        return filtered

    def create_complaint(self, actor: UserOut, payload: ComplaintCreate) -> ComplaintOut:
        existing = self.repo.list_by_society("complaints", actor.societyId)
        seq = 1001 + len(existing)
        cid = f"CMP-{seq}"
        while self.repo.get_doc("complaints", cid) is not None:
            cid = generate_id("CMP").upper()

        pred_category: Optional[ComplaintCategory] = None
        pred_conf: Optional[float] = None
        pred_priority: Optional[ComplaintPriority] = None

        if self.classifier is not None and payload.useAiSuggestion:
            pred = self.classifier.predict(payload.title, payload.description)
            pred_category = ComplaintCategory(pred["category"])
            pred_conf = float(pred["confidence"])

        if self.priority_predictor is not None and payload.useAiSuggestion:
            cat_for_prio = (payload.category or pred_category or ComplaintCategory.OTHER).value
            prio_pred = self.priority_predictor.predict(
                payload.title, payload.description, cat_for_prio
            )
            pred_priority = ComplaintPriority(prio_pred["priority"])

        resolved_category = payload.category or pred_category or ComplaintCategory.OTHER
        resolved_priority = payload.priority or pred_priority or ComplaintPriority.MEDIUM
        now = utcnow()
        doc = {
            "id": cid,
            "societyId": actor.societyId,
            "title": payload.title.strip(),
            "description": payload.description.strip(),
            "category": resolved_category.value,
            "predictedCategory": pred_category.value if pred_category else None,
            "predictionConfidence": pred_conf,
            "committeeCorrectedCategory": None,
            "priority": resolved_priority.value,
            "predictedPriority": pred_priority.value if pred_priority else None,
            "status": ComplaintStatus.PENDING.value,
            "flatNumber": actor.flatNumber,
            "residentName": actor.name,
            "createdByUserId": actor.id,
            "attachmentUrls": list(payload.attachmentUrls),
            "assignedTo": None,
            "committeeRemark": None,
            "statusHistory": [
                {
                    "status": ComplaintStatus.PENDING.value,
                    "changedBy": actor.id,
                    "remark": "Complaint registered",
                    "changedAt": now.isoformat(),
                }
            ],
            "createdAt": now,
            "updatedAt": now,
        }
        self.repo.set_doc("complaints", cid, doc)
        return ComplaintOut(**doc)

    def add_attachment(
        self,
        actor: UserOut,
        complaint_id: str,
        *,
        filename: str,
        content: bytes,
        content_type: str,
        max_bytes: int,
    ) -> ComplaintOut:
        doc = self.repo.get_doc("complaints", complaint_id)
        if doc is None:
            raise NotFoundError("Complaint not found.")
        if doc["societyId"] != actor.societyId:
            raise ForbiddenError("Cross-society access denied.")
        if not content_type.startswith("image/"):
            raise BadRequestError("Only image attachments (JPEG/PNG/WEBP) are allowed.")
        if len(content) > max_bytes:
            raise BadRequestError(f"Attachment exceeds {max_bytes // (1024 * 1024)} MB limit.")

        safe_name = filename.replace("/", "_").replace("\\", "_") or "attachment.jpg"
        blob_path = f"complaint_attachments/{actor.societyId}/{complaint_id}/{safe_name}"
        url = self.firebase.upload_bytes(blob_path, content, content_type)
        urls = list(doc.get("attachmentUrls") or [])
        urls.append(url)
        updated = self.repo.update_doc(
            "complaints",
            complaint_id,
            {"attachmentUrls": urls, "updatedAt": utcnow()},
        )
        return ComplaintOut(**updated)

    def update_complaint(
        self, actor: UserOut, complaint_id: str, payload: ComplaintUpdate
    ) -> ComplaintOut:
        doc = self.repo.get_doc("complaints", complaint_id)
        if doc is None:
            raise NotFoundError("Complaint not found.")
        if doc["societyId"] != actor.societyId:
            raise ForbiddenError("Cross-society access denied.")

        now = utcnow()
        updates: dict = {"updatedAt": now}
        history = list(doc.get("statusHistory") or [])

        if payload.status is not None and payload.status.value != doc.get("status"):
            updates["status"] = payload.status.value
            history.append(
                {
                    "status": payload.status.value,
                    "changedBy": actor.id,
                    "remark": payload.committeeRemark or f"Marked {payload.status.label if hasattr(payload.status, 'label') else payload.status.value}",
                    "changedAt": now.isoformat(),
                }
            )
            updates["statusHistory"] = history

        if payload.priority is not None:
            updates["priority"] = payload.priority.value

        if payload.category is not None:
            updates["category"] = payload.category.value
            if doc.get("predictedCategory") and payload.category.value != doc.get("predictedCategory"):
                updates["committeeCorrectedCategory"] = payload.category.value
                self.record_feedback(
                    society_id=actor.societyId,
                    complaint_id=complaint_id,
                    text=f"{doc.get('title', '')} {doc.get('description', '')}".strip(),
                    predicted_category=doc.get("predictedCategory"),
                    corrected_category=payload.category.value,
                    corrected_priority=payload.priority.value if payload.priority else None,
                    reviewer_id=actor.id,
                )

        if payload.assignedTo is not None:
            updates["assignedTo"] = payload.assignedTo.strip() or None
        if payload.committeeRemark is not None:
            updates["committeeRemark"] = payload.committeeRemark.strip() or None

        updated = self.repo.update_doc("complaints", complaint_id, updates)

        if payload.status is not None:
            self.notifications.notify(
                society_id=actor.societyId,
                notif_type="complaint",
                title=f"Complaint {complaint_id} Updated",
                body=f"Status changed to {payload.status.value}.",
                target_user_id=doc.get("createdByUserId"),
                target_flat_number=doc.get("flatNumber"),
                reference_id=complaint_id,
            )

        return ComplaintOut(**updated)

    def record_feedback(
        self,
        *,
        society_id: str,
        complaint_id: str,
        text: str,
        predicted_category: Optional[str],
        corrected_category: str,
        corrected_priority: Optional[str],
        reviewer_id: str,
    ) -> dict:
        fid = generate_id("fb")
        fb = {
            "id": fid,
            "societyId": society_id,
            "complaintId": complaint_id,
            "text": text,
            "predictedCategory": predicted_category,
            "correctedCategory": corrected_category,
            "correctedPriority": corrected_priority,
            "reviewerId": reviewer_id,
            "createdAt": utcnow(),
        }
        return self.repo.set_doc("ml_feedback", fid, fb)

    def delete_complaint(self, actor: UserOut, complaint_id: str) -> None:
        doc = self.repo.get_doc("complaints", complaint_id)
        if doc is None:
            raise NotFoundError("Complaint not found.")
        if doc["societyId"] != actor.societyId:
            raise ForbiddenError("Cross-society access denied.")
        self.repo.delete_doc("complaints", complaint_id)
