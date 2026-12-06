from __future__ import annotations

from fastapi import APIRouter, Depends, Request

from app.database.firebase_client import FirebaseService
from app.models.schemas import (
    CommitteeApplicantRegisterRequest,
    LocalLoginRequest,
    ProfileUpdateRequest,
    RegisterResidentResponse,
    RegisterSocietyResponse,
    ResidentCodeLoginRequest,
    ResidentCodeLoginResponse,
    ResidentRegisterRequest,
    SessionSyncResponse,
    SocietyRegisterRequest,
    UserOut,
)
from app.services.auth_service import AuthAndMemberService
from app.utils.auth_deps import get_current_user, get_firebase_service

router = APIRouter(prefix="/api/v1/auth", tags=["Authentication"])


def _auth_service(request: Request) -> AuthAndMemberService:
    return request.app.state.auth_service


@router.post("/register-society", response_model=RegisterSocietyResponse, status_code=201)
def register_society(
    payload: SocietyRegisterRequest,
    service: AuthAndMemberService = Depends(_auth_service),
) -> RegisterSocietyResponse:
    society, admin, uid, committee_members = service.register_society(payload)
    token = service.mint_token_for_user(admin)
    return RegisterSocietyResponse(
        society=society,
        admin=admin,
        committeeMembers=committee_members,
        firebaseUid=uid,
        accessToken=token,
    )


@router.post("/login", response_model=SessionSyncResponse)
def local_login(
    payload: LocalLoginRequest,
    service: AuthAndMemberService = Depends(_auth_service),
) -> SessionSyncResponse:
    return service.login_local(payload.identifier, payload.password)


@router.post("/resident-code-login", response_model=ResidentCodeLoginResponse)
def resident_code_login(
    payload: ResidentCodeLoginRequest,
    service: AuthAndMemberService = Depends(_auth_service),
) -> ResidentCodeLoginResponse:
    return service.resident_code_login(payload.residentCode)


@router.post("/register-resident", response_model=RegisterResidentResponse, status_code=201)
def register_resident(
    payload: ResidentRegisterRequest,
    service: AuthAndMemberService = Depends(_auth_service),
) -> RegisterResidentResponse:
    user, society, uid = service.register_resident(payload)
    return RegisterResidentResponse(
        user=user,
        society=society,
        firebaseUid=uid,
        message=f"Registration submitted for {society.name}. Pending committee approval.",
    )


@router.post("/register-committee", response_model=RegisterResidentResponse, status_code=201)
def register_committee_applicant(
    payload: CommitteeApplicantRegisterRequest,
    service: AuthAndMemberService = Depends(_auth_service),
) -> RegisterResidentResponse:
    user, society, uid = service.register_committee_applicant(payload)
    return RegisterResidentResponse(
        user=user,
        society=society,
        firebaseUid=uid,
        message=f"Committee request submitted for {society.name}. Pending administrator approval.",
    )


@router.post("/session-sync", response_model=SessionSyncResponse)
def session_sync(
    user: UserOut = Depends(get_current_user),
    service: AuthAndMemberService = Depends(_auth_service),
) -> SessionSyncResponse:
    return service.session_sync(user)


@router.get("/me", response_model=UserOut)
def get_me(user: UserOut = Depends(get_current_user)) -> UserOut:
    return user


@router.put("/me", response_model=UserOut)
def update_me(
    payload: ProfileUpdateRequest,
    user: UserOut = Depends(get_current_user),
    service: AuthAndMemberService = Depends(_auth_service),
) -> UserOut:
    return service.update_profile(user, payload)


@router.post("/logout")
def logout(
    user: UserOut = Depends(get_current_user),
    firebase: FirebaseService = Depends(get_firebase_service),
) -> dict:
    firebase.revoke_refresh_tokens(user.id)
    return {"status": "logged_out", "userId": user.id}
