from __future__ import annotations

from typing import Any, Dict, List, Optional, Tuple

from app.database.firebase_client import FirebaseService
from app.database.repository import BaseRepository, utcnow
from app.models.schemas import (
    AddCommitteeMemberRequest,
    ApprovalRequestOut,
    ApprovalStatus,
    CommitteeApplicantRegisterRequest,
    CommitteeApplicantReviewRequest,
    ProfileUpdateRequest,
    PromoteResidentRequest,
    ResidentCodeLoginResponse,
    ResidentRegisterRequest,
    SessionSyncResponse,
    SocietyOut,
    SocietyPublicOut,
    SocietyRegisterRequest,
    UpdateCommitteePermissionsRequest,
    UserOut,
    UserRole,
    normalize_committee_designation,
)
from app.services.notification_service import NotificationService
from app.utils.exceptions import BadRequestError, ConflictError, ForbiddenError, NotFoundError
from app.utils.ids import (
    generate_committee_invite_code,
    generate_resident_code,
    generate_unique_society_id,
    generate_wings,
    normalize_email,
    normalize_phone,
)


class AuthAndMemberService:
    """Manages building registration, Firebase user sync, atomic approvals, and RBAC."""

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
                "isSocietyAdmin": bool(user_doc.get("isSocietyAdmin", False)),
                "canVerifyResidents": bool(user_doc.get("canVerifyResidents", False)),
                "canManageCommittee": bool(user_doc.get("canManageCommittee", False)),
            },
        )

    def _assert_building_admin(self, actor: UserOut) -> Dict[str, Any]:
        society_doc = self.repo.get_doc("societies", actor.societyId)
        if society_doc is None:
            raise NotFoundError("Building record not found.")
        building_admin_id = society_doc.get("buildingAdminId") or society_doc.get("createdByUserId")
        if (
            actor.role != UserRole.COMMITTEE
            or not actor.isSocietyAdmin
            or not actor.canManageCommittee
            or building_admin_id != actor.id
        ):
            raise ForbiddenError("Only the Building Admin can perform this action.")
        return society_doc

    def _build_approval_request_doc(
        self,
        *,
        user_doc: Dict[str, Any],
        request_type: str,
        now: Any,
    ) -> Dict[str, Any]:
        req_id = f"req_{user_doc['id']}"
        return {
            "id": req_id,
            "societyId": user_doc["societyId"],
            "requestType": request_type,
            "userId": user_doc["id"],
            "userName": user_doc["name"],
            "email": user_doc["email"],
            "phone": user_doc["phone"],
            "wing": user_doc["wing"],
            "flatNumber": user_doc["flatNumber"],
            "residentCode": user_doc.get("residentCode"),
            "designation": user_doc.get("designation"),
            "status": user_doc["approvalStatus"],
            "reviewedBy": user_doc.get("reviewedBy"),
            "reviewedAt": user_doc.get("reviewedAt"),
            "createdAt": now,
            "updatedAt": now,
        }

    def _notify_resident_approvers(
        self,
        *,
        society_doc: Dict[str, Any],
        resident_doc: Dict[str, Any],
    ) -> None:
        society_id = society_doc["id"]
        building_admin_id = society_doc.get("buildingAdminId") or society_doc.get("createdByUserId")
        notified_ids: set[str] = set()
        for member in self.repo.list_by_society("users", society_id):
            is_approved_committee = (
                member.get("role") == UserRole.COMMITTEE.value
                and member.get("approvalStatus") == ApprovalStatus.APPROVED.value
                and (member.get("canVerifyResidents") or member.get("id") == building_admin_id)
            )
            if is_approved_committee and member["id"] not in notified_ids:
                notified_ids.add(member["id"])
                self.notifications.notify(
                    society_id=society_id,
                    notif_type="approval",
                    title="New Resident Approval Request",
                    body=(
                        f"{resident_doc['name']} ({resident_doc['flatNumber']}) "
                        f"requested approval to join {society_doc['name']}."
                    ),
                    target_user_id=member["id"],
                    reference_id=resident_doc["id"],
                )

    def register_society(
        self, payload: SocietyRegisterRequest
    ) -> Tuple[SocietyOut, UserOut, str, List[UserOut]]:
        self._ensure_unique_credentials(payload.adminEmail, payload.adminPhone)

        seen_emails = {normalize_email(payload.adminEmail)}
        seen_phones = {normalize_phone(payload.adminPhone)}
        normalized_members: List[Tuple[Any, str]] = []
        for member in payload.committeeMembers:
            try:
                designation = normalize_committee_designation(member.designation)
            except ValueError as exc:
                raise BadRequestError(str(exc)) from exc
            m_email = normalize_email(member.email)
            m_phone = normalize_phone(member.phone)
            if m_email in seen_emails:
                raise ConflictError(f"Duplicate email in registration request: {m_email}")
            if m_phone in seen_phones:
                raise ConflictError(f"Duplicate mobile number in registration request: {member.phone}")
            self._ensure_unique_credentials(member.email, member.phone)
            seen_emails.add(m_email)
            seen_phones.add(m_phone)
            normalized_members.append((member, designation))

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
            "buildingAdminId": admin_uid,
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
            "designation": payload.designation.strip() or "Building Admin",
            "residentCode": None,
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

        created_members: List[UserOut] = []
        for member, designation in normalized_members:
            m_uid = self.firebase.create_auth_user(
                email=normalize_email(member.email),
                password=member.password,
                display_name=member.name.strip(),
            )
            m_wing = (
                member.wing.strip()
                if member.wing and member.wing.strip()
                else (wings[0] if wings else "Main")
            )
            m_flat = (
                member.flatNumber.strip().upper()
                if member.flatNumber and member.flatNumber.strip()
                else "Committee"
            )
            member_doc = {
                "id": m_uid,
                "societyId": society_id,
                "name": member.name.strip(),
                "email": normalize_email(member.email),
                "phone": member.phone.strip(),
                "normalizedPhone": normalize_phone(member.phone),
                "flatNumber": m_flat,
                "wing": m_wing,
                "role": UserRole.COMMITTEE.value,
                "approvalStatus": ApprovalStatus.PENDING.value,
                "designation": designation,
                "residentCode": None,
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
            self.repo.set_doc("users", m_uid, member_doc)
            self._save_local_credential(m_uid, member.password)
            self._sync_claims(member_doc)
            req_doc = self._build_approval_request_doc(
                user_doc=member_doc,
                request_type="committee",
                now=now,
            )
            self.repo.set_doc("approval_requests", req_doc["id"], req_doc)
            self.notifications.notify(
                society_id=society_id,
                notif_type="approval",
                title="Pending Committee Member Approval",
                body=f"{member_doc['name']} ({designation}) requires Building Admin approval.",
                target_user_id=admin_uid,
                reference_id=m_uid,
            )
            created_members.append(UserOut(**member_doc))

        return SocietyOut(**society_doc), UserOut(**admin_doc), admin_uid, created_members

    def register_resident(self, payload: ResidentRegisterRequest) -> Tuple[UserOut, SocietyPublicOut, str]:
        society_id = payload.societyId.strip().upper()
        society_doc = self.repo.get_doc("societies", society_id)
        if society_doc is None:
            raise NotFoundError("Invalid Society ID. Please enter a registered Society ID.")

        self._ensure_unique_credentials(payload.email, payload.phone)
        existing_codes = [
            u.get("residentCode")
            for u in self.repo.list_all("users")
            if u.get("residentCode")
        ]
        if payload.residentCode and payload.residentCode.strip():
            resident_code = payload.residentCode.strip().upper()
            if self.repo.find_user_by_resident_code(resident_code) is not None:
                raise ConflictError("Resident Code is already assigned to another user.")
        else:
            resident_code = generate_resident_code(
                society_id, payload.flatNumber, existing_codes
            )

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
            "residentCode": resident_code,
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

        req_doc = self._build_approval_request_doc(
            user_doc=user_doc,
            request_type="resident",
            now=now,
        )
        self.repo.create_approval_request_atomic(
            req_doc["id"],
            lambda existing: (existing, False) if existing is not None else (req_doc, True),
        )
        self._notify_resident_approvers(society_doc=society_doc, resident_doc=user_doc)

        return UserOut(**user_doc), SocietyPublicOut(**society_doc), uid

    def resident_code_login(self, resident_code: str) -> ResidentCodeLoginResponse:
        code = resident_code.strip().upper()
        if not code:
            raise BadRequestError("Resident Code is required.")
        user_doc = self.repo.find_user_by_resident_code(code)
        if user_doc is None or user_doc.get("role") != UserRole.RESIDENT.value:
            raise NotFoundError("No resident found for the provided Resident Code.")
        society_doc = self.repo.get_doc("societies", user_doc["societyId"])
        if society_doc is None:
            raise NotFoundError("Assigned building record could not be found.")

        user = UserOut(**user_doc)
        society = SocietyOut(**society_doc)

        if user.approvalStatus == ApprovalStatus.APPROVED:
            token = self._mint_local_token(user_doc)
            return ResidentCodeLoginResponse(
                status="authenticated",
                user=user,
                society=society,
                accessToken=token,
                message=f"Signed in to {society.name} using Resident Code {code}.",
            )

        if user.approvalStatus == ApprovalStatus.REJECTED:
            return ResidentCodeLoginResponse(
                status="rejected",
                user=user,
                society=society,
                message=f"Your resident request for {society.name} ({society.id}) was rejected.",
            )

        now = utcnow()
        req_id = f"req_{user.id}"
        req_template = self._build_approval_request_doc(
            user_doc=user_doc,
            request_type="resident",
            now=now,
        )
        req_doc, created = self.repo.create_approval_request_atomic(
            req_id,
            lambda existing: (existing, False) if existing is not None else (req_template, True),
        )
        if created:
            self._notify_resident_approvers(society_doc=society_doc, resident_doc=user_doc)

        return ResidentCodeLoginResponse(
            status="pendingApproval",
            user=user,
            society=society,
            approvalRequest=ApprovalRequestOut(**req_doc),
            message=(
                f"Resident details verified for {user.name} ({user.flatNumber}). "
                "Approval request sent to your building committee and Building Admin."
            ),
        )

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
            msg = (
                "Your committee membership is awaiting Building Admin approval."
                if user.role == UserRole.COMMITTEE
                else "Your resident registration is awaiting committee verification."
            )
            return SessionSyncResponse(
                status="pendingApproval",
                user=user,
                society=society,
                message=msg,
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

    def list_approval_requests(self, actor: UserOut) -> List[ApprovalRequestOut]:
        reqs = [
            ApprovalRequestOut(**r)
            for r in self.repo.list_by_society("approval_requests", actor.societyId)
        ]
        reqs.sort(key=lambda r: (0 if r.status == ApprovalStatus.PENDING else 1, r.createdAt))
        return reqs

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
        if actor.role != UserRole.COMMITTEE or not actor.canVerifyResidents:
            raise ForbiddenError("Only approved committee members or the Building Admin can verify residents.")
        now = utcnow()
        new_status = ApprovalStatus.APPROVED.value if approve else ApprovalStatus.REJECTED.value

        def _processor(
            target: Optional[Dict[str, Any]],
            req_doc: Optional[Dict[str, Any]],
        ) -> Tuple[Dict[str, Any], Optional[Dict[str, Any]]]:
            if target is None:
                raise NotFoundError("Resident record not found.")
            if target["societyId"] != actor.societyId:
                raise ForbiddenError("Cross-society access denied.")
            if target["role"] != UserRole.RESIDENT.value:
                raise BadRequestError("Only resident registrations can be verified here.")
            if target["approvalStatus"] != ApprovalStatus.PENDING.value:
                raise ConflictError(
                    f"Resident request has already been processed as '{target['approvalStatus']}'."
                )
            user_updates = {
                "approvalStatus": new_status,
                "reviewedBy": actor.id,
                "reviewedAt": now,
                "updatedAt": now,
            }
            req_updates = (
                {
                    "status": new_status,
                    "reviewedBy": actor.id,
                    "reviewedAt": now,
                    "updatedAt": now,
                }
                if req_doc is not None
                else None
            )
            return user_updates, req_updates

        updated = self.repo.review_user_atomic(
            target_user_id,
            f"req_{target_user_id}",
            _processor,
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

    def review_committee_member(
        self, actor: UserOut, target_member_id: str, approve: bool
    ) -> UserOut:
        self._assert_building_admin(actor)
        if target_member_id == actor.id:
            raise ForbiddenError("You cannot modify your own role or approval status.")
        now = utcnow()
        new_status = ApprovalStatus.APPROVED.value if approve else ApprovalStatus.REJECTED.value

        def _processor(
            target: Optional[Dict[str, Any]],
            req_doc: Optional[Dict[str, Any]],
        ) -> Tuple[Dict[str, Any], Optional[Dict[str, Any]]]:
            if target is None:
                raise NotFoundError("Committee member record not found.")
            if target["societyId"] != actor.societyId:
                raise ForbiddenError("Cross-society access denied.")
            if target["role"] != UserRole.COMMITTEE.value:
                raise BadRequestError("Only committee member registrations can be reviewed here.")
            if target["approvalStatus"] != ApprovalStatus.PENDING.value:
                raise ConflictError(
                    f"Committee approval request has already been processed as '{target['approvalStatus']}'."
                )
            user_updates = {
                "approvalStatus": new_status,
                "canVerifyResidents": bool(approve),
                "canManageCommittee": False,
                "isSocietyAdmin": False,
                "reviewedBy": actor.id,
                "reviewedAt": now,
                "updatedAt": now,
            }
            req_updates = (
                {
                    "status": new_status,
                    "reviewedBy": actor.id,
                    "reviewedAt": now,
                    "updatedAt": now,
                }
                if req_doc is not None
                else None
            )
            return user_updates, req_updates

        updated = self.repo.review_user_atomic(
            target_member_id,
            f"req_{target_member_id}",
            _processor,
        )
        self._sync_claims(updated)
        self.notifications.notify(
            society_id=actor.societyId,
            notif_type="approval",
            title="Committee Membership Approved" if approve else "Committee Membership Update",
            body=(
                "Your committee membership has been approved by the Building Admin. "
                "You now have access to the Committee Dashboard and resident verification."
                if approve
                else "Your committee membership request was declined by the Building Admin."
            ),
            target_user_id=target_member_id,
            reference_id=target_member_id,
        )
        return UserOut(**updated)

    def list_committee(self, actor: UserOut) -> List[UserOut]:
        order = {
            ApprovalStatus.PENDING.value: 0,
            ApprovalStatus.APPROVED.value: 1,
            ApprovalStatus.REJECTED.value: 2,
        }
        members = [
            UserOut(**u)
            for u in self.repo.list_by_society("users", actor.societyId)
            if u.get("role") == UserRole.COMMITTEE.value
        ]
        members.sort(key=lambda u: (0 if u.isSocietyAdmin else 1, order.get(u.approvalStatus.value, 9)))
        return members

    def add_committee_member(
        self, actor: UserOut, payload: AddCommitteeMemberRequest
    ) -> UserOut:
        society_doc = self._assert_building_admin(actor)
        try:
            designation = normalize_committee_designation(payload.designation)
        except ValueError as exc:
            raise BadRequestError(str(exc)) from exc

        self._ensure_unique_credentials(payload.email, payload.phone)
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
            "designation": designation,
            "residentCode": None,
            "isSocietyAdmin": False,
            "canVerifyResidents": True,
            "canManageCommittee": False,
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
        self._assert_building_admin(actor)
        if resident_id == actor.id:
            raise ForbiddenError("You cannot modify your own role.")
        try:
            designation = normalize_committee_designation(payload.designation)
        except ValueError as exc:
            raise BadRequestError(str(exc)) from exc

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
                "designation": designation,
                "isSocietyAdmin": False,
                "canVerifyResidents": True,
                "canManageCommittee": False,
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
        society_doc = self._assert_building_admin(actor)
        if member_id == actor.id:
            raise ForbiddenError("You cannot modify your own role or permissions.")
        target = self.repo.get_doc("users", member_id)
        if target is None or target["role"] != UserRole.COMMITTEE.value:
            raise NotFoundError("Committee member not found.")
        if target["societyId"] != actor.societyId:
            raise ForbiddenError("Cross-society access denied.")
        if target["approvalStatus"] != ApprovalStatus.APPROVED.value:
            raise BadRequestError("Committee member must be approved before updating permissions.")

        building_admin_id = society_doc.get("buildingAdminId") or society_doc.get("createdByUserId")
        if member_id == building_admin_id and not payload.canManageCommittee:
            raise BadRequestError("Building Admin must retain building management access.")

        updated = self.repo.update_doc(
            "users",
            member_id,
            {
                "canVerifyResidents": payload.canVerifyResidents,
                "canManageCommittee": False if member_id != building_admin_id else payload.canManageCommittee,
                "isSocietyAdmin": member_id == building_admin_id,
                "updatedAt": utcnow(),
            },
        )
        self._sync_claims(updated)
        return UserOut(**updated)
