from __future__ import annotations

from typing import List

from fastapi import APIRouter, Depends, Request

from app.models.schemas import (
    AnnouncementCreate,
    AnnouncementOut,
    AnnouncementUpdate,
    UserOut,
)
from app.services.society_service import SocietyOperationsService
from app.utils.auth_deps import get_approved_user, require_committee

router = APIRouter(prefix="/api/v1/announcements", tags=["Announcements"])


def _ops_service(request: Request) -> SocietyOperationsService:
    return request.app.state.ops_service


@router.get("", response_model=List[AnnouncementOut])
def list_announcements(
    actor: UserOut = Depends(get_approved_user),
    ops: SocietyOperationsService = Depends(_ops_service),
) -> List[AnnouncementOut]:
    return ops.list_announcements(actor)


@router.post("", response_model=AnnouncementOut, status_code=201)
def create_announcement(
    payload: AnnouncementCreate,
    actor: UserOut = Depends(require_committee()),
    ops: SocietyOperationsService = Depends(_ops_service),
) -> AnnouncementOut:
    return ops.create_announcement(actor, payload)


@router.patch("/{announcement_id}", response_model=AnnouncementOut)
def update_announcement(
    announcement_id: str,
    payload: AnnouncementUpdate,
    actor: UserOut = Depends(require_committee()),
    ops: SocietyOperationsService = Depends(_ops_service),
) -> AnnouncementOut:
    return ops.update_announcement(actor, announcement_id, payload)


@router.delete("/{announcement_id}", status_code=204)
def delete_announcement(
    announcement_id: str,
    actor: UserOut = Depends(require_committee()),
    ops: SocietyOperationsService = Depends(_ops_service),
) -> None:
    ops.delete_announcement(actor, announcement_id)
