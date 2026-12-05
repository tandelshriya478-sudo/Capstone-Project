from __future__ import annotations

from typing import List, Optional, Tuple

from app.database.firebase_client import FirebaseService
from app.database.repository import BaseRepository, utcnow
from app.models.schemas import (
    AddCommitteeMemberRequest,
    ApprovalStatus,
    CommitteeApplicantRegisterRequest,
    CommitteeApplicantReviewRequest,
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
    generate_committee_invite_code,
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

    def _save_local_credential(self, uid: str, password: str) -> None:
        if self.firebase.enabled:
            return
        salt, pwd_hash = self.firebase.hash_password(password)
        self.repo.set_doc(
            "user_credentials",
            uid,
            {"id": uid, "salt": salt, "passwordHash": pwd_hash},
        )

    def mint_token_for_user(self, user: UserOut) -> Optional[str]:
        return self._mint_local_token(user.model_dump(mode="json"))

    def _mint_local_token(self, user_doc: dict) -> Optional[str]:
        if self.firebase.enabled or self.firebase.settings.is_production:
            return None
        role = user_doc["role"]
        approval = user_doc["approvalStatus"]
        return self.firebase.create_local_token(
            str(user_doc["id"]),
            {
                "email": str(user_doc["email"]),
                "societyId": str(user_doc["societyId"]),
                "role": role.value if hasattr(role, "value") else str(role),
                "approvalStatus": approval.value if hasattr(approval, "value") else str(approval),
            },
        )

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
        invite_code = generate_committee_invite_code(society_id)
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
            "committeeInviteCode": invite_code,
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
        self._save_local_credential(admin_uid, payload.password)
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
            "ownershipStatus": payload.ownershipStatus.value,
            "designation": None,
            "requestedPosition": None,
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
        self._save_local_credential(uid, payload.password)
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

    def verify_society_invite(self, society_id: str, invite_code: str) -> SocietyPublicOut:
        sid = society_id.strip().upper()
        society_doc = self.repo.get_doc("societies", sid)
        if society_doc is None:
            raise NotFoundError(
                "No registered society found for this Society ID.",
                code="INVALID_SOCIETY_ID",
            )
        expected = (society_doc.get("committeeInviteCode") or "").strip().upper()
        if not expected or invite_code.strip().upper() != expected:
            raise BadRequestError(
                "Invalid Committee Invitation Code for this Society ID.",
                code="INVALID_INVITE_CODE",
            )
        return SocietyPublicOut(**society_doc)

    def register_committee_applicant(
        self, payload: CommitteeApplicantRegisterRequest
    ) -> Tuple[UserOut, SocietyPublicOut, str]:
        society_pub = self.verify_society_invite(payload.societyId, payload.inviteCode)
        society_doc = self.repo.get_doc("societies", society_pub.id)
        assert society_doc is not None

        self._ensure_unique_credentials(payload.email, payload.phone)
        uid = self.firebase.create_auth_user(
            email=normalize_email(payload.email),
            password=payload.password,
            display_name=payload.name.strip(),
        )
        now = utcnow()
        wings = society_doc.get("wings") or []
        resolved_wing = (
            payload.wing.strip()
            if payload.wing and payload.wing.strip()
            else (wings[0] if wings else "Main")
        )
        user_doc = {
            "id": uid,
            "societyId": society_pub.id,
            "name": payload.name.strip(),
            "email": normalize_email(payload.email),
            "phone": payload.phone.strip(),
            "normalizedPhone": normalize_phone(payload.phone),
            "flatNumber": payload.flatNumber.strip().upper(),
            "wing": resolved_wing,
            "role": UserRole.RESIDENT.value,
            "approvalStatus": ApprovalStatus.PENDING.value,
            "ownershipStatus": None,
            "designation": None,
            "requestedPosition": payload.requestedPosition.strip() or "Committee Member",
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
        self._save_local_credential(uid, payload.password)
        self._sync_claims(user_doc)

        for member in self.repo.list_by_society("users", society_pub.id):
            if member.get("role") == UserRole.COMMITTEE.value and member.get("canManageCommittee"):
                self.notifications.notify(
                    society_id=society_pub.id,
                    notif_type="approval",
                    title="New Committee Applicant",
                    body=f"{user_doc['name']} applied for {user_doc['requestedPosition']} in {society_pub.name}.",
                    target_user_id=member["id"],
                    reference_id=uid,
                )

        return UserOut(**user_doc), society_pub, uid

    def login_local(self, identifier: str, password: str) -> SessionSyncResponse:
        if self.firebase.enabled or self.firebase.settings.is_production:
            raise ForbiddenError(
                "Local password login is disabled when Firebase Authentication is enabled; use Firebase ID tokens."
            )
        trimmed = identifier.strip()
        if not trimmed or not password:
            return SessionSyncResponse(
                status="invalidCredentials",
                message="Please enter your registered email/mobile number and password.",
            )
        if "@" in trimmed:
            user_doc = self.repo.find_user_by_email(normalize_email(trimmed))
        else:
            user_doc = self.repo.find_user_by_phone(normalize_phone(trimmed))

        if user_doc is None:
            return SessionSyncResponse(
                status="invalidCredentials",
                message="Invalid email/mobile number or password.",
            )
        cred = self.repo.get_doc("user_credentials", user_doc["id"])
        if cred is None or not self.firebase.verify_password(
            password, cred["salt"], cred["passwordHash"]
        ):
            return SessionSyncResponse(
                status="invalidCredentials",
                message="Invalid email/mobile number or password.",
            )
        user = UserOut(**user_doc)
        resp = self.session_sync(user)
        if resp.status == "authenticated":
            resp.accessToken = self._mint_local_token(user_doc)
        return resp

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
            if u.get("role") == UserRole.RESIDENT.value and not u.get("requestedPosition")
        ]
        residents.sort(key=lambda u: order.get(u.approvalStatus.value, 9))
        return residents

    def list_committee_applicants(self, actor: UserOut) -> List[UserOut]:
        order = {
            ApprovalStatus.PENDING.value: 0,
            ApprovalStatus.REJECTED.value: 1,
            ApprovalStatus.APPROVED.value: 2,
        }
        applicants = [
            UserOut(**u)
            for u in self.repo.list_by_society("users", actor.societyId)
            if u.get("requestedPosition") and u.get("role") != UserRole.COMMITTEE.value
        ]
        applicants.sort(key=lambda u: order.get(u.approvalStatus.value, 9))
        return applicants

    def review_committee_applicant(
        self,
        actor: UserOut,
        target_user_id: str,
        payload: CommitteeApplicantReviewRequest,
    ) -> UserOut:
        target = self.repo.get_doc("users", target_user_id)
        if target is None:
            raise NotFoundError("Committee applicant not found.")
        if target["societyId"] != actor.societyId:
            raise ForbiddenError("Cross-society access denied.")
        if not target.get("requestedPosition") or target.get("role") == UserRole.COMMITTEE.value:
            raise BadRequestError("User does not have a pending committee application.")

        now = utcnow()
        if payload.approve:
            designation = (
                payload.assignedDesignation.strip()
                if payload.assignedDesignation and payload.assignedDesignation.strip()
                else str(target["requestedPosition"])
            )
            updates = {
                "role": UserRole.COMMITTEE.value,
                "approvalStatus": ApprovalStatus.APPROVED.value,
                "designation": designation,
                "requestedPosition": None,
                "isSocietyAdmin": payload.canManageCommittee,
                "canVerifyResidents": payload.canVerifyResidents,
                "canManageCommittee": payload.canManageCommittee,
                "reviewedBy": actor.id,
                "reviewedAt": now,
                "updatedAt": now,
            }
        else:
            updates = {
                "approvalStatus": ApprovalStatus.REJECTED.value,
                "requestedPosition": None,
                "reviewedBy": actor.id,
                "reviewedAt": now,
                "updatedAt": now,
            }

        updated = self.repo.update_doc("users", target_user_id, updates)
        self._sync_claims(updated)
        self.notifications.notify(
            society_id=actor.societyId,
            notif_type="approval",
            title="Committee Application Update",
            body=(
                f"Your committee application was approved ({updated.get('designation')})."
                if payload.approve
                else "Your committee application was declined by the society administrator."
            ),
            target_user_id=target_user_id,
            reference_id=target_user_id,
        )
        return UserOut(**updated)

    def regenerate_committee_invite_code(self, actor: UserOut) -> str:
        new_code = generate_committee_invite_code(actor.societyId)
        self.repo.update_doc("societies", actor.societyId, {"committeeInviteCode": new_code})
        return new_code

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
        self._save_local_credential(uid, payload.password)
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
