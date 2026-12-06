from __future__ import annotations

from typing import List

from fastapi import APIRouter, Depends, Request

from app.database.repository import BaseRepository
from app.models.schemas import (
    AddCommitteeMemberRequest,
    ApprovalRequestOut,
    ApprovalStatus,
    BuildingFlatCreate,
    BuildingFlatOut,
    CommitteeApplicantReviewRequest,
    PromoteResidentRequest,
    ResidentReviewRequest,
    SocietyOut,
    SocietyPublicOut,
    UpdateCommitteePermissionsRequest,
    UserOut,
    UserRole,
    VerifyInviteRequest,
)
from app.services.auth_service import AuthAndMemberService
from app.services.society_service import SocietyOperationsService
from app.utils.auth_deps import (
    get_approved_user,
    get_repository,
    require_building_admin,
    require_committee,
)
from app.utils.exceptions import NotFoundError

router = APIRouter(prefix="/api/v1", tags=["Societies & Members"])


def _auth_service(request: Request) -> AuthAndMemberService:
    return request.app.state.auth_service


def _ops_service(request: Request) -> SocietyOperationsService:
    return request.app.state.ops_service


@router.get("/societies/{society_id}/public", response_model=SocietyPublicOut)
def lookup_society_public(
    society_id: str,
    repo: BaseRepository = Depends(get_repository),
) -> SocietyPublicOut:
    doc = repo.get_doc("societies", society_id.strip().upper())
    if doc is None:
        raise NotFoundError("Society ID not found.")
    return SocietyPublicOut(**doc)


@router.post("/societies/verify-invite", response_model=SocietyPublicOut)
def verify_society_invite(
    payload: VerifyInviteRequest,
    service: AuthAndMemberService = Depends(_auth_service),
) -> SocietyPublicOut:
    return service.verify_society_invite(payload.societyId, payload.inviteCode)


@router.post("/societies/current/regenerate-invite-code")
def regenerate_invite_code(
    actor: UserOut = Depends(require_committee(manage_committee=True)),
    service: AuthAndMemberService = Depends(_auth_service),
) -> dict:
    return {"committeeInviteCode": service.regenerate_committee_invite_code(actor)}


@router.get("/societies/current", response_model=SocietyOut)
def get_current_society(
    actor: UserOut = Depends(get_approved_user),
    repo: BaseRepository = Depends(get_repository),
) -> SocietyOut:
    doc = repo.get_doc("societies", actor.societyId)
    if doc is None:
        raise NotFoundError("Society record not found.")
    return SocietyOut(**doc)


@router.get("/societies/current/stats")
def get_society_overview_counts(
    actor: UserOut = Depends(get_approved_user),
    repo: BaseRepository = Depends(get_repository),
) -> dict:
    users = repo.list_by_society("users", actor.societyId)
    approved_residents = [
        u
        for u in users
        if u.get("role") == UserRole.RESIDENT.value
        and u.get("approvalStatus") == ApprovalStatus.APPROVED.value
    ]
    flats = repo.list_by_society("buildings_flats", actor.societyId)
    complaints = repo.list_by_society("complaints", actor.societyId)
    open_complaints = [c for c in complaints if c.get("status") != "resolved"]
    return {
        "societyId": actor.societyId,
        "approvedResidents": len(approved_residents),
        "registeredFlats": len(flats),
        "openComplaints": len(open_complaints),
        "totalComplaints": len(complaints),
    }


@router.get("/societies/flats", response_model=List[BuildingFlatOut])
def list_flats(
    actor: UserOut = Depends(get_approved_user),
    ops: SocietyOperationsService = Depends(_ops_service),
) -> List[BuildingFlatOut]:
    return ops.list_flats(actor)


@router.post("/societies/flats", response_model=BuildingFlatOut, status_code=201)
def create_flat(
    payload: BuildingFlatCreate,
    actor: UserOut = Depends(require_committee()),
    ops: SocietyOperationsService = Depends(_ops_service),
) -> BuildingFlatOut:
    return ops.create_flat(actor, payload)


# -------------------- MEMBER VERIFICATION & COMMITTEE --------------------


@router.get("/members/residents", response_model=List[UserOut])
def list_residents(
    actor: UserOut = Depends(require_committee()),
    service: AuthAndMemberService = Depends(_auth_service),
) -> List[UserOut]:
    return service.list_residents(actor)


@router.get("/members/residents/pending-count")
def pending_residents_count(
    actor: UserOut = Depends(require_committee()),
    service: AuthAndMemberService = Depends(_auth_service),
) -> dict:
    pending = [
        r
        for r in service.list_residents(actor)
        if r.approvalStatus == ApprovalStatus.PENDING
    ]
    return {"pendingCount": len(pending)}


@router.post("/members/residents/{resident_id}/review", response_model=UserOut)
def review_resident(
    resident_id: str,
    payload: ResidentReviewRequest,
    actor: UserOut = Depends(require_committee(verify_residents=True)),
    service: AuthAndMemberService = Depends(_auth_service),
) -> UserOut:
    return service.review_resident(actor, resident_id, payload.approve)


@router.get("/members/committee", response_model=List[UserOut])
def list_committee(
    actor: UserOut = Depends(require_committee()),
    service: AuthAndMemberService = Depends(_auth_service),
) -> List[UserOut]:
    return service.list_committee(actor)


@router.get("/members/approval-requests", response_model=List[ApprovalRequestOut])
def list_approval_requests(
    actor: UserOut = Depends(require_committee()),
    service: AuthAndMemberService = Depends(_auth_service),
) -> List[ApprovalRequestOut]:
    return service.list_approval_requests(actor)


@router.post("/members/committee/{member_id}/review", response_model=UserOut)
def review_committee_member(
    member_id: str,
    payload: ResidentReviewRequest,
    actor: UserOut = Depends(require_building_admin),
    service: AuthAndMemberService = Depends(_auth_service),
) -> UserOut:
    return service.review_committee_member(actor, member_id, payload.approve)


@router.post("/members/committee", response_model=UserOut, status_code=201)
def add_committee_member(
    payload: AddCommitteeMemberRequest,
    actor: UserOut = Depends(require_building_admin),
    service: AuthAndMemberService = Depends(_auth_service),
) -> UserOut:
    return service.add_committee_member(actor, payload)


@router.post("/members/committee/promote/{resident_id}", response_model=UserOut)
def promote_resident(
    resident_id: str,
    payload: PromoteResidentRequest,
    actor: UserOut = Depends(require_building_admin),
    service: AuthAndMemberService = Depends(_auth_service),
) -> UserOut:
    return service.promote_resident(actor, resident_id, payload)


@router.patch("/members/committee/{member_id}/permissions", response_model=UserOut)
def update_committee_permissions(
    member_id: str,
    payload: UpdateCommitteePermissionsRequest,
    actor: UserOut = Depends(require_building_admin),
    service: AuthAndMemberService = Depends(_auth_service),
) -> UserOut:
    return service.update_committee_permissions(actor, member_id, payload)


@router.get("/members/committee-applicants", response_model=List[UserOut])
def list_committee_applicants(
    actor: UserOut = Depends(require_committee()),
    service: AuthAndMemberService = Depends(_auth_service),
) -> List[UserOut]:
    return service.list_committee_applicants(actor)


@router.post("/members/committee-applicants/{applicant_id}/review", response_model=UserOut)
def review_committee_applicant(
    applicant_id: str,
    payload: CommitteeApplicantReviewRequest,
    actor: UserOut = Depends(require_committee(manage_committee=True)),
    service: AuthAndMemberService = Depends(_auth_service),
) -> UserOut:
    return service.review_committee_applicant(actor, applicant_id, payload)
