from __future__ import annotations

from typing import List, Optional

from fastapi import APIRouter, Depends, Query, Request

from app.models.schemas import (
    SupportIssueCreate,
    SupportIssueOut,
    SupportIssueUpdate,
    UserOut,
    VoiceMessageCreate,
    VoiceMessageOut,
)
from app.services.support_service import SupportService
from app.utils.auth_deps import get_approved_user, require_committee

router = APIRouter(prefix="/api/v1/support", tags=["Help & Support"])


def _support_service(request: Request) -> SupportService:
    return request.app.state.support_service


@router.get("/issues", response_model=List[SupportIssueOut])
def list_support_issues(
    actor: UserOut = Depends(get_approved_user),
    service: SupportService = Depends(_support_service),
) -> List[SupportIssueOut]:
    return service.list_issues(actor)


@router.post("/issues", response_model=SupportIssueOut, status_code=201)
def create_support_issue(
    payload: SupportIssueCreate,
    actor: UserOut = Depends(get_approved_user),
    service: SupportService = Depends(_support_service),
) -> SupportIssueOut:
    return service.create_issue(actor, payload)


@router.patch("/issues/{issue_id}", response_model=SupportIssueOut)
def update_support_issue(
    issue_id: str,
    payload: SupportIssueUpdate,
    actor: UserOut = Depends(require_committee()),
    service: SupportService = Depends(_support_service),
) -> SupportIssueOut:
    return service.update_issue(actor, issue_id, payload)


@router.get("/voice-messages", response_model=List[VoiceMessageOut])
def list_voice_messages(
    roomId: Optional[str] = Query(default=None),
    actor: UserOut = Depends(get_approved_user),
    service: SupportService = Depends(_support_service),
) -> List[VoiceMessageOut]:
    return service.list_voice_messages(actor, room_id=roomId)


@router.post("/voice-messages", response_model=VoiceMessageOut, status_code=201)
def create_voice_message(
    payload: VoiceMessageCreate,
    actor: UserOut = Depends(get_approved_user),
    service: SupportService = Depends(_support_service),
) -> VoiceMessageOut:
    return service.create_voice_message(actor, payload)


@router.delete("/voice-messages/{message_id}", status_code=204)
def delete_voice_message(
    message_id: str,
    actor: UserOut = Depends(get_approved_user),
    service: SupportService = Depends(_support_service),
) -> None:
    service.delete_voice_message(actor, message_id)
