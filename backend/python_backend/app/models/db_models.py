from __future__ import annotations

from datetime import datetime, timezone
from enum import Enum
from typing import Any, ClassVar, Dict, Optional, Type

from sqlalchemy import Boolean, DateTime, Float, ForeignKey, Integer, JSON, String, Text
from sqlalchemy.orm import Mapped, mapped_column

from app.database.database import Base


def _serialize_value(val: Any) -> Any:
    """Convert Python objects (Enums, datetimes, nested collections) for JSON/DB storage."""
    if isinstance(val, Enum):
        return val.value
    if isinstance(val, datetime):
        return (
            val.astimezone(timezone.utc).isoformat()
            if val.tzinfo
            else val.replace(tzinfo=timezone.utc).isoformat()
        )
    if isinstance(val, list):
        return [_serialize_value(item) for item in val]
    if isinstance(val, dict):
        return {str(k): _serialize_value(v) for k, v in val.items()}
    return val


def _coerce_for_column(val: Any) -> Any:
    if val is None:
        return None
    if isinstance(val, Enum):
        return val.value
    if isinstance(val, str):
        try:
            if len(val) >= 19 and val[4] == "-" and val[7] == "-" and ("T" in val or " " in val):
                parsed = datetime.fromisoformat(val.replace("Z", "+00:00"))
                return parsed if parsed.tzinfo else parsed.replace(tzinfo=timezone.utc)
        except ValueError:
            pass
    if isinstance(val, datetime) and val.tzinfo is None:
        return val.replace(tzinfo=timezone.utc)
    if isinstance(val, list):
        return [_serialize_value(item) for item in val]
    if isinstance(val, dict):
        return {str(k): _serialize_value(v) for k, v in val.items()}
    return val


class DocumentTableMixin:
    """Shared bi-directional camelCase dictionary mapper for SQLAlchemy ORM rows."""

    COLLECTION_NAME: ClassVar[str] = ""
    FIELD_MAP: ClassVar[Dict[str, str]] = {}
    DATETIME_ATTRS: ClassVar[frozenset[str]] = frozenset()

    extra_data: Mapped[Optional[Dict[str, Any]]] = mapped_column(JSON, nullable=True)

    @classmethod
    def from_doc(cls, doc: Dict[str, Any]) -> "DocumentTableMixin":
        kwargs: Dict[str, Any] = {}
        extra: Dict[str, Any] = {}
        for key, raw_val in doc.items():
            attr = cls.FIELD_MAP.get(key)
            if attr is not None:
                val = raw_val
                if attr in cls.DATETIME_ATTRS:
                    val = _coerce_for_column(val)
                elif isinstance(val, Enum):
                    val = val.value
                elif isinstance(val, (list, dict)):
                    val = _serialize_value(val)
                kwargs[attr] = val
            else:
                extra[key] = _serialize_value(raw_val)
        kwargs["extra_data"] = extra or None
        return cls(**kwargs)

    def apply_updates(self, updates: Dict[str, Any]) -> None:
        extra = dict(self.extra_data or {})
        for key, raw_val in updates.items():
            attr = self.FIELD_MAP.get(key)
            if attr is not None:
                val = raw_val
                if attr in self.DATETIME_ATTRS:
                    val = _coerce_for_column(val)
                elif isinstance(val, Enum):
                    val = val.value
                elif isinstance(val, (list, dict)):
                    val = _serialize_value(val)
                setattr(self, attr, val)
            else:
                extra[key] = _serialize_value(raw_val)
        self.extra_data = extra or None

    def to_doc(self) -> Dict[str, Any]:
        out: Dict[str, Any] = {}
        for api_key, attr in self.FIELD_MAP.items():
            val = getattr(self, attr)
            if isinstance(val, datetime) and val.tzinfo is None:
                val = val.replace(tzinfo=timezone.utc)
            out[api_key] = val
        if self.extra_data:
            for key, val in self.extra_data.items():
                if key not in out:
                    out[key] = val
        return out


class SocietyRecord(DocumentTableMixin, Base):
    __tablename__ = "societies"
    COLLECTION_NAME = "societies"
    DATETIME_ATTRS = frozenset({"created_at", "updated_at"})
    FIELD_MAP = {
        "id": "id",
        "name": "name",
        "address": "address",
        "regNo": "reg_no",
        "buildingCount": "building_count",
        "wings": "wings",
        "committeeInviteCode": "committee_invite_code",
        "openingBalance": "opening_balance",
        "baseFlats": "base_flats",
        "baseResidents": "base_residents",
        "buildingAdminId": "building_admin_id",
        "createdByUserId": "created_by_user_id",
        "createdAt": "created_at",
        "updatedAt": "updated_at",
    }

    id: Mapped[str] = mapped_column(String(80), primary_key=True)
    name: Mapped[str] = mapped_column(String(160), nullable=False)
    address: Mapped[Optional[str]] = mapped_column(String(300), nullable=True)
    reg_no: Mapped[Optional[str]] = mapped_column(String(100), nullable=True)
    building_count: Mapped[int] = mapped_column(Integer, nullable=False, default=1)
    wings: Mapped[Optional[list[str]]] = mapped_column(JSON, nullable=True, default=list)
    committee_invite_code: Mapped[str] = mapped_column(String(64), nullable=False)
    opening_balance: Mapped[float] = mapped_column(Float, nullable=False, default=0.0)
    base_flats: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    base_residents: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    building_admin_id: Mapped[Optional[str]] = mapped_column(String(80), nullable=True)
    created_by_user_id: Mapped[Optional[str]] = mapped_column(String(80), nullable=True)
    created_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)
    updated_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)


class UserRecord(DocumentTableMixin, Base):
    __tablename__ = "users"
    COLLECTION_NAME = "users"
    DATETIME_ATTRS = frozenset({"reviewed_at", "created_at", "updated_at"})
    FIELD_MAP = {
        "id": "id",
        "societyId": "society_id",
        "name": "name",
        "email": "email",
        "phone": "phone",
        "normalizedPhone": "normalized_phone",
        "role": "role",
        "designation": "designation",
        "approvalStatus": "approval_status",
        "residentCode": "resident_code",
        "wing": "wing",
        "flatNumber": "flat_number",
        "ownershipStatus": "ownership_status",
        "isSocietyAdmin": "is_society_admin",
        "canVerifyResidents": "can_verify_residents",
        "canManageCommittee": "can_manage_committee",
        "reviewedBy": "reviewed_by",
        "reviewedAt": "reviewed_at",
        "fcmTokens": "fcm_tokens",
        "createdAt": "created_at",
        "updatedAt": "updated_at",
    }

    id: Mapped[str] = mapped_column(String(80), primary_key=True)
    society_id: Mapped[str] = mapped_column(
        String(80), ForeignKey("societies.id", ondelete="CASCADE"), index=True, nullable=False
    )
    name: Mapped[str] = mapped_column(String(120), nullable=False)
    email: Mapped[str] = mapped_column(String(255), index=True, nullable=False)
    phone: Mapped[str] = mapped_column(String(30), nullable=False)
    normalized_phone: Mapped[Optional[str]] = mapped_column(String(30), index=True, nullable=True)
    role: Mapped[str] = mapped_column(String(40), nullable=False)
    designation: Mapped[Optional[str]] = mapped_column(String(80), nullable=True)
    approval_status: Mapped[str] = mapped_column(String(30), nullable=False, default="pending")
    resident_code: Mapped[Optional[str]] = mapped_column(String(64), index=True, nullable=True)
    wing: Mapped[str] = mapped_column(String(40), nullable=False, default="Wing A")
    flat_number: Mapped[str] = mapped_column(String(40), nullable=False, default="")
    ownership_status: Mapped[Optional[str]] = mapped_column(String(40), nullable=True)
    is_society_admin: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)
    can_verify_residents: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)
    can_manage_committee: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)
    reviewed_by: Mapped[Optional[str]] = mapped_column(String(80), nullable=True)
    reviewed_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)
    fcm_tokens: Mapped[Optional[list[str]]] = mapped_column(JSON, nullable=True, default=list)
    created_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)
    updated_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)


class UserCredentialRecord(DocumentTableMixin, Base):
    __tablename__ = "user_credentials"
    COLLECTION_NAME = "user_credentials"
    FIELD_MAP = {
        "id": "id",
        "salt": "salt",
        "passwordHash": "password_hash",
    }

    id: Mapped[str] = mapped_column(
        String(80), ForeignKey("users.id", ondelete="CASCADE"), primary_key=True
    )
    salt: Mapped[str] = mapped_column(String(128), nullable=False)
    password_hash: Mapped[str] = mapped_column(String(256), nullable=False)


class ApprovalRequestRecord(DocumentTableMixin, Base):
    __tablename__ = "approval_requests"
    COLLECTION_NAME = "approval_requests"
    DATETIME_ATTRS = frozenset({"reviewed_at", "created_at", "updated_at"})
    FIELD_MAP = {
        "id": "id",
        "societyId": "society_id",
        "requestType": "request_type",
        "userId": "user_id",
        "userName": "user_name",
        "email": "email",
        "phone": "phone",
        "wing": "wing",
        "flatNumber": "flat_number",
        "residentCode": "resident_code",
        "designation": "designation",
        "status": "status",
        "reviewedBy": "reviewed_by",
        "reviewedAt": "reviewed_at",
        "createdAt": "created_at",
        "updatedAt": "updated_at",
    }

    id: Mapped[str] = mapped_column(String(100), primary_key=True)
    society_id: Mapped[str] = mapped_column(
        String(80), ForeignKey("societies.id", ondelete="CASCADE"), index=True, nullable=False
    )
    request_type: Mapped[str] = mapped_column(String(40), nullable=False, default="resident")
    user_id: Mapped[str] = mapped_column(String(80), index=True, nullable=False)
    user_name: Mapped[str] = mapped_column(String(120), nullable=False)
    email: Mapped[str] = mapped_column(String(255), nullable=False)
    phone: Mapped[str] = mapped_column(String(30), nullable=False)
    wing: Mapped[str] = mapped_column(String(40), nullable=False)
    flat_number: Mapped[str] = mapped_column(String(40), nullable=False)
    resident_code: Mapped[Optional[str]] = mapped_column(String(64), nullable=True)
    designation: Mapped[Optional[str]] = mapped_column(String(80), nullable=True)
    status: Mapped[str] = mapped_column(String(30), nullable=False)
    reviewed_by: Mapped[Optional[str]] = mapped_column(String(80), nullable=True)
    reviewed_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)
    created_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)
    updated_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)


class BuildingFlatRecord(DocumentTableMixin, Base):
    __tablename__ = "buildings_flats"
    COLLECTION_NAME = "buildings_flats"
    FIELD_MAP = {
        "id": "id",
        "societyId": "society_id",
        "wing": "wing",
        "flatNumber": "flat_number",
        "floor": "floor",
        "bhk": "bhk",
        "areaSqFt": "area_sq_ft",
        "occupancyStatus": "occupancy_status",
        "residentUserIds": "resident_user_ids",
    }

    id: Mapped[str] = mapped_column(String(100), primary_key=True)
    society_id: Mapped[str] = mapped_column(
        String(80), ForeignKey("societies.id", ondelete="CASCADE"), index=True, nullable=False
    )
    wing: Mapped[str] = mapped_column(String(40), nullable=False)
    flat_number: Mapped[str] = mapped_column(String(40), nullable=False)
    floor: Mapped[int] = mapped_column(Integer, nullable=False, default=1)
    bhk: Mapped[str] = mapped_column(String(30), nullable=False, default="2 BHK")
    area_sq_ft: Mapped[int] = mapped_column(Integer, nullable=False, default=1050)
    occupancy_status: Mapped[str] = mapped_column(String(40), nullable=False, default="Occupied")
    resident_user_ids: Mapped[Optional[list[str]]] = mapped_column(JSON, nullable=True, default=list)


class AnnouncementRecord(DocumentTableMixin, Base):
    __tablename__ = "announcements"
    COLLECTION_NAME = "announcements"
    DATETIME_ATTRS = frozenset({"created_at", "updated_at"})
    FIELD_MAP = {
        "id": "id",
        "societyId": "society_id",
        "title": "title",
        "message": "message",
        "category": "category",
        "authorId": "author_id",
        "authorName": "author_name",
        "audience": "audience",
        "isPinned": "is_pinned",
        "createdAt": "created_at",
        "updatedAt": "updated_at",
    }

    id: Mapped[str] = mapped_column(String(80), primary_key=True)
    society_id: Mapped[str] = mapped_column(
        String(80), ForeignKey("societies.id", ondelete="CASCADE"), index=True, nullable=False
    )
    title: Mapped[str] = mapped_column(String(200), nullable=False)
    message: Mapped[str] = mapped_column(Text, nullable=False)
    category: Mapped[str] = mapped_column(String(60), nullable=False, default="General")
    author_id: Mapped[str] = mapped_column(String(80), nullable=False)
    author_name: Mapped[str] = mapped_column(String(120), nullable=False)
    audience: Mapped[str] = mapped_column(String(60), nullable=False, default="All")
    is_pinned: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)
    created_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)
    updated_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)


class ComplaintRecord(DocumentTableMixin, Base):
    __tablename__ = "complaints"
    COLLECTION_NAME = "complaints"
    DATETIME_ATTRS = frozenset({"created_at", "updated_at"})
    FIELD_MAP = {
        "id": "id",
        "societyId": "society_id",
        "title": "title",
        "description": "description",
        "category": "category",
        "predictedCategory": "predicted_category",
        "predictionConfidence": "prediction_confidence",
        "committeeCorrectedCategory": "committee_corrected_category",
        "priority": "priority",
        "predictedPriority": "predicted_priority",
        "status": "status",
        "flatNumber": "flat_number",
        "residentName": "resident_name",
        "createdByUserId": "created_by_user_id",
        "attachmentUrls": "attachment_urls",
        "assignedTo": "assigned_to",
        "committeeRemark": "committee_remark",
        "statusHistory": "status_history",
        "createdAt": "created_at",
        "updatedAt": "updated_at",
    }

    id: Mapped[str] = mapped_column(String(80), primary_key=True)
    society_id: Mapped[str] = mapped_column(
        String(80), ForeignKey("societies.id", ondelete="CASCADE"), index=True, nullable=False
    )
    title: Mapped[str] = mapped_column(String(300), nullable=False)
    description: Mapped[str] = mapped_column(Text, nullable=False)
    category: Mapped[str] = mapped_column(String(40), nullable=False)
    predicted_category: Mapped[Optional[str]] = mapped_column(String(40), nullable=True)
    prediction_confidence: Mapped[Optional[float]] = mapped_column(Float, nullable=True)
    committee_corrected_category: Mapped[Optional[str]] = mapped_column(String(40), nullable=True)
    priority: Mapped[str] = mapped_column(String(30), nullable=False)
    predicted_priority: Mapped[Optional[str]] = mapped_column(String(30), nullable=True)
    status: Mapped[str] = mapped_column(String(30), nullable=False, default="pending")
    flat_number: Mapped[str] = mapped_column(String(40), nullable=False)
    resident_name: Mapped[str] = mapped_column(String(120), nullable=False)
    created_by_user_id: Mapped[str] = mapped_column(String(80), index=True, nullable=False)
    attachment_urls: Mapped[Optional[list[str]]] = mapped_column(JSON, nullable=True, default=list)
    assigned_to: Mapped[Optional[str]] = mapped_column(String(120), nullable=True)
    committee_remark: Mapped[Optional[str]] = mapped_column(Text, nullable=True)
    status_history: Mapped[Optional[list[dict[str, Any]]]] = mapped_column(JSON, nullable=True, default=list)
    created_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)
    updated_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)


class MaintenanceDueRecord(DocumentTableMixin, Base):
    __tablename__ = "maintenance_dues"
    COLLECTION_NAME = "maintenance_dues"
    DATETIME_ATTRS = frozenset({"due_date", "paid_on"})
    FIELD_MAP = {
        "id": "id",
        "societyId": "society_id",
        "flatNumber": "flat_number",
        "residentName": "resident_name",
        "billingMonth": "billing_month",
        "amount": "amount",
        "dueDate": "due_date",
        "isPaid": "is_paid",
        "paidOn": "paid_on",
        "receiptNo": "receipt_no",
    }

    id: Mapped[str] = mapped_column(String(80), primary_key=True)
    society_id: Mapped[str] = mapped_column(
        String(80), ForeignKey("societies.id", ondelete="CASCADE"), index=True, nullable=False
    )
    flat_number: Mapped[str] = mapped_column(String(40), index=True, nullable=False)
    resident_name: Mapped[str] = mapped_column(String(120), nullable=False)
    billing_month: Mapped[str] = mapped_column(String(40), nullable=False)
    amount: Mapped[float] = mapped_column(Float, nullable=False)
    due_date: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)
    is_paid: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)
    paid_on: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)
    receipt_no: Mapped[Optional[str]] = mapped_column(String(80), nullable=True)


class ElectricityBillRecord(DocumentTableMixin, Base):
    __tablename__ = "electricity_bills"
    COLLECTION_NAME = "electricity_bills"
    DATETIME_ATTRS = frozenset({"due_date", "paid_on"})
    FIELD_MAP = {
        "id": "id",
        "societyId": "society_id",
        "flatNumber": "flat_number",
        "residentName": "resident_name",
        "meterNumber": "meter_number",
        "billingMonth": "billing_month",
        "previousReading": "previous_reading",
        "currentReading": "current_reading",
        "unitsConsumed": "units_consumed",
        "ratePerUnit": "rate_per_unit",
        "fixedCharges": "fixed_charges",
        "amount": "amount",
        "dueDate": "due_date",
        "isPaid": "is_paid",
        "paidOn": "paid_on",
        "receiptNo": "receipt_no",
    }

    id: Mapped[str] = mapped_column(String(80), primary_key=True)
    society_id: Mapped[str] = mapped_column(
        String(80), ForeignKey("societies.id", ondelete="CASCADE"), index=True, nullable=False
    )
    flat_number: Mapped[str] = mapped_column(String(40), index=True, nullable=False)
    resident_name: Mapped[str] = mapped_column(String(120), nullable=False)
    meter_number: Mapped[str] = mapped_column(String(60), nullable=False)
    billing_month: Mapped[str] = mapped_column(String(40), nullable=False)
    previous_reading: Mapped[float] = mapped_column(Float, nullable=False, default=0.0)
    current_reading: Mapped[float] = mapped_column(Float, nullable=False, default=0.0)
    units_consumed: Mapped[float] = mapped_column(Float, nullable=False, default=0.0)
    rate_per_unit: Mapped[float] = mapped_column(Float, nullable=False, default=0.0)
    fixed_charges: Mapped[float] = mapped_column(Float, nullable=False, default=0.0)
    amount: Mapped[float] = mapped_column(Float, nullable=False)
    due_date: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)
    is_paid: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)
    paid_on: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)
    receipt_no: Mapped[Optional[str]] = mapped_column(String(80), nullable=True)


class TransactionRecord(DocumentTableMixin, Base):
    __tablename__ = "transactions"
    COLLECTION_NAME = "transactions"
    DATETIME_ATTRS = frozenset({"date"})
    FIELD_MAP = {
        "id": "id",
        "societyId": "society_id",
        "title": "title",
        "description": "description",
        "category": "category",
        "amount": "amount",
        "type": "type",
        "date": "date",
        "referenceNo": "reference_no",
        "linkedDueId": "linked_due_id",
        "linkedElectricityBillId": "linked_electricity_bill_id",
        "recordedByUserId": "recorded_by_user_id",
    }

    id: Mapped[str] = mapped_column(String(80), primary_key=True)
    society_id: Mapped[str] = mapped_column(
        String(80), ForeignKey("societies.id", ondelete="CASCADE"), index=True, nullable=False
    )
    title: Mapped[str] = mapped_column(String(200), nullable=False)
    description: Mapped[Optional[str]] = mapped_column(Text, nullable=True)
    category: Mapped[str] = mapped_column(String(80), nullable=False)
    amount: Mapped[float] = mapped_column(Float, nullable=False)
    type: Mapped[str] = mapped_column(String(30), nullable=False)
    date: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)
    reference_no: Mapped[Optional[str]] = mapped_column(String(80), nullable=True)
    linked_due_id: Mapped[Optional[str]] = mapped_column(String(80), nullable=True)
    linked_electricity_bill_id: Mapped[Optional[str]] = mapped_column(String(80), nullable=True)
    recorded_by_user_id: Mapped[Optional[str]] = mapped_column(String(80), nullable=True)


class CommunityMessageRecord(DocumentTableMixin, Base):
    __tablename__ = "community_messages"
    COLLECTION_NAME = "community_messages"
    DATETIME_ATTRS = frozenset({"created_at"})
    FIELD_MAP = {
        "id": "id",
        "societyId": "society_id",
        "roomId": "room_id",
        "senderId": "sender_id",
        "senderName": "sender_name",
        "senderRole": "sender_role",
        "flatNumber": "flat_number",
        "text": "text",
        "attachmentUrls": "attachment_urls",
        "createdAt": "created_at",
    }

    id: Mapped[str] = mapped_column(String(80), primary_key=True)
    society_id: Mapped[str] = mapped_column(
        String(80), ForeignKey("societies.id", ondelete="CASCADE"), index=True, nullable=False
    )
    room_id: Mapped[str] = mapped_column(String(80), nullable=False, default="general")
    sender_id: Mapped[str] = mapped_column(String(80), nullable=False)
    sender_name: Mapped[str] = mapped_column(String(120), nullable=False)
    sender_role: Mapped[str] = mapped_column(String(40), nullable=False)
    flat_number: Mapped[str] = mapped_column(String(40), nullable=False)
    text: Mapped[str] = mapped_column(Text, nullable=False)
    attachment_urls: Mapped[Optional[list[str]]] = mapped_column(JSON, nullable=True, default=list)
    created_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)


class EventMeetingRecord(DocumentTableMixin, Base):
    __tablename__ = "events_meetings"
    COLLECTION_NAME = "events_meetings"
    DATETIME_ATTRS = frozenset({"scheduled_at", "created_at"})
    FIELD_MAP = {
        "id": "id",
        "societyId": "society_id",
        "title": "title",
        "description": "description",
        "eventType": "event_type",
        "venue": "venue",
        "scheduledAt": "scheduled_at",
        "organizerId": "organizer_id",
        "organizerName": "organizer_name",
        "agendaItems": "agenda_items",
        "minutesSummary": "minutes_summary",
        "minutesDocumentId": "minutes_document_id",
        "minutesFileUrl": "minutes_file_url",
        "status": "status",
        "createdAt": "created_at",
    }

    id: Mapped[str] = mapped_column(String(80), primary_key=True)
    society_id: Mapped[str] = mapped_column(
        String(80), ForeignKey("societies.id", ondelete="CASCADE"), index=True, nullable=False
    )
    title: Mapped[str] = mapped_column(String(200), nullable=False)
    description: Mapped[str] = mapped_column(Text, nullable=False, default="")
    event_type: Mapped[str] = mapped_column(String(40), nullable=False, default="meeting")
    venue: Mapped[str] = mapped_column(String(200), nullable=False, default="Society Clubhouse")
    scheduled_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)
    organizer_id: Mapped[str] = mapped_column(String(80), nullable=False)
    organizer_name: Mapped[str] = mapped_column(String(120), nullable=False)
    agenda_items: Mapped[Optional[list[str]]] = mapped_column(JSON, nullable=True, default=list)
    minutes_summary: Mapped[Optional[str]] = mapped_column(Text, nullable=True)
    minutes_document_id: Mapped[Optional[str]] = mapped_column(String(80), nullable=True)
    minutes_file_url: Mapped[Optional[str]] = mapped_column(String(500), nullable=True)
    status: Mapped[str] = mapped_column(String(30), nullable=False, default="scheduled")
    created_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)


class DocumentRecord(DocumentTableMixin, Base):
    __tablename__ = "documents"
    COLLECTION_NAME = "documents"
    DATETIME_ATTRS = frozenset({"uploaded_at"})
    FIELD_MAP = {
        "id": "id",
        "societyId": "society_id",
        "title": "title",
        "type": "type",
        "summary": "summary",
        "content": "content",
        "fileName": "file_name",
        "fileSize": "file_size",
        "storageUrl": "storage_url",
        "uploadedBy": "uploaded_by",
        "uploadedAt": "uploaded_at",
        "tags": "tags",
    }

    id: Mapped[str] = mapped_column(String(80), primary_key=True)
    society_id: Mapped[str] = mapped_column(
        String(80), ForeignKey("societies.id", ondelete="CASCADE"), index=True, nullable=False
    )
    title: Mapped[str] = mapped_column(String(200), nullable=False)
    type: Mapped[str] = mapped_column(String(40), nullable=False)
    summary: Mapped[str] = mapped_column(Text, nullable=False, default="")
    content: Mapped[str] = mapped_column(Text, nullable=False, default="")
    file_name: Mapped[str] = mapped_column(String(200), nullable=False, default="document.pdf")
    file_size: Mapped[str] = mapped_column(String(40), nullable=False, default="1.0 MB")
    storage_url: Mapped[Optional[str]] = mapped_column(String(500), nullable=True)
    uploaded_by: Mapped[str] = mapped_column(String(120), nullable=False)
    uploaded_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)
    tags: Mapped[Optional[list[str]]] = mapped_column(JSON, nullable=True, default=list)


class NotificationRecord(DocumentTableMixin, Base):
    __tablename__ = "notifications"
    COLLECTION_NAME = "notifications"
    DATETIME_ATTRS = frozenset({"read_at", "created_at"})
    FIELD_MAP = {
        "id": "id",
        "societyId": "society_id",
        "targetUserId": "target_user_id",
        "targetFlatNumber": "target_flat_number",
        "type": "type",
        "title": "title",
        "body": "body",
        "referenceId": "reference_id",
        "isRead": "is_read",
        "readAt": "read_at",
        "createdAt": "created_at",
    }

    id: Mapped[str] = mapped_column(String(80), primary_key=True)
    society_id: Mapped[str] = mapped_column(
        String(80), ForeignKey("societies.id", ondelete="CASCADE"), index=True, nullable=False
    )
    target_user_id: Mapped[Optional[str]] = mapped_column(String(80), index=True, nullable=True)
    target_flat_number: Mapped[Optional[str]] = mapped_column(String(40), nullable=True)
    type: Mapped[str] = mapped_column(String(40), nullable=False)
    title: Mapped[str] = mapped_column(String(200), nullable=False)
    body: Mapped[str] = mapped_column(Text, nullable=False)
    reference_id: Mapped[Optional[str]] = mapped_column(String(80), nullable=True)
    is_read: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)
    read_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)
    created_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)


class ParkingSlotRecord(DocumentTableMixin, Base):
    __tablename__ = "parking_slots"
    COLLECTION_NAME = "parking_slots"
    FIELD_MAP = {
        "id": "id",
        "societyId": "society_id",
        "slotCode": "slot_code",
        "level": "level",
        "vehicleType": "vehicle_type",
        "status": "status",
        "allocatedFlat": "allocated_flat",
        "ownerName": "owner_name",
        "vehicleNumber": "vehicle_number",
        "vehicleModel": "vehicle_model",
    }

    id: Mapped[str] = mapped_column(String(80), primary_key=True)
    society_id: Mapped[str] = mapped_column(
        String(80), ForeignKey("societies.id", ondelete="CASCADE"), index=True, nullable=False
    )
    slot_code: Mapped[str] = mapped_column(String(40), nullable=False)
    level: Mapped[str] = mapped_column(String(40), nullable=False)
    vehicle_type: Mapped[str] = mapped_column(String(30), nullable=False, default="fourWheeler")
    status: Mapped[str] = mapped_column(String(30), nullable=False, default="vacant")
    allocated_flat: Mapped[Optional[str]] = mapped_column(String(40), nullable=True)
    owner_name: Mapped[Optional[str]] = mapped_column(String(120), nullable=True)
    vehicle_number: Mapped[Optional[str]] = mapped_column(String(40), nullable=True)
    vehicle_model: Mapped[Optional[str]] = mapped_column(String(80), nullable=True)


class DomesticWorkerRecord(DocumentTableMixin, Base):
    __tablename__ = "domestic_workers"
    COLLECTION_NAME = "domestic_workers"
    FIELD_MAP = {
        "id": "id",
        "societyId": "society_id",
        "name": "name",
        "serviceType": "service_type",
        "phone": "phone",
        "assignedFlats": "assigned_flats",
        "passId": "pass_id",
        "shiftTiming": "shift_timing",
        "isVerified": "is_verified",
        "isInsidePremises": "is_inside_premises",
        "idProofType": "id_proof_type",
        "idProofUrl": "id_proof_url",
        "logs": "logs",
    }

    id: Mapped[str] = mapped_column(String(80), primary_key=True)
    society_id: Mapped[str] = mapped_column(
        String(80), ForeignKey("societies.id", ondelete="CASCADE"), index=True, nullable=False
    )
    name: Mapped[str] = mapped_column(String(120), nullable=False)
    service_type: Mapped[str] = mapped_column(String(60), nullable=False)
    phone: Mapped[str] = mapped_column(String(30), nullable=False)
    assigned_flats: Mapped[Optional[list[str]]] = mapped_column(JSON, nullable=True, default=list)
    pass_id: Mapped[Optional[str]] = mapped_column(String(40), nullable=True)
    shift_timing: Mapped[Optional[str]] = mapped_column(String(80), nullable=True)
    is_verified: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)
    is_inside_premises: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)
    id_proof_type: Mapped[str] = mapped_column(String(40), nullable=False, default="Aadhaar")
    id_proof_url: Mapped[Optional[str]] = mapped_column(String(500), nullable=True)
    logs: Mapped[Optional[list[dict[str, Any]]]] = mapped_column(JSON, nullable=True, default=list)


class PropertyListingRecord(DocumentTableMixin, Base):
    __tablename__ = "property_listings"
    COLLECTION_NAME = "property_listings"
    DATETIME_ATTRS = frozenset({"posted_at"})
    FIELD_MAP = {
        "id": "id",
        "societyId": "society_id",
        "flatNumber": "flat_number",
        "wing": "wing",
        "title": "title",
        "type": "type",
        "bhk": "bhk",
        "areaSqFt": "area_sq_ft",
        "priceDisplay": "price_display",
        "furnishing": "furnishing",
        "ownerUserId": "owner_user_id",
        "ownerName": "owner_name",
        "contactPhone": "contact_phone",
        "description": "description",
        "isApproved": "is_approved",
        "isAvailable": "is_available",
        "postedAt": "posted_at",
    }

    id: Mapped[str] = mapped_column(String(80), primary_key=True)
    society_id: Mapped[str] = mapped_column(
        String(80), ForeignKey("societies.id", ondelete="CASCADE"), index=True, nullable=False
    )
    flat_number: Mapped[str] = mapped_column(String(40), nullable=False)
    wing: Mapped[str] = mapped_column(String(40), nullable=False)
    title: Mapped[str] = mapped_column(String(200), nullable=False)
    type: Mapped[str] = mapped_column(String(30), nullable=False)
    bhk: Mapped[str] = mapped_column(String(30), nullable=False, default="2 BHK")
    area_sq_ft: Mapped[int] = mapped_column(Integer, nullable=False, default=1000)
    price_display: Mapped[str] = mapped_column(String(80), nullable=False)
    furnishing: Mapped[str] = mapped_column(String(60), nullable=False, default="Semi-Furnished")
    owner_user_id: Mapped[str] = mapped_column(String(80), nullable=False)
    owner_name: Mapped[str] = mapped_column(String(120), nullable=False)
    contact_phone: Mapped[str] = mapped_column(String(30), nullable=False)
    description: Mapped[str] = mapped_column(Text, nullable=False, default="")
    is_approved: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)
    is_available: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True)
    posted_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)


class RentalTenantRecord(DocumentTableMixin, Base):
    __tablename__ = "rental_tenants"
    COLLECTION_NAME = "rental_tenants"
    DATETIME_ATTRS = frozenset({"lease_start", "lease_end", "created_at"})
    FIELD_MAP = {
        "id": "id",
        "societyId": "society_id",
        "ownerUserId": "owner_user_id",
        "flatNumber": "flat_number",
        "wing": "wing",
        "tenantName": "tenant_name",
        "tenantPhone": "tenant_phone",
        "tenantEmail": "tenant_email",
        "leaseStart": "lease_start",
        "leaseEnd": "lease_end",
        "monthlyRent": "monthly_rent",
        "securityDeposit": "security_deposit",
        "policeVerificationStatus": "police_verification_status",
        "isActive": "is_active",
        "createdAt": "created_at",
    }

    id: Mapped[str] = mapped_column(String(80), primary_key=True)
    society_id: Mapped[str] = mapped_column(
        String(80), ForeignKey("societies.id", ondelete="CASCADE"), index=True, nullable=False
    )
    owner_user_id: Mapped[str] = mapped_column(String(80), nullable=False)
    flat_number: Mapped[str] = mapped_column(String(40), nullable=False)
    wing: Mapped[str] = mapped_column(String(40), nullable=False)
    tenant_name: Mapped[str] = mapped_column(String(120), nullable=False)
    tenant_phone: Mapped[str] = mapped_column(String(30), nullable=False)
    tenant_email: Mapped[Optional[str]] = mapped_column(String(255), nullable=True)
    lease_start: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)
    lease_end: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)
    monthly_rent: Mapped[float] = mapped_column(Float, nullable=False)
    security_deposit: Mapped[float] = mapped_column(Float, nullable=False, default=0.0)
    police_verification_status: Mapped[str] = mapped_column(String(40), nullable=False, default="Pending")
    is_active: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True)
    created_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)


class SocietyStaffRecord(DocumentTableMixin, Base):
    __tablename__ = "society_staff"
    COLLECTION_NAME = "society_staff"
    DATETIME_ATTRS = frozenset({"joined_date"})
    FIELD_MAP = {
        "id": "id",
        "societyId": "society_id",
        "name": "name",
        "role": "role",
        "shift": "shift",
        "gateOrZone": "gate_or_zone",
        "phone": "phone",
        "isOnDuty": "is_on_duty",
        "employeeCode": "employee_code",
        "joinedDate": "joined_date",
    }

    id: Mapped[str] = mapped_column(String(80), primary_key=True)
    society_id: Mapped[str] = mapped_column(
        String(80), ForeignKey("societies.id", ondelete="CASCADE"), index=True, nullable=False
    )
    name: Mapped[str] = mapped_column(String(120), nullable=False)
    role: Mapped[str] = mapped_column(String(40), nullable=False)
    shift: Mapped[str] = mapped_column(String(80), nullable=False)
    gate_or_zone: Mapped[str] = mapped_column(String(100), nullable=False)
    phone: Mapped[str] = mapped_column(String(30), nullable=False)
    is_on_duty: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True)
    employee_code: Mapped[str] = mapped_column(String(40), nullable=False)
    joined_date: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)


class EmergencyContactRecord(DocumentTableMixin, Base):
    __tablename__ = "emergency_contacts"
    COLLECTION_NAME = "emergency_contacts"
    FIELD_MAP = {
        "id": "id",
        "societyId": "society_id",
        "title": "title",
        "subtitle": "subtitle",
        "phone": "phone",
        "category": "category",
        "isAvailable24x7": "is_available_24x7",
    }

    id: Mapped[str] = mapped_column(String(80), primary_key=True)
    society_id: Mapped[str] = mapped_column(
        String(80), ForeignKey("societies.id", ondelete="CASCADE"), index=True, nullable=False
    )
    title: Mapped[str] = mapped_column(String(120), nullable=False)
    subtitle: Mapped[str] = mapped_column(String(200), nullable=False)
    phone: Mapped[str] = mapped_column(String(30), nullable=False)
    category: Mapped[str] = mapped_column(String(60), nullable=False)
    is_available_24x7: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True)


class MlFeedbackRecord(DocumentTableMixin, Base):
    __tablename__ = "ml_feedback"
    COLLECTION_NAME = "ml_feedback"
    DATETIME_ATTRS = frozenset({"created_at"})
    FIELD_MAP = {
        "id": "id",
        "societyId": "society_id",
        "complaintId": "complaint_id",
        "text": "text",
        "predictedCategory": "predicted_category",
        "correctedCategory": "corrected_category",
        "correctedPriority": "corrected_priority",
        "reviewerId": "reviewer_id",
        "createdAt": "created_at",
    }

    id: Mapped[str] = mapped_column(String(80), primary_key=True)
    society_id: Mapped[str] = mapped_column(
        String(80), ForeignKey("societies.id", ondelete="CASCADE"), index=True, nullable=False
    )
    complaint_id: Mapped[Optional[str]] = mapped_column(String(80), nullable=True)
    text: Mapped[str] = mapped_column(Text, nullable=False, default="")
    predicted_category: Mapped[Optional[str]] = mapped_column(String(40), nullable=True)
    corrected_category: Mapped[str] = mapped_column(String(40), nullable=False)
    corrected_priority: Mapped[Optional[str]] = mapped_column(String(30), nullable=True)
    reviewer_id: Mapped[Optional[str]] = mapped_column(String(80), nullable=True)
    created_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)


class AiChatSessionRecord(DocumentTableMixin, Base):
    __tablename__ = "ai_chat_sessions"
    COLLECTION_NAME = "ai_chat_sessions"
    DATETIME_ATTRS = frozenset({"created_at", "updated_at"})
    FIELD_MAP = {
        "id": "id",
        "societyId": "society_id",
        "userId": "user_id",
        "language": "language",
        "messages": "messages",
        "createdAt": "created_at",
        "updatedAt": "updated_at",
    }

    id: Mapped[str] = mapped_column(String(80), primary_key=True)
    society_id: Mapped[str] = mapped_column(
        String(80), ForeignKey("societies.id", ondelete="CASCADE"), index=True, nullable=False
    )
    user_id: Mapped[str] = mapped_column(String(80), index=True, nullable=False)
    language: Mapped[str] = mapped_column(String(32), nullable=False, default="english")
    messages: Mapped[Optional[list[dict[str, Any]]]] = mapped_column(JSON, nullable=True, default=list)
    created_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)
    updated_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)


class SupportIssueRecord(DocumentTableMixin, Base):
    __tablename__ = "support_issues"
    COLLECTION_NAME = "support_issues"
    DATETIME_ATTRS = frozenset({"created_at", "updated_at", "resolved_at"})
    FIELD_MAP = {
        "id": "id",
        "societyId": "society_id",
        "userId": "user_id",
        "userName": "user_name",
        "flatNumber": "flat_number",
        "category": "category",
        "subject": "subject",
        "description": "description",
        "priority": "priority",
        "status": "status",
        "resolutionNote": "resolution_note",
        "resolvedById": "resolved_by_id",
        "createdAt": "created_at",
        "updatedAt": "updated_at",
        "resolvedAt": "resolved_at",
    }

    id: Mapped[str] = mapped_column(String(80), primary_key=True)
    society_id: Mapped[str] = mapped_column(
        String(80), ForeignKey("societies.id", ondelete="CASCADE"), index=True, nullable=False
    )
    user_id: Mapped[str] = mapped_column(String(80), index=True, nullable=False)
    user_name: Mapped[str] = mapped_column(String(120), nullable=False)
    flat_number: Mapped[str] = mapped_column(String(40), nullable=False, default="")
    category: Mapped[str] = mapped_column(String(60), nullable=False, default="General")
    subject: Mapped[str] = mapped_column(String(200), nullable=False)
    description: Mapped[str] = mapped_column(Text, nullable=False)
    priority: Mapped[str] = mapped_column(String(30), nullable=False, default="medium")
    status: Mapped[str] = mapped_column(String(30), nullable=False, default="open")
    resolution_note: Mapped[Optional[str]] = mapped_column(Text, nullable=True)
    resolved_by_id: Mapped[Optional[str]] = mapped_column(String(80), nullable=True)
    created_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)
    updated_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)
    resolved_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)


class VoiceMessageRecord(DocumentTableMixin, Base):
    __tablename__ = "voice_messages"
    COLLECTION_NAME = "voice_messages"
    DATETIME_ATTRS = frozenset({"created_at"})
    FIELD_MAP = {
        "id": "id",
        "societyId": "society_id",
        "senderId": "sender_id",
        "senderName": "sender_name",
        "senderRole": "sender_role",
        "flatNumber": "flat_number",
        "roomId": "room_id",
        "recipientScope": "recipient_scope",
        "title": "title",
        "transcript": "transcript",
        "audioBase64": "audio_base64",
        "audioUrl": "audio_url",
        "mimeType": "mime_type",
        "durationSeconds": "duration_seconds",
        "createdAt": "created_at",
    }

    id: Mapped[str] = mapped_column(String(80), primary_key=True)
    society_id: Mapped[str] = mapped_column(
        String(80), ForeignKey("societies.id", ondelete="CASCADE"), index=True, nullable=False
    )
    sender_id: Mapped[str] = mapped_column(String(80), index=True, nullable=False)
    sender_name: Mapped[str] = mapped_column(String(120), nullable=False)
    sender_role: Mapped[str] = mapped_column(String(40), nullable=False)
    flat_number: Mapped[str] = mapped_column(String(40), nullable=False, default="")
    room_id: Mapped[str] = mapped_column(String(80), nullable=False, default="general")
    recipient_scope: Mapped[str] = mapped_column(String(40), nullable=False, default="society")
    title: Mapped[str] = mapped_column(String(200), nullable=False, default="Voice Note")
    transcript: Mapped[str] = mapped_column(Text, nullable=False, default="")
    audio_base64: Mapped[Optional[str]] = mapped_column(Text, nullable=True)
    audio_url: Mapped[Optional[str]] = mapped_column(String(500), nullable=True)
    mime_type: Mapped[str] = mapped_column(String(80), nullable=False, default="audio/m4a")
    duration_seconds: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    created_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)


COLLECTION_MODEL_MAP: Dict[str, Type[DocumentTableMixin]] = {
    model.COLLECTION_NAME: model
    for model in (
        SocietyRecord,
        UserRecord,
        UserCredentialRecord,
        ApprovalRequestRecord,
        BuildingFlatRecord,
        AnnouncementRecord,
        ComplaintRecord,
        MaintenanceDueRecord,
        ElectricityBillRecord,
        TransactionRecord,
        CommunityMessageRecord,
        EventMeetingRecord,
        DocumentRecord,
        NotificationRecord,
        ParkingSlotRecord,
        DomesticWorkerRecord,
        PropertyListingRecord,
        RentalTenantRecord,
        SocietyStaffRecord,
        EmergencyContactRecord,
        MlFeedbackRecord,
        AiChatSessionRecord,
        SupportIssueRecord,
        VoiceMessageRecord,
    )
}
