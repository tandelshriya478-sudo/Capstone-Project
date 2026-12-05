from __future__ import annotations

from typing import List, Optional

from fastapi import APIRouter, Depends, File, Query, Request, UploadFile

from app.config import Settings, get_settings
from app.models.schemas import (
    ComplaintCategory,
    ComplaintCreate,
    ComplaintOut,
    ComplaintPriority,
    ComplaintStatus,
    ComplaintUpdate,
    UserOut,
)
from app.services.complaint_service import ComplaintService
from app.utils.auth_deps import get_approved_user, require_committee

router = APIRouter(prefix="/api/v1/complaints", tags=["Complaints"])


def _complaint_service(request: Request) -> ComplaintService:
    return request.app.state.complaint_service


@router.get("", response_model=List[ComplaintOut])
def list_complaints(
    status: Optional[ComplaintStatus] = Query(default=None),
    priority: Optional[ComplaintPriority] = Query(default=None),
    category: Optional[ComplaintCategory] = Query(default=None),
    flat_number: Optional[str] = Query(default=None),
    actor: UserOut = Depends(get_approved_user),
    service: ComplaintService = Depends(_complaint_service),
) -> List[ComplaintOut]:
    return service.list_complaints(
        actor,
        status=status,
        priority=priority,
        category=category,
        flat_number=flat_number,
    )


@router.post("", response_model=ComplaintOut, status_code=201)
def create_complaint(
    payload: ComplaintCreate,
    actor: UserOut = Depends(get_approved_user),
    service: ComplaintService = Depends(_complaint_service),
) -> ComplaintOut:
    return service.create_complaint(actor, payload)


@router.post("/{complaint_id}/attachments", response_model=ComplaintOut)
async def upload_complaint_attachment(
    complaint_id: str,
    file: UploadFile = File(...),
    actor: UserOut = Depends(get_approved_user),
    service: ComplaintService = Depends(_complaint_service),
    settings: Settings = Depends(get_settings),
) -> ComplaintOut:
    content = await file.read()
    return service.add_attachment(
        actor,
        complaint_id,
        filename=file.filename or "attachment.jpg",
        content=content,
        content_type=file.content_type or "application/octet-stream",
        max_bytes=settings.max_attachment_mb * 1024 * 1024,
    )


@router.patch("/{complaint_id}", response_model=ComplaintOut)
def update_complaint(
    complaint_id: str,
    payload: ComplaintUpdate,
    actor: UserOut = Depends(require_committee()),
    service: ComplaintService = Depends(_complaint_service),
) -> ComplaintOut:
    return service.update_complaint(actor, complaint_id, payload)


@router.delete("/{complaint_id}", status_code=204)
def delete_complaint(
    complaint_id: str,
    actor: UserOut = Depends(require_committee()),
    service: ComplaintService = Depends(_complaint_service),
) -> None:
    service.delete_complaint(actor, complaint_id)
