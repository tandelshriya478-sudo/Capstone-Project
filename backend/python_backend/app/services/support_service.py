from __future__ import annotations

from typing import List

from app.database.repository import BaseRepository, utcnow
from app.models.schemas import (
    ApprovalStatus,
    SupportIssueCreate,
    SupportIssueOut,
    SupportIssueStatus,
    SupportIssueUpdate,
    UserOut,
    UserRole,
    VoiceMessageCreate,
    VoiceMessageOut,
)
from app.services.notification_service import NotificationService
from app.utils.exceptions import BadRequestError, ForbiddenError, NotFoundError
from app.utils.ids import generate_id


class SupportService:
    """Service layer for Help & Support tickets and Society Voice Messages."""

    def __init__(
        self,
        repo: BaseRepository,
        notifications: NotificationService,
        *,
        max_audio_mb: int = 5,
    ) -> None:
        self.repo = repo
        self.notifications = notifications
        self.max_audio_bytes = max_audio_mb * 1024 * 1024

    def list_issues(self, actor: UserOut) -> List[SupportIssueOut]:
        docs = self.repo.list_by_society("support_issues", actor.societyId)
        if actor.role != UserRole.COMMITTEE:
            docs = [d for d in docs if d.get("userId") == actor.id]
        issues = [SupportIssueOut(**d) for d in docs]
        issues.sort(key=lambda item: item.createdAt, reverse=True)
        return issues

    def create_issue(
        self, actor: UserOut, payload: SupportIssueCreate
    ) -> SupportIssueOut:
        iid = generate_id("sup")
        now = utcnow()
        doc = {
            "id": iid,
            "societyId": actor.societyId,
            "userId": actor.id,
            "userName": actor.name,
            "flatNumber": actor.flatNumber,
            "category": payload.category.strip(),
            "subject": payload.subject.strip(),
            "description": payload.description.strip(),
            "priority": payload.priority.value,
            "status": SupportIssueStatus.OPEN.value,
            "resolutionNote": None,
            "resolvedById": None,
            "createdAt": now,
            "updatedAt": now,
            "resolvedAt": None,
        }
        saved = self.repo.set_doc("support_issues", iid, doc)

        for member in self.repo.list_by_society("users", actor.societyId):
            if (
                member.get("role") == UserRole.COMMITTEE.value
                and member.get("approvalStatus") == ApprovalStatus.APPROVED.value
            ):
                self.notifications.notify(
                    society_id=actor.societyId,
                    notif_type="support",
                    title=f"Support Issue: {saved['subject']}",
                    body=f"{actor.name} ({actor.flatNumber}): {saved['description'][:140]}",
                    target_user_id=member["id"],
                    reference_id=iid,
                )

        return SupportIssueOut(**saved)

    def update_issue(
        self, actor: UserOut, issue_id: str, payload: SupportIssueUpdate
    ) -> SupportIssueOut:
        if actor.role != UserRole.COMMITTEE:
            raise ForbiddenError("Only committee members can update support issues.")
        existing = self.repo.get_doc("support_issues", issue_id)
        if existing is None:
            raise NotFoundError("Support issue not found.")
        if existing.get("societyId") != actor.societyId:
            raise ForbiddenError("Cross-society access denied.")

        now = utcnow()
        resolved_at = (
            now
            if payload.status in (SupportIssueStatus.RESOLVED, SupportIssueStatus.CLOSED)
            else None
        )
        updates = {
            "status": payload.status.value,
            "resolutionNote": (
                payload.resolutionNote.strip()
                if payload.resolutionNote is not None
                else existing.get("resolutionNote")
            ),
            "resolvedById": actor.id if resolved_at is not None else existing.get("resolvedById"),
            "updatedAt": now,
            "resolvedAt": resolved_at,
        }
        updated = self.repo.update_doc("support_issues", issue_id, updates)
        assert updated is not None

        self.notifications.notify(
            society_id=actor.societyId,
            notif_type="support",
            title=f"Support Update: {updated['subject']}",
            body=f"Status changed to {payload.status.value}.",
            target_user_id=updated["userId"],
            reference_id=issue_id,
        )
        return SupportIssueOut(**updated)

    def list_voice_messages(
        self, actor: UserOut, room_id: str | None = None
    ) -> List[VoiceMessageOut]:
        docs = self.repo.list_by_society("voice_messages", actor.societyId)
        filtered = []
        for doc in docs:
            if room_id and doc.get("roomId", "general") != room_id:
                continue
            scope = doc.get("recipientScope", "society")
            if (
                scope in ("committee", "support")
                and actor.role != UserRole.COMMITTEE
                and doc.get("senderId") != actor.id
            ):
                continue
            filtered.append(VoiceMessageOut(**doc))
        filtered.sort(key=lambda item: item.createdAt, reverse=True)
        return filtered

    def create_voice_message(
        self, actor: UserOut, payload: VoiceMessageCreate
    ) -> VoiceMessageOut:
        transcript = payload.transcript.strip()
        audio_b64 = payload.audioBase64.strip() if payload.audioBase64 else None
        audio_url = payload.audioUrl.strip() if payload.audioUrl else None
        if not transcript and not audio_b64 and not audio_url:
            raise BadRequestError(
                "Provide a transcript/voice summary or audio payload for the voice message."
            )
        if audio_b64 and len(audio_b64.encode("utf-8")) > self.max_audio_bytes:
            raise BadRequestError(
                "Voice audio payload exceeds maximum allowed size.",
                code="VOICE_PAYLOAD_TOO_LARGE",
            )

        vid = generate_id("vmsg")
        now = utcnow()
        doc = {
            "id": vid,
            "societyId": actor.societyId,
            "senderId": actor.id,
            "senderName": actor.name,
            "senderRole": actor.role.value,
            "flatNumber": actor.flatNumber,
            "roomId": payload.roomId.strip(),
            "recipientScope": payload.recipientScope.strip(),
            "title": payload.title.strip(),
            "transcript": transcript,
            "audioBase64": audio_b64,
            "audioUrl": audio_url,
            "mimeType": payload.mimeType.strip(),
            "durationSeconds": payload.durationSeconds,
            "createdAt": now,
        }
        saved = self.repo.set_doc("voice_messages", vid, doc)
        return VoiceMessageOut(**saved)

    def delete_voice_message(self, actor: UserOut, message_id: str) -> None:
        doc = self.repo.get_doc("voice_messages", message_id)
        if doc is None:
            raise NotFoundError("Voice message not found.")
        if doc.get("societyId") != actor.societyId:
            raise ForbiddenError("Cross-society access denied.")
        if actor.role != UserRole.COMMITTEE and doc.get("senderId") != actor.id:
            raise ForbiddenError("You can only delete your own voice messages.")
        self.repo.delete_doc("voice_messages", message_id)
