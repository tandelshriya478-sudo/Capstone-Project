from __future__ import annotations

from typing import List

from app.database.firebase_client import FirebaseService
from app.database.repository import BaseRepository, utcnow
from app.models.schemas import (
    AnnouncementCreate,
    AnnouncementOut,
    AnnouncementUpdate,
    BuildingFlatCreate,
    BuildingFlatOut,
    CommunityMessageCreate,
    CommunityMessageOut,
    DocumentCreate,
    DocumentOut,
    DomesticWorkerCreate,
    DomesticWorkerOut,
    EmergencyContactCreate,
    EmergencyContactOut,
    EventMeetingCreate,
    EventMeetingOut,
    EventMinutesUpdate,
    NotificationCreate,
    NotificationOut,
    ParkingAllocateRequest,
    ParkingSlotCreate,
    ParkingSlotOut,
    ParkingStatus,
    PropertyListingCreate,
    PropertyListingOut,
    RentalTenantCreate,
    RentalTenantOut,
    StaffCreate,
    StaffOut,
    UserOut,
    UserRole,
)
from app.services.notification_service import NotificationService
from app.utils.exceptions import BadRequestError, ForbiddenError, NotFoundError
from app.utils.ids import generate_id


class SocietyOperationsService:
    """Society-isolated operations: flats, announcements, chat, events/docs, workers, parking, properties/tenants, staff."""

    def __init__(
        self,
        repo: BaseRepository,
        firebase: FirebaseService,
        notifications: NotificationService,
    ) -> None:
        self.repo = repo
        self.firebase = firebase
        self.notifications = notifications

    def _require_in_society(self, collection: str, doc_id: str, society_id: str) -> dict:
        doc = self.repo.get_doc(collection, doc_id)
        if doc is None:
            raise NotFoundError(f"Record '{doc_id}' not found.")
        if doc.get("societyId") != society_id:
            raise ForbiddenError("Cross-society access denied.")
        return doc

    # -------------------- BUILDINGS & FLATS --------------------

    def list_flats(self, actor: UserOut) -> List[BuildingFlatOut]:
        flats = [BuildingFlatOut(**f) for f in self.repo.list_by_society("buildings_flats", actor.societyId)]
        flats.sort(key=lambda f: (f.wing, f.flatNumber))
        return flats

    def create_flat(self, actor: UserOut, payload: BuildingFlatCreate) -> BuildingFlatOut:
        fid = generate_id("flt")
        doc = {
            "id": fid,
            "societyId": actor.societyId,
            "wing": payload.wing.strip(),
            "flatNumber": payload.flatNumber.strip().upper(),
            "floor": payload.floor,
            "bhk": payload.bhk.strip(),
            "areaSqFt": payload.areaSqFt,
            "occupancyStatus": payload.occupancyStatus,
            "residentUserIds": [],
        }
        self.repo.set_doc("buildings_flats", fid, doc)
        return BuildingFlatOut(**doc)

    # -------------------- ANNOUNCEMENTS --------------------

    def list_announcements(self, actor: UserOut) -> List[AnnouncementOut]:
        items = [
            AnnouncementOut(**a)
            for a in self.repo.list_by_society("announcements", actor.societyId)
        ]
        items.sort(key=lambda a: (not a.isPinned, -a.createdAt.timestamp()))
        return items

    def create_announcement(
        self, actor: UserOut, payload: AnnouncementCreate
    ) -> AnnouncementOut:
        aid = generate_id("ann")
        now = utcnow()
        doc = {
            "id": aid,
            "societyId": actor.societyId,
            "title": payload.title.strip(),
            "message": payload.message.strip(),
            "category": payload.category.strip(),
            "authorId": actor.id,
            "authorName": actor.name,
            "audience": payload.audience.strip(),
            "isPinned": payload.isPinned,
            "createdAt": now,
            "updatedAt": now,
        }
        self.repo.set_doc("announcements", aid, doc)
        self.notifications.notify(
            society_id=actor.societyId,
            notif_type="announcement",
            title=f"Notice: {doc['title']}",
            body=doc["message"][:160],
            reference_id=aid,
        )
        return AnnouncementOut(**doc)

    def update_announcement(
        self, actor: UserOut, announcement_id: str, payload: AnnouncementUpdate
    ) -> AnnouncementOut:
        self._require_in_society("announcements", announcement_id, actor.societyId)
        updates = {"updatedAt": utcnow()}
        for field in ("title", "message", "category", "audience", "isPinned"):
            val = getattr(payload, field)
            if val is not None:
                updates[field] = val.strip() if isinstance(val, str) else val
        updated = self.repo.update_doc("announcements", announcement_id, updates)
        return AnnouncementOut(**updated)

    def delete_announcement(self, actor: UserOut, announcement_id: str) -> None:
        self._require_in_society("announcements", announcement_id, actor.societyId)
        self.repo.delete_doc("announcements", announcement_id)

    # -------------------- COMMUNITY CHAT --------------------

    def list_chat_messages(
        self, actor: UserOut, room_id: str = "general"
    ) -> List[CommunityMessageOut]:
        msgs = [
            CommunityMessageOut(**m)
            for m in self.repo.list_by_society("community_messages", actor.societyId)
            if m.get("roomId", "general") == room_id
        ]
        msgs.sort(key=lambda m: m.createdAt)
        return msgs

    def post_chat_message(
        self, actor: UserOut, payload: CommunityMessageCreate
    ) -> CommunityMessageOut:
        mid = generate_id("cmsg")
        doc = {
            "id": mid,
            "societyId": actor.societyId,
            "roomId": payload.roomId.strip(),
            "senderId": actor.id,
            "senderName": actor.name,
            "senderRole": actor.role.value,
            "flatNumber": actor.flatNumber,
            "text": payload.text.strip(),
            "attachmentUrls": list(payload.attachmentUrls),
            "createdAt": utcnow(),
        }
        self.repo.set_doc("community_messages", mid, doc)
        return CommunityMessageOut(**doc)

    def delete_chat_message(self, actor: UserOut, message_id: str) -> None:
        doc = self._require_in_society("community_messages", message_id, actor.societyId)
        if actor.role != UserRole.COMMITTEE and doc.get("senderId") != actor.id:
            raise ForbiddenError("You can only delete your own chat messages.")
        self.repo.delete_doc("community_messages", message_id)

    # -------------------- EVENTS & DOCUMENTS --------------------

    def list_events(self, actor: UserOut) -> List[EventMeetingOut]:
        events = [
            EventMeetingOut(**e)
            for e in self.repo.list_by_society("events_meetings", actor.societyId)
        ]
        events.sort(key=lambda e: e.scheduledAt)
        return events

    def create_event(self, actor: UserOut, payload: EventMeetingCreate) -> EventMeetingOut:
        eid = generate_id("evt")
        doc = {
            "id": eid,
            "societyId": actor.societyId,
            "title": payload.title.strip(),
            "description": payload.description.strip(),
            "eventType": payload.eventType.strip(),
            "venue": payload.venue.strip(),
            "scheduledAt": payload.scheduledAt,
            "organizerId": actor.id,
            "organizerName": actor.name,
            "agendaItems": payload.agendaItems,
            "minutesSummary": None,
            "minutesDocumentId": None,
            "minutesFileUrl": None,
            "status": "scheduled",
            "createdAt": utcnow(),
        }
        self.repo.set_doc("events_meetings", eid, doc)
        self.notifications.notify(
            society_id=actor.societyId,
            notif_type="event",
            title=f"Upcoming {doc['eventType']}: {doc['title']}",
            body=f"Scheduled at {doc['venue']}.",
            reference_id=eid,
        )
        return EventMeetingOut(**doc)

    def update_event_minutes(
        self, actor: UserOut, event_id: str, payload: EventMinutesUpdate
    ) -> EventMeetingOut:
        self._require_in_society("events_meetings", event_id, actor.societyId)
        updated = self.repo.update_doc(
            "events_meetings",
            event_id,
            {
                "minutesSummary": payload.minutesSummary.strip(),
                "minutesDocumentId": payload.minutesDocumentId,
                "minutesFileUrl": payload.minutesFileUrl,
                "status": payload.status,
            },
        )
        return EventMeetingOut(**updated)

    def list_documents(self, actor: UserOut) -> List[DocumentOut]:
        docs = [DocumentOut(**d) for d in self.repo.list_by_society("documents", actor.societyId)]
        docs.sort(key=lambda d: d.uploadedAt, reverse=True)
        return docs

    def create_document(self, actor: UserOut, payload: DocumentCreate) -> DocumentOut:
        did = generate_id("doc")
        doc = {
            "id": did,
            "societyId": actor.societyId,
            "title": payload.title.strip(),
            "type": payload.type.value,
            "summary": payload.summary.strip(),
            "content": payload.content.strip(),
            "fileName": payload.fileName.strip() or "document.pdf",
            "fileSize": payload.fileSize.strip() or "1.0 MB",
            "storageUrl": payload.storageUrl,
            "uploadedBy": actor.name,
            "uploadedAt": utcnow(),
            "tags": payload.tags,
        }
        self.repo.set_doc("documents", did, doc)
        return DocumentOut(**doc)

    def upload_document_file(
        self,
        actor: UserOut,
        doc_id: str,
        *,
        filename: str,
        content: bytes,
        content_type: str,
        max_bytes: int,
    ) -> DocumentOut:
        self._require_in_society("documents", doc_id, actor.societyId)
        if len(content) > max_bytes:
            raise BadRequestError(f"Document exceeds {max_bytes // (1024 * 1024)} MB limit.")
        safe_name = filename.replace("/", "_").replace("\\", "_") or "document.pdf"
        blob_path = f"society_documents/{actor.societyId}/{doc_id}/{safe_name}"
        url = self.firebase.upload_bytes(blob_path, content, content_type)
        size_mb = f"{max(0.01, len(content) / (1024 * 1024)):.2f} MB"
        updated = self.repo.update_doc(
            "documents",
            doc_id,
            {"storageUrl": url, "fileName": safe_name, "fileSize": size_mb},
        )
        return DocumentOut(**updated)

    def delete_document(self, actor: UserOut, doc_id: str) -> None:
        self._require_in_society("documents", doc_id, actor.societyId)
        self.repo.delete_doc("documents", doc_id)

    # -------------------- NOTIFICATIONS --------------------

    def list_notifications(self, actor: UserOut) -> List[NotificationOut]:
        results = []
        for n in self.repo.list_by_society("notifications", actor.societyId):
            target_uid = n.get("targetUserId")
            target_flat = n.get("targetFlatNumber")
            if target_uid and target_uid != actor.id:
                continue
            if target_flat and actor.role != UserRole.COMMITTEE and target_flat != actor.flatNumber:
                continue
            results.append(NotificationOut(**n))
        results.sort(key=lambda n: n.createdAt, reverse=True)
        return results

    def mark_notification_read(self, actor: UserOut, notif_id: str) -> NotificationOut:
        doc = self._require_in_society("notifications", notif_id, actor.societyId)
        if doc.get("targetUserId") and doc["targetUserId"] != actor.id:
            raise ForbiddenError("Cannot mark another user's notification as read.")
        updated = self.repo.update_doc(
            "notifications",
            notif_id,
            {"isRead": True, "readAt": utcnow()},
        )
        return NotificationOut(**updated)

    def create_broadcast_notification(
        self, actor: UserOut, payload: NotificationCreate
    ) -> NotificationOut:
        return self.notifications.notify(
            society_id=actor.societyId,
            notif_type=payload.type,
            title=payload.title.strip(),
            body=payload.body.strip(),
            target_user_id=payload.targetUserId,
            target_flat_number=payload.targetFlatNumber,
            reference_id=payload.referenceId,
        )

    # -------------------- PARKING --------------------

    def list_parking_slots(self, actor: UserOut) -> List[ParkingSlotOut]:
        return [
            ParkingSlotOut(**s)
            for s in self.repo.list_by_society("parking_slots", actor.societyId)
        ]

    def create_parking_slot(self, actor: UserOut, payload: ParkingSlotCreate) -> ParkingSlotOut:
        sid = generate_id("pkg")
        doc = {
            "id": sid,
            "societyId": actor.societyId,
            "slotCode": payload.slotCode.strip().upper(),
            "level": payload.level.strip(),
            "vehicleType": payload.vehicleType.value,
            "status": ParkingStatus.VACANT.value,
            "allocatedFlat": None,
            "ownerName": None,
            "vehicleNumber": None,
            "vehicleModel": None,
        }
        self.repo.set_doc("parking_slots", sid, doc)
        return ParkingSlotOut(**doc)

    def allocate_parking_slot(
        self, actor: UserOut, slot_id: str, payload: ParkingAllocateRequest
    ) -> ParkingSlotOut:
        self._require_in_society("parking_slots", slot_id, actor.societyId)
        if payload.status == ParkingStatus.VACANT:
            updates = {
                "status": ParkingStatus.VACANT.value,
                "allocatedFlat": None,
                "ownerName": None,
                "vehicleNumber": None,
                "vehicleModel": None,
            }
        else:
            updates = {
                "status": payload.status.value,
                "allocatedFlat": payload.flatNumber,
                "ownerName": payload.ownerName,
                "vehicleNumber": payload.vehicleNumber,
                "vehicleModel": payload.vehicleModel,
            }
        updated = self.repo.update_doc("parking_slots", slot_id, updates)
        return ParkingSlotOut(**updated)

    # -------------------- DOMESTIC WORKERS --------------------

    def list_domestic_workers(self, actor: UserOut) -> List[DomesticWorkerOut]:
        return [
            DomesticWorkerOut(**w)
            for w in self.repo.list_by_society("domestic_workers", actor.societyId)
        ]

    def register_domestic_worker(
        self, actor: UserOut, payload: DomesticWorkerCreate
    ) -> DomesticWorkerOut:
        existing = self.repo.list_by_society("domestic_workers", actor.societyId)
        wid = generate_id("dw")
        doc = {
            "id": wid,
            "societyId": actor.societyId,
            "name": payload.name.strip(),
            "serviceType": payload.serviceType.strip(),
            "phone": payload.phone.strip(),
            "assignedFlats": payload.assignedFlats or [actor.flatNumber],
            "passId": f"PASS-DW-{140 + len(existing)}",
            "shiftTiming": payload.shiftTiming.strip(),
            "isVerified": actor.role == UserRole.COMMITTEE,
            "isInsidePremises": False,
            "idProofType": payload.idProofType.strip(),
            "idProofUrl": None,
            "logs": [],
        }
        self.repo.set_doc("domestic_workers", wid, doc)
        return DomesticWorkerOut(**doc)

    def toggle_worker_verification(self, actor: UserOut, worker_id: str) -> DomesticWorkerOut:
        doc = self._require_in_society("domestic_workers", worker_id, actor.societyId)
        updated = self.repo.update_doc(
            "domestic_workers", worker_id, {"isVerified": not bool(doc.get("isVerified"))}
        )
        return DomesticWorkerOut(**updated)

    def toggle_worker_checkin(self, actor: UserOut, worker_id: str) -> DomesticWorkerOut:
        doc = self._require_in_society("domestic_workers", worker_id, actor.societyId)
        entering = not bool(doc.get("isInsidePremises"))
        now = utcnow()
        logs = list(doc.get("logs") or [])
        logs.insert(
            0,
            {
                "timestampLabel": now.strftime("%H:%M UTC"),
                "gate": "Main Gate",
                "isEntry": entering,
                "recordedAt": now.isoformat(),
            },
        )
        updated = self.repo.update_doc(
            "domestic_workers",
            worker_id,
            {"isInsidePremises": entering, "logs": logs[:50]},
        )
        return DomesticWorkerOut(**updated)

    def delete_domestic_worker(self, actor: UserOut, worker_id: str) -> None:
        self._require_in_society("domestic_workers", worker_id, actor.societyId)
        self.repo.delete_doc("domestic_workers", worker_id)

    # -------------------- PROPERTIES & RENTAL TENANTS --------------------

    def list_properties(self, actor: UserOut) -> List[PropertyListingOut]:
        items = [
            PropertyListingOut(**p)
            for p in self.repo.list_by_society("property_listings", actor.societyId)
        ]
        items.sort(key=lambda p: p.postedAt, reverse=True)
        return items

    def create_property(
        self, actor: UserOut, payload: PropertyListingCreate
    ) -> PropertyListingOut:
        pid = generate_id("prop")
        doc = {
            "id": pid,
            "societyId": actor.societyId,
            "flatNumber": payload.flatNumber.strip().upper(),
            "wing": payload.wing.strip(),
            "title": payload.title.strip(),
            "type": payload.type.value,
            "bhk": payload.bhk.strip(),
            "areaSqFt": payload.areaSqFt,
            "priceDisplay": payload.priceDisplay.strip(),
            "furnishing": payload.furnishing.strip(),
            "ownerUserId": actor.id,
            "ownerName": actor.name,
            "contactPhone": actor.phone,
            "description": payload.description.strip(),
            "isApproved": actor.role == UserRole.COMMITTEE,
            "isAvailable": True,
            "postedAt": utcnow(),
        }
        self.repo.set_doc("property_listings", pid, doc)
        return PropertyListingOut(**doc)

    def toggle_property_approval(self, actor: UserOut, listing_id: str) -> PropertyListingOut:
        doc = self._require_in_society("property_listings", listing_id, actor.societyId)
        updated = self.repo.update_doc(
            "property_listings", listing_id, {"isApproved": not bool(doc.get("isApproved"))}
        )
        return PropertyListingOut(**updated)

    def toggle_property_availability(self, actor: UserOut, listing_id: str) -> PropertyListingOut:
        doc = self._require_in_society("property_listings", listing_id, actor.societyId)
        if actor.role != UserRole.COMMITTEE and doc.get("ownerUserId") != actor.id:
            raise ForbiddenError("Only the owner or committee can update availability.")
        updated = self.repo.update_doc(
            "property_listings", listing_id, {"isAvailable": not bool(doc.get("isAvailable"))}
        )
        return PropertyListingOut(**updated)

    def delete_property(self, actor: UserOut, listing_id: str) -> None:
        doc = self._require_in_society("property_listings", listing_id, actor.societyId)
        if actor.role != UserRole.COMMITTEE and doc.get("ownerUserId") != actor.id:
            raise ForbiddenError("Only the owner or committee can delete a listing.")
        self.repo.delete_doc("property_listings", listing_id)

    def list_rental_tenants(self, actor: UserOut) -> List[RentalTenantOut]:
        items = self.repo.list_by_society("rental_tenants", actor.societyId)
        if actor.role == UserRole.RESIDENT:
            items = [
                t
                for t in items
                if t.get("ownerUserId") == actor.id or t.get("flatNumber") == actor.flatNumber
            ]
        return [RentalTenantOut(**t) for t in items]

    def create_rental_tenant(
        self, actor: UserOut, payload: RentalTenantCreate
    ) -> RentalTenantOut:
        if actor.role == UserRole.RESIDENT and payload.flatNumber.strip().upper() != actor.flatNumber:
            raise ForbiddenError("Residents can only register tenants for their own flat.")
        tid = generate_id("ten")
        doc = {
            "id": tid,
            "societyId": actor.societyId,
            "ownerUserId": actor.id,
            "flatNumber": payload.flatNumber.strip().upper(),
            "wing": payload.wing.strip(),
            "tenantName": payload.tenantName.strip(),
            "tenantPhone": payload.tenantPhone.strip(),
            "tenantEmail": str(payload.tenantEmail).lower() if payload.tenantEmail else None,
            "leaseStart": payload.leaseStart,
            "leaseEnd": payload.leaseEnd,
            "monthlyRent": payload.monthlyRent,
            "securityDeposit": payload.securityDeposit,
            "policeVerificationStatus": payload.policeVerificationStatus,
            "isActive": True,
            "createdAt": utcnow(),
        }
        self.repo.set_doc("rental_tenants", tid, doc)
        return RentalTenantOut(**doc)

    # -------------------- STAFF & EMERGENCY CONTACTS --------------------

    def list_staff(self, actor: UserOut) -> List[StaffOut]:
        return [StaffOut(**s) for s in self.repo.list_by_society("society_staff", actor.societyId)]

    def add_staff(self, actor: UserOut, payload: StaffCreate) -> StaffOut:
        existing = self.repo.list_by_society("society_staff", actor.societyId)
        sid = generate_id("stf")
        doc = {
            "id": sid,
            "societyId": actor.societyId,
            "name": payload.name.strip(),
            "role": payload.role.value,
            "shift": payload.shift.strip(),
            "gateOrZone": payload.gateOrZone.strip(),
            "phone": payload.phone.strip(),
            "isOnDuty": True,
            "employeeCode": f"EMP-{120 + len(existing)}",
            "joinedDate": utcnow(),
        }
        self.repo.set_doc("society_staff", sid, doc)
        return StaffOut(**doc)

    def toggle_staff_duty(self, actor: UserOut, staff_id: str) -> StaffOut:
        doc = self._require_in_society("society_staff", staff_id, actor.societyId)
        updated = self.repo.update_doc(
            "society_staff", staff_id, {"isOnDuty": not bool(doc.get("isOnDuty"))}
        )
        return StaffOut(**updated)

    def delete_staff(self, actor: UserOut, staff_id: str) -> None:
        self._require_in_society("society_staff", staff_id, actor.societyId)
        self.repo.delete_doc("society_staff", staff_id)

    def list_emergency_contacts(self, actor: UserOut) -> List[EmergencyContactOut]:
        return [
            EmergencyContactOut(**c)
            for c in self.repo.list_by_society("emergency_contacts", actor.societyId)
        ]

    def add_emergency_contact(
        self, actor: UserOut, payload: EmergencyContactCreate
    ) -> EmergencyContactOut:
        cid = generate_id("em")
        doc = {
            "id": cid,
            "societyId": actor.societyId,
            "title": payload.title.strip(),
            "subtitle": payload.subtitle.strip(),
            "phone": payload.phone.strip(),
            "category": payload.category.strip(),
            "isAvailable24x7": payload.isAvailable24x7,
        }
        self.repo.set_doc("emergency_contacts", cid, doc)
        return EmergencyContactOut(**doc)

    def delete_emergency_contact(self, actor: UserOut, contact_id: str) -> None:
        self._require_in_society("emergency_contacts", contact_id, actor.societyId)
        self.repo.delete_doc("emergency_contacts", contact_id)
