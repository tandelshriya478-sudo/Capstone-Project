from __future__ import annotations

from typing import List

from fastapi import APIRouter, Depends, Query, Request

from app.models.schemas import CommunityMessageCreate, CommunityMessageOut, UserOut
from app.services.society_service import SocietyOperationsService
from app.utils.auth_deps import get_approved_user

router = APIRouter(prefix="/api/v1/chat", tags=["Community Chat"])


def _ops_service(request: Request) -> SocietyOperationsService:
    return request.app.state.ops_service


@router.get("/messages", response_model=List[CommunityMessageOut])
def list_chat_messages(
    room_id: str = Query(default="general"),
    actor: UserOut = Depends(get_approved_user),
    ops: SocietyOperationsService = Depends(_ops_service),
) -> List[CommunityMessageOut]:
    return ops.list_chat_messages(actor, room_id=room_id)


@router.post("/messages", response_model=CommunityMessageOut, status_code=201)
def post_chat_message(
    payload: CommunityMessageCreate,
    actor: UserOut = Depends(get_approved_user),
    ops: SocietyOperationsService = Depends(_ops_service),
) -> CommunityMessageOut:
    return ops.post_chat_message(actor, payload)


@router.delete("/messages/{message_id}", status_code=204)
def delete_chat_message(
    message_id: str,
    actor: UserOut = Depends(get_approved_user),
    ops: SocietyOperationsService = Depends(_ops_service),
) -> None:
    ops.delete_chat_message(actor, message_id)
