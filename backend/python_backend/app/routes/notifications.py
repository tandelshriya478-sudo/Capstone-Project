from __future__ import annotations

from typing import List

from fastapi import APIRouter, Depends, Request

from app.models.schemas import NotificationCreate, NotificationOut, UserOut
from app.services.society_service import SocietyOperationsService
from app.utils.auth_deps import get_approved_user, require_committee

router = APIRouter(prefix="/api/v1/notifications", tags=["Notifications"])


def _ops_service(request: Request) -> SocietyOperationsService:
    return request.app.state.ops_service


@router.get("", response_model=List[NotificationOut])
def list_notifications(
    actor: UserOut = Depends(get_approved_user),
    ops: SocietyOperationsService = Depends(_ops_service),
) -> List[NotificationOut]:
    return ops.list_notifications(actor)


@router.patch("/{notif_id}/read", response_model=NotificationOut)
def mark_read(
    notif_id: str,
    actor: UserOut = Depends(get_approved_user),
    ops: SocietyOperationsService = Depends(_ops_service),
) -> NotificationOut:
    return ops.mark_notification_read(actor, notif_id)


@router.post("/broadcast", response_model=NotificationOut, status_code=201)
def broadcast_notification(
    payload: NotificationCreate,
    actor: UserOut = Depends(require_committee()),
    ops: SocietyOperationsService = Depends(_ops_service),
) -> NotificationOut:
    return ops.create_broadcast_notification(actor, payload)
