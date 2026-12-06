from __future__ import annotations

from typing import Any, Callable, Dict

from fastapi import Depends, Header, Request

from app.database.firebase_client import FirebaseService
from app.database.repository import BaseRepository
from app.models.schemas import ApprovalStatus, UserOut, UserRole
from app.utils.exceptions import AuthError, ForbiddenError


def get_firebase_service(request: Request) -> FirebaseService:
    return request.app.state.firebase


def get_repository(request: Request) -> BaseRepository:
    return request.app.state.repo


def get_verified_token(
    authorization: str | None = Header(default=None),
    firebase: FirebaseService = Depends(get_firebase_service),
) -> Dict[str, Any]:
    if not authorization or not authorization.startswith("Bearer "):
        raise AuthError("Missing or invalid Authorization Bearer token.")
    token = authorization.split(" ", 1)[1].strip()
    if not token:
        raise AuthError("Empty Firebase ID token.")
    try:
        return firebase.verify_id_token(token)
    except Exception as exc:
        raise AuthError(f"Invalid or expired Firebase ID token: {exc}") from exc


def get_current_user(
    claims: Dict[str, Any] = Depends(get_verified_token),
    repo: BaseRepository = Depends(get_repository),
) -> UserOut:
    uid = claims.get("uid") or claims.get("sub")
    if not uid:
        raise AuthError("Token missing subject UID.")
    doc = repo.get_doc("users", uid)
    if doc is None and claims.get("email"):
        doc = repo.find_user_by_email(str(claims["email"]).strip().lower())
    if doc is None:
        raise AuthError("User profile not registered in Firestore.")
    return UserOut(**doc)


def get_approved_user(user: UserOut = Depends(get_current_user)) -> UserOut:
    if user.approvalStatus == ApprovalStatus.PENDING:
        raise ForbiddenError(
            "Your account is pending committee approval.",
            code="PENDING_APPROVAL",
        )
    if user.approvalStatus == ApprovalStatus.REJECTED:
        raise ForbiddenError(
            "Your society registration request was rejected.",
            code="REGISTRATION_REJECTED",
        )
    return user


def require_committee(
    *,
    verify_residents: bool = False,
    manage_committee: bool = False,
) -> Callable[[UserOut], UserOut]:
    def _dep(actor: UserOut = Depends(get_approved_user)) -> UserOut:
        if actor.role != UserRole.COMMITTEE:
            raise ForbiddenError("Committee authorization required.")
        if verify_residents and not actor.canVerifyResidents:
            raise ForbiddenError("Permission required: verify residents.")
        if manage_committee and not actor.canManageCommittee:
            raise ForbiddenError("Building Admin permission required.")
        return actor

    return _dep


def require_building_admin(
    actor: UserOut = Depends(get_approved_user),
    repo: BaseRepository = Depends(get_repository),
) -> UserOut:
    """Enforces that the caller is the approved Building Admin for their building."""
    if actor.role != UserRole.COMMITTEE or not actor.isSocietyAdmin or not actor.canManageCommittee:
        raise ForbiddenError("Only the Building Admin can perform this action.")
    society = repo.get_doc("societies", actor.societyId)
    if society is None:
        raise ForbiddenError("Building record not found.")
    building_admin_id = society.get("buildingAdminId") or society.get("createdByUserId")
    if building_admin_id != actor.id:
        raise ForbiddenError("Only the Building Admin can perform this action.")
    return actor


def ensure_same_society(actor: UserOut, target_society_id: str) -> None:
    if actor.societyId != target_society_id:
        raise ForbiddenError(
            "Cross-society access denied. You can only access your assigned society.",
            code="CROSS_SOCIETY_DENIED",
        )
