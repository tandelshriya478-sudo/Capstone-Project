from __future__ import annotations

from typing import List, Optional, Tuple

from app.database.firebase_client import FirebaseService
from app.database.repository import BaseRepository, utcnow
from app.models.schemas import (
    AddCommitteeMemberRequest,
    ApprovalStatus,
    ProfileUpdateRequest,
    PromoteResidentRequest,
    ResidentRegisterRequest,
    SessionSyncResponse,
    SocietyOut,
    SocietyPublicOut,
    SocietyRegisterRequest,
    UpdateCommitteePermissionsRequest,
    UserOut,
    UserRole,
)
from app.services.notification_service import NotificationService
from app.utils.exceptions import BadRequestError, ConflictError, ForbiddenError, NotFoundError
from app.utils.ids import (
    generate_unique_society_id,
    generate_wings,
    normalize_email,
    normalize_phone,
)


class AuthAndMemberService:
    """Manages society registration, Firebase user sync, approvals, and RBAC."""

    def __init__(
        self,
        repo: BaseRepository,
        firebase: FirebaseService,
        notifications: NotificationService,
    ) -> None:
        self.repo = repo
        self.firebase = firebase
        self.notifications = notifications

    def _ensure_unique_credentials(self, email: str, phone: str) -> None:
        norm_email = normalize_email(email)
        if self.repo.find_user_by_email(norm_email) is not None:
            raise ConflictError("An account with this email already exists.")
        norm_phone = normalize_phone(phone)
        if len(norm_phone) < 7:
            raise BadRequestError("Please provide a valid mobile number.")
        if self.repo.find_user_by_phone(norm_phone) is not None:
            raise ConflictError("An account with this mobile number already exists.")

    def _sync_claims(self, user_doc: dict) -> None:
        self.firebase.set_custom_claims(
            user_doc["id"],
            {
                "societyId": user_doc["societyId"],
                "role": user_doc["role"],
                "approvalStatus": user_doc["approvalStatus"],
                "canVerifyResidents": bool(user_doc.get("canVerifyResidents", False)),
                "canManageCommittee": bool(user_doc.get("canManageCommittee", False)),
            },
        )

    def register_society(self, payload: SocietyRegisterRequest) -> Tuple[SocietyOut, UserOut, str]:
        self._ensure_unique_credentials(payload.adminEmail, payload.adminPhone)

        existing_ids = [s["id"] for s in self.repo.list_all("societies")]
        society_id = generate_unique_society_id(payload.societyName, existing_ids)
        wings = generate_wings(payload.buildingCount)
        resolved_wing = (
            payload.wing.strip()
            if payload.wing and payload.wing.strip()
            else (wings[0] if wings else "Main")
        )
        resolved_flat = (
            payload.flatNumber.strip().upper()
            if payload.flatNumber and payload.flatNumber.strip()
            else "Office"
        )

        admin_uid = self.firebase.create_auth_user(
            email=normalize_email(payload.adminEmail),
            password=payload.password,
            display_name=payload.adminName.strip(),
        )
        now = utcnow()
        society_doc = {
            "id": society_id,
            "name": payload.societyName.strip(),
            "address": payload.address.strip() if payload.address else None,
            "regNo": payload.regNo.strip() if payload.regNo else None,
            "buildingCount": payload.buildingCount,
            "wings": wings,
            "openingBalance": 0.0,
            "baseFlats": 0,
            "baseResidents": 0,
            "createdByUserId": admin_uid,
            "createdAt": now,
        }
        admin_doc = {
            "id": admin_uid,
            "societyId": society_id,
            "name": payload.adminName.strip(),
            "email": normalize_email(payload.adminEmail),
            "phone": payload.adminPhone.strip(),
            "normalizedPhone": normalize_phone(payload.adminPhone),
            "flatNumber": resolved_flat,
            "wing": resolved_wing,
            "role": UserRole.COMMITTEE.value,
            "approvalStatus": ApprovalStatus.APPROVED.value,
            "designation": payload.designation.strip() or "Committee Admin",
            "isSocietyAdmin": True,
            "canVerifyResidents": True,
            "canManageCommittee": True,
            "preferredLanguage": "english",
            "fcmTokens": [],
            "reviewedBy": admin_uid,
            "reviewedAt": now,
            "createdAt": now,
            "updatedAt": now,
        }
        self.repo.set_doc("societies", society_id, society_doc)
        self.repo.set_doc("users", admin_uid, admin_doc)
        self._sync_claims(admin_doc)
        return SocietyOut(**society_doc), UserOut(**admin_doc), admin_uid

    def register_resident(self, payload: ResidentRegisterRequest) -> Tuple[UserOut, SocietyPublicOut, str]:
        society_id = payload.societyId.strip().upper()
        society_doc = self.repo.get_doc("societies", society_id)
        if society_doc is None:
            raise NotFoundError("Invalid Society ID. Please enter a registered Society ID.")

        self._ensure_unique_credentials(payload.email, payload.phone)
        uid = self.firebase.create_auth_user(
            email=normalize_email(payload.email),
            password=payload.password,
            display_name=payload.name.strip(),
        )
        now = utcnow()
        user_doc = {
            "id": uid,
            "societyId": society_id,
            "name": payload.name.strip(),
            "email": normalize_email(payload.email),
            "phone": payload.phone.strip(),
            "normalizedPhone": normalize_phone(payload.phone),
            "flatNumber": payload.flatNumber.strip().upper(),
            "wing": payload.wing.strip() if payload.wing and payload.wing.strip() else "N/A",
            "role": UserRole.RESIDENT.value,
            "approvalStatus": ApprovalStatus.PENDING.value,
            "designation": None,
            "isSocietyAdmin": False,
            "canVerifyResidents": False,
            "canManageCommittee": False,
            "preferredLanguage": "english",
            "fcmTokens": [],
            "reviewedBy": None,
            "reviewedAt": None,
            "createdAt": now,
            "updatedAt": now,
        }
        self.repo.set_doc("users", uid, user_doc)
        self._sync_claims(user_doc)

        # Notify committee reviewers in the society
        for member in self.repo.list_by_society("users", society_id):
            if member.get("role") == UserRole.COMMITTEE.value and member.get("canVerifyResidents"):
                self.notifications.notify(
                    society_id=society_id,
                    notif_type="approval",
                    title="New Resident Approval Request",
                    body=f"{user_doc['name']} ({user_doc['flatNumber']}) requested approval to join {society_doc['name']}.",
                    target_user_id=member["id"],
                    reference_id=uid,
                )

        return UserOut(**user_doc), SocietyPublicOut(**society_doc), uid

    def session_sync(self, user: UserOut) -> SessionSyncResponse:
        society_doc = self.repo.get_doc("societies", user.societyId)
        if society_doc is None:
            raise NotFoundError("Assigned society record could not be found.")
        society = SocietyOut(**society_doc)
        if user.approvalStatus == ApprovalStatus.PENDING:
            return SessionSyncResponse(
                status="pendingApproval",
                user=user,
                society=society,
                message="Your resident registration is awaiting committee verification.",
            )
        if user.approvalStatus == ApprovalStatus.REJECTED:
            return SessionSyncResponse(
                status="rejected",
                user=user,
                society=society,
                message=f"Your registration request for {society.name} ({society.id}) was rejected by the committee.",
            )
        return SessionSyncResponse(status="authenticated", user=user, society=society)

    def update_profile(self, user: UserOut, payload: ProfileUpdateRequest) -> UserOut:
        updates: dict = {"updatedAt": utcnow()}
        if payload.name is not None:
            updates["name"] = payload.name.strip()
        if payload.phone is not None:
            norm = normalize_phone(payload.phone)
            existing = self.repo.find_user_by_phone(norm)
            if existing and existing["id"] != user.id:
                raise ConflictError("Phone number is already registered to another user.")
            updates["phone"] = payload.phone.strip()
            updates["normalizedPhone"] = norm
        if payload.preferredLanguage is not None:
            updates["preferredLanguage"] = payload.preferredLanguage.strip().lower()
        if payload.fcmToken:
            existing_doc = self.repo.get_doc("users", user.id) or {}
            tokens = list(existing_doc.get("fcmTokens") or [])
            if payload.fcmToken not in tokens:
                tokens.append(payload.fcmToken)
            updates["fcmTokens"] = tokens
        updated = self.repo.update_doc("users", user.id, updates)
        return UserOut(**updated)

    def list_residents(self, actor: UserOut) -> List[UserOut]:
        order = {
            ApprovalStatus.PENDING.value: 0,
            ApprovalStatus.APPROVED.value: 1,
            ApprovalStatus.REJECTED.value: 2,
        }
        residents = [
            UserOut(**u)
            for u in self.repo.list_by_society("users", actor.societyId)
            if u.get("role") == UserRole.RESIDENT.value
        ]
        residents.sort(key=lambda u: order.get(u.approvalStatus.value, 9))
        return residents

    def review_resident(self, actor: UserOut, target_user_id: str, approve: bool) -> UserOut:
        target = self.repo.get_doc("users", target_user_id)
        if target is None:
            raise NotFoundError("Resident record not found.")
        if target["societyId"] != actor.societyId:
            raise ForbiddenError("Cross-society access denied.")
        if target["role"] != UserRole.RESIDENT.value:
            raise BadRequestError("Only resident registrations can be verified here.")

        new_status = ApprovalStatus.APPROVED.value if approve else ApprovalStatus.REJECTED.value
        now = utcnow()
        updated = self.repo.update_doc(
            "users",
            target_user_id,
            {
                "approvalStatus": new_status,
                "reviewedBy": actor.id,
                "reviewedAt": now,
                "updatedAt": now,
            },
        )
        self._sync_claims(updated)
        self.notifications.notify(
            society_id=actor.societyId,
            notif_type="approval",
            title="Registration Approved" if approve else "Registration Update",
            body=(
                "Your resident registration has been approved by the committee."
                if approve
                else "Your resident registration request was rejected by the committee."
            ),
            target_user_id=target_user_id,
            reference_id=target_user_id,
        )
        return UserOut(**updated)

    def list_committee(self, actor: UserOut) -> List[UserOut]:
        return [
            UserOut(**u)
            for u in self.repo.list_by_society("users", actor.societyId)
            if u.get("role") == UserRole.COMMITTEE.value
        ]

    def add_committee_member(
        self, actor: UserOut, payload: AddCommitteeMemberRequest
    ) -> UserOut:
        self._ensure_unique_credentials(payload.email, payload.phone)
        society_doc = self.repo.get_doc("societies", actor.societyId) or {}
        wings = society_doc.get("wings") or []
        resolved_wing = (
            payload.wing.strip()
            if payload.wing and payload.wing.strip()
            else (wings[0] if wings else "Main")
        )
        uid = self.firebase.create_auth_user(
            email=normalize_email(payload.email),
            password=payload.password,
            display_name=payload.name.strip(),
        )
        now = utcnow()
        member_doc = {
            "id": uid,
            "societyId": actor.societyId,
            "name": payload.name.strip(),
            "email": normalize_email(payload.email),
            "phone": payload.phone.strip(),
            "normalizedPhone": normalize_phone(payload.phone),
            "flatNumber": payload.flatNumber.strip().upper() if payload.flatNumber else "Committee",
            "wing": resolved_wing,
            "role": UserRole.COMMITTEE.value,
            "approvalStatus": ApprovalStatus.APPROVED.value,
            "designation": payload.designation.strip() or "Committee Member",
            "isSocietyAdmin": payload.canManageCommittee,
            "canVerifyResidents": payload.canVerifyResidents,
            "canManageCommittee": payload.canManageCommittee,
            "preferredLanguage": "english",
            "fcmTokens": [],
            "reviewedBy": actor.id,
            "reviewedAt": now,
            "createdAt": now,
            "updatedAt": now,
        }
        self.repo.set_doc("users", uid, member_doc)
        self._sync_claims(member_doc)
        return UserOut(**member_doc)

    def promote_resident(
        self, actor: UserOut, resident_id: str, payload: PromoteResidentRequest
    ) -> UserOut:
        target = self.repo.get_doc("users", resident_id)
        if target is None:
            raise NotFoundError("Resident not found.")
        if target["societyId"] != actor.societyId:
            raise ForbiddenError("Cross-society access denied.")
        if target["approvalStatus"] != ApprovalStatus.APPROVED.value:
            raise BadRequestError("Resident must be approved before being added to the committee.")

        updated = self.repo.update_doc(
            "users",
            resident_id,
            {
                "role": UserRole.COMMITTEE.value,
                "designation": payload.designation.strip() or "Committee Member",
                "isSocietyAdmin": payload.canManageCommittee,
                "canVerifyResidents": payload.canVerifyResidents,
                "canManageCommittee": payload.canManageCommittee,
                "updatedAt": utcnow(),
            },
        )
        self._sync_claims(updated)
        return UserOut(**updated)

    def update_committee_permissions(
        self,
        actor: UserOut,
        member_id: str,
        payload: UpdateCommitteePermissionsRequest,
    ) -> UserOut:
        target = self.repo.get_doc("users", member_id)
        if target is None or target["role"] != UserRole.COMMITTEE.value:
            raise NotFoundError("Committee member not found.")
        if target["societyId"] != actor.societyId:
            raise ForbiddenError("Cross-society access denied.")

        if target.get("canManageCommittee") and not payload.canManageCommittee:
            admins = [
                u
                for u in self.repo.list_by_society("users", actor.societyId)
                if u.get("role") == UserRole.COMMITTEE.value and u.get("canManageCommittee")
            ]
            if len(admins) <= 1:
                raise BadRequestError(
                    "At least one committee administrator must retain management access."
                )

        updated = self.repo.update_doc(
            "users",
            member_id,
            {
                "canVerifyResidents": payload.canVerifyResidents,
                "canManageCommittee": payload.canManageCommittee,
                "isSocietyAdmin": payload.canManageCommittee,
                "updatedAt": utcnow(),
            },
        )
        self._sync_claims(updated)
        return UserOut(**updated)
